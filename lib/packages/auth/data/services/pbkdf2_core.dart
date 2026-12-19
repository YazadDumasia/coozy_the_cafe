import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Pure-Dart RFC 2898 PBKDF2-HMAC-SHA256 implementation shared across sync
/// helpers, background isolates, and insecure-HTTP web fallback.
Uint8List derivePbkdf2HmacSha256Sync({
  required List<int> passwordBytes,
  required Uint8List salt,
  required int iterations,
  required int keyLength,
}) {
  const hashLen = 32;
  final blockCount = (keyLength + hashLen - 1) ~/ hashLen;
  final output = Uint8List(blockCount * hashLen);
  final hmac = Hmac(sha256, passwordBytes);

  for (var blockIndex = 1; blockIndex <= blockCount; blockIndex++) {
    final blockInput = Uint8List(salt.length + 4)
      ..setAll(0, salt)
      ..[salt.length] = (blockIndex >> 24) & 0xff
      ..[salt.length + 1] = (blockIndex >> 16) & 0xff
      ..[salt.length + 2] = (blockIndex >> 8) & 0xff
      ..[salt.length + 3] = blockIndex & 0xff;

    var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
    final t = Uint8List.fromList(u);

    for (var iter = 1; iter < iterations; iter++) {
      u = Uint8List.fromList(hmac.convert(u).bytes);
      for (var j = 0; j < hashLen; j++) {
        t[j] ^= u[j];
      }
    }

    output.setRange((blockIndex - 1) * hashLen, blockIndex * hashLen, t);
  }

  return Uint8List.sublistView(output, 0, keyLength);
}
