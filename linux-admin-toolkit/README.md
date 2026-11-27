# Linux Admin Toolkit (LAT)

A modular **Bash toolkit that automates Linux system administration and monitoring**:
system information, resource monitoring with alerts, user management, backups with
rotation, log analysis (brute-force detection), process/service/network checks,
disk cleanup, HTML health reports and cron scheduling.

Tested on **Ubuntu 24.04.5 LTS (arm64) running in Oracle VirtualBox 7.2**. Results: **36/36 automated tests passed**.

---

## Features

| Module | Command | What it does |
|---|---|---|
| System info | `lat sysinfo` | Hostname, OS, kernel, CPU, memory, uptime, IP, disk usage |
| Monitor | `lat monitor [samples] [interval]` | CPU / memory / disk usage bars, threshold alerts, history in `logs/metrics.csv` |
| Users | `lat users list\|add\|delete\|lock\|unlock\|bulk\|bulk-delete` | Account management, bulk creation from CSV, random temp passwords, forced password change |
| Backup | `lat backup create\|list\|verify\|restore` | `tar.gz` archives + SHA-256 checksums, keep last N (rotation), restore |
| Logs | `lat logs [auth.log] [syslog]` | Failed/successful logins, top attacking IPs, targeted users, brute-force alerts, error counts |
| Process | `lat process top\|find\|kill` | Top CPU/memory processes, search, safe kill (TERM then KILL) |
| Services | `lat services check\|fix\|status` | Health of watched systemd services, auto-restart failed ones (`fix`) |
| Network | `lat network` | Interfaces, gateway, DNS, ping/DNS connectivity, listening ports |
| Cleanup | `lat cleanup dry-run\|run` | Old `/tmp` files, old logs, apt cache, journal vacuum |
| Report | `lat report` | Full health report in text **and** HTML (`reports/`) |
| Schedule | `lat schedule install\|remove\|show` | Cron: monitor every 10 min, backup 02:00, report 08:00 |
| Menu | `lat` | Interactive menu for all of the above |

## Project structure

```
linux-admin-toolkit/
├── admin-toolkit.sh      # main entry point (CLI + interactive menu)
├── install.sh            # makes scripts executable, installs `lat` command
├── config/toolkit.conf   # thresholds, services, backup sources, retention
├── lib/common.sh         # colours, logging, alerts, helpers
├── modules/              # one file per feature (sysinfo, monitor, users, ...)
├── sample_data/          # users.csv, sample auth.log and syslog for testing
├── sample_output/        # real logs + report produced on the Ubuntu VM
├── tests/run_tests.sh    # automated test suite (36 checks)
├── docs/                 # screenshots and the capstone report (PDF)
├── logs/                 # toolkit.log, alerts.log, metrics.csv (runtime)
└── reports/              # generated health reports (runtime)
```

## Requirements

* Linux with Bash 4+ and systemd (tested on Ubuntu 24.04)
* Standard tools: `coreutils`, `procps`, `iproute2`, `tar`, `cron`, `sha256sum`
* `sudo` for user management, `cleanup run` and `services fix`

## Installation & execution steps

```bash
# 1. Get the code
git clone <your-repo-url> linux-admin-toolkit
cd linux-admin-toolkit

# 2. Install (makes scripts executable and adds the `lat` command)
sudo ./install.sh

# 3. Run
lat                 # interactive menu
lat help            # list all modules
lat sysinfo
lat monitor 3 2     # 3 samples, 2 seconds apart
sudo lat users bulk sample_data/users.csv
lat backup create && lat backup verify
lat logs sample_data/auth.log sample_data/syslog
lat report          # writes reports/health_report_*.txt and .html
lat schedule install

# 4. Run the tests
sudo ./tests/run_tests.sh
```

## Configuration

Edit `config/toolkit.conf` or override any value per run:

```bash
CPU_THRESHOLD=50 MEM_THRESHOLD=60 lat monitor
BACKUP_KEEP=10 lat backup create
```

## Outputs

* `logs/toolkit.log`: every action, timestamped
* `logs/alerts.log`: threshold breaches, brute-force attempts, failed services, unreachable hosts
* `logs/metrics.csv`: CPU/memory/load history (one row per monitor run)
* `reports/health_report_<time>.txt|.html`: full report
* `backups/backup_<time>.tar.gz` + `.sha256`

See `sample_output/` for real files generated on the test VM.

## Testing

`tests/run_tests.sh` checks syntax of every script and the behaviour of every module
(alert generation, brute-force detection on sample logs, backup rotation and checksum
verification, restore, report generation, bulk user creation/locking/deletion).
It uses a separate `/tmp/lat_test` folder so real logs are not touched.

## Author

Subham Tewatia: Capstone project, Linux administration toolkit.
