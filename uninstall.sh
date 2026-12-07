#!/bin/bash
# Stops MicGuard and removes the launch agent and installed files.
set -euo pipefail

LABEL="local.micguard"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "$HOME/Library/Application Support/MicGuard"
echo "MicGuard removed."
