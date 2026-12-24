# Практическая работа №5

**Основы контейнеризации в Linux: Docker**  
Студент: ____________________  
Debian 13 ARM64, VirtualBox

## Часть 1. Установка и проверка Docker

Установил Docker Engine из официального репозитория Debian (`docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin`, `docker-compose-plugin`). Служба запустилась. Команда `docker run hello-world` вывела `Hello from Docker!`.

Сохранённые значения из вывода команд:

```text
Client: 29.10.2 Server: 29.10.2
Containers: 1
Images: 1
Server Version: 29.10.2
Storage Driver: overlayfs
Cgroup Driver: systemd
Cgroup Version: 2
Architecture: aarch64
Total Memory: 1.919GiB
Docker Root Dir: /var/lib/docker
```

Docker проверил наличие образа, скачал его для ARM64, создал и запустил контейнер, передал его вывод клиенту. Полный вывод `docker version` и `docker system info` в данном отчёте не воспроизводится: на сохранённых скриншотах есть только фрагменты.

## Часть 2. Первые контейнеры

Скачал `nginx:latest` (262 MB на диске) и `ubuntu:latest` (181 MB). При первой загрузке Ubuntu произошёл тайм-аут, повторная загрузка прошла успешно.

```bash
docker create --name web1 nginx
docker ps
docker ps -a
docker start web1
docker ps
docker stop web1
docker ps -a
docker run -d --name web2 nginx
docker run -it --name u1 ubuntu bash
# exit из оболочки
docker run --rm ubuntu echo "Hello, Docker!"
docker run -d --name web3 --memory=256m --cpus=0.5 nginx
```

Контейнер web1 последовательно находился в состояниях Created, Up, Exited (0). Команда create только создаёт контейнер, run создаёт и запускает его. В фоне работали web2 и web3, u1 завершился после выхода из bash. Одноразовый контейнер автоматически удалился.

```bash
docker logs web2
docker top web2
ps -ef | grep '[n]ginx'
docker inspect -f '{{.State.Pid}}' web2
grep NSpid /proc/12026/status
pstree -sp 12026
```

| Процесс web2 | docker top | ps -ef |
|---|---:|---:|
| nginx master | 12026 | 12026 |
| nginx worker | 12070 | 12070 |

```text
NSpid: 12026 1
systemd(1)---containerd-shim(12002)---nginx(12026)---nginx(12070)
```

PID главного процесса на хосте — 12026, внутри контейнера — 1. Пространства имён позволяют одному процессу иметь разные PID. Хост видит процессы контейнера, так как они используют общее ядро.

Выполнил `docker exec web2 ls /` и `docker exec -it web2 bash`, затем вышел через `exit`.

Фрагмент `docker inspect web3`:

```text
"Memory": 268435456,
"NanoCpus": 500000000,
"IPAddress": "172.17.0.3"
```

Результат `docker stats --no-stream`:

| Имя | CPU | Память / лимит | PIDS |
|---|---:|---|---:|
| web2 | 0.00% | 2.625MiB / 1.919GiB | 2 |
| web3 | 0.00% | 2.586MiB / 256MiB | 2 |

После проверки `hostname` (haivan) и `docker ps -a` удалил пять учебных контейнеров командой `docker rm -f $(docker ps -aq)`. Список контейнеров стал пустым. Затем создал test1 и test2 и проверил однострочник:

```bash
if IFS= read -rp "Введите I AM SURE: " answer && [ "$answer" = "I AM SURE" ]; then docker ps -aq | xargs -r docker rm -f; else echo "CANCELED"; fi
```

- Ввод hello — CANCELED, оба контейнера остались.
- Ввод I AM SURE — оба контейнера удалены, `docker ps -a` пуст.
- Повторный ввод I AM SURE — пустой список, ошибок нет.

Используется I AM SURE, как в основном условии (в чек-листе опечатка SHURE).

## Части 3–6. Пояснения

Фактические выводы этих частей добавляются после запуска на ВМ. Команды и результаты сохраняются в run.log, а также в отдельных файлах результатов.

### Часть 3. Образы

