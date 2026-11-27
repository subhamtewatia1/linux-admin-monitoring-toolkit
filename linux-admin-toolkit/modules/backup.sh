#!/usr/bin/env bash
# backup.sh - compressed backups with checksum verification and rotation

backup_create() {
    header "BACKUP"
    mkdir -p "$BACKUP_DIR"
    local stamp archive sources=()
    stamp=$(date '+%Y%m%d_%H%M%S')
    archive="$BACKUP_DIR/backup_${stamp}.tar.gz"

    for s in $BACKUP_SOURCES; do
        if [[ -e $s ]]; then sources+=("$s"); else log WARN "Skipping missing source: $s"; fi
    done
    (( ${#sources[@]} == 0 )) && { log ERROR "Nothing to back up"; return 1; }

    echo "Sources : ${sources[*]}"
    echo "Archive : $archive"
    if tar -czf "$archive" "${sources[@]}" 2>/dev/null; then
        sha256sum "$archive" > "$archive.sha256"
        log INFO "Backup created: $(basename "$archive") ($(du -h "$archive" | cut -f1))"
    else
        log ERROR "Backup failed"; rm -f "$archive"; return 1
    fi
    backup_rotate
}

backup_rotate() {
    local old
    mapfile -t old < <(ls -1t "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null | tail -n +$((BACKUP_KEEP + 1)))
    for f in "${old[@]}"; do
        rm -f "$f" "$f.sha256"
        log INFO "Rotation: removed old backup $(basename "$f")"
    done
}

backup_list() {
    header "AVAILABLE BACKUPS (keeping last $BACKUP_KEEP)"
    ls -lh "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null | awk '{print $5, $6, $7, $8, $9}' || echo "No backups yet."
}

backup_verify() {
    header "VERIFY BACKUPS"
    local ok=0 bad=0
    for sum in "$BACKUP_DIR"/*.sha256; do
        [[ -e $sum ]] || { echo "No backups yet."; return; }
        if (cd "$BACKUP_DIR" && sha256sum -c --status "$(basename "$sum")" 2>/dev/null) ||
           sha256sum -c --status "$sum" 2>/dev/null; then
            echo "${GREEN}OK ${RESET}  $(basename "${sum%.sha256}")"; ((ok++))
        else
            echo "${RED}BAD${RESET}  $(basename "${sum%.sha256}")"; ((bad++))
        fi
    done
    log INFO "Verification: $ok ok, $bad corrupted"
}

backup_restore() {  # backup_restore ARCHIVE DEST
    local archive=$1 dest=${2:-/tmp/restore}
    [[ -f $archive ]] || { log ERROR "Archive not found: $archive"; return 1; }
    mkdir -p "$dest"
    tar -xzf "$archive" -C "$dest" && log INFO "Restored $(basename "$archive") into $dest"
}

backup_main() {
    local action=${1:-create}; shift || true
    case $action in
        create)  backup_create ;;
        list)    backup_list ;;
        verify)  backup_verify ;;
        restore) backup_restore "$@" ;;
        *) log ERROR "backup: unknown action '$action' (create|list|verify|restore)"; return 1 ;;
    esac
}
