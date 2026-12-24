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
