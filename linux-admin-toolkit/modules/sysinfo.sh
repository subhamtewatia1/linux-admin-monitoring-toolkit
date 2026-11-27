#!/usr/bin/env bash
# sysinfo.sh - collect a snapshot of the system (OS, kernel, CPU, memory, disks)

sysinfo_main() {
    header "SYSTEM INFORMATION"
    local os kernel cpu cores mem_total uptime_h
    os=$(. /etc/os-release && echo "$PRETTY_NAME")
    kernel=$(uname -r)
    # x86 reports "Model name"; ARM often reports "-" there, so fall back to vendor + model
    cpu=$(lscpu 2>/dev/null | awk -F: '{gsub(/^ +/,"",$2)} /^Vendor ID/ {v=$2} /^Model name/ && $2!="-" {m=$2} END {print (m!="" ? m : v)}')
    cores=$(nproc)
    mem_total=$(free -h | awk '/^Mem:/ {print $2}')
    uptime_h=$(uptime -p)

    printf "%-16s : %s\n" "Hostname"     "$(hostname)"
    printf "%-16s : %s\n" "OS"           "$os"
    printf "%-16s : %s\n" "Kernel"       "$kernel"
    printf "%-16s : %s\n" "Architecture" "$(uname -m)"
    printf "%-16s : %s\n" "CPU"          "${cpu:-unknown}"
    printf "%-16s : %s\n" "CPU cores"    "$cores"
    printf "%-16s : %s\n" "Memory"       "$mem_total"
    printf "%-16s : %s\n" "Uptime"       "$uptime_h"
    printf "%-16s : %s\n" "Logged users" "$(who | wc -l)"
    printf "%-16s : %s\n" "IP address"   "$(hostname -I 2>/dev/null | awk '{print $1}')"

    echo
    echo "${BOLD}Disk usage:${RESET}"
    df -h $DF_EXCLUDE 2>/dev/null | head -n 10
    log INFO "System information collected"
}
