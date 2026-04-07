---
name: swift-release
description: >
  Generate a complete GitHub Actions release workflow and Makefile targets for macOS Swift/SwiftUI
  apps that use xcodegen. Produces signed, notarized universal binaries (arm64 + x86_64) packaged
  as DMG and/or ZIP, with automatic GitHub Releases on version tags. Supports both App Store Connect
  API key and Apple ID notarization methods. MUST use this skill whenever the user mentions ANY of:
  creating a GitHub Actions release workflow for a macOS/Swift/SwiftUI app, setting up CI/CD for a
  macOS app, automating macOS builds, creating a release pipeline, code signing in GitHub Actions,
  notarizing a macOS app in CI, creating a DMG or ZIP in a workflow, "set up releases", "automate
  my builds", "create a GitHub action for my app", or "release workflow". Also trigger when you
  detect a project.yml (xcodegen) in a macOS project and the user asks about releases, deployment,
  distribution, or CI/CD. Do NOT trigger for: iOS/TestFlight distribution, non-macOS platforms,
  Electron/Tauri/Wails apps, Swift Package Manager CLI tools, Fastlane setups, Mac App Store
  distribution, or projects without xcodegen.
---

# Swift Release Workflow Generator

This skill generates two things for xcodegen-based macOS SwiftUI projects:
1. A **GitHub Actions workflow** (`.github/workflows/release.yml`) that builds, signs, notarizes, and publishes a release when a version tag is pushed
2. **Makefile targets** for the build pipeline steps (`release`, `sign`, `dmg`/`archive`, `notarize`)

## Before You Start

Read the project to understand its structure. You need these details:

1. **Project name** — from `project.yml` (`name:` field)
2. **Scheme name** — usually the same as the project name; check `project.yml` targets
3. **Entitlements path** — look for a `.entitlements` file (check `CODE_SIGN_ENTITLEMENTS` in `project.yml`)
4. **Distribution format** — ask the user: DMG, ZIP, or both?
5. **Notarization method** — ask the user: App Store Connect API key (recommended, uses a `.p8` key) or Apple ID with app-specific password?

If `project.yml` doesn't exist, this skill doesn't apply — it's only for xcodegen-based projects.

## Step 1: Gather Project Info

Read `project.yml` to extract:
- `PROJECT_NAME`: the `name` field
- `SCHEME`: the main app target name
- `ENTITLEMENTS`: the path to the `.entitlements` file from `CODE_SIGN_ENTITLEMENTS`
- `DEPLOYMENT_TARGET`: the macOS deployment target

Then ask the user two questions:
1. **Distribution format**: DMG (with drag-to-Applications), ZIP, or both?
2. **Notarization method**: App Store Connect API key (`.p8` file — newer, recommended) or Apple ID + app-specific password?

## Step 2: Generate Makefile Targets

Check if a `Makefile` already exists. If so, add only the missing targets. If not, create one.

Read `references/makefile-targets.mk` for the full template. The key targets are:

| Target | Purpose |
|--------|---------|
| `setup` | Install xcodegen if needed, run `xcodegen generate` |
| `build` | Debug build with no code signing |
| `test` | Run unit tests |
| `release` | Release build, universal binary (arm64 + x86_64) |
| `sign` | Code sign with Developer ID + hardened runtime |
| `dmg` | Create a DMG with drag-to-Applications symlink |
| `archive` | Create a ZIP archive |
| `notarize` | Submit to Apple notarization and staple |

All targets should use variables at the top of the Makefile (`PROJECT_NAME`, `SCHEME`, `BUILD_DIR`, etc.) so they're easy to customize.

Include only the distribution targets the user asked for (DMG, ZIP, or both).

For the notarization target, include both methods as comments and activate the one the user chose. This way they can switch later without rewriting.

## Step 3: Generate the GitHub Actions Workflow

Read `references/workflow-template.yml` for the full template structure.

The workflow has two jobs:

### Job 1: `test`
- Runs on `macos-15`
- Selects Xcode 16
- Runs `make test`

