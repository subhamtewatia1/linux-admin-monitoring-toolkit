#!/usr/bin/env bash
# ------------------------------------------------------------------
#  run_tests.sh - automated tests for the Linux Admin Toolkit
#  Usage: sudo ./tests/run_tests.sh
# ------------------------------------------------------------------
cd "$(dirname "$0")/.." || exit 1
TK=./admin-toolkit.sh
export LOG_DIR=/tmp/lat_test/logs REPORT_DIR=/tmp/lat_test/reports BACKUP_DIR=/tmp/lat_test/backups
export BACKUP_SOURCES="$PWD/sample_data" BACKUP_KEEP=2
rm -rf /tmp/lat_test

pass=0; fail=0
check() {  # check "description" command...
    local desc=$1; shift
    if "$@" >/dev/null 2>&1; then
        printf '  \e[32mPASS\e[0m  %s\n' "$desc"; ((pass++))
    else
        printf '  \e[31mFAIL\e[0m  %s\n' "$desc"; ((fail++))
    fi
}
out() { "$TK" "$@" 2>&1; }
# has PATTERN ARGS... : run the toolkit to completion, THEN search its output.
# (grep -q on a live pipe exits early and kills the module with SIGPIPE.)
has() { local pat=$1; shift; local o; o=$(out "$@"); grep -qE "$pat" <<< "$o"; }

echo "== Linux Admin Toolkit - test suite =="
echo "-- syntax --"
for f in admin-toolkit.sh lib/*.sh modules/*.sh; do check "bash -n $f" bash -n "$f"; done

echo "-- modules --"
check "help shows usage"               has "Modules:" help
check "sysinfo prints kernel"          has "Kernel" sysinfo
check "monitor prints CPU line"        has "CPU" monitor 1
check "monitor writes metrics.csv"     test -s "$LOG_DIR/metrics.csv"
check "low threshold raises alert"     bash -c "CPU_THRESHOLD=0 $TK monitor 1 >/dev/null; grep -q 'CPU usage' $LOG_DIR/alerts.log"
check "process top lists PID column"   has "PID" process top 3
check "services check runs"            has "SERVICE" services check
check "network shows interfaces"       has "Interfaces" network
check "cleanup dry-run deletes nothing" has "dry-run" cleanup
check "unknown module fails"           bash -c "! $TK nosuchmodule"

echo "-- logs (sample data) --"
check "counts 17 failed logins"        has "Failed login attempts: +17" logs sample_data/auth.log sample_data/syslog
check "detects brute force IP"         grep -q "203.0.113.45" "$LOG_DIR/alerts.log"
check "ignores IP below threshold"     bash -c "! grep -q 'brute force from 192.0.2.77' $LOG_DIR/alerts.log"

echo "-- backup --"
out backup create >/dev/null; sleep 1; out backup create >/dev/null; sleep 1; out backup create >/dev/null
check "backup archive created"         ls "$BACKUP_DIR"/backup_*.tar.gz
check "rotation keeps only 2"          test "$(ls "$BACKUP_DIR"/backup_*.tar.gz | wc -l)" -eq 2
check "checksums verify OK"            bash -c "! $TK backup verify | grep -q BAD"
latest=$(ls -t "$BACKUP_DIR"/backup_*.tar.gz | head -1)
check "restore extracts files"         bash -c "$TK backup restore $latest /tmp/lat_test/restore && find /tmp/lat_test/restore -name users.csv | grep -q ."

echo "-- report --"
out report >/dev/null
check "text report generated"          ls "$REPORT_DIR"/health_report_*.txt
check "html report generated"          ls "$REPORT_DIR"/health_report_*.html

if [[ $EUID -eq 0 ]]; then
    echo "-- users (root) --"
    out users bulk >/dev/null
    check "bulk created alice"         id alice
    check "bulk created group testers" getent group testers
    check "lock user bob"              bash -c "$TK users lock bob && passwd -S bob | grep -q ' L '"
    out users bulk-delete >/dev/null
    check "bulk delete removed alice"  bash -c "! id alice"
else
    echo "-- users: skipped (run with sudo to include) --"
fi

echo
echo "Result: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
