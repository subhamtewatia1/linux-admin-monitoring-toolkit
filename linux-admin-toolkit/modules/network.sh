#!/usr/bin/env bash
# network.sh - interfaces, connectivity, DNS and listening ports

network_main() {
    header "NETWORK STATUS"
    echo "${BOLD}Interfaces:${RESET}"
    ip -brief address | sed 's/^/  /'
    echo
    echo "${BOLD}Default gateway:${RESET} $(ip route | awk '/default/ {print $3; exit}')"
    echo "${BOLD}DNS servers:${RESET}     $(resolvectl dns 2>/dev/null | awk -F: 'NF>1 && $2 ~ /[0-9]/ {print $2}' | xargs || grep nameserver /etc/resolv.conf | awk '{print $2}' | xargs)"

    echo
    echo "${BOLD}Connectivity:${RESET}"
    for h in $PING_HOSTS; do
        if ping -c 1 -W 2 "$h" &>/dev/null; then
            echo "  $h  ${GREEN}reachable${RESET}"
        else
            echo "  $h  ${RED}unreachable${RESET}"; alert "Host $h unreachable"
        fi
    done
    if getent hosts "$DNS_TEST_HOST" >/dev/null; then
        echo "  DNS lookup $DNS_TEST_HOST  ${GREEN}ok${RESET} ($(getent hosts "$DNS_TEST_HOST" | awk '{print $1; exit}'))"
    else
        echo "  DNS lookup $DNS_TEST_HOST  ${RED}failed${RESET}"; alert "DNS resolution failed"
    fi

    echo
    echo "${BOLD}Listening TCP/UDP ports:${RESET}"
    ss -tuln | awk 'NR==1 || /LISTEN|UNCONN/' | head -15 | sed 's/^/  /'
    log INFO "Network check finished"
}
