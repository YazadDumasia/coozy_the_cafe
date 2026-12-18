# Android security reference

Review `AndroidManifest.xml`, Gradle release variants, network security configuration, exported components, permissions, deep links, providers, PendingIntents, WebViews and native channel handlers.

Key checks:
- Release builds are not debuggable.
- Signing credentials are not committed or hardcoded.
- Exported components are intentional and protected.
- Native handlers validate arguments independently of Dart.
- File paths are canonicalized and constrained to intended directories.
- PendingIntent mutability is intentional.
- Backup/data-extraction rules match the sensitivity of stored data.
- Cleartext traffic is disabled unless a documented exception exists.
- WebView bridges and navigation are restricted.