### Job 2: `release` (depends on `test`)
Steps:
1. Checkout with `fetch-depth: 0`
2. Select Xcode 16
3. Run `make setup`
4. Import the code signing certificate from a base64-encoded P12 secret
5. Detect the signing identity from the keychain
6. Build universal release binary (`make release`)
7. Sign the app (`make sign`)
8. Package — DMG and/or ZIP depending on user preference
9. Notarize — method depends on user preference
10. Publish GitHub Release with `softprops/action-gh-release@v2`
11. Clean up signing artifacts (keychain, temp keys) in an `if: always()` step

### Notarization Variants

**App Store Connect API Key** (recommended):
- Secrets needed: `APPSTORE_API_KEY_P8_BASE64`, `APPSTORE_API_KEY_ID`, `APPSTORE_API_ISSUER_ID`
- Decodes the `.p8` key from base64 into a temp file
- Uses `xcrun notarytool submit --key --key-id --issuer --wait`

**Apple ID + App-Specific Password**:
- Secrets needed: `APPLE_ID`, `APPLE_APP_SPECIFIC_PASSWORD`, `APPLE_TEAM_ID`
- Uses `xcrun notarytool submit --apple-id --password --team-id --wait`

### Important Security Details

The certificate import step creates a temporary keychain with a random password, imports the P12 certificate, and grants `codesign` access. The cleanup step always runs (even on failure) to delete the keychain and any temp key files. Never log secrets or key contents.

## Step 4: Tell the User What Secrets to Configure

After generating the files, tell the user exactly which GitHub repository secrets they need to set up. The list depends on their notarization choice.

**Always required:**
| Secret | Description | How to get it |
|--------|-------------|---------------|
| `DEVELOPER_ID_CERTIFICATE_P12` | Base64-encoded Developer ID Application certificate | Export from Keychain Access as .p12, then `base64 -i cert.p12` |
| `DEVELOPER_ID_CERTIFICATE_PASSWORD` | Password used when exporting the .p12 | The password you set during export |

**If using App Store Connect API Key:**
| Secret | Description | How to get it |
|--------|-------------|---------------|
| `APPSTORE_API_KEY_P8_BASE64` | Base64-encoded App Store Connect API key | Download `.p8` from App Store Connect > Users and Access > Integrations > Keys, then `base64 -i AuthKey_XXXXXXXX.p8` |
| `APPSTORE_API_KEY_ID` | The Key ID shown in App Store Connect | Visible in the Keys list |
| `APPSTORE_API_ISSUER_ID` | The Issuer ID shown at the top of the Keys page | Visible above the Keys list |

**If using Apple ID:**
| Secret | Description | How to get it |
|--------|-------------|---------------|
| `APPLE_ID` | Your Apple ID email | Your Apple developer account email |
| `APPLE_APP_SPECIFIC_PASSWORD` | App-specific password for notarization | Generate at appleid.apple.com > Sign-In and Security > App-Specific Passwords |
| `APPLE_TEAM_ID` | Your Apple Developer Team ID | Visible in Apple Developer portal > Membership |

## Step 5: Explain the Release Process

Tell the user how to trigger a release:

```bash
git tag v1.0.0
git push origin v1.0.0
```

The workflow triggers on any tag matching `v*`. The tag name is used in the release artifact filename (e.g., `MyApp-v1.0.0-universal.dmg`).

## Notes

- The workflow builds a universal binary (arm64 + x86_64) so it runs natively on both Intel and Apple Silicon Macs
- `CODE_SIGNING_ALLOWED=NO` is used during the xcodebuild step because signing happens as a separate `codesign` step with the Developer ID certificate — this gives more control and better error messages
- The `FORCE_JAVASCRIPT_ACTIONS_TO_NODE24` env var is needed for compatibility with newer GitHub Actions runners
- Always use `softprops/action-gh-release@v2` (not v1) for the release step
- The DMG target creates a staging folder with the .app and an Applications symlink for drag-to-install UX
