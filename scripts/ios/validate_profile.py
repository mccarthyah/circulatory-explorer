#!/usr/bin/env python3
"""Sanity-check a decoded App Store profile against the selected certificate.

The Xcode signing step is responsible for cryptographic validation. This check
only catches obvious configuration mismatches before the lengthy build.
"""
from datetime import datetime, timezone
import os
from pathlib import Path
import plistlib
import sys
import uuid

root = Path(os.environ['WORK_DIR'])
try:
    with (root / 'profile.plist').open('rb') as f:
        profile = plistlib.load(f)
    cert = (root / 'certificate.der').read_bytes()
    entitlement = profile['Entitlements']
    # Only publish safe, coarse metadata, not profile contents or identifiers.
    platforms = profile.get('Platform', [])
    if not isinstance(platforms, list):
        raise ValueError('The profile platform metadata is invalid.')
    platform_label = ', '.join(x for x in ('iOS', 'OSX', 'tvOS', 'xrOS') if x in platforms) or 'unknown'
    print(f'::notice::Provisioning profile platform: {platform_label}.')
    beta = entitlement.get('beta-reports-active')
    print(f"::notice::App Store beta entitlement: {'present' if beta is True else 'not present'}.")
    team = os.environ['TEAM_ID']
    bundle = os.environ['BUNDLE_ID']
    profile_uuid = str(uuid.UUID(profile['UUID'])).upper()
    profile_name = profile['Name']
    if not isinstance(profile_name, str) or not profile_name.strip() or any(ord(c) < 32 or ord(c) == 127 for c in profile_name):
        raise ValueError('The profile name is missing or invalid.')
    expires = profile['ExpirationDate']
    if expires.tzinfo is None:
        expires = expires.replace(tzinfo=timezone.utc)
    if expires <= datetime.now(timezone.utc):
        raise ValueError('The provisioning profile has expired.')
    if team not in profile['TeamIdentifier'] or entitlement.get('application-identifier') != f'{team}.{bundle}':
        raise ValueError('The profile is not for the configured team and explicit AnatoVue bundle ID.')
    if entitlement.get('get-task-allow', False) or 'ProvisionedDevices' in profile or profile.get('ProvisionsAllDevices', False):
        raise ValueError('Use an App Store Connect distribution profile, not a development, Ad Hoc or enterprise profile.')
    if not cert or cert not in profile['DeveloperCertificates']:
        raise ValueError('The profile does not include the certificate from the supplied .p12.')
except (KeyError, ValueError, TypeError, OSError, plistlib.InvalidFileException) as e:
    sys.exit(f'::error::Manual signing profile check failed: {e}')
(root / 'profile-uuid.txt').write_text(profile_uuid, encoding='utf-8')
(root / 'profile-name.txt').write_text(profile_name, encoding='utf-8')
with open(os.environ['GITHUB_ENV'], 'a', encoding='utf-8') as output:
    output.write(f'PROFILE_UUID={profile_uuid}\n')
print('Profile matches the configured team, bundle and distribution certificate.')
