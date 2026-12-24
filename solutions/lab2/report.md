# Артефакты:

## Часть 1. Настройка Bash

В `/root/.bashrc` сохранены строки:

```bash
PS1='\t \u \w $ '
alias salam='echo "Have a nice day, $(whoami)!"'
```

`\t` подставляет время, `\u` — имя пользователя, `\w` — рабочий каталог. Символ `$` в конце задан буквально. В алиасе одинарные кавычки сохраняют подстановку `$(whoami)` до момента вызова `salam`, поэтому имя определяется при выполнении.

Применение и проверка:

```bash
source ~/.bashrc
salam
```

## Часть 2. Простые задачи на Bash

Все шесть файлов сделаны исполняемыми.

### 2.1. Сравнение двух строк — script221

```bash
#!/bin/bash

if [ "$#" -ne 2 ]; then
    echo "Provide two strings"
    exit 1
fi

if [ "$1" = "$2" ]; then
    echo "Strings are equal"
else
    echo "Strings are not equal"
fi
```

Результаты проверки:

```text
$ ./script221 hello hello
Strings are equal
[exit=0]
$ ./script221 hello Linux
Strings are not equal
[exit=0]
$ ./script221 "" ""
Strings are equal
[exit=0]
$ ./script221 hello
Provide two strings
[exit=1]
```


### 2.2. Максимум из трёх целых чисел — script222

```bash
#!/bin/bash

if [ "$#" -ne 3 ]; then
    echo "Pls provide 3 integers"
    exit 1
fi

max="$1"

if [ "$2" -gt "$max" ]; then
    max="$2"
fi

if [ "$3" -gt "$max" ]; then
    max="$3"
fi

echo "Maximum: $max"
```

Результаты проверки:

```text
$ ./script222 3 9 5
Maximum: 9
[exit=0]
$ ./script222 -5 -2 -8
Maximum: -2
[exit=0]
$ ./script222 7 7 7
Maximum: 7
[exit=0]
$ ./script222 1 2
Pls provide 3 integers
[exit=1]
```

### 2.3. Объединение строк до q — script223

```bash
#!/bin/bash 

result=""
separator=""

while IFS= read -r line; do
    if [ "$line" = "q" ]; then
        break
    fi
    result="${result}${separator}${line}"
    separator=" "
done

echo "$result"
```

Результаты проверки:

```text
$ printf "hello\nLinux\nq\n" | ./script223
hello Linux
[exit=0]
$ printf "q\n" | ./script223

[exit=0]
$ printf "  a\nb\nq\n" | ./script223
  a b
[exit=0]
```

### 2.4. Количество чисел до первого чётного — script224

```bash
#!/bin/bash

count=0

while read -r number; do
    count=$((count+1))

    if [ $((number % 2)) = 0 ]; then
        break
    fi
done
echo "$count"
```

Результаты проверки:

```text
$ printf "3\n5\n8\n" | ./script224
3
[exit=0]
$ printf "0\n" | ./script224
1
[exit=0]
```

Чётное число, завершившее ввод, включается в счётчик. Ввод предполагается целочисленным, как указано в условии.

### 2.5. Меню запуска программ — script225

```bash
#!/bin/bash

for program in nano vi links; do
    if ! which "$program" > /dev/null 2>&1; then
        echo "Proggram is not found: $program"
        exit 1
    fi
done

while true; do
    echo "1. Open nano"
    echo "2. Open vi"
    echo "3. Open links"
    echo "4. Exit"

    read -r choice || break

    case "$choice" in
        1) nano ;;
        2) vi ;;
        3) links ;;
        4) break ;;
        *) echo "Invalid choice" ;;
    esac
done
```

Результаты проверки:

```text
$ printf "4\n" | ./script225
1. Open nano
2. Open vi
3. Open links
4. Exit
[exit=0]
$ printf "9\n4\n" | ./script225
1. Open nano
2. Open vi
3. Open links
4. Exit
Invalid choice
1. Open nano
2. Open vi
3. Open links
4. Exit
[exit=0]
$ script225 (links unavailable; simulated PATH)
Proggram is not found: links
[exit=1]
```

