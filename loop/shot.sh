#!/usr/bin/env bash
# Screenshot the running game (software rendering, so no real frame rate).
#   bash loop/shot.sh name=forest mode=sandbox at=3.0
# See loop/shot.gd for every option. Pictures land in loop/shots/ (not committed).
set -uo pipefail
mkdir -p loop/shots
# The window is made the asked size from the start (size=WxH); resizing it later from
# the script was unreliable under xvfb (cropped pictures, lost key presses).
bash loop/import_if_needed.sh
RES=1280x720
for a in "$@"; do case "$a" in size=*) RES="${a#size=}" ;; esac; done
xvfb-run -a -s "-screen 0 1280x720x24" "$HOME/godot/godot" --path . --resolution "$RES" --rendering-driver opengl3 --audio-driver Dummy -s loop/shot.gd -- "$@" 2>&1 | grep -E "^SHOT|SCRIPT ERROR|Parse Error|ERROR" | head -20
