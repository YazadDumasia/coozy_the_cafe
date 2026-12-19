import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

@JS('crypto')
external _WebCrypto? get _webCrypto;

extension type _WebCrypto(JSObject _) implements JSObject {
  external _SubtleCrypto? get subtle;
}

extension type _SubtleCrypto(JSObject _) implements JSObject {
  external JSPromise<JSObject> importKey(
    JSString format,
    JSUint8Array keyData,
    JSString algorithm,
    JSBoolean extractable,
    JSArray<JSString> keyUsages,
  );

  external JSPromise<JSArrayBuffer> deriveBits(
    JSObject algorithm,
    JSObject baseKey,
    JSNumber length,
  );
}

Future<Uint8List> derivePbkdf2HmacSha256AsyncImpl({
  required List<int> passwordBytes,
  required Uint8List salt,
  required int iterations,
  required int keyLength,
}) async {
  final subtle = _webCrypto?.subtle;
  if (subtle != null) {
    try {
      final keyBytes = Uint8List.fromList(passwordBytes).toJS;
      final baseKey = await subtle
          .importKey(
            'raw'.toJS,
            keyBytes,
            'PBKDF2'.toJS,
            false.toJS,
            <JSString>['deriveBits'.toJS].toJS,
          )
          .toDart;

      final algorithm = JSObject();
      algorithm['name'] = 'PBKDF2'.toJS;
      algorithm['salt'] = Uint8List.fromList(salt).toJS;
      algorithm['iterations'] = iterations.toJS;
      algorithm['hash'] = 'SHA-256'.toJS;

      final derivedBuffer = await subtle
          .deriveBits(algorithm, baseKey, (keyLength * 8).toJS)
          .toDart;
      return derivedBuffer.toDart.asUint8List();
    } catch (_) {
      // Fall back to chunked pure-Dart PBKDF2 on environments where WebCrypto
      // is restricted (e.g. non-localhost insecure HTTP contexts).
    }
  }

  return _deriveChunkedPureDart(
    passwordBytes: passwordBytes,
    salt: salt,
    iterations: iterations,
    keyLength: keyLength,
  );
}

/// Chunked PBKDF2 fallback that yields to the browser event loop periodically
/// so animations and UI input do not freeze when WebCrypto is unavailable.
Future<Uint8List> _deriveChunkedPureDart({
  required List<int> passwordBytes,
  required Uint8List salt,
  required int iterations,
  required int keyLength,
}) async {
  const hashLen = 32;
  const yieldBatchSize = 2000;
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
      if (iter % yieldBatchSize == 0) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    output.setRange((blockIndex - 1) * hashLen, blockIndex * hashLen, t);
  }

  return Uint8List.sublistView(output, 0, keyLength);
}