Отсутствие `links` проверено с временным тестовым `PATH`: подставленная команда `which` сообщала об отсутствии только этой программы. Установленные пакеты при проверке не удалялись. Проверка пунктов 1–3 выполнялась вручную в процессе работы; здесь зафиксированы выход, неверный выбор и сообщение об отсутствии программы.

### 2.6. Чтение начала или конца файла — script226

```bash
#!/bin/bash

if [ "$#" -ne 3 ]; then
    echo "Pls provide 3 arguments"
    exit 1
fi

case "$2" in
    h) head -n "$3" "$1" 2>/dev/null ;;
    t) tail -n "$3" "$1" 2>/dev/null ;;
    *) echo "Invalid syntax"
esac
```

Результаты проверки:

```text
$ ./script226 notes-lab2.txt h 2
one
two
[exit=0]
$ ./script226 notes-lab2.txt t 2
four
five
[exit=0]
$ ./script226 /no-such-lab-file h 2
[exit=1]
$ ./script226 notes-lab2.txt x 2
Invalid syntax
[exit=0]
```

В тестовом `notes-lab2.txt` записаны строки `one`, `two`, `three`, `four`, `five`. У несуществующего файла служебная ошибка скрывается перенаправлением `2>/dev/null`, но код завершения остаётся ненулевым. При неверном ключе текущая версия печатает `Invalid syntax` и возвращает код успешного `echo`; это ограничение данной реализации.

## Часть 3. Упрощённая оценка FLOPS — script23

Функция `calc` выполняет 100 умножений одинаковых нецелых чисел с `scale=10`. Промежуточный вывод `bc` направлен в `/dev/null`. Время фиксируется до и после вызова функции, разность наносекунд переводится в секунды через `bc`, после чего вычисляется `100 / время`.

```bash
#!/bin/bash

calc() {
    for ((i = 0; i < 100; i++)); do
        echo 'scale=10; 1.23456789 * 1.23456789' | bc > /dev/null
    done
}

start=$(date +%s%N)
calc
finish=$(date +%s%N)

elapsed_ns=$((finish-start))
elapsed=$(echo "scale=9; $elapsed_ns / 1000000000" | bc)
flops=$(echo "scale=2; 100 / $elapsed" | bc)
echo "Time: $elapsed"
echo "Flops: $flops"
```

Результат контрольного запуска:

```text
$ ./script23
Time: .054990658
Flops: 1818.49
[exit=0]
```


Полученное значение характеризует скорость выполнения данного Bash-сценария с запуском `bc`; оно не является точным измерением аппаратной производительности CPU.

## Часть 4. Доработка скрипта инвентаризации

Скрипт первой лабораторной расширен новыми временными файлами и разделами. Сохранены три этапа: сбор исходных данных, обработка сохранённых данных и формирование отчёта, дозапись журнала с очисткой временных файлов. Итоговый файл называется `PASSPORT/passport.txt`.

Использованы `lscpu`, `lspci`, `dmidecode`, `uname`, `getconf`, `/etc/os-release` и `/proc/meminfo`. В системе установлены пакеты `pciutils` для `lspci`, `dmidecode`, `lshw`, а также `bc`, `which` и `links` для других частей работы. Перед вызовом основных утилит скрипт проверяет их наличие через `which`. Для чтения аппаратных данных нужен запуск от `root` или через `sudo`.

### 4.1. Скрипт script_passport_v2.sh

