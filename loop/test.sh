#!/usr/bin/env bash
# Runs the headless test suites. Exit code 0 only if every suite passes.
#   bash loop/test.sh          all suites except the slow fuzz
#   bash loop/test.sh full     all suites including fuzz (several minutes)
#   bash loop/test.sh waves    one suite by name
set -uo pipefail
G="$HOME/godot/godot"
case "${1:-quick}" in
  quick) SUITES="ink player forest waves" ;;
  full)  SUITES="ink player forest waves fuzz" ;;
  *)     SUITES="$*" ;;
esac
# Any new tests/test_<name>.gd is picked up automatically in quick and full.
if [ "${1:-quick}" = quick ] || [ "${1:-}" = full ]; then
  for f in tests/test_*.gd; do
    n=$(basename "$f" .gd); n=${n#test_}
    case " $SUITES fuzz " in *" $n "*) ;; *) SUITES="$SUITES $n" ;; esac
  done
fi
bash loop/import_if_needed.sh
bad=0
for s in $SUITES; do
  log="/tmp/test_$s.log"
  timeout 1500 "$G" --headless --path . -s "tests/test_$s.gd" >"$log" 2>&1
  code=$?
  pass=$(grep -c '^PASS' "$log" || true)
  fail=$(grep -c '^FAIL  ' "$log" || true)
  errs=$(grep -c -E 'SCRIPT ERROR|Parse Error' "$log" || true)
  echo "$s: exit=$code pass=$pass fail=$fail script_errors=$errs"
  if [ "$code" -ne 0 ] || [ "$fail" -ne 0 ] || [ "$errs" -ne 0 ]; then
    bad=1
    grep -E '^FAIL  |SCRIPT ERROR|Parse Error' "$log" | head -20
  fi
done
[ "$bad" -eq 0 ] && echo "ALL TESTS PASS" || echo "TESTS FAILED"
exit $bad
