#!/usr/bin/env bash
# users.sh - user account management (list, add, delete, bulk create from CSV, lock)

users_list() {
    header "USER ACCOUNTS (UID >= 1000)"
    printf "%-15s %-6s %-22s %-18s\n" "USER" "UID" "HOME" "SHELL"
    awk -F: '$3 >= 1000 && $3 < 65534 {printf "%-15s %-6s %-22s %-18s\n", $1, $3, $6, $7}' /etc/passwd
    echo
    echo "${BOLD}Members of sudo group:${RESET} $(getent group sudo | cut -d: -f4)"
}

users_add() {   # users_add NAME [GROUP]
    need_root || return 1
    local name=$1 group=${2:-}
    [[ -z $name ]] && { log ERROR "usage: users add <name> [group]"; return 1; }
    if id "$name" &>/dev/null; then log WARN "User $name already exists"; return 0; fi
    if [[ -n $group ]] && ! getent group "$group" >/dev/null; then
        groupadd "$group" && log INFO "Group $group created"
    fi
    useradd -m -s /bin/bash ${group:+-G "$group"} "$name"
    # random temporary password, user must change it on first login
    local pw; pw=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 10)
    echo "$name:$pw" | chpasswd
    chage -d 0 "$name"
    log INFO "User $name created${group:+ (group $group)}; temporary password: $pw"
}

users_delete() {  # users_delete NAME
    need_root || return 1
    local name=$1
    id "$name" &>/dev/null || { log ERROR "User $name does not exist"; return 1; }
    userdel -r "$name" 2>/dev/null
    log INFO "User $name deleted (home removed)"
}

users_lock()   { need_root || return 1; usermod -L "$1" && log INFO "User $1 locked"; }
users_unlock() { need_root || return 1; usermod -U "$1" && log INFO "User $1 unlocked"; }

users_bulk() {  # users_bulk FILE.csv   (format: username,group)
    need_root || return 1
    local file=${1:-$LAT_HOME/sample_data/users.csv}
    [[ -f $file ]] || { log ERROR "CSV file not found: $file"; return 1; }
    header "BULK USER CREATION from $file"
    local n=0
    while IFS=, read -r user group; do
        [[ -z $user || $user == username || $user == \#* ]] && continue
        users_add "$user" "$group"; ((n++))
    done < "$file"
    log INFO "Bulk creation processed $n user(s)"
}

users_bulk_delete() {
    need_root || return 1
    local file=${1:-$LAT_HOME/sample_data/users.csv}
    while IFS=, read -r user _; do
        [[ -z $user || $user == username || $user == \#* ]] && continue
        id "$user" &>/dev/null && users_delete "$user"
    done < "$file"
}

users_main() {
    local action=${1:-list}; shift || true
    case $action in
        list)        users_list ;;
        add)         users_add "$@" ;;
        delete|del)  users_delete "$@" ;;
        lock)        users_lock "$@" ;;
        unlock)      users_unlock "$@" ;;
        bulk)        users_bulk "$@" ;;
        bulk-delete) users_bulk_delete "$@" ;;
        *) log ERROR "users: unknown action '$action' (list|add|delete|lock|unlock|bulk|bulk-delete)"; return 1 ;;
    esac
}
