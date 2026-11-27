#!/usr/bin/env bash
# report.sh - generate a full health report (text + HTML) from all modules

strip_colors() { sed -E 's/\x1B\[[0-9;]*[mK]//g'; }

report_main() {
    local stamp txt html
    stamp=$(date '+%Y%m%d_%H%M%S')
    txt="$REPORT_DIR/health_report_${stamp}.txt"
    html="$REPORT_DIR/health_report_${stamp}.html"

    header "GENERATING HEALTH REPORT"
    {
        echo "LINUX ADMIN TOOLKIT - SYSTEM HEALTH REPORT"
        echo "Generated: $(timestamp)   Host: $(hostname)"
        sysinfo_main
        monitor_main 1
        services_check no
        network_main
        process_top 5
        echo; echo "Recent alerts:"; tail -n 10 "$ALERT_FILE" 2>/dev/null || echo "none"
    } 2>&1 | strip_colors > "$txt"

    {
        echo "<!doctype html><html><head><meta charset='utf-8'><title>Health report $(hostname)</title>"
        echo "<style>body{font-family:sans-serif;margin:2em;background:#f4f6f8}pre{background:#1e1e1e;color:#dcdcdc;padding:1em;border-radius:6px;overflow:auto}h1{color:#2b4c7e}</style></head><body>"
        echo "<h1>System Health Report &ndash; $(hostname)</h1><p>Generated $(timestamp)</p><pre>"
        sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' "$txt"
        echo "</pre></body></html>"
    } > "$html"

    echo "Text report : $txt"
    echo "HTML report : $html"
    log INFO "Health report generated: $(basename "$txt")"
}
