#!/usr/bin/env bash
# Imports the project again when a script that names a class (class_name) has changed since
# the last import. A new class is unknown to the engine until then: in run 90 a new HudRing
# left ui/hud.gd unparsed, and every picture came out with no HUD. Called by loop/test.sh
# and loop/shot.sh; quick when nothing changed.
CACHE=.godot/global_script_class_cache.cfg
changed=""
if [ -f "$CACHE" ]; then
  changed=$(find . -name '*.gd' -newer "$CACHE" -not -path './.godot/*' -exec grep -l '^class_name' {} + 2>/dev/null | head -1)
fi
if [ ! -f "$CACHE" ] || [ -n "$changed" ]; then
  "$HOME/godot/godot" --headless --path . --import >/tmp/godot_import.log 2>&1 || true
  touch "$CACHE"
fi