```bash
#!/bin/bash
# Run as root or with sudo to read hardware information.

for program in lscpu lspci dmidecode; do
    if ! which "$program" > /dev/null 2>&1; then
        echo "Required program not found: $program"
        exit 1
    fi
done

mkdir -p PASSPORT/log PASSPORT/tmp
date > PASSPORT/tmp/date.tmp
hostname > PASSPORT/tmp/hostname.tmp
whoami > PASSPORT/tmp/whoami.tmp
who > PASSPORT/tmp/who.tmp
pwd > PASSPORT/tmp/pwd.tmp
ls > PASSPORT/tmp/ls.tmp
uname -s > PASSPORT/tmp/kernel_name.tmp
uname -r > PASSPORT/tmp/kernel_version.tmp
uname -m > PASSPORT/tmp/architecture.tmp
getconf LONG_BIT > PASSPORT/tmp/bitness.tmp
lspci > PASSPORT/tmp/pci.tmp
cat /etc/os-release > PASSPORT/tmp/os.tmp
LC_ALL=C lscpu > PASSPORT/tmp/cpu.tmp
grep '^MemTotal:' /proc/meminfo > PASSPORT/tmp/memory.tmp
dmidecode -t baseboard > PASSPORT/tmp/board.tmp 2>&1
dmidecode -t bios > PASSPORT/tmp/bios.tmp 2>&1

echo "info about host" > PASSPORT/passport.txt
cat PASSPORT/tmp/date.tmp PASSPORT/tmp/hostname.tmp  >> PASSPORT/passport.txt

echo "info about user" >> PASSPORT/passport.txt
cat PASSPORT/tmp/whoami.tmp PASSPORT/tmp/who.tmp >> PASSPORT/passport.txt

echo "info about pwd and ls" >> PASSPORT/passport.txt
cat PASSPORT/tmp/pwd.tmp PASSPORT/tmp/ls.tmp >> PASSPORT/passport.txt

echo "=== Kernel and architecture ===" >> PASSPORT/passport.txt
cat PASSPORT/tmp/kernel_name.tmp PASSPORT/tmp/kernel_version.tmp PASSPORT/tmp/architecture.tmp >> PASSPORT/passport.txt
echo "Bitness: $(cat PASSPORT/tmp/bitness.tmp)" >> PASSPORT/passport.txt

echo "=== Operating system ===" >> PASSPORT/passport.txt
cat PASSPORT/tmp/os.tmp >> PASSPORT/passport.txt

echo "=== CPU ===" >> PASSPORT/passport.txt
{
    echo "--- CPU model ---"
    grep '^Model name:' PASSPORT/tmp/cpu.tmp | sed 's/^Model name:[[:space:]]*//'
    echo "A value of '-' means the VM does not expose the model."
    echo "--- CPU frequency ---"
    grep -E 'CPU (max |min )?MHz:|CPU MHz:' PASSPORT/tmp/cpu.tmp || echo "Not exposed by this VM."
    echo "--- Logical processors ---"
    grep '^CPU(s):' PASSPORT/tmp/cpu.tmp | sed 's/^CPU(s):[[:space:]]*//'
    echo "--- CPU caches ---"
    grep -Ei '^L[1-4].*cache:' PASSPORT/tmp/cpu.tmp || echo "Cache sizes are not exposed by this VM."
    echo "--- CPU details and features ---"
    cat PASSPORT/tmp/cpu.tmp
} >> PASSPORT/passport.txt

echo "=== Memory ===" >> PASSPORT/passport.txt
cat PASSPORT/tmp/memory.tmp >> PASSPORT/passport.txt

echo "=== Motherboard ===" >> PASSPORT/passport.txt
cat PASSPORT/tmp/board.tmp >> PASSPORT/passport.txt

echo "=== BIOS ===" >> PASSPORT/passport.txt
cat PASSPORT/tmp/bios.tmp >> PASSPORT/passport.txt

echo "=== PCI devices ===" >> PASSPORT/passport.txt
cat PASSPORT/tmp/pci.tmp >> PASSPORT/passport.txt

echo "script was activated: $(date)" >> PASSPORT/log/report.log

find PASSPORT -type f -name '*.tmp' -delete
```

При оформлении отчёта выровнены отступы, добавлен явный вывод разрядности и отдельных полей CPU. Отсутствующие в виртуальной машине сведения отмечаются как недоступные; исходные данные сохраняются в отчёте.

### 4.2. Сформированный отчёт

В этой виртуальной машине `lscpu` возвращает `-` для модели CPU, не показывает частоту и размеры кэшей. `dmidecode` сообщает об отсутствии точки входа SMBIOS. Поэтому название материнской платы, версия и дата BIOS не могут быть достоверно получены этими средствами. Данные физического Mac вместо данных гостевой системы не подставлялись.

Контрольные запуски выполнены в отдельном рабочем каталоге, чтобы не смешивать новый журнал из двух записей с предыдущими учебными запусками.

