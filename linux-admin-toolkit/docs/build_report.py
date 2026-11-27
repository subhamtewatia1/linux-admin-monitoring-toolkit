#!/usr/bin/env python3
"""Build docs/Capstone_Report_Linux_Admin_Toolkit.pdf from docs/report/template.html.

Usage:  python3 docs/build_report.py [GITHUB_URL]
Needs:  Pillow, Google Chrome (headless print to PDF).
"""
import glob, html, os, subprocess, sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, "docs")
SHOTS = os.path.join(DOCS, "screenshots")
OUT_DIR = os.path.join(DOCS, "report")
IMG_DIR = os.path.join(OUT_DIR, "img")
PDF = os.path.join(DOCS, "Capstone_Report_Linux_Admin_Toolkit.pdf")
REPO_URL = sys.argv[1] if len(sys.argv) > 1 else "https://github.com/&lt;your-username&gt;/linux-admin-toolkit"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

# (step title, explanation, command, [(screenshot, caption), ...])
STEPS = [
 ("Check the VM environment", "Ubuntu 24.04.5 LTS running in VirtualBox.",
  "hostnamectl; lsb_release -a", [("00_environment.png", "VM environment")]),
 ("Install the toolkit", "Copy the project and run the installer, which adds the <code>lat</code> command.",
  "sudo ./install.sh", [("01_install.png", "Project files after install"), ("02a_menu.png", "Interactive menu (lat)")]),
 ("System information", "Shows OS, kernel, CPU, memory, uptime, IP and disk usage.",
  "lat sysinfo", [("03_sysinfo.png", "lat sysinfo")]),
 ("Resource monitoring", "Checks CPU, memory and disk against thresholds (80% / 80% / 85%).",
  "lat monitor 3 2", [("04_monitor.png", "Resource monitor")]),
 ("Alert test", "Thresholds lowered for one run to show alerts being raised and saved.",
  "CPU_THRESHOLD=1 MEM_THRESHOLD=20 lat monitor 1", [("05_alerts.png", "Alerts in alerts.log")]),
 ("Bulk user creation", "Creates 4 users and their groups from <code>sample_data/users.csv</code>.",
  "sudo lat users bulk; lat users list", [("06_users_bulk.png", "Bulk user creation")]),
 ("Lock a user", "Locks user bob and verifies the account status.",
  "sudo lat users lock bob", [("07_users_lock.png", "Locked user")]),
 ("Backup and restore", "Creates backups with checksums, verifies them and restores one.",
  "lat backup create / list / verify / restore", [("08_backup.png", "Backup, verify, restore")]),
 ("Log analysis", "Counts failed logins and detects brute-force attacks (5+ failures from one IP).",
  "lat logs sample_data/auth.log sample_data/syslog", [("09_logs.png", "Brute-force detection")]),
 ("Process management", "Top processes by CPU and memory.",
  "lat process top 6", [("10_process.png", "Process manager")]),
 ("Service check", "Checks that important system services are running.",
  "lat services check", [("11_services.png", "Service health check")]),
 ("Network check", "Interfaces, gateway, DNS, connectivity and open ports.",
  "lat network", [("12_network.png", "Network status")]),
 ("Disk cleanup", "Removes old temp files, logs and package cache.",
  "sudo lat cleanup run", [("13_cleanup.png", "Disk cleanup")]),
 ("Health report", "Creates a full report in text and HTML.",
  "lat report", [("14_report.png", "Report generated")]),
 ("HTML report in browser", "The HTML report opened in Firefox.",
  "firefox reports/health_report_*.html", [("18_html_report.png", "HTML health report")]),
 ("Schedule with cron", "Monitor every 10 min, backup at 02:00, report at 08:00.",
  "lat schedule install", [("16_schedule.png", "Cron jobs installed")]),
 ("Cron running automatically", "Cron ran the monitor by itself at 04:40 and saved a new metrics row.",
  "journalctl -u cron | grep admin-toolkit", [("16b_cron_ran.png", "Automatic cron run")]),
 ("Tests – first run", "35 passed, 1 failed (bug in the test script).",
  "sudo ./tests/run_tests.sh", [("15a_tests_first_run.png", "First test run")]),
 ("Tests – final run", "After the fix, all 36 tests pass.",
  "sudo ./tests/run_tests.sh", [("15b_tests_final.png", "Final test run: 36/36 passed")]),
 ("Log files", "All actions, alerts and usage history are saved in <code>logs/</code>.",
  "ls -l logs; tail logs/toolkit.log", [("17_logs_folder.png", "Log files")]),
]


