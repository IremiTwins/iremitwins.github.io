#!/usr/bin/env bash
# Exports the web build to export/web/. Exit code 0 only if the build looks whole.
set -uo pipefail
rm -rf export/web && mkdir -p export/web
"$HOME/godot/godot" --headless --path . --export-release "Web" export/web/index.html >/tmp/export_web.log 2>&1
tail -5 /tmp/export_web.log
for f in index.html index.js index.wasm index.pck; do
  [ -s "export/web/$f" ] || { echo "MISSING export/web/$f"; exit 1; }
done
grep -E 'SCRIPT ERROR|Parse Error|ERROR: .*export' /tmp/export_web.log && { echo "EXPORT HAD ERRORS"; exit 1; }
ls -la export/web
echo "WEB BUILD OK"
