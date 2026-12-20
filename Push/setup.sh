#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
base="$HOME/.nodlight-push"
mkdir -p "$base"
chmod 700 "$base"
node -e 'if (+process.versions.node.split(".")[0]<22) throw Error("Node 22+ required")'
npm ci --ignore-scripts --no-fund --no-audit
node test.mjs
if [ ! -f "$base/config" ]; then
  read -r -p "Nod HTTPS URL (https://…ts.net): " url
  read -r -s -p "Nod token: " token
  echo
  printf '%s' "$token" | node web.mjs init "$url"
  unset token
fi
node web.mjs check
node web.mjs code
mkdir -p "$HOME/Library/LaunchAgents"
plist="$HOME/Library/LaunchAgents/com.armixlabs.nodlight.push.plist"
node --input-type=module - "$plist" <<'NODE'
import {writeFileSync} from 'node:fs'
const esc=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
writeFileSync(process.argv[2],`<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>Label</key><string>com.armixlabs.nodlight.push</string>
<key>ProgramArguments</key><array><string>${esc(process.execPath)}</string><string>${esc(process.cwd())}/web.mjs</string></array>
<key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
<key>StandardErrorPath</key><string>${esc(process.env.HOME)}/.nodlight-push/errors.log</string>
</dict></plist>`)
NODE
plutil -lint "$plist"
domain="gui/$(id -u)"
launchctl bootout "$domain/com.armixlabs.nodlight.push" 2>/dev/null || true
launchctl bootstrap "$domain" "$plist"
echo "Local bridge started on 127.0.0.1:8787. Check Tailscale Serve before enabling port 8443."
