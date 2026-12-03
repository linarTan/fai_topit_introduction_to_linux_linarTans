#!/bin/bash

PATH=$PATH:/usr/sbin:/sbin
usage() { echo "Использование: $0 [-h] [файл_отчёта]"; }
die() { echo "$1" >&2; exit 1; }
check_privileges() {
    if [ "$(id -u)" -eq 0 ]; then
        privileged=""
        run_as="root"
    else
        id -nG | grep -qw sudo || die "Нужны права root или рабочий sudo."
        sudo -v || die "Нужны права root или рабочий sudo."
        privileged="sudo"
        run_as="$(id -un) (sudo)"
    fi
}
check_tool() {
    command -v "$1" >/dev/null 2>&1 || die "Нет утилиты $1. Установите пакет $2."
}
write_section() {
    echo "=== $1 ===" >> "$report"
    cat "$2" >> "$report"
}
log_run() { echo "script was activated: $(date) format: v3" >> PASSPORT/log/report.log; }
cleanup() { [ -z "$temp_dir" ] || rm -rf -- "$temp_dir"; }

if [ "$1" = "-h" ]; then usage; exit 0; fi
[ "$#" -le 1 ] || { usage >&2; exit 1; }
report=${1:-PASSPORT/inventory.txt}
check_privileges
check_tool lscpu util-linux
check_tool lspci pciutils
check_tool dmidecode dmidecode
check_tool sshd openssh-server
check_tool chage passwd
check_tool ps procps
mkdir -p PASSPORT/log PASSPORT/tmp || die "Не удалось создать каталоги PASSPORT."
temp_dir=$(mktemp -d PASSPORT/tmp/run.XXXXXXXX) || die "Не удалось создать временный каталог."
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

date > "$temp_dir/date"
hostname > "$temp_dir/hostname"
whoami > "$temp_dir/whoami"
who > "$temp_dir/who"
pwd > "$temp_dir/pwd"
ls > "$temp_dir/ls"
uname -s > "$temp_dir/kernel_name"
uname -r > "$temp_dir/kernel_version"
uname -m > "$temp_dir/architecture"
getconf LONG_BIT > "$temp_dir/bitness"
lspci > "$temp_dir/pci"
cat /etc/os-release > "$temp_dir/os"
LC_ALL=C lscpu > "$temp_dir/cpu"
grep '^MemTotal:' /proc/meminfo > "$temp_dir/memory"
$privileged dmidecode -t baseboard > "$temp_dir/board" 2>&1
$privileged dmidecode -t bios > "$temp_dir/bios" 2>&1
getent passwd > "$temp_dir/passwd"
$privileged sshd -T > "$temp_dir/sshd" || die "Не удалось получить параметры sshd."
ps -eo pid,ppid,user,pmem,args --sort=-pmem | head -n 6 > "$temp_dir/processes"
$privileged cat /etc/shadow > "$temp_dir/shadow" || die "Не удалось прочитать shadow."
find /usr/bin /usr/sbin -type f -perm -4000 2>/dev/null > "$temp_dir/suid"

{
    while IFS=: read -r name unused uid gid description home shell; do
        if [ "$uid" -eq 0 ] || [ "$uid" -ge 1000 ]; then
            echo "$name: UID=$uid; группы: $(id -nG "$name")"
            if command -v lastlog2 >/dev/null 2>&1; then
                last_login=$(lastlog2 -u "$name" 2>/dev/null | tail -n +2)
                [ -n "$last_login" ] || last_login="нет данных"
            else
                last_login="нет данных"
            fi
            echo "Последний вход: $last_login"
            password_date=$($privileged env LC_ALL=C chage -l "$name" 2>/dev/null | sed -n 's/^Last password change[[:space:]]*:[[:space:]]*//p')
            echo "Последняя смена пароля: ${password_date:-нет данных}"
        fi
    done < "$temp_dir/passwd"
} > "$temp_dir/users"
{
    for key in permitrootlogin port logingracetime maxauthtries passwordauthentication pubkeyauthentication; do
        grep -i "^$key " "$temp_dir/sshd"
        : > "$temp_dir/ssh_explicit"
        for config in /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf; do
            if [ -f "$config" ]; then
                grep -ihE "^[[:space:]]*$key[[:space:]]" "$config" >> "$temp_dir/ssh_explicit"
            fi
        done
        if [ -s "$temp_dir/ssh_explicit" ]; then
            cat "$temp_dir/ssh_explicit"
        else
            echo "$key: явно не найдено в конфигурации"
        fi
    done
} > "$temp_dir/ssh_report"
{
    echo "Пустой пароль:"
    awk -F: '$2 == "" {print $1}' "$temp_dir/shadow"
    echo "UID 0, кроме root:"
    awk -F: '$3 == 0 && $1 != "root" {print $1}' "$temp_dir/passwd"
} > "$temp_dir/suspicious"

: > "$report" || die "Не удалось создать отчёт: $report"
echo "Запуск: $run_as" >> "$report"
cat "$temp_dir/date" "$temp_dir/hostname" > "$temp_dir/host_section"
write_section "info about host" "$temp_dir/host_section"
cat "$temp_dir/whoami" "$temp_dir/who" > "$temp_dir/user_section"
write_section "info about user" "$temp_dir/user_section"
cat "$temp_dir/pwd" "$temp_dir/ls" > "$temp_dir/pwd_section"
write_section "info about pwd and ls" "$temp_dir/pwd_section"
cat "$temp_dir/kernel_name" "$temp_dir/kernel_version" "$temp_dir/architecture" > "$temp_dir/kernel_section"
echo "Bitness: $(cat "$temp_dir/bitness")" >> "$temp_dir/kernel_section"
write_section "Kernel and architecture" "$temp_dir/kernel_section"
write_section "Operating system" "$temp_dir/os"
{
    echo "--- CPU model ---"
    grep '^Model name:' "$temp_dir/cpu" | sed 's/^Model name:[[:space:]]*//'
    echo "A value of '-' means the VM does not expose the model."
    echo "--- CPU frequency ---"
    grep -E 'CPU (max |min )?MHz:|CPU MHz:' "$temp_dir/cpu" || echo "Not exposed by this VM."
    echo "--- Logical processors ---"
    grep '^CPU(s):' "$temp_dir/cpu" | sed 's/^CPU(s):[[:space:]]*//'
    echo "--- CPU caches ---"
    grep -Ei '^L[1-4].*cache:' "$temp_dir/cpu" || echo "Cache sizes are not exposed by this VM."
    echo "--- CPU details and features ---"
    cat "$temp_dir/cpu"
} > "$temp_dir/cpu_section"
write_section "CPU" "$temp_dir/cpu_section"
write_section "Memory" "$temp_dir/memory"
write_section "Motherboard" "$temp_dir/board"
write_section "BIOS" "$temp_dir/bios"
write_section "PCI devices" "$temp_dir/pci"
write_section "Пользователи" "$temp_dir/users"
write_section "Параметры sshd" "$temp_dir/ssh_report"
write_section "Топ-5 процессов" "$temp_dir/processes"
write_section "Подозрительные учётные записи" "$temp_dir/suspicious"
write_section "Файлы с suid" "$temp_dir/suid"
log_run
