
#Домашнее задание к занятию «gitlab»

## Задание 1
Повторить демонстрацию лекции (развернуть VPC, 2 веб сервера, бастион сервер)Что нужно сделать:

Разверните GitLab локально, используя Vagrantfile и инструкцию, описанные в этом репозитории.
Создайте новый проект и пустой репозиторий в нём.
Зарегистрируйте gitlab-runner для этого проекта и запустите его в режиме Docker. Раннер можно регистрировать и запускать на той же виртуальной машине, на которой запущен GitLab.
В качестве ответа в репозиторий шаблона с решением добавьте скриншоты с настройками раннера в проекте.

## Описание выполнения работы
Разварачивал через terraform+ansible в yandex cloud. В процессе изменил на использование gitlab-ce.

Playbook для установки gitlab.yaml вызывается сразу из terraform.

В моей инсталяции данные для облака лежат в файле authorized_key.json

ssh ключ ~/.ssh/foryandex

## конфиг раннера
```ini
concurrent = 1
check_interval = 0
shutdown_timeout = 0

[session_server]
  session_timeout = 1800

[[runners]]
  name = "docker-runner"
  url = "http://192.168.1.5"
  id = 1
  token = "glrt-xN6trZJPaf2vFZtP-17UVW86MQpwOjEKdDozCnU6MQ8.01.170f9xzbh"
  token_obtained_at = 2026-02-18T10:49:03Z
  token_expires_at = 0001-01-01T00:00:00Z
  executor = "docker"
  tags = ["docker-runner"]
  [runners.cache]
    MaxUploadedArchiveSize = 0
    [runners.cache.s3]
    [runners.cache.gcs]
    [runners.cache.azure]
  [runners.docker]
    tls_verify = false
    image = "alpine:latest"
    privileged = true
    disable_entrypoint_overwrite = false
    oom_kill_disable = false
    disable_cache = false
    volumes = ["/cache", "/var/run/docker.sock:/var/run/docker.sock"]
    shm_size = 0
    network_mtu = 0
    network_mode = "host"
```


## Добавленный раннер
![скриншот веб-страницы](image/Runner.JPG)

## Докер раннер
![скриншот веб-страницы](image/dockerps.JPG)



## Задание 2
Запушьте репозиторий на GitLab, изменив origin. Это изучалось на занятии по Git.
Создайте .gitlab-ci.yml, описав в нём все необходимые, на ваш взгляд, этапы.
В качестве ответа в шаблон с решением добавьте:

файл gitlab-ci.yml для своего проекта или вставьте код в соответствующее поле в шаблоне;
скриншоты с успешно собранными сборками.

## Описание выполнения работы
Так как разворачивал в yandexcloud я росто сразу сделал клон пустого репозитория к себе.


Создал  .gitlab-ci.yml

```ini
stages:
  - test
  - deploy

before_script:
  - echo "Starting pipeline"

test-job:
  stage: test
  image: alpine:latest
  script:
    - echo "Running tests..."
    - echo "Tests passed!"
  tags:
    - docker-runner

deploy-job:
  stage: deploy
  image: alpine:latest
  script:
    - echo "Deploying..."
  only:
    - main
  tags:
    - docker-runner
```

Отредактировал раннер добави тег

## Раннер с тегом
![скриншот веб-страницы](image/Runner_add_tag.JPG)


## Выполненные pipline
![скриншот веб-страницы](image/Pipline.JPG)

