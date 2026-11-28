#!/usr/bin/env python3
"""Decode manual-signing files in a private runner directory (never print them)."""
import base64
import binascii
import os
from pathlib import Path
import sys

secrets = {'IOS_DISTRIBUTION_CERTIFICATE_BASE64': 'signing.p12',
           'IOS_PROVISIONING_PROFILE_BASE64': 'profile.mobileprovision'}
if not os.environ.get('IOS_CERTIFICATE_PASSWORD'):
    sys.exit('::error::Set IOS_CERTIFICATE_PASSWORD to the .p12 export password.')
root = Path(os.environ['WORK_DIR'])
for name, filename in secrets.items():
    encoded = os.environ.get(name, '')
    if not encoded:
        sys.exit(f'::error::Set {name} in GitHub Actions secrets.')
    try:
        data = base64.b64decode(''.join(encoded.split()), validate=True)
    except (binascii.Error, ValueError):
        sys.exit(f'::error::{name} must contain Base64-encoded file contents.')
    if not data:
        sys.exit(f'::error::{name} decoded to an empty file.')
    path = root / filename
    # Avoid an overly permissive default even outside the workflow's umask.
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, 'wb') as f:
        f.write(data)
print('Manual signing files decoded into the temporary runner directory.')
