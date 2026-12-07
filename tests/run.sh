#!/bin/bash
# End-to-end tests for an installed, running MicGuard.
# Run ./install.sh first. Optional: BT_DEVICE="<Bluetooth address>" with blueutil installed
# adds a real disconnect/reconnect test.
set -uo pipefail

LABEL="local.micguard"
DOMAIN="gui/$(id -u)"
DIR="$(cd "$(dirname "$0")" && pwd)"
BIN="$(mktemp -d)/audioctl"
PASS=0; FAIL=0

swiftc -O "$DIR/audioctl.swift" -o "$BIN" || { echo "could not build test helper"; exit 1; }

ok()   { echo "  PASS  $1"; PASS=$((PASS+1)); }
bad()  { echo "  FAIL  $1"; FAIL=$((FAIL+1)); }
field(){ "$BIN" status | sed -n "s/^$1=//p"; }
pid()  { launchctl print "$DOMAIN/$LABEL" 2>/dev/null | awk '/^\tpid =/ {print $3}'; }

# Wait up to $2 seconds for the default input to equal $1.
wait_input() {
  local want="$1" t=0
  while [ $t -lt $(( $2 * 10 )) ]; do
    [ "$(field input)" = "$want" ] && return 0
    sleep 0.1; t=$((t+1))
  done
  return 1
}

BUILTIN="$("$BIN" inputs | awk -F'\t' '$2=="builtin"{print $1; exit}')"
OTHERS=()
while IFS= read -r line; do OTHERS+=("$line"); done < <("$BIN" inputs | awk -F'\t' '$2=="other"{print $1}' | sort -u)

echo "Built-in mic: ${BUILTIN:-none}"
echo "Other inputs: ${OTHERS[*]:-none}"
echo

echo "1. Agent is running"
[ -n "$(pid)" ] && ok "launchd reports a pid ($(pid))" || bad "agent not running"
[ -n "$BUILTIN" ] && ok "built-in mic found" || bad "no built-in mic found"
wait_input "$BUILTIN" 3 && ok "input is on the built-in mic" || bad "input is $(field input)"

echo "2. Reverts every other input device"
OUT_BEFORE="$(field output)"; SYS_BEFORE="$(field system)"
for dev in "${OTHERS[@]}"; do
  "$BIN" set-input "$dev"
  wait_input "$BUILTIN" 3 && ok "reverted from '$dev'" || bad "stuck on '$dev'"
done

echo "3. Output is never changed"
[ "$(field output)" = "$OUT_BEFORE" ] && ok "default output still '$OUT_BEFORE'" || bad "output changed to $(field output)"
[ "$(field system)" = "$SYS_BEFORE" ] && ok "system output still '$SYS_BEFORE'" || bad "system output changed to $(field system)"

echo "4. Rapid switching (20 changes)"
if [ ${#OTHERS[@]} -gt 0 ]; then
  for i in $(seq 1 20); do "$BIN" set-input "${OTHERS[$((i % ${#OTHERS[@]}))]}"; sleep 0.05; done
  wait_input "$BUILTIN" 3 && ok "settled on the built-in mic" || bad "settled on $(field input)"
  [ -n "$(pid)" ] && ok "agent survived" || bad "agent died"
else
  echo "  SKIP  no other input devices"
fi

echo "5. Restarts after a crash"
OLD="$(pid)"; kill -9 "$OLD" 2>/dev/null
for _ in $(seq 1 100); do NEW="$(pid)"; [ -n "$NEW" ] && [ "$NEW" != "$OLD" ] && break; sleep 0.1; done
[ -n "${NEW:-}" ] && [ "$NEW" != "$OLD" ] && ok "restarted (pid $OLD -> $NEW)" || bad "did not restart"
if [ ${#OTHERS[@]} -gt 0 ]; then
  sleep 0.5; "$BIN" set-input "${OTHERS[0]}"
  wait_input "$BUILTIN" 3 && ok "works after restart" || bad "not enforcing after restart"
fi

echo "6. Bluetooth reconnect"
if [ -n "${BT_DEVICE:-}" ] && command -v blueutil >/dev/null; then
  blueutil --disconnect "$BT_DEVICE"; sleep 3
  blueutil --connect "$BT_DEVICE"
  for _ in $(seq 1 150); do [ "$(blueutil --is-connected "$BT_DEVICE")" = "1" ] && break; sleep 0.1; done
  sleep 3
  [ "$(blueutil --is-connected "$BT_DEVICE")" = "1" ] && ok "device reconnected" || bad "device did not reconnect"
  wait_input "$BUILTIN" 5 && ok "input on built-in mic after reconnect" || bad "input is $(field input)"
  echo "  info  output after reconnect: $(field output)"
else
  echo "  SKIP  set BT_DEVICE and install blueutil to run"
fi

echo
echo "$PASS passed, $FAIL failed"
[ $FAIL -eq 0 ]
