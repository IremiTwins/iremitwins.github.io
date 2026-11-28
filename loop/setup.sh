#!/usr/bin/env bash
# Gets a fresh cloud session ready to test and build the game.
# Run from the repo root:  bash loop/setup.sh
# Leaves the engine at ~/godot/godot and the project imported.
set -euo pipefail
VER="4.5.1-stable"
TPL_DIR="$HOME/.local/share/godot/export_templates/4.5.1.stable"
mkdir -p "$HOME/godot" "$TPL_DIR"
if [ ! -x "$HOME/godot/godot" ]; then
  curl -fsSL -o /tmp/godot.zip "https://github.com/godotengine/godot/releases/download/$VER/Godot_v${VER}_linux.x86_64.zip"
  unzip -q -o /tmp/godot.zip -d "$HOME/godot"
  mv "$HOME/godot/Godot_v${VER}_linux.x86_64" "$HOME/godot/godot"
  rm -f /tmp/godot.zip
fi
# The web export template is kept in the repo (9 MB) so a run does not have to
# download the full 1.3 GB template pack.
cp loop/templates/web_nothreads_release.zip loop/templates/version.txt "$TPL_DIR/"
"$HOME/godot/godot" --version
# First import builds .godot/ (needed before tests or export). Errors about
# missing display are normal in headless mode.
"$HOME/godot/godot" --headless --path . --import >/tmp/godot_import.log 2>&1 || true
tail -3 /tmp/godot_import.log
echo "setup done"
