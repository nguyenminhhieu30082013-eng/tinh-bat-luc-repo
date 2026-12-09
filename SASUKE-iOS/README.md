# SASUKE iOS

SwiftUI app scaffold for the SASUKE project.

## Current scope
- SASUKE purple/dark visual identity.
- KEY verification through the existing Worker endpoint.
- Read-only package catalog loaded from the repository's `repo.json`.
- Separate CHỨC NĂNG and ANTIBAN catalog views.

This initial version is a read-only catalog and does not apply patches, modify game data, automate gameplay, or bypass anti-cheat systems.

## Build from iPhone
GitHub Actions runs on a hosted macOS runner. Open the repository's **Actions** tab and run **SASUKE iOS Build**. This first workflow compiles for the iOS Simulator to validate the project.

A signed device IPA requires an Apple Distribution certificate and provisioning profile to be configured as GitHub Actions secrets before adding the signing/export stage.