`docker diff` показывает изменения файлов: A — добавлен, C — изменён, D — удалён. `docker commit` фиксирует изменяемый слой контейнера в новом образе. Dockerfile описывает последовательность сборки. Образ, полученный через commit, не содержит понятного рецепта установки, может содержать лишние файлы и кеш, а также секреты, случайно оставленные в контейнере. Размеры сравниваются по фактическому выводу `docker images`: базовые теги и набор установленных пакетов здесь не совсем одинаковы, поэтому разница размеров не доказывает превосходство одного способа сама по себе.

### Часть 4. Данные и сеть

Bind mount подключает каталог хоста в контейнер, а именованный том управляется Docker. Оба способа позволяют сохранять файлы после удаления контейнера. `docker cp` копирует файлы между хостом и контейнером. `-p 8080:80` публикует порт 80 контейнера на порту 8080 хоста. Пользовательская сеть предоставляет DNS по именам контейнеров.

### Часть 5. WordPress и MySQL

Ключи запуска: `-d` — фоновый режим; `--name` — имя; `--network` — сеть; `-v` — подключение каталога хоста; `-p` — публикация порта; `-e` — переменная окружения; `--env-file` — файл переменных; `--memory=512m` — лимит памяти 512 МиБ; `--cpus=0.5` — лимит CPU. MySQL не публикует порт наружу. WordPress подключается по имени wp_db в сети wp_net. Каталоги /wp/db_data и /wp/wp_data остаются после удаления контейнеров. Используются учебные пароли. Файлы db.env и wp.env создаются с правами 600.

### Часть 6. Скрипт

Скрипт v5 создан на основе v4. Добавлен отдельный сбор данных Docker во временный файл, который включается в общий отчёт через write_section. В логе указана версия v5. Проверяется наличие команды, состояние службы, версии, образы и запущенные контейнеры. Сохраняются прежние функции и cleanup.

## Ответы на вопросы

1. Виртуальная машина имеет собственное ядро, контейнер использует ядро хоста. Namespaces изолируют окружение процессов, cgroups ограничивают ресурсы.
2. Образ — неизменяемый шаблон, контейнер — экземпляр образа с изменяемым слоем. При удалении контейнера слой пропадает, а образ не меняется. Поэтому установка nano в контейнере не изменила исходный образ.
3. `docker commit` создаёт образ из состояния изменяемого слоя контейнера, `docker diff` показывает добавленные, изменённые и удалённые файлы. Содержимое внешних томов и bind mount не входит в commit.
4. Commit не показывает порядок установки, хуже воспроизводится, может содержать ненужные файлы и секреты. Подходит для экспериментов и отладки. Dockerfile позволяет повторять сборку и хранить рецепт в Git.
5. Нет, порт MySQL не опубликован на хосте. База доступна WordPress через пользовательскую сеть wp_net.
6. Данные базы и wp-content находятся в каталогах хоста, которые не удаляются вместе с контейнерами. При повторном монтировании используются прежние данные.
7. Использовать `--restart unless-stopped` при запуске контейнера. Служба Docker должна запускаться при загрузке системы.
8. Указать тег, например `docker pull ubuntu:24.04`. Тег latest изменяется, поэтому в другой момент можно получить другой образ. Для точной фиксации используют digest.
9. Команда `ps -ef` выводит строку запуска; `ps -p PID -o args=` показывает команду выбранного процесса. Также можно использовать `docker top`.
10. `--env-file` позволяет хранить параметры отдельно и не писать пароль прямо в команде. Файл необходимо защищать (chmod 600); переменные всё равно доступны тем, кто имеет права на инспекцию контейнера.
11. Команда удаляет все контейнеры, в том числе работающие, вместе с изменяемым слоем. Подтверждение защищает от случайного запуска. Данные bind mount остаются на хосте.
12. `command -v docker` проверяет наличие команды, `systemctl is-active --quiet docker` — состояние службы. При остановленной службе выводится «Docker установлен, служба не запущена»; остальной отчёт формируется.

## Фактические результаты частей 3–6

Выводы команд, включая коды ошибок и диагностику, сохранены в `run.log`.

### images_comparison.txt

