#!/usr/bin/env bash
# cleanup.sh - free disk space: old temp files, old toolkit logs, apt cache

cleanup_main() {
    local mode=${1:-dry-run}   # dry-run | run
    header "DISK CLEANUP ($mode)"
    local before; before=$(df -P / | awk 'NR==2 {print $4}')

    echo "${BOLD}Files in /tmp older than $CLEAN_TMP_DAYS days:${RESET}"
    local tmp_count; tmp_count=$(find /tmp -xdev -type f -mtime +"$CLEAN_TMP_DAYS" 2>/dev/null | wc -l)
    echo "  $tmp_count file(s)"

    echo "${BOLD}Toolkit logs older than $CLEAN_LOG_DAYS days:${RESET}"
    local log_count; log_count=$(find "$LOG_DIR" -type f -name '*.log.*' -mtime +"$CLEAN_LOG_DAYS" 2>/dev/null | wc -l)
    echo "  $log_count file(s)"

    echo "${BOLD}APT package cache:${RESET} $(du -sh /var/cache/apt/archives 2>/dev/null | cut -f1)"
    echo "${BOLD}Journal size:${RESET}      $(journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+[KMG]')"

    if [[ $mode == run ]]; then
        need_root || return 1
        find /tmp -xdev -type f -mtime +"$CLEAN_TMP_DAYS" -delete 2>/dev/null
        find "$LOG_DIR" -type f -name '*.log.*' -mtime +"$CLEAN_LOG_DAYS" -delete 2>/dev/null
        apt-get clean -y 2>/dev/null
        journalctl --vacuum-time=14d &>/dev/null
        local after; after=$(df -P / | awk 'NR==2 {print $4}')
        log INFO "Cleanup done, freed $(( (after - before) / 1024 )) MB"
    else
        echo; echo "(dry-run: nothing deleted. Use 'cleanup run' with sudo to delete.)"
    fi
}
