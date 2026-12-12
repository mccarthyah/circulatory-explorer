#!/usr/bin/env python3
"""Write the Xcode upload options for the chosen signing method."""
import os
from pathlib import Path
import plistlib

signing = os.environ['SIGNING']
if signing not in ('manual', 'automatic'):
    raise SystemExit('::error::Unknown signing method.')
options = dict(method='app-store-connect', destination='upload', signingStyle=signing,
               teamID=os.environ['TEAM_ID'], manageAppVersionAndBuildNumber=False)
if signing == 'manual':
    options['signingCertificate'] = 'Apple Distribution'
    # The runner's Xcode resolves this profile by name rather than UUID.
    # The archive step verifies that the embedded profile has the expected UUID.
    name = (Path(os.environ['WORK_DIR']) / 'profile-name.txt').read_text(encoding='utf-8')
    options['provisioningProfiles'] = {os.environ['BUNDLE_ID']: name}
with (Path(os.environ['WORK_DIR']) / 'UploadOptions.plist').open('wb') as out:
    plistlib.dump(options, out)
