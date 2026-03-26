# 🔍 Network Watcher

> Real-time LAN device detection with Telegram alerts — built on Arch Linux with nmap and systemd.

![Shell Script](https://img.shields.io/badge/shell_script-%23121011.svg?style=for-the-badge&logo=gnu-bash&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black)
![Telegram](https://img.shields.io/badge/Telegram-2CA5E0?style=for-the-badge&logo=telegram&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-green?style=for-the-badge)

---

## Overview

**Network Watcher** is a lightweight homelab security tool that continuously scans your local network and sends a Telegram notification whenever an unknown device connects — including its IP address, MAC address, and hostname.

It runs as a persistent `systemd` service on Arch Linux and requires no external dependencies beyond `nmap` and `curl`.

---

## Architecture

```mermaid
graph TD
    A[systemd service] -->|runs every 30s| B[nmap scan\n192.168.x.0/24]
    B --> C{New MAC\ndetected?}
    C -->|No| D[Sleep interval]
    D --> B
    C -->|Yes| E[Append to\nknown.txt]
    E --> F[Log to\nnetwork-watcher.log]
    E --> G[Telegram Bot API]
    G --> H[📱 Push notification\nIP · MAC · Hostname · Timestamp]
```

---

## Features

- Detects any new device joining the network (phones, laptops, IoT, unknown)
- Sends instant Telegram push notifications with device details
- Persists known devices across reboots via a flat-file registry
- Runs as a systemd service with automatic restart on failure
- Structured logging with timestamps to `/var/log/network-watcher.log`
- Hostname resolution via DNS for human-readable alerts

---

## Requirements

| Tool | Purpose |
|------|---------|
| `nmap` | Network scanning and MAC resolution |
| `curl` | Telegram API requests |
| `systemd` | Service management |
| Telegram Bot | Push notification delivery |

Install dependencies on Arch Linux:

```bash
sudo pacman -S nmap curl
```

---

## Setup

### 1. Create a Telegram Bot

1. Open Telegram and message `@BotFather`
2. Run `/newbot` and follow the prompts
3. Copy the **token** provided (format: `123456789:AAF...`)
4. Send any message to your new bot
5. Get your **chat ID**:

```bash
curl https://api.telegram.org/botYOUR_TOKEN/getUpdates
# Look for: "chat": { "id": YOUR_CHAT_ID }
```

### 2. Discover your network range

```bash
ip route
# Example output: 192.168.15.0/24 dev wlan0
```

### 3. Install the watcher script

```bash
sudo mkdir -p /opt/network-watcher
sudo curl -o /opt/network-watcher/watcher.sh https://raw.githubusercontent.com/YOUR_USERNAME/network-watcher/main/watcher.sh
sudo chmod +x /opt/network-watcher/watcher.sh
```

Edit the configuration block at the top of `watcher.sh`:

```bash
NETWORK="192.168.15.0/24"         # your network range
TELEGRAM_TOKEN="your_token_here"
TELEGRAM_CHAT_ID="your_chat_id"
SCAN_INTERVAL=30
```

### 4. Seed the known devices list

Populate the registry with devices already on your network so you don't get flooded with alerts on first run:

```bash
sudo mkdir -p /var/lib/network-watcher

sudo bash -c "nmap -sn 192.168.15.0/24 2>/dev/null \
    | awk '/MAC Address/{print \$3}' \
    | tr '[:upper:]' '[:lower:]' \
    > /var/lib/network-watcher/known.txt"

cat /var/lib/network-watcher/known.txt
```

### 5. Install the systemd service

```bash
sudo cp network-watcher.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now network-watcher
sudo systemctl status network-watcher
```

---

## Usage

**Check service status:**
```bash
sudo systemctl status network-watcher
```

**Watch live logs:**
```bash
journalctl -u network-watcher -f
```

**View device history:**
```bash
cat /var/lib/network-watcher/known.txt
```

**Stop/restart:**
```bash
sudo systemctl restart network-watcher
sudo systemctl stop network-watcher
```

---

## Alert Format

When a new device is detected, you receive a Telegram message:

```
🚨 New device detected

📡 IP:   192.168.15.42
🔌 MAC:  a4:c3:f0:85:1d:22
🏷 Host: android-8f3a91b
🕐 24/03/2026 21:45:03
```

---


### Screenshot

![Telegram alert](assets/telegram-alert.png)


---

## File Structure

```
/opt/network-watcher/
└── watcher.sh                  # main script

/etc/systemd/system/
└── network-watcher.service     # systemd unit

/var/lib/network-watcher/
└── known.txt                   # persistent MAC registry

/var/log/
└── network-watcher.log         # structured event log
```

---

## Troubleshooting

**No MACs captured by nmap**
> Always run nmap with `sudo` — MAC resolution requires raw socket access (root privilege).

**File permission denied when writing known.txt**
> Use `sudo bash -c "... > /var/lib/..."` so the redirect also runs as root.

**No Telegram notification received**
> Make sure you sent a message to the bot before fetching `/getUpdates`. The endpoint only returns results after an interaction.

**Service not starting**
> Check logs with `journalctl -u network-watcher -xe` for the exact error.

---

## Skills Demonstrated

- Network scanning and ARP-based device discovery with `nmap`
- Bash scripting — functions, logging, error handling, loops
- REST API integration (Telegram Bot API via `curl`)
- Linux service management with `systemd`
- Security monitoring concepts: asset inventory, anomaly detection

---

## Related Projects

This project is part of a homelab cybersecurity portfolio built in preparation for the **MS Cybersécurité des Infrastructures et des Données** at Télécom SudParis.

Other projects in the series:
- [ ] Network dashboard — Grafana + Prometheus
- [ ] Secure DNS — Pi-hole with query logging
- [ ] Firewall — nftables with allowlists and block logging
- [ ] IDS — Suricata with port scan detection
- [ ] SIEM — Wazuh for centralized log analysis
- [ ] Honeypot — Cowrie SSH trap

---

## License

MIT