```text
IMAGE                   ID             DISK USAGE   CONTENT SIZE   EXTRA
hello-world:latest      8c1bdbe92e92       22.6kB         10.3kB        
my-ubuntu:1.0           9bb2fb7de1d4        143MB         29.6MB        
my_ubuntu_nano:latest   774cadc6cad6        262MB         75.9MB        
nginx:latest            d7651a0bea49        262MB         65.2MB        
ubuntu:latest           a8417def3fc3        181MB         44.9MB        

```

### history_commit.txt

```text
IMAGE          CREATED                  CREATED BY                                      SIZE      COMMENT
774cadc6cad6   Less than a second ago   /bin/bash                                       49.8MB    
a8417def3fc3   4 weeks ago              umoci raw add-layer --image /home/buildd/roc…   12.3kB    Add rock control metadata
<missing>      4 weeks ago              umoci config --image /home/buildd/rockcraft-…   0B        Set annotations
<missing>      4 weeks ago              umoci config --image /home/buildd/rockcraft-…   0B        Set labels
<missing>      4 weeks ago              umoci config --image /home/buildd/rockcraft-…   0B        Set default PATH for bare-based rock
<missing>      4 weeks ago              umoci config --image /home/buildd/rockcraft-…   0B        Set default commands
<missing>      4 weeks ago              umoci config --image /home/buildd/rockcraft-…   0B        Set entrypoint
<missing>      4 weeks ago              umoci raw add-layer --image /home/buildd/roc…   136MB     

```

### history_dockerfile.txt

```text
IMAGE          CREATED        CREATED BY                                      SIZE      COMMENT
9bb2fb7de1d4   1 second ago   CMD ["/bin/bash"]                               0B        buildkit.dockerfile.v0
<missing>      1 second ago   RUN /bin/sh -c apt-get update && apt-get ins…   2.78MB    buildkit.dockerfile.v0
<missing>      8 days ago     /bin/sh -c #(nop)  CMD ["/bin/bash"]            0B        
<missing>      8 days ago     /bin/sh -c #(nop) ADD file:4083c8fc46a7ac99a…   110MB     
<missing>      8 days ago     /bin/sh -c #(nop)  LABEL org.opencontainers.…   0B        
<missing>      8 days ago     /bin/sh -c #(nop)  ARG LAUNCHPAD_BUILD_ARCH     0B        
<missing>      8 days ago     /bin/sh -c #(nop)  ARG RELEASE                  0B        

```

### Dockerfile

```text
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y nano iputils-ping && rm -rf /var/lib/apt/lists/*
CMD ["/bin/bash"]

```

### posts_before.txt

```text
1	Hello world!
7	Lab5 test

```

### posts_after.txt

```text
1	Hello world!
7	Lab5 test

```

### Инвентаризация

#### inventory_docker_running.txt

```text
=== Docker ===
Версия клиента: 29.10.2
Версия сервера: 29.10.2
--- Образы ---
Репозиторий | Тег | ID | Размер
my-ubuntu | 1.0 | 9bb2fb7de1d4 | 143MB
nginx | latest | d7651a0bea49 | 262MB
mysql | 8.0 | 7dcddc01f13b | 1.09GB
hello-world | latest | 8c1bdbe92e92 | 22.6kB
wordpress | 6.8-php8.3-apache | 30bff39330d1 | 1.06GB
ubuntu | latest | a8417def3fc3 | 181MB
--- Запущенные контейнеры ---
ID | Имя | Образ | Статус | Порты
c732db4dc3c1 | wp_web | wordpress:6.8-php8.3-apache | Up 4 minutes | 0.0.0.0:8080->80/tcp, [::]:8080->80/tcp
92acbc0e912f | wp_db | mysql:8.0 | Up 4 minutes | 3306/tcp, 33060/tcp

```

#### inventory_docker_stopped.txt

```text
=== Docker ===
Docker установлен, служба не запущена

```

#### inventory_no_docker_simulated.txt

```text
=== Docker ===
Docker не установлен

```

Проверка без Docker здесь выполнена имитацией отсутствия команды. Для точного выполнения требования нужен отдельный запуск на снимке ВМ до установки Docker. Проверка сигнала SIGINT (аналог Ctrl+C) и очистки отражена в run.log; если тест пропущен, требуется ручной запуск.
