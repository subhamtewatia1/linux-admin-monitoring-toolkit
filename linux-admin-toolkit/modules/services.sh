#!/usr/bin/env bash
# services.sh - check systemd services and auto-restart failed ones

service_state() { systemctl is-active "$1" 2>/dev/null; }

services_check() {
    local autofix=${1:-no}
    header "SERVICE HEALTH CHECK"
    printf "%-24s %-12s %-10s\n" "SERVICE" "STATE" "ENABLED"
    for s in $WATCH_SERVICES; do
        if ! systemctl list-unit-files "$s.service" &>/dev/null ||
           [[ -z $(systemctl list-unit-files "$s.service" --no-legend 2>/dev/null) ]]; then
            printf "%-24s %-12s %-10s\n" "$s" "${YELLOW}not-installed${RESET}" "-"
            continue
        fi
        local st en
        st=$(service_state "$s"); en=$(systemctl is-enabled "$s" 2>/dev/null)
        if [[ $st == active ]]; then
            printf "%-24s %-21s %-10s\n" "$s" "${GREEN}$st${RESET}" "$en"
        else
            printf "%-24s %-21s %-10s\n" "$s" "${RED}$st${RESET}" "$en"
            alert "Service $s is $st"
            if [[ $autofix == yes ]] && [[ $EUID -eq 0 ]]; then
                systemctl restart "$s" && log INFO "Service $s restarted -> $(service_state "$s")"
            fi
        fi
    done
    echo
    echo "${BOLD}Failed units on this system:${RESET}"
    systemctl --failed --no-legend --plain | sed 's/^/  /' | grep . || echo "  none"
    log INFO "Service check finished"
}

services_main() {
    case ${1:-check} in
        check)   services_check no ;;
        fix)     need_root && services_check yes ;;
        status)  systemctl status "${2:?service name}" --no-pager | head -15 ;;
        *) log ERROR "services: unknown action '$1' (check|fix|status <name>)"; return 1 ;;
    esac
}
