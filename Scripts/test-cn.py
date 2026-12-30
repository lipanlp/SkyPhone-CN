#!/usr/bin/env python3
"""Check both XcodeGen flavors in temporary directories and validate translations."""
import json
import os
from pathlib import Path
import re
import runpy
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
os.chdir(root)
os.environ["PATH"] = str(root / ".build/tools/bin") + os.pathsep + os.environ["PATH"]


def load(path):
    return json.loads(subprocess.check_output(["plutil", "-convert", "json", "-o", "-", str(path)]))


for table in Path("Examples").glob("*/*.lproj/*.strings"):
    subprocess.run(["plutil", "-lint", str(table)], check=True)

translations = load("Examples/SharedBrand/zh-Hans.lproj/Localizable.strings")
for key, value in translations.items():
    assert value and re.findall(r"%[@ld]+", key) == re.findall(r"%[@ld]+", value), key
for name in ["Connect ChatGPT", "Start sharing", "Turn on Developer Mode",
             "Stop session", "Other controls", "Phone control", "Scroll down"]:
    assert name in translations, name

for path in Path("Examples").rglob("*.swift"):
    for key in re.findall(r'String\(localized:\s*"([^"\\]+)"\)', path.read_text()):
        assert key in translations, (path, key)
print(f"{len(translations)} localized entries checked", flush=True)

# The spec is generated alongside project.yml, but tests must leave the
# user's selected build mode and local Xcode changes untouched.
external_spec = runpy.run_path("Scripts/generate-project.py")["external_spec"]
base = Path("project.yml").read_text()
for mode, spec in [("embedded", base), ("external", external_spec(base))]:
    with tempfile.TemporaryDirectory() as output, tempfile.NamedTemporaryFile(
            mode="w", dir=root, suffix=".yml") as stream:
        stream.write(spec)
        stream.flush()
        subprocess.run(["xcodegen", "generate", "--spec", stream.name, "--project", output], check=True)
        pbx = Path(output) / "CellUseDemo.xcodeproj/project.pbxproj"
        text = pbx.read_text()
        external = mode == "external"
        assert ("SKY_EXTERNAL" in text) == external
        assert ("GlideTunnel" in text) != external
        assert ("CODE_SIGN_ENTITLEMENTS" in text) != external
        assert "SkydiveActivity.appex in Embed" in text
        assert "Localizable.strings in Resources" in text
        assert "zh-Hans.lproj/Localizable.strings" in text
        assert "zh-Hans.lproj/InfoPlist.strings" in text
        assert "zh-Hans.lproj/AppShortcuts.strings" in text
        print(mode, "project verified")
