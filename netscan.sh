#!/bin/bash

# Colors
CYAN='\033[1;36m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
RED='\033[1;31m'
RESET='\033[0m'

# Show help menu before asking for sudo
if [ "$1" == "--help" ] || [ "$1" == "-h" ]; then
    echo -e "${CYAN}netscan${RESET} - Local Wi-Fi & Device Scanner"
    echo ""
    echo "Usage:"
    echo -e "  ${YELLOW}netscan${RESET}               Scan your local network for active devices"
    echo -e "  ${YELLOW}netscan --ports <IP>${RESET}  Scan the top 100 open ports & services on a device"
    echo -e "  ${YELLOW}netscan --quiet${RESET}       Silent background scan (logs new devices to ~/new_devices.log)"
    echo -e "  ${YELLOW}netscan --help${RESET}        Show this help message"
    echo ""
    echo "Notes:"
    echo "  - Trusted MAC addresses are stored in ~/.known_devices"
    echo "  - Reset known devices anytime with: > ~/.known_devices"
    exit 0
fi

# Automatically re-run with sudo if not root
if [ "$EUID" -ne 0 ]; then
    exec sudo "$0" "$@"
fi

# Check for --ports <IP> flag
if [ "$1" == "--ports" ]; then
    TARGET_IP="$2"
    if [ -z "$TARGET_IP" ]; then
        echo -e "${RED}Error: Please provide an IP address.${RESET}"
        echo "Usage: netscan --ports <IP>"
        exit 1
    fi

    echo -e "${CYAN}Scanning top 100 open ports & services on: ${YELLOW}$TARGET_IP${RESET}"
    echo "Please wait..."
    echo "----------------------------------------------------------------------------------------"

    nmap -sV --top-ports 100 "$TARGET_IP" | awk '
    /^[0-9]+\/(tcp|udp)/ && $2 == "open" {
        port = $1
        service = $3
        version = substr($0, index($0, $4))
        if (version == "") version = "No version info"
        printf "\033[1;32m[OPEN]\033[0m %-12s | %-15s | %s\n", port, service, version
        found = 1
    }
    END {
        if (!found) print "No open ports found in the top 100 ports (device may have a firewall enabled)."
    }
    '

    echo "----------------------------------------------------------------------------------------"
    echo "Port scan complete."
    exit 0
fi

# Determine real user's home directory (supports interactive sudo and root cron)
if [ -n "$SUDO_USER" ]; then
    REAL_USER="$SUDO_USER"
else
    # Fallback to the owner of the script when run by root cron
    REAL_USER=$(stat -c '%U' "$(readlink -f "$0")")
fi
REAL_HOME=$(eval echo ~"$REAL_USER")
KNOWN_FILE="$REAL_HOME/.known_devices"
LOG_FILE="$REAL_HOME/new_devices.log"
touch "$KNOWN_FILE" "$LOG_FILE"

QUIET_MODE=0
[ "$1" == "--quiet" ] && QUIET_MODE=1

# Auto-detect local subnet (using full path for cron compatibility)
SUBNET=$(/usr/sbin/ip -o -f inet addr show | awk '/scope global/ {print $4; exit}')

if [ -z "$SUBNET" ]; then
    [ "$QUIET_MODE" -eq 0 ] && echo -e "${RED}No active network connection found.${RESET}"
    exit 1
fi

if [ "$QUIET_MODE" -eq 0 ]; then
    echo -e "${CYAN}Scanning local network: ${YELLOW}$SUBNET${RESET}"
    echo "Please wait a few seconds..."
    echo "----------------------------------------------------------------------------------------"
fi

# Run nmap ARP/ping scan and parse results
/usr/bin/nmap -sn "$SUBNET" | awk -v known_file="$KNOWN_FILE" -v log_file="$LOG_FILE" -v quiet="$QUIET_MODE" '
BEGIN {
    while ((getline line < known_file) > 0) {
        known[line] = 1
    }
    close(known_file)
    total_count = 0
    new_count = 0
    cmd = "date \"+%Y-%m-%d %H:%M:%S\""
    cmd | getline timestamp
    close(cmd)
}
/Nmap scan report for/ {
    if (ip != "") print_device()

    ip = ""; host = ""; latency = ""; mac = "Local Machine"; vendor = "This Computer"
    if ($6 != "") {
        host = $5
        ip = $6
        gsub(/[()]/, "", ip)
    } else {
        host = "Unknown"
        ip = $5
    }
}
/Host is up/ {
    latency = $4
    gsub(/[()]/, "", latency)
}
/MAC Address:/ {
    mac = $3
    vendor = substr($0, index($0, $4))
    gsub(/[()]/, "", vendor)
}
END {
    if (ip != "") print_device()
    if (quiet == 0) {
        print "----------------------------------------------------------------------------------------"
        printf "Summary: \033[1;36m%d Total Online\033[0m | \033[1;32m%d Known\033[0m | \033[1;31m%d New\033[0m\n", total_count, (total_count - new_count), new_count
    }
}

function print_device() {
    total_count++
    if (mac == "Local Machine" || mac in known) {
        status = "\033[1;32m[KNOWN]\033[0m"
    } else {
        status = "\033[1;31m[NEW!] \033[0m"
        new_count++
        print mac >> known_file
        printf "[%s] NEW DEVICE: %-15s | %-17s | %-24s | %s\n", timestamp, ip, mac, vendor, host >> log_file
    }
    if (quiet == 0) {
        printf "%s %-15s | %-17s | %-24s | %s (%s)\n", status, ip, mac, vendor, host, latency
    }
}
'

# Keep file ownership assigned to your regular user
chown "$REAL_USER":"$REAL_USER" "$KNOWN_FILE" "$LOG_FILE"

if [ "$QUIET_MODE" -eq 0 ]; then
    echo -e "Tip: Run ${YELLOW}netscan --help${RESET} to see all available options."
fi

