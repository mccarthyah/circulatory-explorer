# AnatoVue iOS / TestFlight workflow

This is an initial upload pipeline, not a verified App Store submission. It
builds the Godot 4.7.2 iOS project with Xcode 27.1 on GitHub's Apple Silicon
`xcode-27` runner and uploads it to App Store Connect. The workflow explicitly
selects `/Applications/Xcode_27.1.app` and checks the version and device SDK
before building. GitHub updates runner images; if that Xcode minor version is
removed, update the pinned path and check together after validating the new
version. The runner uses macOS 27 and availability or billing may depend on
the repository's GitHub Actions plan and runner quota. Uploading does not automatically make a build available:
Apple must process it, and TestFlight tester setup/review may still be needed.
The app includes a touch-oriented layout and navigation for iPhone and iPad.
Real-device display, safe-area and gesture behavior still need testing.

Changes to the workflow run an **unsigned** device build automatically. Before
a TestFlight upload, run `archive-check` with manual signing on the intended
branch to validate the signed archive on the new toolchain without uploading.
Only `testflight` mode uploads. These checks do not replace testing on a device.

## Apple account setup

1. If the `.p8` key was shared outside your secret manager (including chat),
   revoke it in App Store Connect and create a replacement. Never commit it or
   paste it into issues, logs or chat. Prefer the minimum role Apple allows for
   the chosen automatic signing and upload process; automatic provisioning/cloud
   signing may require an Admin team API key. Your account must permit Xcode
   cloud-managed signing and profile creation. If not, the signing step can fail
   and a manual certificate/profile setup or account configuration is needed.
2. Finish registering the **explicit** App ID
   `top.velocedigital.anatovue` under Apple Developer team `9DYUUE6Y85`.
   The confirmation screenshot shows the Register button, not proof that it
   was clicked. The App ID description is just a label; the bundle ID must match.
3. Create the iOS app record named **AnatoVue** in App Store Connect using that
   same bundle ID. Accept any outstanding Apple agreements and configure the
   app's required metadata. Bundle IDs cannot be changed after app creation.
4. In the **same repository** (`mccarthyah/circulatory-explorer`), open
   **Settings → Secrets and variables → Actions** and configure one complete
   set of repository secrets. The names from your earlier setup are supported:

   | Secret | Value |
   | --- | --- |
   | `APP_STORE_CONNECT_KEY_ID` | Key ID of the replacement App Store Connect **team** API key |
   | `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID from App Store Connect → Users and Access → Integrations → App Store Connect API |
   | `APP_STORE_CONNECT_PRIVATE_KEY` | Full, unencoded contents of that same replacement `.p8` file, including BEGIN/END lines |

   Alternatively, the earlier workflow names `ASC_KEY_ID`, `ASC_ISSUER_ID`, and
   `ASC_PRIVATE_KEY` are supported as a complete set. Do not mix names between
   sets. If both sets are complete, `APP_STORE_CONNECT_*` takes precedence;
   remove or update a stale set rather than assuming the other will be used.
   The selector only checks presence, not whether the secrets belong together,
   are current or have sufficient Apple permissions. Secrets from a different
   repository are not automatically available here (unless shared by an
   organization with access to this repository).

   The API key is **not** a signing certificate. The workflow pins the team ID
   above; it does not use an `APPLE_TEAM_ID` secret.

## Manual signing with an existing certificate

For the **manual** signing option, also add these repository secrets:

| Secret | Value |
| --- | --- |
| `IOS_CERTIFICATE_PASSWORD` | The password used to export the `.p12` (not an Apple ID password). |
| `IOS_DISTRIBUTION_CERTIFICATE_BASE64` | Base64 of the complete `.p12` file, containing an Apple Distribution certificate **and its private key**. |
| `IOS_PROVISIONING_PROFILE_BASE64` | Base64 of the `.mobileprovision` file for an App Store Connect distribution profile. |

A certificate from another app can be reused only if it is valid, belongs to
team `9DYUUE6Y85`, and the AnatoVue profile was generated with that exact
certificate. The profile must be an unexpired App Store Connect profile for
`top.velocedigital.anatovue` (not a development, Ad Hoc or enterprise profile).
You must know the `.p12` export password. The workflow checks these relationships
and imports the signing identity into a temporary runner keychain. Xcode/Apple
perform the definitive signature and entitlement validation. Do not revoke an
existing certificate without considering other apps that depend on it.

**On Windows**, in PowerShell, use these commands one at a time. Replace each
example path with the actual file path; paste each clipboard value into the
matching GitHub secret, then clear the clipboard. Do not paste it into chat.

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes('C:\path\to\certificate.p12')) | Set-Clipboard
# Paste into IOS_DISTRIBUTION_CERTIFICATE_BASE64 in GitHub, then:
Set-Clipboard -Value ''
[Convert]::ToBase64String([IO.File]::ReadAllBytes('C:\path\to\AnatoVue.mobileprovision')) | Set-Clipboard
# Paste into IOS_PROVISIONING_PROFILE_BASE64 in GitHub, then:
Set-Clipboard -Value ''
```

