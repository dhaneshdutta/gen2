#!/usr/bin/env python3
"""
Synced LRC & Local Lyrics Viewer for ncmpcpp Now Playing Layout
Syncs with MPD playback, highlights current lines, and handles playback keys.
"""

import curses
import locale
import os
import re
import subprocess
import sys
import time
import unicodedata

locale.setlocale(locale.LC_ALL, '')

MUSIC_DIR = os.path.expanduser("~/music")
LRC_REGEX = re.compile(r"^\[(\d+):(\d+(?:\.\d+)?)\](.*)$")

def visual_width(text):
    """Calculates visible terminal columns handling Indic and East Asian characters"""
    w = 0
    for ch in text:
        cat = unicodedata.category(ch)
        if cat in ('Mn', 'Me', 'Cf', 'Mc'):
            continue
        elif unicodedata.east_asian_width(ch) in ('F', 'W'):
            w += 2
        else:
            w += 1
    return max(1, w)

def get_mpd_info():
    """Returns (current_file, elapsed_seconds, is_paused)"""
    try:
        res = subprocess.run(
            ["mpc", "status"],
            capture_output=True,
            text=True,
            timeout=1
        )
        lines = res.stdout.strip().splitlines()
        if not lines or len(lines) < 2:
            return None, 0.0, True

        file_res = subprocess.run(
            ["mpc", "current", "-f", "%file%"],
            capture_output=True,
            text=True,
            timeout=1
        )
        current_file = file_res.stdout.strip()
        if not current_file:
            return None, 0.0, True

        is_paused = "[paused]" in lines[1]
        time_match = re.search(r"(\d+):(\d+)/(\d+):(\d+)", lines[1])
        elapsed = 0.0
        if time_match:
            mins = int(time_match.group(1))
            secs = int(time_match.group(2))
            elapsed = mins * 60 + secs

        return current_file, elapsed, is_paused
    except Exception:
        return None, 0.0, True

def find_lyrics_file(rel_path):
    """Find matching .lrc or .txt file for the given audio track"""
    if not rel_path:
        return None

    full_audio = os.path.join(MUSIC_DIR, rel_path)
    base_no_ext = os.path.splitext(full_audio)[0]

    # 1. Exact match with .lrc extension
    if os.path.isfile(base_no_ext + ".lrc"):
        return base_no_ext + ".lrc"

    # 2. Check for .txt extension
    if os.path.isfile(base_no_ext + ".txt"):
        return base_no_ext + ".txt"

    # 3. Check for same filename in song directory with .lrc
    song_dir = os.path.dirname(full_audio)
    song_name = os.path.splitext(os.path.basename(full_audio))[0]
    candidate = os.path.join(song_dir, song_name + ".lrc")
    if os.path.isfile(candidate):
        return candidate

    return None

def parse_lyrics(file_path):
    """Returns (is_synced, [(time_sec, text), ...])"""
    if not file_path or not os.path.isfile(file_path):
        return False, []

    synced_lines = []
    plain_lines = []

    try:
        with open(file_path, "r", encoding="utf-8", errors="replace") as f:
            for line in f:
                line_str = line.strip()
                if not line_str:
                    continue
                m = LRC_REGEX.match(line_str)
                if m:
                    mins = int(m.group(1))
                    secs = float(m.group(2))
                    text = m.group(3).strip()
                    synced_lines.append((mins * 60 + secs, text))
                else:
                    # Ignore id tags like [ar:...] [ti:...]
                    if not (line_str.startswith("[") and ":" in line_str and line_str.endswith("]")):
                        plain_lines.append((0.0, line_str))
    except Exception:
        return False, []

    if synced_lines:
        synced_lines.sort(key=lambda x: x[0])
        return True, synced_lines
    elif plain_lines:
        return False, plain_lines
    return False, []