```text
info about host
Wed Nov  4 10:29:51 PM MSK 2026
haivan
info about user
root
vboxuser seat0        2026-10-30 15:01 (:0)
vboxuser seat0        2026-10-30 14:28
vboxuser tty1         2026-10-30 14:28
info about pwd and ls
/tmp/linux-report-export/lab2
PASSPORT
script_passport_v2.sh
=== Kernel and architecture ===
Linux
6.12.107+deb13-arm64
aarch64
Bitness: 64
=== Operating system ===
PRETTY_NAME="Debian GNU/Linux 13 (trixie)"
NAME="Debian GNU/Linux"
VERSION_ID="13"
VERSION="13 (trixie)"
VERSION_CODENAME=trixie
DEBIAN_VERSION_FULL=13.7
ID=debian
HOME_URL="https://www.debian.org/"
SUPPORT_URL="https://www.debian.org/support"
BUG_REPORT_URL="https://bugs.debian.org/"
=== CPU ===
--- CPU model ---
-
A value of '-' means the VM does not expose the model.
--- CPU frequency ---
Not exposed by this VM.
--- Logical processors ---
1
--- CPU caches ---
Cache sizes are not exposed by this VM.
--- CPU details and features ---
Architecture:                            aarch64
CPU op-mode(s):                          64-bit
Byte Order:                              Little Endian
CPU(s):                                  1
On-line CPU(s) list:                     0
Vendor ID:                               Apple
Model name:                              -
Model:                                   0
Thread(s) per core:                      1
Core(s) per cluster:                     1
Socket(s):                               -
Cluster(s):                              1
Stepping:                                0x0
BogoMIPS:                                48.00
Flags:                                   fp asimd evtstrm aes pmull sha1 sha2 crc32 atomics fphp asimdhp cpuid asimdrdm jscvt fcma lrcpc dcpop sha3 asimddp sha512 asimdfhm dit uscat ilrcpc flagm ssbs sb paca pacg dcpodp flagm2 frint
NUMA node(s):                            1
NUMA node0 CPU(s):                       0
Vulnerability Gather data sampling:      Not affected
Vulnerability Indirect target selection: Not affected
Vulnerability Itlb multihit:             Not affected
Vulnerability L1tf:                      Not affected
Vulnerability Mds:                       Not affected
Vulnerability Meltdown:                  Not affected
Vulnerability Mmio stale data:           Not affected
Vulnerability Reg file data sampling:    Not affected
Vulnerability Retbleed:                  Not affected
Vulnerability Spec rstack overflow:      Not affected
Vulnerability Spec store bypass:         Mitigation; Speculative Store Bypass disabled via prctl
Vulnerability Spectre v1:                Mitigation; __user pointer sanitization
Vulnerability Spectre v2:                Mitigation; CSV2, but not BHB
Vulnerability Srbds:                     Not affected
Vulnerability Tsa:                       Not affected
Vulnerability Tsx async abort:           Not affected
Vulnerability Vmscape:                   Not affected
=== Memory ===
MemTotal:        2012736 kB
=== Motherboard ===
# dmidecode 3.6
/sys/firmware/efi/systab: SMBIOS entry point missing
=== BIOS ===
# dmidecode 3.6
/sys/firmware/efi/systab: SMBIOS entry point missing
=== PCI devices ===
00:00.0 VGA compatible controller: VMware SVGA II Adapter (Fusion)
00:01.0 System peripheral: InnoTek Systemberatung GmbH VirtualBox Guest Service
00:02.0 Audio device: Intel Corporation 82801FB/FBM/FR/FW/FRW (ICH6 Family) High Definition Audio Controller (rev 01)
00:03.0 SCSI storage controller: Red Hat, Inc. Virtio 1.0 SCSI (rev 01)
00:04.0 PCI bridge: Intel Corporation 82801 Mobile PCI Bridge (rev f2)
00:06.0 USB controller: Intel Corporation 7 Series/C210 Series Chipset Family USB xHCI Host Controller
00:08.0 Ethernet controller: Intel Corporation 82540EM Gigabit Ethernet Controller (rev 02)
```


### 4.3. Проверка повторного запуска и очистки

```text
$ bash script_passport_v2.sh (two runs)
Log entries: 2
Remaining .tmp files: 0
script was activated: Wed Nov  4 10:29:51 PM MSK 2026
script was activated: Wed Nov  4 10:29:51 PM MSK 2026
```


## Часть 5. Работа с модулями ядра

