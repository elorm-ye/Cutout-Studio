# Android downloads, in-app updates and permanent signing

The [latest GitHub release](https://github.com/elorm-ye/Cutout-Studio/releases/latest) contains:
- `cutout-studio.apk`: universal Android installer.
- `cutout-studio.apk.sha256`: SHA-256 checksum for the APK.
- `update.json`: signed release version, Android build number, APK size, checksum and certificate fingerprint (permanent-key releases only).

## Updating from Cutout Studio

Open **Settings → App updates** to check for a new version. Optional automatic checks run only when opening or resuming the app, at most once per 24 hours. They're off by default to preserve the offline-first workflow. No photo, mask, poster or project data is sent to GitHub. A failed or offline check never blocks editing.

A compatible release shows its size and notes, downloads only when you tap Download, and verifies the SHA-256 checksum. Android independently checks APK package identity, version code/name and installed signing certificate; Android's normal package installer requires your confirmation. Android may ask you to allow installation from Cutout Studio. You can disable that permission later. Newer compatible releases install over the existing app; they retain saved editable projects.

**Earlier preview APKs used different runner-only signing keys.** A different signing certificate cannot safely replace an existing install. Do not uninstall or clear app storage to update. Android backup is disabled and gallery exports cannot recreate editable poster layers. Preserve your work and plan an editable project migration before transitioning to the first permanently signed build.

## Configure permanent owner signing before publication

Use an existing Android release key if available, or generate a dedicated Cutout Studio key on a trusted owner-controlled computer and back it up securely. No private key belongs in source control. Under repository Settings → Secrets and variables → Actions → Secrets add all four:

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded private release keystore file |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Signing key alias |
| `ANDROID_KEY_PASSWORD` | Key password |

Also set the repository **variable** `ANDROID_SIGNING_CERT_SHA256` to the lowercase, colon-free, 64-character SHA-256 certificate fingerprint of that key (shown by keytool or apksigner). Never share private keys/passwords in chat or commit them.

CI runs Flutter analysis and tests, builds a release-mode APK, verifies its signature and ONNX Runtime class packaging, exercises three sequential model inferences and the in-app update entry point on an Android emulator. PR or unconfigured main builds use runner-only keys strictly for CI verification; they can never publish. An incomplete configured key or a certificate mismatch fails the build. Permanent-signed main builds must pass every check; CI verifies monotonically increasing Android version codes and continuity with the previous signed update manifest before publishing. The temporary signing file is removed after the build.

Once the permanent signer and migration plan are ready, an approved successful main build or manually dispatched main workflow can publish the verified APK, checksum and manifest. The previous release is retained. The README button continues to point to the latest published APK.

See [Flutter Android release signing](https://docs.flutter.dev/deployment/android#sign-the-app).
