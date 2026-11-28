#!/usr/bin/env python3
"""Offline checks for the iOS preset and runner-local version stamping."""
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile

root = Path(__file__).resolve().parent.parent
preset = (root / 'export_presets.cfg').read_text()
assert 'application/bundle_identifier="top.velocedigital.anatovue"' in preset
assert 'application/app_store_team_id="9DYUUE6Y85"' in preset
assert 'application/export_project_only=true' in preset
assert 'include_filter="*.json,*.glb"' in preset
assert 'icons/icon_1024x1024="res://assets/anatovue_icon.png"' in preset
assert 'textures/vram_compression/import_etc2_astc=true' in (root / 'project.godot').read_text()
icon = (root / 'assets/anatovue_icon.png').read_bytes()
assert icon[:8] == b'\x89PNG\r\n\x1a\n'
width, height, depth, colour, *_ = struct.unpack('>IIBBBBB', icon[16:29])
assert (width, height, depth, colour) == (1024, 1024, 8, 2), 'icon must be 1024x1024 opaque RGB PNG'
workflow = (root / '.github/workflows/testflight.yml').read_text()
assert 'workflow_dispatch:' in workflow and "default: '0.1.0'" in workflow
assert 'actions/upload-artifact' not in workflow
assert 'ASC_PRIVATE_KEY' in workflow and 'if: always()' in workflow
script = root / 'scripts/ios/set_version.py'
with tempfile.TemporaryDirectory() as tmp:
    shutil.copy(root / 'export_presets.cfg', tmp)
    def run(version, build):
        env = os.environ.copy()
        env.update(APP_VERSION=version, BUILD_NUMBER=build)
        return subprocess.run(['python3', str(script)], cwd=tmp, env=env,
                              capture_output=True, text=True)
    assert run('0.1.0', '1730000000').returncode == 0
    assert 'application/version="1730000000"' in (Path(tmp) / 'export_presets.cfg').read_text()
    assert run('1.2.3', '1730000001').returncode == 0
    before = (Path(tmp) / 'export_presets.cfg').read_text()
    for version, build in [('0.1', '1'), ('0.01.0', '1'), ('0.1.0;evil', '1'),
                           ('0.1.0', '0'), ('0.1.0', '1.2')]:
        assert run(version, build).returncode != 0, (version, build)
        assert (Path(tmp) / 'export_presets.cfg').read_text() == before
selector = root / 'scripts/ios/select_credentials.py'
standard_keys = ('APP_STORE_CONNECT_KEY_ID', 'APP_STORE_CONNECT_ISSUER_ID', 'APP_STORE_CONNECT_PRIVATE_KEY')
short_keys = ('ASC_KEY_ID', 'ASC_ISSUER_ID', 'ASC_PRIVATE_KEY')
for key in standard_keys + short_keys:
    assert f'secrets.{key}' in workflow
assert "steps.credentials.outputs.set == 'standard'" in workflow
with tempfile.TemporaryDirectory() as tmp:
    output = Path(tmp) / 'output'
    def select(values):
        output.write_text('')
        env = {k: v for k, v in os.environ.items() if k not in standard_keys + short_keys}
        env.update(values, GITHUB_OUTPUT=str(output))
        proc = subprocess.run(['python3', str(selector)], env=env, capture_output=True, text=True)
        # Neither logs nor the step output may contain credential values.
        for value in values.values():
            assert value not in proc.stdout + proc.stderr + output.read_text()
        return proc.returncode, output.read_text()
    standard = {key: f'standard-test-{i}-private' for i, key in enumerate(standard_keys)}
    short = {key: f'short-test-{i}-private' for i, key in enumerate(short_keys)}
    assert select(standard) == (0, 'set=standard\n')
    assert select(short) == (0, 'set=short\n')
    assert select(standard | short) == (0, 'set=standard\n')
    assert select({standard_keys[0]: 'partial-standard-private'} | short) == (0, 'set=short\n')
    assert select({standard_keys[0]: 'partial-standard-private', short_keys[1]: 'partial-short-private'})[0] != 0
    assert select({})[0] != 0
print('PASS: iOS preset, icon, workflow, version validation, and secret selection')
