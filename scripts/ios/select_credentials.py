#!/usr/bin/env python3
"""Select one complete App Store Connect secret set, without printing values."""
import os
import sys

sets = (
    ('standard', ('APP_STORE_CONNECT_KEY_ID', 'APP_STORE_CONNECT_ISSUER_ID', 'APP_STORE_CONNECT_PRIVATE_KEY')),
    ('short', ('ASC_KEY_ID', 'ASC_ISSUER_ID', 'ASC_PRIVATE_KEY')),
)
for name, keys in sets:
    if all(os.environ.get(key) for key in keys):
        with open(os.environ['GITHUB_OUTPUT'], 'a', encoding='utf-8') as output:
            output.write(f'set={name}\n')
        print(f'Using the {name} App Store Connect secret set.')
        break
else:
    sys.exit('::error::Configure one complete set: APP_STORE_CONNECT_KEY_ID, '
             'APP_STORE_CONNECT_ISSUER_ID, APP_STORE_CONNECT_PRIVATE_KEY; or '
             'ASC_KEY_ID, ASC_ISSUER_ID, ASC_PRIVATE_KEY. Do not mix sets.')