def main(stdscr):
    curses.curs_set(0)
    curses.use_default_colors()
    stdscr.nodelay(True)
    stdscr.timeout(200)

    # Color pairs
    curses.init_pair(1, curses.COLOR_CYAN, -1)     # Active line
    curses.init_pair(2, 245, -1)                  # Past lines (dim)
    curses.init_pair(3, curses.COLOR_WHITE, -1)    # Future lines (normal)
    curses.init_pair(4, 240, -1)                  # Header / Borders

    current_file = ""
    lyrics_file = ""
    is_synced = False
    lyrics = []
    manual_offset = 0

    last_poll = 0
    elapsed_time = 0.0

    while True:
        now = time.time()
        # Handle keypresses
        ch = stdscr.getch()
        if ch != -1:
            if ch in (ord('q'), ord('Q')):
                # Trigger quit across the entire tmux session
                subprocess.run(["tmux", "kill-session"], stderr=subprocess.DEVNULL)
                break
            elif ch in (ord('p'), ord('P'), ord(' ')):
                subprocess.run(["mpc", "toggle"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            elif ch in (ord('>'), ord('.'), ord('n')):
                subprocess.run(["mpc", "next"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            elif ch in (ord('<'), ord(','), ord('N')):
                subprocess.run(["mpc", "prev"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            elif ch == ord('f'):
                subprocess.run(["mpc", "seek", "+5"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            elif ch == ord('b'):
                subprocess.run(["mpc", "seek", "-5"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            elif ch in (ord('\t'), ord('2'), ord('m'), ord('M')):
                # Switch to window 2 (ncmpcpp media library)
                subprocess.run(["tmux", "select-window", "-t", "1"], stderr=subprocess.DEVNULL)
            elif ch == curses.KEY_UP or ch == ord('k'):
                manual_offset = max(0, manual_offset - 1)
            elif ch == curses.KEY_DOWN or ch == ord('j'):
                manual_offset += 1

        # Poll MPD status every 0.3s
        if now - last_poll >= 0.3:
            last_poll = now
            mpd_file, cur_elapsed, _ = get_mpd_info()
            elapsed_time = cur_elapsed

            if mpd_file != current_file:
                current_file = mpd_file
                lyrics_file = find_lyrics_file(current_file)
                is_synced, lyrics = parse_lyrics(lyrics_file)
                manual_offset = 0

        # Draw UI
        stdscr.erase()
        max_y, max_x = stdscr.getmaxyx()

        # (Header removed as requested)

        if not current_file:
            msg = "No track currently playing"
            stdscr.addstr(max_y // 2, max(0, (max_x - len(msg)) // 2), msg, curses.color_pair(2))
        elif not lyrics:
            msg = "No local lyrics available"
            sub = "(Place matching .lrc or .txt in music folder)"
            stdscr.addstr(max_y // 2 - 1, max(0, (max_x - len(msg)) // 2), msg, curses.color_pair(2) | curses.A_BOLD)
            stdscr.addstr(max_y // 2 + 1, max(0, (max_x - len(sub)) // 2), sub, curses.color_pair(4))
        else:
            visible_lines = max_y - 2
            half_view = visible_lines // 2
            total_lyrics = len(lyrics)

            if is_synced:
                # Find current active index
                active_idx = 0
                for idx, (t_sec, _) in enumerate(lyrics):
                    if elapsed_time >= t_sec:
                        active_idx = idx
                    else:
                        break

                if total_lyrics <= visible_lines:
                    # When total lyrics fit in window, center the whole block vertically
                    start_row = 1 + (visible_lines - total_lyrics) // 2
                    start_idx = 0
                    end_idx = total_lyrics
                else:
                    # Keep active line centered, but clamp start_idx so the window is always fully populated
                    desired_start = active_idx - half_view + manual_offset
                    max_start = total_lyrics - visible_lines
                    start_idx = max(0, min(desired_start, max_start))
                    end_idx = min(total_lyrics, start_idx + visible_lines)
                    start_row = 1

                row = start_row
                for idx in range(start_idx, end_idx):
                    _, text = lyrics[idx]
                    if not text:
                        text = "..."
                    truncated = text[:max_x - 6]

                    # Clear row before drawing to prevent any residual multi-byte characters
                    try:
                        stdscr.move(row, 0)
                        stdscr.clrtoeol()
                    except curses.error:
                        pass

                    if idx == active_idx:
                        # Highlight active line centered with arrow
                        disp = f"> {truncated} <"
                        disp_w = visual_width(disp)
                        col = max(1, (max_x - disp_w) // 2)
                        try:
                            stdscr.addstr(row, col, disp, curses.color_pair(1) | curses.A_BOLD)
                        except curses.error:
                            pass
                    elif idx == active_idx + 1:
                        # Next immediate line
                        text_w = visual_width(truncated)
                        col = max(2, (max_x - text_w) // 2)
                        try:
                            stdscr.addstr(row, col, truncated, curses.color_pair(3) | curses.A_BOLD)
                        except curses.error:
                            pass
                    elif idx < active_idx:
                        # Past lines (dim)
                        text_w = visual_width(truncated)
                        col = max(2, (max_x - text_w) // 2)
                        try:
                            stdscr.addstr(row, col, truncated, curses.color_pair(2))
                        except curses.error:
                            pass
                    else:
                        # Distant future lines
                        text_w = visual_width(truncated)
                        col = max(2, (max_x - text_w) // 2)
                        try:
                            stdscr.addstr(row, col, truncated, curses.color_pair(4))
                        except curses.error:
                            pass
                    row += 1
            else:
                # Unsynced plain text lyrics
                if total_lyrics <= visible_lines:
                    start_row = 1 + (visible_lines - total_lyrics) // 2
                    start_idx = 0
                    end_idx = total_lyrics
                else:
                    start_idx = max(0, min(manual_offset, total_lyrics - visible_lines))
                    end_idx = min(total_lyrics, start_idx + visible_lines)
                    start_row = 1

                row = start_row
                for idx in range(start_idx, end_idx):
                    _, text = lyrics[idx]
                    truncated = text[:max_x - 6]
                    try:
                        stdscr.move(row, 0)
                        stdscr.clrtoeol()
                    except curses.error:
                        pass
                    text_w = visual_width(truncated)
                    col = max(3, (max_x - text_w) // 2)
                    try:
                        stdscr.addstr(row, col, truncated, curses.color_pair(3))
                    except curses.error:
                        pass
                    row += 1

        stdscr.refresh()
        time.sleep(0.05)

if __name__ == "__main__":
    curses.wrapper(main)
