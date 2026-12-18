# Flutter Web security reference

## Deployment review

Inspect `web/index.html` and the actual hosting/CDN/reverse-proxy configuration, not only Flutter source. Verify HTTPS, HSTS, CSP, MIME handling (`X-Content-Type-Options`), `Referrer-Policy`, framing policy (`frame-ancestors`), CORS, and cache headers.

## Browser trust model

- Anything shipped to the browser is public, including compiled Dart/WASM, `--dart-define` values, assets, and source maps.
- `localStorage`, `sessionStorage`, IndexedDB, and OPFS (including Drift/SQLite web databases) are readable by same-origin JavaScript and browser DevTools—avoid storing long-lived secrets there, and clear sensitive local caches on logout or operator switch on shared POS terminals.
- `HttpOnly` cookies are not readable by JavaScript; configure `Secure` and `SameSite` appropriately and pair cookie-authenticated endpoints with CSRF defenses.
- CORS controls browser cross-origin reads; it is not a general CSRF defense.
- Validate `postMessage` sender `origin` and message schema before processing.
- Use OAuth `state`, `nonce`, and PKCE for browser auth flows.
- Avoid injecting untrusted strings into HTML/DOM sinks (`HtmlElementView`, JS interop).
- Keep service-worker (`flutter_service_worker.js`) cache rules from retaining private responses beyond the intended session.

## CSP and WASM rollout

Build a policy based on the app's required scripts, workers, fonts, images, connections, and embedding behavior. Start with `Content-Security-Policy-Report-Only` where practical, inspect violations, then enforce. For Flutter Web WASM builds, evaluate minimal `'wasm-unsafe-eval'` and `COOP`/`COEP` headers only where required by WASM/OPFS threading, and avoid blanket `'unsafe-eval'`/`'unsafe-inline'` allowances.