### 5.1. Назначение утилит и ключи

| Утилита | Назначение | Изученный ключ |
| --- | --- | --- |
| `lsmod` | Показывает загруженные модули ядра. | `--help` — справка по параметрам. |
| `modprobe` | Загружает модуль с зависимостями; может удалять модули. | `--help` — справка; `-r` — удаление модуля с обработкой зависимостей. |
| `rmmod` | Выгружает указанный модуль, если он не занят. | `--help` — справка. |
| `modinfo` | Показывает сведения о модуле. | `-d` — описание; `-n` — путь к файлу модуля. |

### 5.2. Поиск и выгрузка звуковых модулей

Список получен командой:

```bash
lsmod | grep '^snd'
```

Первоначально были загружены `snd_hda_intel`, `snd_hda_codec_idt`, `snd_hda_codec_generic`, `snd_intel_dspcfg`, `snd_hda_codec`, `snd_hwdep`, `snd_hda_core`, `snd_pcm`, `snd_timer`, `snd`. Попытка `rmmod snd` завершилась ошибкой `Module snd is in use by: ...`, потому что модуль использовался другими модулями.

Зависимости выгружены перед модулями, которые их обслуживают. Последовательность успешных команд:

```bash
rmmod snd_hda_intel
rmmod snd_hda_codec_idt
rmmod snd_hda_codec_generic
rmmod snd_intel_dspcfg
rmmod snd_hda_codec
rmmod snd_hwdep
rmmod snd_hda_core
rmmod snd_pcm
rmmod snd_timer
rmmod snd
```

Повторный случайный вызов `rmmod snd_hwdep` сообщил, что модуль уже не загружен. Это не помешало продолжению: после завершения `lsmod | grep '^snd'` не вывела строк.

### 5.3. Запрет автоматической загрузки

Создан отдельный файл `/etc/modprobe.d/blacklist-sound.conf`:

```text
blacklist snd_hda_intel
```

Запрещена автоматическая загрузка драйвера звукового устройства этой виртуальной машины. При обычной загрузке по аппаратному псевдониму он больше не должен подтягивать звуковые зависимости. Директива `blacklist` не запрещает явную ручную загрузку по имени и не гарантирует, что другой драйвер не загрузит общие модули как зависимости. Содержимое конфигурации проверено; отдельная проверка после перезагрузки в приведённом протоколе не выполнялась.

### 5.4. Загрузка e100 и контроль состояния

```bash
modprobe e100
lsmod | grep '^e100 '
modinfo -d e100
modinfo -n e100
```

Фактический результат проверки:

```text
$ lsmod | grep '^snd'
[exit=1]
$ lsmod | grep '^e100 '
e100                   45056  0
[exit=0]
$ modinfo -d e100
Intel(R) PRO/100 Network Driver
[exit=0]
$ modinfo -n e100
/lib/modules/6.12.107+deb13-arm64/kernel/drivers/net/ethernet/intel/e100.ko.xz
[exit=0]
$ cat /etc/modprobe.d/blacklist-sound.conf
blacklist snd_hda_intel
[exit=0]
```

Загрузка `e100` подтверждена наличием строки в `lsmod`. Это не означает, что он обслуживает сетевое устройство: виртуальная машина использует эмулируемую карту Intel 82540EM, а у загруженного `e100` число использований равно нулю.

## Ответы на вопросы и задания

### 1. Как определить количество параметров, переданных скрипту?

Специальный параметр `$#` содержит число позиционных аргументов. Например, `./script221 first second` передаёт два аргумента. Проверка:

```bash
if [ "$#" -ne 2 ]; then
    echo "Provide two arguments"
    exit 1
fi
```

### 2. Какие недостатки есть у выбранного способа измерения FLOPS?

В измеренное время входят цикл Bash, создание конвейеров, запуск 100 отдельных процессов `bc` и работа планировщика. `bc` выполняет десятичную арифметику программно, поэтому такой тест не измеряет напрямую число аппаратных операций с плавающей запятой. На результат влияют нагрузка хоста, выделение CPU виртуальной машине, энергосбережение и погрешность короткого замера. Используется только одна последовательность вычислений без векторизации и распараллеливания. Результат годится для сравнения одинаковых сценариев в сходных условиях, но не заменяет специализированный бенчмарк.

