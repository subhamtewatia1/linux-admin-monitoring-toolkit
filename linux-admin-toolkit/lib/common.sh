#!/usr/bin/env bash
# ------------------------------------------------------------------
#  common.sh - shared helpers (colours, logging, checks)
#  Sourced by admin-toolkit.sh and every module.
# ------------------------------------------------------------------

# Resolve toolkit home (folder that contains admin-toolkit.sh)
: "${LAT_HOME:=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
export LAT_HOME

# shellcheck source=../config/toolkit.conf
source "$LAT_HOME/config/toolkit.conf"
mkdir -p "$LOG_DIR" "$REPORT_DIR"

LOG_FILE="$LOG_DIR/toolkit.log"
ALERT_FILE="$LOG_DIR/alerts.log"

# Colours (disabled when output is not a terminal)
if [[ -t 1 ]]; then
    RED=$'\e[31m'; GREEN=$'\e[32m'; YELLOW=$'\e[33m'; BLUE=$'\e[34m'
    CYAN=$'\e[36m'; BOLD=$'\e[1m'; RESET=$'\e[0m'
else
    RED=""; GREEN=""; YELLOW=""; BLUE=""; CYAN=""; BOLD=""; RESET=""
fi

# Pseudo / read-only filesystems that should not be monitored (snaps, ISO, EFI vars, RAM disks)
DF_EXCLUDE="-x tmpfs -x devtmpfs -x squashfs -x iso9660 -x efivarfs"

timestamp() { date '+%Y-%m-%d %H:%M:%S'; }

# log LEVEL message...   -> writes to screen and toolkit.log
log() {
    local level=$1; shift
    local msg="$*"
    printf '[%s] [%-5s] %s\n' "$(timestamp)" "$level" "$msg" >> "$LOG_FILE"
    case $level in
        INFO)  echo "${GREEN}[INFO]${RESET}  $msg" ;;
        WARN)  echo "${YELLOW}[WARN]${RESET}  $msg" ;;
        ERROR) echo "${RED}[ERROR]${RESET} $msg" >&2 ;;
        *)     echo "[$level] $msg" ;;
    esac
}

# alert message -> recorded in alerts.log (and shown in red)
alert() {
    printf '[%s] ALERT %s\n' "$(timestamp)" "$*" >> "$ALERT_FILE"
    log WARN "ALERT: $*"
}

header() {
    echo
    echo "${BOLD}${BLUE}==================================================${RESET}"
    echo "${BOLD}${BLUE}  $*${RESET}"
    echo "${BOLD}${BLUE}==================================================${RESET}"
}

need_root() {
    if [[ $EUID -ne 0 ]]; then
        log ERROR "This action needs root. Re-run with sudo."
        return 1
    fi
}

have() { command -v "$1" >/dev/null 2>&1; }
