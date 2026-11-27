#!/usr/bin/env bash
# schedule.sh - install / remove cron jobs that run the toolkit automatically

CRON_TAG="# linux-admin-toolkit"

schedule_install() {
    local tk="$LAT_HOME/admin-toolkit.sh"
    local jobs="*/10 * * * * $tk monitor >/dev/null 2>&1 $CRON_TAG
0 2 * * * $tk backup create >/dev/null 2>&1 $CRON_TAG
0 8 * * * $tk report >/dev/null 2>&1 $CRON_TAG"
    ( crontab -l 2>/dev/null | grep -v "$CRON_TAG"; echo "$jobs" ) | crontab -
    log INFO "Cron jobs installed (monitor every 10 min, backup 02:00, report 08:00)"
    schedule_show
}

schedule_remove() {
    crontab -l 2>/dev/null | grep -v "$CRON_TAG" | crontab -
    log INFO "Toolkit cron jobs removed"
}

schedule_show() {
    header "SCHEDULED JOBS (crontab -l)"
    crontab -l 2>/dev/null | grep "$CRON_TAG" || echo "No toolkit jobs scheduled."
}

schedule_main() {
    case ${1:-show} in
        install) schedule_install ;;
        remove)  schedule_remove ;;
        show)    schedule_show ;;
        *) log ERROR "schedule: unknown action '$1' (install|remove|show)"; return 1 ;;
    esac
}
