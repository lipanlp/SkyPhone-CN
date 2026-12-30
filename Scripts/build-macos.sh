#!/usr/bin/env bash
# Modified by SkyPhone CN contributors.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin ]]; then
  echo "The iOS app build requires macOS and Xcode 27. Use WSL for protocol tests." >&2
  exit 1
fi
mode="${1:-external}"
case "$mode" in external|embedded) ;; *) echo "Use external or embedded" >&2; exit 2 ;; esac
if [[ -x .build/tools/bin/xcodegen ]]; then export PATH="$PWD/.build/tools/bin:$PATH"; fi
if [[ -x .build/tools/cargo/bin/rustup ]]; then
  export RUSTUP_HOME="$PWD/.build/tools/rustup" CARGO_HOME="$PWD/.build/tools/cargo"
  export PATH="$CARGO_HOME/bin:$PATH"
fi
missing=0
for tool in python3 git rustup cargo rg xcodegen xcodebuild; do
  command -v "$tool" >/dev/null || { echo "Missing build tool: $tool" >&2; missing=1; }
done
xcode_version="$(xcodebuild -version | sed -n '1p')"
export SKYPHONE_XCODE26=0
case "$xcode_version" in
  "Xcode 27"*) ;;
  "Xcode 26.6"*) export SKYPHONE_XCODE26=1 ;;
  *) echo "Select Xcode 27 or Xcode 26.6." >&2; missing=1 ;;
esac
if [[ $missing != 0 ]]; then exit 1; fi
python3 Scripts/test-bootstrap.py
python3 Scripts/bootstrap.py
export RUSTUP_TOOLCHAIN=1.95.0
if ! rustup run "$RUSTUP_TOOLCHAIN" rustc -V >/dev/null 2>&1; then
  rustup toolchain install "$RUSTUP_TOOLCHAIN" --profile minimal --no-self-update
fi
rustup target add --toolchain "$RUSTUP_TOOLCHAIN" aarch64-apple-ios aarch64-apple-ios-sim
bash Scripts/build-glide-pairing.sh
if [[ "$SKYPHONE_XCODE26" == 1 ]]; then
  python3 Scripts/generate-project.py "$mode" --xcode26
else
  python3 Scripts/generate-project.py "$mode"
fi
xcodebuild -resolvePackageDependencies -derivedDataPath .build/DerivedData -project CellUseDemo.xcodeproj -scheme CellUseDemo
# This compiles the actual device target without importing any signing credentials.
xcodebuild -project CellUseDemo.xcodeproj -scheme CellUseDemo \
  -skipMacroValidation \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath .build/DerivedData CODE_SIGNING_ALLOWED=NO build
echo 'Unsigned device app: .build/DerivedData/Build/Products/Release-iphoneos/CellUseDemo.app'
python3 Scripts/package-unsigned.py Release
python3 Scripts/verify-cn-ipa.py .build/cell-use-demo-unsigned.ipa --mode "$mode"
echo 'For installation, open CellUseDemo.xcodeproj and select your signing team and connected iPhone.'
# Run integration tests after packaging so a failed host-only diagnostic can be
# investigated on the phone. Failure still fails this script and the CI job.
swift test
swift test --package-path Runtime
