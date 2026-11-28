# AnatoVue iOS / TestFlight workflow

This is an initial upload pipeline, not a verified App Store submission. It
builds the Godot 4.7.2 iOS project with Xcode 26.6 on a GitHub-hosted Mac and uploads it to
App Store Connect. Uploading does not automatically make a build available:
Apple must process it, and TestFlight tester setup/review may still be needed.
The current app was designed for mouse/keyboard and controllers; touch navigation
and iPhone/iPad layout still need real-device work and testing.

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
4. In GitHub repository **Settings → Secrets and variables → Actions**, add:

   | Secret | Value |
   | --- | --- |
   | `ASC_KEY_ID` | Key ID of the replacement App Store Connect **team** API key |
   | `ASC_ISSUER_ID` | Issuer ID from App Store Connect → Users and Access → Integrations → App Store Connect API |
   | `ASC_PRIVATE_KEY` | Full contents of the replacement `.p8` file, including BEGIN/END lines |

   The API key is **not** a signing certificate. Xcode authenticates with it to
   obtain provisioning and use Apple's cloud-managed signing; account permissions,
   valid certificates and cloud signing must actually be available. This workflow
   does not import a `.p12` or pre-existing provisioning profile.

## Run

GitHub displays a manually dispatched workflow only when its workflow file is
present on the repository's **default branch**. This implementation is on the
working branch until merged; after it reaches the default branch, choose
**Actions → AnatoVue iOS / TestFlight → Run workflow**, select the desired ref,
enter the version (initial default **0.1.0**) and choose:

- **validate**: generate an Xcode project and compile an **unsigned** iOS device
  build, without Apple credentials or an upload. Useful for checking the pipeline.
- **testflight**: automatically sign/archive and upload to App Store Connect.

Pushes touching the workflow, Godot settings, iOS version script, icon or export preset also run
an **unsigned validation** only. They never upload. Changes to other app files
are not automatically validated by this iOS job.

Marketing versions must be three non-negative decimal integers without leading
zeros, e.g. `0.1.0` or `0.2.0`; Apple may impose additional rules on released
versions. Each execution uses the Unix timestamp in seconds as its numeric build
number (`CFBundleVersion`), generated after the workflow's concurrency lock is
acquired. This makes consecutive runs and old-run reruns increase without
committing a counter. Builds from another pipeline or machine, or a clock moving
backwards, could collide or be larger; coordinate other uploaders. GitHub may
replace a pending run when another is queued, but does not cancel the active run.

The workflow does not publish GitHub artifacts or create releases. The archive,
API key and temporary signing keychain are deleted from the runner even on
failure (the GitHub-hosted runner is also discarded). GitHub retains normal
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
