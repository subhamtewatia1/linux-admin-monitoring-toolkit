#!/usr/bin/env bash
# process.sh - process inspection and control

process_top() {
    local n=${1:-8}
    header "TOP $n PROCESSES BY CPU"
    ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -n $((n + 1))
    header "TOP $n PROCESSES BY MEMORY"
    ps -eo pid,user,%cpu,%mem,comm --sort=-%mem | head -n $((n + 1))
    echo
    echo "Total processes: $(ps -e --no-headers | wc -l)   Zombies: $(ps -eo stat | grep -c '^Z')"
}

process_find() {
    header "SEARCH PROCESS: $1"
    pgrep -a "$1" || echo "No process matching '$1'"
}

process_kill() {  # process_kill PID
    local pid=$1
    kill -0 "$pid" 2>/dev/null || { log ERROR "PID $pid not running"; return 1; }
    local name; name=$(ps -p "$pid" -o comm=)
    kill "$pid"; sleep 1
    kill -0 "$pid" 2>/dev/null && kill -9 "$pid"
    log INFO "Process $pid ($name) terminated"
}

process_main() {
    local action=${1:-top}; shift || true
    case $action in
        top)  process_top "$@" ;;
        find) process_find "$@" ;;
        kill) process_kill "$@" ;;
        *) log ERROR "process: unknown action '$action' (top|find|kill)"; return 1 ;;
    esac
}
