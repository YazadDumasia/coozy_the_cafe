# Security engineering rules

- Treat all external input and persisted client data as untrusted.
- Enforce authorization at the server; client-side checks are presentation only.
- Never bypass TLS validation or weaken security controls to make a build pass.
- Never place server secrets in Flutter assets, source, logs or Flutter Web bundles.
- Validate deep links, redirects, WebView navigation and native channel arguments at every trust boundary.
- Preserve user changes and existing architecture; make minimal, reviewable patches.
- Do not claim a vulnerability is fixed until the original attack path has been retested.
- Do not claim tests, scans or builds passed unless they were executed.
- Mark uninspected areas as NOT ASSESSED, never PASS.
- Do not perform destructive production tests, deploy, rotate credentials or change production policies without explicit authorization.
