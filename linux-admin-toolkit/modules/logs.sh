#!/usr/bin/env bash
# logs.sh - log analysis: failed logins, errors, top sources

logs_analyze() {  # logs_analyze [AUTH_LOG] [SYS_LOG]
    local auth=${1:-/var/log/auth.log} sys=${2:-/var/log/syslog}
    header "LOG ANALYSIS"
    echo "Auth log  : $auth"
    echo "System log: $sys"

    if [[ -r $auth ]]; then
        local failed accepted sudo_cmds
        failed=$(grep -c "Failed password" "$auth")
        accepted=$(grep -c "Accepted password\|Accepted publickey" "$auth")
        sudo_cmds=$(grep -c "sudo: .*COMMAND=" "$auth")
        echo
        echo "${BOLD}Authentication summary${RESET}"
        printf "  %-28s %s\n" "Failed login attempts:" "$failed"
        printf "  %-28s %s\n" "Successful logins:"     "$accepted"
        printf "  %-28s %s\n" "sudo commands run:"     "$sudo_cmds"

        echo
        echo "${BOLD}Top IPs with failed logins${RESET}"
        grep "Failed password" "$auth" | grep -oE 'from [0-9.]+' | awk '{print $2}' |
            sort | uniq -c | sort -rn | head -5 | awk '{printf "  %-16s %s attempts\n", $2, $1}'

        echo
        echo "${BOLD}Most targeted usernames${RESET}"
        grep "Failed password" "$auth" | sed -E 's/.*Failed password for (invalid user )?([^ ]+).*/\2/' |
            sort | uniq -c | sort -rn | head -5 | awk '{printf "  %-16s %s attempts\n", $2, $1}'

        # Brute-force detection: >= 5 failures from one IP
        grep "Failed password" "$auth" | grep -oE 'from [0-9.]+' | awk '{print $2}' |
            sort | uniq -c | awk '$1 >= 5 {print $2, $1}' |
            while read -r ip n; do alert "Possible brute force from $ip ($n failed logins)"; done
    else
        log WARN "Cannot read $auth (try sudo)"
    fi

    if [[ -r $sys ]]; then
        echo
        echo "${BOLD}System log: error / warning count${RESET}"
        printf "  %-28s %s\n" "Lines with 'error':"   "$(grep -ci 'error' "$sys")"
        printf "  %-28s %s\n" "Lines with 'warning':" "$(grep -ci 'warn' "$sys")"
        echo
        echo "${BOLD}Noisiest programs (errors)${RESET}"
        grep -i 'error' "$sys" | awk '{print $5}' | sed 's/\[.*//; s/:$//' |
            sort | uniq -c | sort -rn | head -5 | awk '{printf "  %-24s %s\n", $2, $1}'
    else
        echo; echo "System journal (last 10 errors):"
        journalctl -p err -n 10 --no-pager 2>/dev/null || log WARN "Cannot read $sys"
    fi
    log INFO "Log analysis done ($auth)"
}

logs_main() { logs_analyze "$@"; }
