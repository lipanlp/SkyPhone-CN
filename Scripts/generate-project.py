#!/usr/bin/env python3
"""Derive a personal-signing Xcode project without changing upstream's spec."""
from pathlib import Path
import argparse
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def external_spec(spec):
    # Fail closed if upstream reorganizes the extension or its entitlements.
    start = spec.index("  GlideTunnel:\n")
    end = spec.index("  SkydiveActivity:\n", start)
    spec = spec[:start] + spec[end:]
    for before, after in [
        ("      - target: GlideTunnel\n        embed: true\n", ""),
        ("        CODE_SIGN_ENTITLEMENTS: Config/SkyPhone.entitlements",
         '        SWIFT_ACTIVE_COMPILATION_CONDITIONS: "$(inherited) SKY_EXTERNAL"')
    ]:
        if spec.count(before) != 1:
            raise ValueError("Review upstream tunnel settings before generating external build")
        spec = spec.replace(before, after)
    if any(s in spec for s in ("GlideTunnel", "CODE_SIGN_ENTITLEMENTS", "EmbeddedTunnel")):
        raise ValueError("Unexpected entitlement or tunnel in external build")
    return spec


def compatible_spec(spec):
    # Leave the pinned DeviceHub checkout and integrity checks intact.
    source = ROOT / ".build/devicehub/Packages/DeviceHubKit"
    target = ROOT / ".build/compat/DeviceHubKit"
    contents = (source / "Package.swift").read_text()
    for old, new in [('swift-tools-version: 6.4', 'swift-tools-version: 6.3'),
                     ('.iOS(.v27)', '.iOS("27.0")')]:
        if contents.count(old) != 1:
            raise ValueError("Check DeviceHub manifest compatibility")
        contents = contents.replace(old, new)
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copytree(source, target, dirs_exist_ok=True, ignore=shutil.ignore_patterns(".build", ".swiftpm"))
    (target / "Package.swift").write_text(contents)
    # Swift 6.3 needs the thrown type explicitly on the default closure.
    lifecycle = target / "Sources/DeviceHubTransport/NativeSessionLifecycle.swift"
    code = lifecycle.read_text()
    signature = "throws(NativeSessionFailure) -> Void = { _ in"
    if code.count(signature) != 1:
        raise ValueError("Check pair verification closure")
    lifecycle.write_text(code.replace(signature, "throws(NativeSessionFailure) -> Void = { (_: NativeRemoteSessionRequest) async throws(NativeSessionFailure) -> Void in"))
    spec = spec.replace(".build/devicehub/Packages/DeviceHubKit", ".build/compat/DeviceHubKit")
    anchor = "        SWIFT_OBJC_BRIDGING_HEADER:"
    if spec.count(anchor) != 1:
        raise ValueError("Check app target before linking iOS 27 ScreenCaptureKit")
    # Keep per-file diagnostics and incremental compilation for the 26.6 build.
    return spec.replace(anchor, '        SWIFT_COMPILATION_MODE: singlefile\n        OTHER_LDFLAGS: $(inherited) "$(SRCROOT)/Config/Compatibility/ScreenCaptureKit27.tbd"\n' + anchor)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["external", "embedded"], default="external", nargs="?")
    parser.add_argument("--xcode26", action="store_true")
    args = parser.parse_args()
    mode = args.mode
    spec = (ROOT / "project.yml").read_text()
    if args.xcode26:
        spec = compatible_spec(spec)
    if mode == "external":
        spec = external_spec(spec)
    # XcodeGen resolves source paths relative to the spec's directory.
    with tempfile.NamedTemporaryFile(mode="w", dir=ROOT, suffix=".yml") as file:
        file.write(spec)
        file.flush()
        subprocess.run(["xcodegen", "generate", "--spec", file.name], cwd=ROOT, check=True)
    print("SkyPhone CN project generated:", mode)


if __name__ == "__main__":
    main()
