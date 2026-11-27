#!/usr/bin/env bash
# monitor.sh - CPU / memory / disk monitoring with threshold alerts

cpu_usage() {
    # Two samples of /proc/stat one second apart -> busy percentage
    local a b
    read -r _ a1 a2 a3 a4 a5 a6 a7 _ < /proc/stat
    sleep 1
    read -r _ b1 b2 b3 b4 b5 b6 b7 _ < /proc/stat
    a=$((a1+a2+a3+a4+a5+a6+a7)); b=$((b1+b2+b3+b4+b5+b6+b7))
    local idle=$((b4 - a4)) total=$((b - a))
    (( total == 0 )) && { echo 0; return; }
    echo $(( (100 * (total - idle)) / total ))
}

mem_usage() { free | awk '/^Mem:/ {printf "%d", ($3/$2)*100}'; }

bar() {   # bar PERCENT -> [#####.....]
    local p=$1 n=$(( $1 / 5 ))
    printf '['; printf '%*s' "$n" '' | tr ' ' '#'; printf '%*s' $((20 - n)) '' | tr ' ' '.'; printf '] %3d%%' "$p"
}

status_word() {  # status_word VALUE THRESHOLD
    if (( $1 >= $2 )); then echo "${RED}CRITICAL${RESET}"; else echo "${GREEN}OK${RESET}"; fi
}

monitor_once() {
    local cpu mem
    cpu=$(cpu_usage); mem=$(mem_usage)
    printf "%-8s %s  %s\n" "CPU"    "$(bar "$cpu")" "$(status_word "$cpu" "$CPU_THRESHOLD")"
    printf "%-8s %s  %s\n" "Memory" "$(bar "$mem")" "$(status_word "$mem" "$MEM_THRESHOLD")"
    (( cpu >= CPU_THRESHOLD )) && alert "CPU usage ${cpu}% >= ${CPU_THRESHOLD}%"
    (( mem >= MEM_THRESHOLD )) && alert "Memory usage ${mem}% >= ${MEM_THRESHOLD}%"

    local load; load=$(cut -d' ' -f1-3 /proc/loadavg)
    printf "%-8s %s\n" "Load" "$load (1/5/15 min)"

    echo
    echo "${BOLD}Disk partitions:${RESET}"
    df -P $DF_EXCLUDE 2>/dev/null | awk 'NR>1' |
    while read -r fs _ _ _ pct mnt; do
        local p=${pct%\%}
        printf "%-20s %s  %s\n" "$mnt" "$(bar "$p")" "$(status_word "$p" "$DISK_THRESHOLD")"
        (( p >= DISK_THRESHOLD )) && alert "Disk $mnt ($fs) at ${p}% >= ${DISK_THRESHOLD}%"
    done
    # record a CSV line for history / graphs
    echo "$(timestamp),$cpu,$mem,$(cut -d' ' -f1 /proc/loadavg)" >> "$LOG_DIR/metrics.csv"
}

monitor_main() {
    local count=${1:-1} interval=${2:-5}
    header "RESOURCE MONITOR  (thresholds: CPU ${CPU_THRESHOLD}% | MEM ${MEM_THRESHOLD}% | DISK ${DISK_THRESHOLD}%)"
    [[ -f "$LOG_DIR/metrics.csv" ]] || echo "time,cpu_pct,mem_pct,load1" > "$LOG_DIR/metrics.csv"
    for ((i = 1; i <= count; i++)); do
        (( count > 1 )) && echo "${CYAN}-- sample $i/$count --${RESET}"
        monitor_once
        (( i < count )) && sleep "$interval"
    done
    log INFO "Monitoring run finished ($count sample(s))"
}
