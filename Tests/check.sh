#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tempdir=$(mktemp -d)
swiftc -frontend -parse Shared/*.swift App/*.swift
swiftc -frontend -parse Shared/*.swift Share/*.swift
swiftc -frontend -parse -D NODLIGHT_PUSH Shared/*.swift App/*.swift
if command -v node >/dev/null; then
  node --check Push/bridge.mjs
  node Push/test.mjs
fi
swiftc Shared/Decisions.swift Shared/AppLanguage.swift Shared/Stream.swift App/Blocks.swift Tests/main.swift -o "$tempdir/logic"
"$tempdir/logic"
swiftc Shared/ServerAddress.swift Tests/Server/main.swift -o "$tempdir/server"
suite="NodLight.Tests.$(basename "$tempdir")"
for step in write relaunch clear empty; do "$tempdir/server" "$suite" "$step"; done
if [ "$(uname -s)" = Darwin ]; then
  plutil -lint Extension.plist App/PrivacyInfo.xcprivacy Share/PrivacyInfo.xcprivacy
  swiftc Shared/ServerAddress.swift Shared/AppLanguage.swift Shared/Decisions.swift Shared/Files.swift Shared/Nod.swift Shared/Stream.swift Tests/Contract/main.swift -o "$tempdir/contract"
  "$tempdir/contract"
  xcodebuild -project NodLight.xcodeproj -scheme NodLight -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath "$tempdir/Build" CODE_SIGNING_ALLOWED=NO build
fi
