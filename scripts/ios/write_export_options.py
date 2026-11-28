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
    options['provisioningProfiles'] = {os.environ['BUNDLE_ID']: os.environ['PROFILE_UUID']}
with (Path(os.environ['WORK_DIR']) / 'UploadOptions.plist').open('wb') as out:
    plistlib.dump(options, out)
