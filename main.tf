terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
  required_version = ">= 0.13"
}

provider "yandex" {
  zone = "ru-central1-d"
  cloud_id                 = var.cloud_id
  folder_id                = var.folder_id
  service_account_key_file = file("authorized_key.json")
}

#считываем данные об образе ОС
data "yandex_compute_image" "almalinux-9" {
  family = "almalinux-9"
}

resource "yandex_vpc_network" "develop" {
  name = "develop-fops-${var.flow}"
}

#создаем подсеть zone A
resource "yandex_vpc_subnet" "develop_a" {
  name           = "develop-fops-${var.flow}-ru-central1-a"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.develop.id
  v4_cidr_blocks = ["192.168.1.0/24"]
}

resource "yandex_compute_instance" "gitlab" {
  name        = "gitlab" #Имя ВМ в облачной консоли
  hostname    = "gitlab" #формирует FDQN имя хоста, без hostname будет сгенрировано случаное имя.
  platform_id = "standard-v3"
  zone        = "ru-central1-a" #зона ВМ должна совпадать с зоной subnet!!!

  resources {
    cores         = 4
    memory        = 10
    core_fraction = 50
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.almalinux-9.image_id
      type     = "network-hdd"
      size     = 40
    }
  }

  metadata = {
    user-data          = file("./cloud-init.yml")
    serial-port-enable = 1
  }

  scheduling_policy { preemptible = true }

  network_interface {
    subnet_id          = yandex_vpc_subnet.develop_a.id #зона ВМ должна совпадать с зоной subnet!!!
    nat                = true
#    security_group_ids = [yandex_vpc_security_group.LAN.id, yandex_vpc_security_group.bastion.id]
  }
}

output "gitlab_public_ip" {
  description = "Публичный IP адрес машины GitLab"
  value       = yandex_compute_instance.gitlab.network_interface.0.nat_ip_address
}

resource "local_file" "inventory" {
  content  = <<-XYZ
  [gitlab]
  ${yandex_compute_instance.gitlab.network_interface.0.nat_ip_address}
  XYZ
  filename = "./hosts.ini"
}

resource "null_resource" "run_ansible" {
  depends_on = [
    yandex_compute_instance.gitlab,
    local_file.inventory
  ]
  
   provisioner "remote-exec" {
    inline = [
      "echo 'Waiting for SSH and cloud-init...'",
      # Ждём завершения cloud-init
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Waiting for cloud-init...'; sleep 5; done",
      "echo 'Cloud-init finished. Proceeding with Ansible.'"
    ]

    connection {
      type        = "ssh"
      user        = "user"
      private_key = file("~/.ssh/foryandex")  # используйте file() вместо пути
      host        = yandex_compute_instance.gitlab.network_interface.0.nat_ip_address
      timeout     = "2m"  # увеличиваем таймаут до 2 минут
    }
  }
  provisioner "local-exec" {
    command = "ansible-playbook -i hosts.ini gitlab.yml --private-key ~/.ssh/foryandex -u user"
  }
}



