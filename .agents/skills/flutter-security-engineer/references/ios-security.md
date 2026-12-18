# iOS security reference

Review Info.plist, entitlements, AppDelegate/SceneDelegate, URL handling, Universal Links, Keychain, App Groups, file protection, pasteboard, WebKit and ATS.

Key checks:
- ATS is not broadly disabled without a justified exception.
- URL schemes and universal-link parameters are validated.
- Keychain accessibility matches the threat model.
- Sensitive data is not written to logs or shared containers unnecessarily.
- Entitlements and permissions follow least privilege.
- WebKit bridges expose minimal privileged functionality.
- Sensitive app-switcher snapshots are considered where appropriate.
