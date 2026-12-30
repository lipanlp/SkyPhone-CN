#!/usr/bin/env python3
"""Inspect a local SkyPhone CN IPA without signing, installing or launching it."""
import argparse
import hashlib
from pathlib import Path
import plistlib
import subprocess
import tempfile
import zipfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("ipa", type=Path)
parser.add_argument("--mode", choices=["external", "embedded"], default="external")
args = parser.parse_args()


def require(value, message):
    if not value:
        raise SystemExit(message)


def inspect_binary(bundle, binary, label):
    member = bundle + "/" + binary
    require(archive.getinfo(member).external_attr >> 16 & 0o111, f"Not executable: {member}")
    path = Path(tmp) / label
    path.write_bytes(archive.read(member))
    subprocess.run(["lipo", str(path), "-verify_arch", "arm64"], check=True)
    version = subprocess.check_output(["xcrun", "vtool", "-show-build", str(path)], text=True)
    require("platform IOS\n" in version, f"Expected device slice: {member}\n{version}")
    if label != "webrtc":
        require("minos 27.0" in version, f"Unexpected minimum OS: {member}")
    return subprocess.check_output(["otool", "-L", str(path)], text=True)


with zipfile.ZipFile(args.ipa) as archive, tempfile.TemporaryDirectory() as tmp:
    require(archive.testzip() is None, "ZIP integrity check failed")
    names = set(archive.namelist())
    require(len(names) == len(archive.infolist()), "Duplicate package entries")
    app = "Payload/CellUseDemo.app"
    activity = app + "/PlugIns/SkydiveActivity.appex"
    plugins = {n.split("/")[3] for n in names if n.startswith(app + "/PlugIns/")}
    expected = {"SkydiveActivity.appex"}
    if args.mode == "embedded":
        expected.add("GlideTunnel.appex")
    require(plugins == expected, f"Unexpected extensions: {plugins}")
    info = plistlib.loads(archive.read(app + "/Info.plist"))
    identifier = info["CFBundleIdentifier"]
    require(info["CFBundleDisplayName"] == "SkyPhone CN", "Check app display name")
    for bundle, suffix in [(app, ""), (activity, ".activity")]:
        meta = plistlib.loads(archive.read(bundle + "/Info.plist"))
        require(meta["CFBundleIdentifier"] == identifier + suffix, "Mismatched bundle identifiers")
        require(meta["MinimumOSVersion"] == "27.0", "Expected iOS 27 deployment")
        require(meta["CFBundleVersion"] == info["CFBundleVersion"], "Mismatched build versions")
        zh = plistlib.loads(archive.read(bundle + "/zh-Hans.lproj/Localizable.strings"))
        require(zh.get("Start sharing") == "开始共享", "Missing Simplified Chinese resources")
        links = inspect_binary(bundle, meta["CFBundleExecutable"], "widget" if suffix else "app")
        if not suffix:
            require("/ScreenCaptureKit.framework/ScreenCaptureKit" in links, "Missing ScreenCaptureKit")
            require("/WebRTC.framework/WebRTC" in links, "Missing WebRTC dependency")
        print(meta["CFBundleIdentifier"], meta["DTSDKName"], "arm64", len(zh), "translations")
    inspect_binary(app + "/Frameworks/WebRTC.framework", "WebRTC", "webrtc")
    require(not any(n.endswith(".mobileprovision") for n in names), "Expected an unprovisioned IPA")
    require(app + "/zh-Hans.lproj/InfoPlist.strings" in names, "Missing permission translations")
    print(info["CFBundleDisplayName"], info["CFBundleShortVersionString"], info["CFBundleVersion"], args.mode)
print("SHA256", hashlib.sha256(args.ipa.read_bytes()).hexdigest())
