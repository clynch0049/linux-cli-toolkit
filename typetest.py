#!/usr/bin/env python3
import curses
import time
import random
import sys
import json
from pathlib import Path
from datetime import datetime

SCORES_FILE = Path.home() / ".typetest_scores.json"

STANDARD_PROMPTS = [
    "Linux gives you full control over your operating system through the command line.",
    "The quick brown fox jumps over the lazy dog while testing terminal keyboard speed.",
    "Automation with Bash and Python turns repetitive daily chores into instant commands.",
    "Security on a home network starts with knowing every device connected to your router.",
    "Clean code is easy to read, simple to debug, and built to handle unexpected inputs.",
    "Ubuntu uses package managers like apt and snap to keep software updated and secure."
]

CODE_PROMPTS = [
    "sudo apt update && sudo apt install nmap python3-psutil -y",
    "df -h / | awk 'NR==2 {print \"Disk Used: \" $3 \" / \" $2}'",
    "for item in Path.home().iterdir(): print(item.name)",
    "grep -rnw '/var/log/' -e 'error' --color=always",
    "find ~/Downloads -type f -name '*.pdf' -mtime -7",
    "scores = {k: v for k, v in sorted(data.items(), key=lambda x: x[1])}",
    "chmod +x ~/script.sh && sudo ln -sf ~/script.sh /usr/local/bin/tool",
    "ps aux | grep python3 | awk '{print $2, $11}'"
]

def load_scores():
    if SCORES_FILE.exists():
        try:
            return json.loads(SCORES_FILE.read_text())
        except json.JSONDecodeError:
            pass
    return {"standard": [], "code": []}

def save_score(mode_key, wpm, accuracy):
    data = load_scores()
    scores = data.get(mode_key, [])
    prev_best = scores[0]["wpm"] if scores else 0
    is_new_record = wpm > prev_best

    scores.append({
        "wpm": wpm,
        "accuracy": accuracy,
        "date": datetime.now().strftime("%Y-%m-%d %H:%M")
    })
    # Sort highest WPM first, then highest accuracy; keep top 5
    scores.sort(key=lambda x: (x["wpm"], x["accuracy"]), reverse=True)
    data[mode_key] = scores[:5]
    SCORES_FILE.write_text(json.dumps(data, indent=2))
    return data[mode_key], is_new_record

def print_cli_leaderboard():
    data = load_scores()
    for mode_key, title in [("standard", "STANDARD MODE"), ("code", "CODE MODE")]:
        print(f"\n=== TOP 5 HIGH SCORES ({title}) ===")
        scores = data.get(mode_key, [])
        if not scores:
            print("  No scores recorded yet.")
        else:
            for idx, entry in enumerate(scores, 1):
                print(f"  #{idx}  {entry['wpm']:>3} WPM  |  {entry['accuracy']:>3}% Acc  |  {entry['date']}")
    print()

def run_test(stdscr, code_mode=False):
    curses.curs_set(1)
    curses.start_color()
    curses.use_default_colors()
    curses.init_pair(1, curses.COLOR_GREEN, -1)   # Correct character
    curses.init_pair(2, curses.COLOR_RED, -1)     # Wrong character
    curses.init_pair(3, curses.COLOR_CYAN, -1)    # Headers & live stats
    curses.init_pair(4, curses.COLOR_YELLOW, -1)  # Highlights

    prompt_list = CODE_PROMPTS if code_mode else STANDARD_PROMPTS
    mode_key = "code" if code_mode else "standard"
    mode_label = "CODE MODE (Bash & Python)" if code_mode else "STANDARD MODE"

    while True:
        target = random.choice(prompt_list)
        typed = []
        start_time = None

        while True:
            stdscr.clear()
            height, width = stdscr.getmaxyx()

            if start_time and len(typed) > 0:
                elapsed = max(time.time() - start_time, 0.1)
                wpm = round((len(typed) / 5) / (elapsed / 60))
                correct_chars = sum(1 for i, c in enumerate(typed) if i < len(target) and c == target[i])
                accuracy = round((correct_chars / len(typed)) * 100)
            else:
                wpm = 0
                accuracy = 100

            stdscr.addstr(1, 2, f"=== TERMINAL TYPING TEST [{mode_label}] ===", curses.color_pair(3) | curses.A_BOLD)
            stdscr.addstr(2, 2, "Type the line below. Press ESC anytime to quit.", curses.A_DIM)
            stdscr.addstr(4, 2, f"Live WPM: {wpm}   |   Accuracy: {accuracy}%", curses.color_pair(4) | curses.A_BOLD)

            row = 6
            col = 2
            for i, char in enumerate(target):
                if col >= width - 4:
                    row += 1
                    col = 2

                if i < len(typed):
                    if typed[i] == char:
                        stdscr.addstr(row, col, char, curses.color_pair(1) | curses.A_BOLD)
                    else:
                        display_char = "_" if char == " " else char
                        stdscr.addstr(row, col, display_char, curses.color_pair(2) | curses.A_UNDERLINE)
                else:
                    stdscr.addstr(row, col, char)

                if i == len(typed):
                    cursor_y, cursor_x = row, col

                col += 1

            # Check if finished
            if len(typed) == len(target):
                top_scores, is_new_record = save_score(mode_key, wpm, accuracy)
                curses.curs_set(0)

                summary_row = row + 3
                if is_new_record:
                    stdscr.addstr(summary_row, 2, f"★ NEW PERSONAL RECORD! {wpm} WPM ({accuracy}% Accuracy) ★", curses.color_pair(4) | curses.A_BOLD)
                else:
                    stdscr.addstr(summary_row, 2, f"Finished! Final Speed: {wpm} WPM | Accuracy: {accuracy}%", curses.color_pair(1) | curses.A_BOLD)

                # Display Top 5 Leaderboard
                lb_row = summary_row + 2
                stdscr.addstr(lb_row, 2, f"--- Top 5 Leaderboard ({mode_label}) ---", curses.color_pair(3) | curses.A_BOLD)
                for idx, entry in enumerate(top_scores, 1):
                    line = f"#{idx}  {entry['wpm']:>3} WPM  |  {entry['accuracy']:>3}% Acc  |  {entry['date']}"
                    stdscr.addstr(lb_row + idx, 4, line)

                stdscr.addstr(lb_row + len(top_scores) + 2, 2, "Press ENTER for another line, or ESC to quit...")
                stdscr.refresh()

                while True:
                    key = stdscr.getch()
                    if key == 27:  # ESC
                        return
                    elif key in (10, 13):  # ENTER
                        curses.curs_set(1)
                        break
                break

            stdscr.move(cursor_y, cursor_x)
            stdscr.refresh()

            key = stdscr.getch()

            if key == 27:
                return
            elif key in (curses.KEY_BACKSPACE, 127, 8):
                if typed:
                    typed.pop()
            elif 32 <= key <= 126:
                if start_time is None:
                    start_time = time.time()
                typed.append(chr(key))

def main():
    if "--help" in sys.argv or "-h" in sys.argv:
        print("typetest - Terminal Typing Speed Test")
        print("\nUsage:")
        print("  typetest           Run standard English sentence test")
        print("  typetest --code    Run Bash & Python syntax test")
        print("  typetest --scores  View your Top 5 high-score leaderboards")
        print("  typetest --help    Show this help message")
        return

    if "--scores" in sys.argv:
        print_cli_leaderboard()
        return

    code_mode = "--code" in sys.argv
    try:
        curses.wrapper(run_test, code_mode)
    except KeyboardInterrupt:
        pass
    print("Typing test closed.")

if __name__ == "__main__":
    main()
