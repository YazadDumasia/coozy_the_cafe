import 'pbkdf2_platform_helper_io.dart'
    if (dart.library.js_interop) 'pbkdf2_platform_helper_web.dart'
    as impl;

import 'dart:typed_data';

/// Derives a PBKDF2-HMAC-SHA256 key without blocking the main UI thread.
///
/// Uses native browser WebCrypto (`crypto.subtle`) on Web and a background
/// isolate (`compute`) on native platforms.
Future<Uint8List> derivePbkdf2HmacSha256Async({
  required List<int> passwordBytes,
  required Uint8List salt,
  required int iterations,
  required int keyLength,
}) {
  return impl.derivePbkdf2HmacSha256AsyncImpl(
    passwordBytes: passwordBytes,
    salt: salt,
    iterations: iterations,
    keyLength: keyLength,
  );
}
