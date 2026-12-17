# Linux CLI Toolkit

A collection of custom Bash and Python terminal utilities built on Ubuntu.

## Included Tools
- **`welcome.sh`** — Custom terminal startup dashboard featuring time-based greetings, cached Open-Meteo weather, system health stats, a CLI to-do list, and Wi-Fi security alerts.
- **`netscan.sh`** — Local Wi-Fi scanner powered by `nmap` with MAC vendor detection, new-device alerts, port scanning (`--ports`), and silent background `cron` logging (`--quiet`).
- **`organize.py`** — Automated `Downloads` folder organizer that sorts files by extension and safely renames duplicates.
- **`sysmon.py`** — Real-time terminal system monitor built with `psutil`, featuring color-coded progress bars, live network throughput, and top memory processes.
- **`wordle.py`** — Terminal Wordle clone with ANSI color tiles and accurate duplicate-letter checking.
- **`typetest.py`** — Real-time `curses` typing speed test with live WPM, Bash/Python syntax mode (`--code`), and a persistent Top 5 leaderboard (`--scores`).

## Setup
Make any script executable and symlink it to `/usr/local/bin` to run it globally:
```bash
chmod +x <script_name>
sudo ln -sf "\$(pwd)/<script_name>" /usr/local/bin/<command_name>
```

## One-Command Installation
Clone the repository and run the setup script:
```bash
git clone https://github.com<your-username>/linux-cli-toolkit.git
cd linux-cli-toolkit
./install.sh
```
