#!/usr/bin/env python3
"""Set the runner-local Godot iOS preset version, without changing Git."""
import os
from pathlib import Path
import re
import sys

version = os.environ.get("APP_VERSION", "")
build = os.environ.get("BUILD_NUMBER", "")
component = r"(?:0|[1-9][0-9]*)"
if not re.fullmatch(rf"{component}\.{component}\.{component}", version):
    sys.exit("Version must contain exactly three non-negative integers, e.g. 0.1.0")
if not re.fullmatch(r"[1-9][0-9]{0,17}", build):
    sys.exit("Build number must be a positive integer with at most 18 digits")
preset = Path("export_presets.cfg")
text = preset.read_text()
for key, value in (("application/short_version", version), ("application/version", build)):
    text, count = re.subn(rf'^{re.escape(key)}="[^"]*"$', f'{key}="{value}"', text, flags=re.M)
    if count != 1:
        sys.exit(f"Expected exactly one {key} in iOS preset")
preset.write_text(text)
print(f"AnatoVue {version} ({build})")
