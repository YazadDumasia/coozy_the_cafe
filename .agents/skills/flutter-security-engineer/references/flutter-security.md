# Flutter, Dart, and Desktop security reference

## High-signal search ideas

Use `rg -n` (or `grep -rnE --include='*.dart'`) across `lib` and `packages`:

```bash
rg -n "MethodChannel|EventChannel|app_links|getInitialLink|uriLinkStream|GoRoute|onGenerateRoute" lib packages
rg -n "badCertificateCallback|HttpOverrides|SecurityContext|http://|LogInterceptor|Authorization" lib packages
rg -n "SharedPreferences|Hive\.openBox|FlutterSecureStorage|openDatabase|customSelect|customStatement|rawQuery|apiKey|secret|BEGIN PRIVATE KEY" lib packages
rg -n "loadRequest|loadHtmlString|JavaScriptMode|addJavaScriptChannel|evaluateJavascript|launchUrl|OpenFile|FilePicker" lib packages
rg -n "Random\(|Encrypter|AES|IV\.|Key\.from|md5|sha1|ECB|authenticate\(" lib packages
rg -n "MarionetteBinding|kDebugMode|assert\(|faker" lib packages
```

Search results are leads, not findings. Trace actual call paths and release reachability.

## Secure implementation principles

- Keep authorization, pricing, void/refund limits, and role enforcement on trusted servers.
- Use platform-backed secure storage (`FlutterSecureStorage` with explicit Android/iOS security options) for sensitive tokens rather than `SharedPreferences` or plaintext SQLite/Drift tables.
- Encrypt or minimize PII at rest in Drift/SQLite; parameterize any `customSelect`, `customStatement`, or `rawQuery` calls instead of interpolating untrusted strings.
- Use TLS with normal certificate verification; reject unconditional `badCertificateCallback` overrides.
- Avoid sensitive data (tokens, passwords, PII, full request headers) in URLs, logs, analytics, or crash reports.
- Validate deep links, QR/barcode (`mobile_scanner`) payloads, and external navigation (`launchUrl`) against explicit scheme/host allowlists before navigating or mutating state.
- Canonicalize and restrict paths from `file_picker`, `desktop_drop`, or archives before reading, writing, or launching with `open_filex`; sanitize ESC/POS or thermal printer commands against control-sequence injection.
- Use `Random.secure()` and authenticated encryption (AES-GCM / ChaCha20-Poly1305) with unique random IVs/nonces—never `Random()`, ECB mode, or static IVs/keys in `package:encrypt`.
- Gate debug bindings (`MarionetteBinding`) and test helpers behind `kDebugMode` (or `assert`) so release builds never expose VM/automation services.
- Treat `MethodChannel`, desktop (`linux`/`macos`/`windows`) IPC, and native plugin inputs as untrusted.
