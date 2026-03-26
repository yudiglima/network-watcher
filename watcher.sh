#!/bin/bash

# ─── Configuração ────────────────────────────────────────────
NETWORK="192.168.15.0/24"          # ajuste para sua rede
KNOWN_FILE="/var/lib/network-watcher/known.txt"
LOG_FILE="/var/log/network-watcher.log"
TELEGRAM_TOKEN="SEU_TOKEN_AQUI"
TELEGRAM_CHAT_ID="SEU_CHAT_ID_AQUI"
SCAN_INTERVAL=30                  # segundos entre scans
# ─────────────────────────────────────────────────────────────

mkdir -p "$(dirname "$KNOWN_FILE")"
touch "$KNOWN_FILE"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

send_telegram() {
    local message="$1"
    curl -s -X POST \
        "https://api.telegram.org/bot${TELEGRAM_TOKEN}/sendMessage" \
        -d "chat_id=${TELEGRAM_CHAT_ID}" \
        -d "parse_mode=Markdown" \
        --data-urlencode "text=${message}" \
        > /dev/null
}

resolve_hostname() {
    local ip="$1"
    local hostname
    hostname=$(nmap -sn --dns-servers 1.1.1.1 "$ip" 2>/dev/null \
        | grep "Nmap scan report" \
        | awk '{print $5}')
    echo "${hostname:-desconhecido}"
}

scan_network() {
    sudo nmap -sn "$NETWORK" 2>/dev/null \
        | awk '/Nmap scan report/{ip=$NF} /MAC Address/{mac=$3; print mac, ip}' \
        | tr '[:upper:]' '[:lower:]'
}

log "Network Watcher iniciado — monitorando $NETWORK"
send_telegram "🟢 *Network Watcher iniciado*
Monitorando: \`$NETWORK\`
Intervalo: ${SCAN_INTERVAL}s"

while true; do
    mapfile -t scan_results < <(scan_network)

    for entry in "${scan_results[@]}"; do
        mac=$(echo "$entry" | awk '{print $1}')
        ip=$(echo "$entry"  | awk '{print $2}')

        [[ -z "$mac" || -z "$ip" ]] && continue

        if ! grep -qx "$mac" "$KNOWN_FILE"; then
            echo "$mac" >> "$KNOWN_FILE"
            hostname=$(resolve_hostname "$ip")

            log "NOVO DISPOSITIVO — MAC: $mac | IP: $ip | Host: $hostname"

            send_telegram "🚨 *Novo dispositivo detectado*

📡 IP: \`$ip\`
🔌 MAC: \`$mac\`
🏷 Host: \`$hostname\`
🕐 $(date '+%d/%m/%Y %H:%M:%S')"
        fi
    done

    sleep "$SCAN_INTERVAL"
done
