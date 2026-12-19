import 'package:flutter/foundation.dart';

import 'pbkdf2_core.dart';

typedef _Pbkdf2IsolateArgs = ({
  Uint8List passwordBytes,
  Uint8List salt,
  int iterations,
  int keyLength,
});

Uint8List _pbkdf2IsolateEntry(_Pbkdf2IsolateArgs args) {
  return derivePbkdf2HmacSha256Sync(
    passwordBytes: args.passwordBytes,
    salt: args.salt,
    iterations: args.iterations,
    keyLength: args.keyLength,
  );
}

Future<Uint8List> derivePbkdf2HmacSha256AsyncImpl({
  required List<int> passwordBytes,
  required Uint8List salt,
  required int iterations,
  required int keyLength,
}) {
  // Very small iteration counts complete in <1ms; avoid isolate spawn overhead.
  if (iterations <= 2000) {
    return Future<Uint8List>.value(
      derivePbkdf2HmacSha256Sync(
        passwordBytes: passwordBytes,
        salt: salt,
        iterations: iterations,
        keyLength: keyLength,
      ),
    );
  }

  return compute(_pbkdf2IsolateEntry, (
    passwordBytes: Uint8List.fromList(passwordBytes),
    salt: Uint8List.fromList(salt),
    iterations: iterations,
    keyLength: keyLength,
  ));
}
