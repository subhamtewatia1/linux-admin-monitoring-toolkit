#!/usr/bin/env bash
# ==================================================================
#  Linux Admin Toolkit (LAT)
#  Automates system management and monitoring on Linux.
#
#  Usage:  ./admin-toolkit.sh                 -> interactive menu
#          ./admin-toolkit.sh <module> [args] -> run one module
# ==================================================================
set -o pipefail

LAT_HOME="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
export LAT_HOME
VERSION="1.0.0"

source "$LAT_HOME/lib/common.sh"
for m in "$LAT_HOME"/modules/*.sh; do source "$m"; done

usage() {
cat <<EOF
${BOLD}Linux Admin Toolkit v$VERSION${RESET}

Usage: $(basename "$0") [module] [action] [args]

Modules:
  sysinfo                      Show OS, kernel, CPU, memory, disk information
  monitor [samples] [interval] CPU / memory / disk monitoring with alerts
  users   list|add|delete|lock|unlock|bulk|bulk-delete
  backup  create|list|verify|restore <archive> <dest>
  logs    [auth.log] [syslog]  Analyse logs (failed logins, brute force, errors)
  process top|find <name>|kill <pid>
  services check|fix|status <name>
  network                      Interfaces, gateway, DNS, connectivity, ports
  cleanup dry-run|run          Remove old temp files / logs / apt cache
  report                       Generate full text + HTML health report
  schedule install|remove|show Automate runs with cron
  help                         This help

Run without arguments for the interactive menu.
EOF
}

menu() {
    while true; do
        clear
        echo "${BOLD}${CYAN}"
        echo "  ╔══════════════════════════════════════════════╗"
        echo "  ║        LINUX ADMIN TOOLKIT  v$VERSION           ║"
        echo "  ║   $(printf '%-43s' "Host: $(hostname)  User: $(whoami)")║"
        echo "  ╚══════════════════════════════════════════════╝${RESET}"
        cat <<EOF
   1) System information        7) Network status
   2) Resource monitor          8) Disk cleanup (dry-run)
   3) User management (list)    9) Generate health report
   4) Backup (create)          10) Scheduled jobs (cron)
   5) Log analysis             11) View alert log
   6) Process manager / Services
   0) Exit
EOF
        read -rp "  Choose an option: " c
        case $c in
            1) sysinfo_main ;;
            2) monitor_main 1 ;;
            3) users_list ;;
            4) backup_create ;;
            5) logs_analyze ;;
            6) process_top 5; services_check no ;;
            7) network_main ;;
            8) cleanup_main dry-run ;;
            9) report_main ;;
            10) schedule_show ;;
            11) header "ALERT LOG"; tail -n 20 "$ALERT_FILE" 2>/dev/null || echo "No alerts." ;;
            0) echo "Bye."; exit 0 ;;
            *) echo "Invalid option" ;;
        esac
        read -rp $'\n  Press Enter to return to the menu...' _
    done
}

main() {
    local mod=${1:-menu}; shift || true
    case $mod in
        menu)     menu ;;
        sysinfo)  sysinfo_main ;;
        monitor)  monitor_main "$@" ;;
        users)    users_main "$@" ;;
        backup)   backup_main "$@" ;;
        logs)     logs_main "$@" ;;
        process)  process_main "$@" ;;
        services) services_main "$@" ;;
        network)  network_main ;;
        cleanup)  cleanup_main "$@" ;;
        report)   report_main ;;
        schedule) schedule_main "$@" ;;
        help|-h|--help) usage ;;
        *) echo "Unknown module: $mod"; usage; exit 1 ;;
    esac
}

main "$@"