def crop(name):
    """Trim the empty terminal background so screenshots are readable in print."""
    src, dst = os.path.join(SHOTS, name), os.path.join(IMG_DIR, name)
    im = Image.open(src).convert("RGB")
    w, h = im.size
    if name.startswith("18_"):
        im.save(dst); return
    bg = im.getpixel((w // 2, h - 5))
    sm = im.resize((w // 4, h // 4)); sp = sm.load(); sw, sh = sm.size
    last = right = 0
    for y in range(sh):
        for x in range(sw - 10):
            if sum(abs(sp[x, y][i] - bg[i]) for i in range(3)) >= 40:
                last = y; right = max(right, x)
    im.crop((0, 0, min(w, max((right + 4) * 4 + 20, 1300)), min(h, (last + 3) * 4 + 12))).save(dst)


def read(p, tail=None):
    with open(os.path.join(ROOT, p)) as f:
        lines = f.read().rstrip("\n").splitlines()
    return html.escape("\n".join(lines[-tail:] if tail else lines))


def main():
    os.makedirs(IMG_DIR, exist_ok=True)
    steps_html = []
    for i, (title, text, cmd, figs) in enumerate(STEPS, 1):
        figs_html = ""
        for name, cap in figs:
            crop(name)
            figs_html += f'<figure><img src="img/{name}"><figcaption>Screenshot {i}{"abcd"[figs.index((name, cap))] if len(figs) > 1 else ""}: {cap}</figcaption></figure>'
        steps_html.append(f'<div class="step"><div class="hdr">Step {i}: {title}</div>'
                          f'<p>{text}</p><div class="cmd"><b>Command:</b> <code>{cmd}</code></div>{figs_html}</div>')

    log = subprocess.run(["git", "-C", ROOT, "log", "--reverse", "--format=%h|%ad|%s",
                          "--date=format:%Y-%m-%d %H:%M"], capture_output=True, text=True).stdout
    rows = "".join(f"<tr><td><code>{h}</code></td><td>{d}</td><td>{html.escape(s)}</td></tr>"
                   for h, d, s in (l.split("|", 2) for l in log.strip().splitlines()))
    commits = f"<table><tr><th>Commit</th><th>Date</th><th>Message</th></tr>{rows}</table>"

    with open(os.path.join(OUT_DIR, "template.html")) as f:
        page = f.read()
    page = (page.replace("{{STEPS}}", "\n".join(steps_html))
                .replace("{{REPO_URL}}", REPO_URL)
                .replace("{{COMMITS}}", commits)
                .replace("{{USERS_CSV}}", read("sample_data/users.csv"))
                .replace("{{ALERTS}}", read("sample_output/alerts.log"))
                .replace("{{TOOLKITLOG}}", read("sample_output/toolkit.log", 20))
                .replace("{{CRONTAB}}", read("sample_output/crontab.txt")))
    out_html = os.path.join(OUT_DIR, "report.html")
    with open(out_html, "w") as f:
        f.write(page)
    subprocess.run([CHROME, "--headless", "--disable-gpu", "--no-pdf-header-footer",
                    f"--print-to-pdf={PDF}", "file://" + out_html],
                   check=True, capture_output=True)
    print("PDF written:", PDF)


if __name__ == "__main__":
    main()
