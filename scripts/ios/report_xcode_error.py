#!/usr/bin/env python3
"""Report known Xcode failure categories without echoing raw logs or secrets."""
import sys
from pathlib import Path

text = Path(sys.argv[1]).read_text(encoding='utf-8', errors='replace').lower()
checks = [
    (('no profile for team',), 'Xcode still cannot find the requested provisioning profile.'),
    (('no profiles for',), 'Xcode cannot find a provisioning profile for the app.'),
    (('profile', 'does not include the selected signing certificate'), 'The profile does not include the signing certificate Xcode selected.'),
    (('profile', "doesn't include the selected signing certificate"), 'The profile does not include the signing certificate Xcode selected.'),
    (('no signing certificate',), 'Xcode cannot find a valid signing certificate and private key.'),
    (('authentication', 'failed'), 'Xcode could not authenticate with App Store Connect.'),
    (('authentication', 'error'), 'Xcode reported an App Store Connect authentication error.'),
    (('cloud signing permission',), 'Apple denied access to cloud-managed signing.'),
    (('permission', 'provisioning'), 'Apple denied a provisioning request; check the API key permissions.'),
    (('cannot communicate with apple',), 'Xcode could not communicate with Apple.'),
    (('is not registered',), 'Apple reports that an identifier or device is not registered.'),
]
for fragments, message in checks:
    if all(fragment in text for fragment in fragments):
        print('::error::' + message)
        break
else:
    print('::error::Xcode archive failed. Open the archive step in GitHub Actions for the exact error; do not share secrets.')
