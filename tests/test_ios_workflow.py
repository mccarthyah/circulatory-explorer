#!/usr/bin/env python3
"""Offline checks for the iOS preset and runner-local version stamping."""
import os
import base64
from datetime import datetime, timedelta
import plistlib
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
# The Xcode-major image and explicit version check prevent a silent toolchain
# change if GitHub updates the default Xcode on its rolling runner image.
assert 'runs-on: xcode-27' in workflow
assert 'DEVELOPER_DIR: /Applications/Xcode_27.1.app/Contents/Developer' in workflow
assert "grep -Eq '^Xcode 27\\.1([.][0-9]+)?$'" in workflow
assert 'xcrun --sdk iphoneos --show-sdk-version' in workflow
assert 'Xcode_26.6.app' not in workflow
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
# Manual-signing validation is tested with synthetic files, never real keys.
with tempfile.TemporaryDirectory() as tmp:
    tmpdir = Path(tmp)
    env = os.environ.copy()
    env.update(WORK_DIR=tmp, TEAM_ID='9DYUUE6Y85', BUNDLE_ID='top.velocedigital.anatovue',
               GITHUB_ENV=str(tmpdir / 'env'), IOS_CERTIFICATE_PASSWORD='dummy-password',
               IOS_DISTRIBUTION_CERTIFICATE_BASE64=base64.b64encode(b'fake-p12').decode(),
               IOS_PROVISIONING_PROFILE_BASE64=base64.b64encode(b'fake-profile').decode())
    def run_script(name, e=env):
        return subprocess.run(['python3', str(root / 'scripts/ios' / name)], env=e, capture_output=True, text=True)
    assert run_script('prepare_manual_files.py').returncode == 0
    assert (tmpdir / 'signing.p12').read_bytes() == b'fake-p12'
    assert (tmpdir / 'profile.mobileprovision').read_bytes() == b'fake-profile'
    invalid_env = env | {'IOS_DISTRIBUTION_CERTIFICATE_BASE64': 'not!base64'}
    assert run_script('prepare_manual_files.py', invalid_env).returncode != 0
    (tmpdir / 'certificate.der').write_bytes(b'fake-cert')
    profile = {'Name': 'AnatoVue App Store', 'UUID': '75e6f476-72b8-4812-b1a4-1a3fb1253c97',
               'TeamIdentifier': [env['TEAM_ID']],
               'ExpirationDate': datetime.utcnow() + timedelta(days=1),
               'Entitlements': {'application-identifier': env['TEAM_ID'] + '.' + env['BUNDLE_ID'], 'get-task-allow': False},
               'DeveloperCertificates': [b'fake-cert']}
    def validate(p):
        with (tmpdir / 'profile.plist').open('wb') as f:
            plistlib.dump(p, f)
        return run_script('validate_profile.py')
    result = validate(profile | {'Platform': ['iOS'], 'Entitlements': profile['Entitlements'] | {'beta-reports-active': True}})
    assert result.returncode == 0 and 'platform: iOS' in result.stdout and 'entitlement: present' in result.stdout
    result = validate(profile | {'Platform': ['OSX']})
    assert result.returncode == 0 and 'platform: OSX' in result.stdout and 'entitlement: not present' in result.stdout
    uuid = '75E6F476-72B8-4812-B1A4-1A3FB1253C97'
    assert (tmpdir / 'profile-uuid.txt').read_text() == uuid
    assert (tmpdir / 'profile-name.txt').read_text() == 'AnatoVue App Store'
    assert 'PROFILE_UUID=' + uuid in (tmpdir / 'env').read_text()
    for bad in [profile | {'Name': 'bad\nname'},
                profile | {'TeamIdentifier': ['WRONG']},
                profile | {'DeveloperCertificates': [b'wrong']},
                profile | {'ExpirationDate': datetime.utcnow() - timedelta(days=1)},
                profile | {'ProvisionedDevices': ['test-device']},
                profile | {'Entitlements': {'application-identifier': env['TEAM_ID'] + '.*'}},
                profile | {'Entitlements': profile['Entitlements'] | {'get-task-allow': True}},
                profile | {'UUID': '../bad'}]:
        assert validate(bad).returncode != 0
    opts_env = env | {'SIGNING': 'manual', 'PROFILE_UUID': uuid}
    assert run_script('write_export_options.py', opts_env).returncode == 0
    with (tmpdir / 'UploadOptions.plist').open('rb') as f:
        options = plistlib.load(f)
    assert options['destination'] == 'upload' and options['signingStyle'] == 'manual'
    assert options['provisioningProfiles'] == {env['BUNDLE_ID']: 'AnatoVue App Store'}
    assert run_script('write_export_options.py', env | {'SIGNING': 'automatic'}).returncode == 0
    with (tmpdir / 'UploadOptions.plist').open('rb') as f:
        options = plistlib.load(f)
    assert options['signingStyle'] == 'automatic' and 'provisioningProfiles' not in options
with tempfile.TemporaryDirectory() as tmp:
    log = Path(tmp) / 'archive.log'
    reporter = root / 'scripts/ios/report_xcode_error.py'
    for text, expected in [('error: No profile for team sensitive-team matching sensitive-uuid', 'cannot find the requested provisioning profile'),
                           ('error: No signing certificate sensitive-name', 'cannot find a valid signing certificate'),
                           ('error: unknown sensitive-value', 'Open the archive step')]:
        log.write_text(text)
        result = subprocess.run(['python3', str(reporter), str(log)], capture_output=True, text=True)
        assert result.returncode == 0 and expected in result.stdout
        assert 'sensitive-' not in result.stdout + result.stderr
print('PASS: iOS preset, version, secret selection, and manual signing checks')