**On macOS**, replace each example path and paste the clipboard into the
matching GitHub secret:

```bash
base64 < /path/to/certificate.p12 | tr -d '\n' | pbcopy
# Paste into IOS_DISTRIBUTION_CERTIFICATE_BASE64, then clear the clipboard:
printf '' | pbcopy
base64 < /path/to/AnatoVue.mobileprovision | tr -d '\n' | pbcopy
# Paste into IOS_PROVISIONING_PROFILE_BASE64, then clear the clipboard:
printf '' | pbcopy
```

Add the `.p12` password separately to `IOS_CERTIFICATE_PASSWORD` in GitHub.
Never commit or share the `.p12`, private key, `.p8`, password or Base64 values.
GitHub repository secrets are limited to 48 KB each; if a file's Base64 exceeds
that limit, use an appropriate secure external secret mechanism instead.

Alternatively, choose **automatic** signing to use Apple's cloud-managed
signing where account permissions allow; in that mode the three manual signing
secrets are not used. The App Store Connect API key secrets are required in
both modes. Neither signed upload path has been verified against this account.

## Run

GitHub displays a manually dispatched workflow only when its workflow file is
present on the repository's **default branch**. This implementation is on the
working branch until merged; after it reaches the default branch, choose
**Actions → AnatoVue - Build and Upload to TestFlight → Run workflow**, select the desired ref,
enter the version (initial default **0.1.0**) and choose:

- **validate**: generate an Xcode project and compile an **unsigned** iOS device
  build, without Apple credentials or an upload. Useful for checking the pipeline.
- **testflight**: sign/archive and upload to App Store Connect. Select
  **manual** (default) to use the three manual signing secrets above, or
  **automatic** for cloud signing.

Pushes touching the workflow, Godot settings, iOS version script, icon or export preset also run
an **unsigned validation** only. They never upload. Changes to other app files
are not automatically validated by this iOS job.

Marketing versions must be three non-negative decimal integers without leading
zeros, e.g. `0.1.0` or `0.2.0`; Apple may impose additional rules on released
versions. Each execution uses the Unix timestamp in seconds as its numeric build
number (`CFBundleVersion`), generated after the upload concurrency lock is
acquired for TestFlight runs. This makes consecutive runs and old-run reruns increase without
committing a counter. Builds from another pipeline or machine, or a clock moving
backwards, could collide or be larger; coordinate other uploaders. GitHub may
replace a pending run when another is queued, but does not cancel the active run.

The workflow does not publish GitHub artifacts or create releases. The archive,
API key, decoded signing files, installed profile copies and temporary signing
keychain are deleted from the runner even on failure (the GitHub-hosted runner is also discarded). GitHub retains normal
workflow logs according to repository policy, and Apple retains uploaded builds
in App Store Connect. No repository secrets or signing material are included in
the application. Builds run on GitHub-hosted macOS minutes, subject to account
availability, costs and limits.

The icon is `assets/anatovue_icon.png`, an opaque 1024 × 1024 generated image;
Godot creates the required iOS icon sizes. `export_presets.cfg` supplies the
identifier and icon; the workflow sets version values only in its temporary
checkout. Raw GLB and JSON data are included for the app's runtime loaders.
Review the in-app and `ATTRIBUTION.txt` licence notices and the app's privacy
manifest before distributing. Apple acceptance and operation on a physical
device cannot be established by an unsigned CI build.
