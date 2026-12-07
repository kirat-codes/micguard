#!/bin/bash
# Builds MicGuard and installs it as a per-user launch agent.
set -euo pipefail

LABEL="local.micguard"
SRC="$(cd "$(dirname "$0")" && pwd)/src/MicGuard.swift"
DEST="$HOME/Library/Application Support/MicGuard"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
DOMAIN="gui/$(id -u)"

command -v swiftc >/dev/null || { echo "swiftc not found. Install Xcode Command Line Tools: xcode-select --install"; exit 1; }

mkdir -p "$DEST" "$HOME/Library/LaunchAgents"
swiftc -O "$SRC" -o "$DEST/micguard"

cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$DEST/micguard</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ProcessType</key><string>Background</string>
  <key>LowPriorityIO</key><true/>
  <key>Nice</key><integer>10</integer>
  <key>ThrottleInterval</key><integer>10</integer>
  <key>StandardOutPath</key><string>$DEST/micguard.log</string>
  <key>StandardErrorPath</key><string>$DEST/micguard.log</string>
</dict>
</plist>
PLIST
plutil -lint "$PLIST" >/dev/null

launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
launchctl bootstrap "$DOMAIN" "$PLIST"
echo "MicGuard installed and running ($DOMAIN/$LABEL)."
echo "Log: $DEST/micguard.log"
