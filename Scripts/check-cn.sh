#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 Scripts/test-cn.py
python3 Scripts/test-bootstrap.py
swift test
xcrun --sdk iphoneos swiftc -target arm64-apple-ios27.0 -parse-as-library \
    -swift-version 6 -typecheck Sources/CellUseTunnel/*.swift
xcrun --sdk iphoneos swiftc -target arm64-apple-ios27.0 -parse-as-library \
    -swift-version 6 -typecheck Examples/SharedBrand/*.swift Examples/SkydiveActivity/*.swift
app=(Examples/CellUseDemo/*.swift Examples/SharedBrand/*.swift Examples/SkydiveActivity/*.swift)
swiftc -frontend -parse "${app[@]}"
swiftc -frontend -parse -D SKY_EXTERNAL "${app[@]}"
for group in glide bulk-text login live vpn-continuity reconnect home-reconnect owner-prompt; do
    echo "Running $group"
    bash "Scripts/test-$group.sh"
done