### 3. Как собрать данные CPU конвейером без промежуточных файлов? Достоинства и недостатки подходов

Пример:

```bash
LC_ALL=C lscpu | grep -E '^(Architecture:|CPU\(s\):|Model name:|CPU (max |min )?MHz:|L[1-4].*cache:)' | sed 's/[[:space:]][[:space:]]*/ /g'
```

| Подход | Аргумент за | Аргумент против |
| --- | --- | --- |
| Конвейер | Не создаёт промежуточных файлов; позволяет компактно передавать данные между командами. | Исходный вывод не сохраняется, поэтому для повторного разбора нужно снова выполнять сбор. |
| Сбор во временные файлы, затем обработка | Можно отдельно проверить исходные данные и повторить обработку без повторного опроса оборудования. | Требуются дополнительный ввод-вывод, место на диске и очистка временных файлов. |

### 4. Чем отличаются modprobe и insmod?

`insmod` загружает конкретный файл модуля по указанному пути, например `insmod ./example.ko`, и сам не подбирает зависимости. Их нужно заранее загрузить отдельно.

`modprobe` обычно принимает имя, находит установленный модуль для работающего ядра и использует индексы `depmod`, чтобы загрузить необходимые зависимости; также учитывает настройки `modprobe.d` и псевдонимы. Для установленных драйверов обычно удобнее `modprobe`.


### 5. Как проверить аппаратную поддержку AES процессором?

Нужно проверить флаги возможностей CPU, доступные операционной системе:

```bash
LC_ALL=C lscpu | grep -i '^Flags:' | grep -w aes
grep -iw aes /proc/cpuinfo
```

На x86 признак `aes` указывает на AES-NI, на ARM64 — на доступность расширения AES. В полученном для этой виртуальной машины выводе `lscpu` присутствует флаг `aes`, то есть поддержка доступна гостевой ОС. Чтобы программа действительно использовала аппаратную реализацию, она должна поддерживать соответствующие инструкции и выбирать их во время работы. Виртуальная машина может скрывать возможности физического CPU, поэтому проверяются именно возможности, видимые гостевой системе.

### 6. Откуда modprobe знает путь к модулю?

Утилита ищет модуль в дереве модулей работающего ядра, обычно `/lib/modules/$(uname -r)/` (в системе с объединённым `/usr` этот путь связан с `/usr/lib/modules/`). Команда `depmod` создаёт индексы имён, псевдонимов и зависимостей, в том числе `modules.dep.bin`; `modprobe` использует их для поиска и загрузки. Точный путь к `e100` в этой системе показан выше командой `modinfo -n e100`. Файл модуля может иметь расширение `.ko` и быть сжатым, например `.ko.xz` или `.ko.zst`.


### 7. В каких форматах lshw формирует отчёты и для чего они нужны?

| Формат / ключ | Применение |
| --- | --- |
| Обычный текст, без ключа | Чтение в терминале и включение в текстовый отчёт. |
| HTML, `-html` | Просмотр и публикация удобной страницы с деревом оборудования. |
| XML, `-xml` | Структурированный обмен данными с системами инвентаризации. |
| JSON, `-json` | Автоматическая обработка в программах и интеграция с сервисами. |
| Краткая таблица, `-short` | Быстрый обзор классов устройств и аппаратных путей. |
| Таблица шин, `-businfo` | Сопоставление устройств с адресами PCI, USB, SCSI и других шин. |
| База SQLite, `-dump hardware.db` | Хранение и последующая выборка сведений об оборудовании запросами к базе, если функция включена в сборку. |

Для полного сбора данных `lshw` запускают с правами `root`.

### 8. Что означают поля вывода lsmod?

- `Module` — имя загруженного модуля.
- `Size` — размер модуля в памяти в байтах; это не размер файла на диске.
- `Used by` — счётчик использований и список модулей, которые зависят от данного модуля. Счётчик не обязательно равен числу перечисленных имён: ссылки могут удерживаться и при использовании устройств процессами.

Поэтому модуль с ненулевым счётчиком может не выгружаться. Сначала освобождают пользователей модуля и выгружают зависимые модули. Принудительная выгрузка в работе не использовалась.
