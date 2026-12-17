#!/bin/bash

# Colors
CYAN='\033[1;36m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
RESET='\033[0m'

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME=$(eval echo ~"$REAL_USER")

echo -e "${CYAN}=== Installing Linux CLI Toolkit ===${RESET}"

# 1. Install system dependencies
echo -e "\n${YELLOW}[1/4] Installing required Ubuntu packages...${RESET}"
sudo apt update && sudo apt install -y figlet lolcat nmap python3-psutil

# 2. Make all scripts executable
echo -e "\n${YELLOW}[2/4] Setting executable permissions...${RESET}"
chmod +x "$REPO_DIR"/*.sh "$REPO_DIR"/*.py

# 3. Symlink CLI tools into /usr/local/bin
echo -e "\n${YELLOW}[3/4] Creating global commands in /usr/local/bin/...${RESET}"
sudo ln -sf "$REPO_DIR/netscan.sh" /usr/local/bin/netscan
sudo ln -sf "$REPO_DIR/organize.py" /usr/local/bin/organize
sudo ln -sf "$REPO_DIR/sysmon.py" /usr/local/bin/sysmon
sudo ln -sf "$REPO_DIR/wordle.py" /usr/local/bin/wordle
sudo ln -sf "$REPO_DIR/typetest.py" /usr/local/bin/typetest

# 4. Configure welcome.sh & helper aliases in ~/.bashrc (avoiding duplicates)
echo -e "\n${YELLOW}[4/4] Configuring ~/.bashrc startup dashboard & aliases...${RESET}"
BASHRC="$REAL_HOME/.bashrc"
touch "$REAL_HOME/todo.txt"

if ! grep -q "welcome.sh" "$BASHRC"; then
    cat << EOF >> "$BASHRC"

# --- Linux CLI Toolkit ---
alias todo="cat ~/todo.txt"
addtodo() { echo "- \$*" >> ~/todo.txt; }
alias clearalerts="> ~/new_devices.log && echo 'Network alerts cleared.'"
"$REPO_DIR/welcome.sh"
EOF
    echo "Added startup hook and aliases to ~/.bashrc."
else
    echo "~/.bashrc already configured—skipping duplicate entries."
fi

echo -e "\n${GREEN}=== Installation Complete! ===${RESET}"
echo -e "Available global commands: ${CYAN}netscan${RESET}, ${CYAN}organize${RESET}, ${CYAN}sysmon${RESET}, ${CYAN}wordle${RESET}, ${CYAN}typetest${RESET}"
echo -e "Run ${YELLOW}source ~/.bashrc${RESET} or open a new terminal tab to load your welcome dashboard."
