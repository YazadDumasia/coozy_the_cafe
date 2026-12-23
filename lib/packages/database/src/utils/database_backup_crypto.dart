import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Authenticated AES-256-GCM encryption/decryption for SQLite database backups.
class DatabaseBackupCrypto {
  DatabaseBackupCrypto({
    FlutterSecureStorage? secureStorage,
    this.readKey,
    this.writeKey,
    this.overrideKey,
  }) : _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(resetOnError: false),
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.unlocked_this_device,
             ),
             mOptions: MacOsOptions(
               accessibility: KeychainAccessibility.unlocked_this_device,
             ),
           );

  static const String _storageKeyName = 'coozy_db_backup_aes256_key_v2';
  static final List<int> _envelopeMagic = utf8.encode('CZBK2');
  static final List<int> _passphraseEnvelopeMagic = utf8.encode('CZBK3');
  static final Uint8List _aad = Uint8List.fromList(
    utf8.encode('coozy_backup_v2'),
  );
  static final Uint8List _passphraseAad = Uint8List.fromList(
    utf8.encode('coozy_backup_v3_pbkdf2'),
  );
  static const int _saltLength = 16;
  static const int _ivLength = 12;
  static const int _keyLength = 32;
  static final List<int> _sqliteMagic = utf8.encode('SQLite format 3\x00');

  final FlutterSecureStorage _secureStorage;
  final Future<String?> Function(String key)? readKey;
  final Future<void> Function(String key, String value)? writeKey;
  final Uint8List? overrideKey;

  /// Checks whether [bytes] begins with the 16-byte SQLite 3 file header.
  static bool hasValidSqliteHeader(List<int> bytes) {
    if (bytes.length < _sqliteMagic.length) return false;
    for (int i = 0; i < _sqliteMagic.length; i++) {
      if (bytes[i] != _sqliteMagic[i]) return false;
    }
    return true;
  }

  /// Checks whether [envelope] carries the portable `CZBK3` passphrase header.
  static bool isPassphraseEnvelope(List<int> envelope) {
    if (envelope.length < _passphraseEnvelopeMagic.length) return false;
    for (int i = 0; i < _passphraseEnvelopeMagic.length; i++) {
      if (envelope[i] != _passphraseEnvelopeMagic[i]) return false;
    }
    return true;
  }

  /// Derives a 256-bit key using RFC 2898 PBKDF2-HMAC-SHA256 for user-supplied
  /// backup passphrases.
  static Uint8List deriveKeyFromPassphrase(
    String passphrase,
    Uint8List salt, {
    int iterations = 100000,
  }) {
    if (passphrase.isEmpty) {
      throw const FormatException('Backup passphrase must not be empty.');
    }
    if (salt.length < 16) {
      throw const FormatException('Backup KDF salt must be at least 16 bytes.');
    }
    final hmac = crypto.Hmac(crypto.sha256, utf8.encode(passphrase));
    final blockInput = Uint8List(salt.length + 4)
      ..setRange(0, salt.length, salt)
      ..[salt.length] = 0
      ..[salt.length + 1] = 0
      ..[salt.length + 2] = 0
      ..[salt.length + 3] = 1;

    var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
    final out = Uint8List.fromList(u);
    for (int i = 1; i < iterations; i++) {
      u = Uint8List.fromList(hmac.convert(u).bytes);
      for (int j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    return out;
  }

  Future<Uint8List> _loadOrCreateKey() async {
    if (overrideKey != null) {
      if (overrideKey!.length != _keyLength) {
        throw const FormatException('Backup key must be 32 bytes (AES-256).');
      }
      return overrideKey!;
    }

    final existingBase64 = readKey != null
        ? await readKey!(_storageKeyName)
        : await _secureStorage.read(key: _storageKeyName);
    if (existingBase64 != null && existingBase64.isNotEmpty) {
      final decoded = base64Decode(existingBase64);
      if (decoded.length == _keyLength) {
        return Uint8List.fromList(decoded);
      }
    }

    final rng = math.Random.secure();
    final generated = Uint8List.fromList(
      List<int>.generate(_keyLength, (_) => rng.nextInt(256)),
    );
    final encoded = base64Encode(generated);
    if (writeKey != null) {
      await writeKey!(_storageKeyName, encoded);
    } else {
      await _secureStorage.write(key: _storageKeyName, value: encoded);
    }
    return generated;
  }

  /// Encrypts raw backup [plaintext] bytes using AES-256-GCM and a fresh
  /// 96-bit random IV.
  Future<Uint8List> encryptBytes(List<int> plaintext) async {
    final keyBytes = await _loadOrCreateKey();
    final key = encrypt.Key(keyBytes);
    final iv = encrypt.IV.fromSecureRandom(_ivLength);
    final encrypter = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.gcm),
    );
    final encrypted = encrypter.encryptBytes(
      plaintext,
      iv: iv,
      associatedData: _aad,
    );

    final out = BytesBuilder(copy: false)
      ..add(_envelopeMagic)
      ..add(iv.bytes)
      ..add(encrypted.bytes);
    return out.toBytes();
  }

  /// Decrypts and authenticates an AES-256-GCM `.enc` backup payload.
  /// Throws [FormatException] or cipher authentication exceptions on tampering.
  Future<Uint8List> decryptBytes(List<int> envelope) async {
    // Magic (5) + IV (12) + GCM tag (16)
    const minLen = 5 + _ivLength + 16;
    if (envelope.length < minLen) {
      throw const FormatException('Encrypted backup is truncated or corrupt.');
    }
    for (int i = 0; i < _envelopeMagic.length; i++) {
      if (envelope[i] != _envelopeMagic[i]) {
        throw const FormatException(
          'Unsupported or tampered encrypted backup format.',
        );
      }
    }

    final ivBytes = Uint8List.fromList(
      envelope.sublist(
        _envelopeMagic.length,
        _envelopeMagic.length + _ivLength,
      ),
    );
    final cipherBytes = Uint8List.fromList(
      envelope.sublist(_envelopeMagic.length + _ivLength),
    );

    final keyBytes = await _loadOrCreateKey();
    final key = encrypt.Key(keyBytes);
    final encrypter = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.gcm),
    );
    final decrypted = encrypter.decryptBytes(
      encrypt.Encrypted(cipherBytes),
      iv: encrypt.IV(ivBytes),
      associatedData: _aad,
    );
    return Uint8List.fromList(decrypted);
  }

  /// Encrypts raw backup [plaintext] bytes into a portable `CZBK3` envelope
  /// using a random 16-byte salt and PBKDF2-HMAC-SHA256 derived AES-256-GCM key.
  Uint8List encryptBytesWithPassphrase(
    List<int> plaintext,
    String passphrase, {
    int iterations = 100000,
  }) {
    final rng = math.Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(_saltLength, (_) => rng.nextInt(256)),
    );
    final keyBytes = deriveKeyFromPassphrase(
      passphrase,
      salt,
      iterations: iterations,
    );
    final key = encrypt.Key(keyBytes);
    final iv = encrypt.IV.fromSecureRandom(_ivLength);
    final encrypter = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.gcm),
    );
    final encrypted = encrypter.encryptBytes(
      plaintext,
      iv: iv,
      associatedData: _passphraseAad,
    );
    final out = BytesBuilder(copy: false)
      ..add(_passphraseEnvelopeMagic)
      ..add(salt)
      ..add(iv.bytes)
      ..add(encrypted.bytes);
    return out.toBytes();
  }

  /// Decrypts a portable `CZBK3` passphrase-protected backup envelope.
  Uint8List decryptBytesWithPassphrase(
    List<int> envelope,
    String passphrase, {
    int iterations = 100000,
  }) {
    const minLen = 5 + _saltLength + _ivLength + 16;
    if (envelope.length < minLen) {
      throw const FormatException('Encrypted backup is truncated or corrupt.');
    }
    for (int i = 0; i < _passphraseEnvelopeMagic.length; i++) {
      if (envelope[i] != _passphraseEnvelopeMagic[i]) {
        throw const FormatException(
          'Unsupported or tampered passphrase backup format.',
        );
      }
    }
    final saltStart = _passphraseEnvelopeMagic.length;
    final ivStart = saltStart + _saltLength;
    final cipherStart = ivStart + _ivLength;
    final salt = Uint8List.fromList(envelope.sublist(saltStart, ivStart));
    final ivBytes = Uint8List.fromList(envelope.sublist(ivStart, cipherStart));
    final cipherBytes = Uint8List.fromList(envelope.sublist(cipherStart));

    final keyBytes = deriveKeyFromPassphrase(
      passphrase,
      salt,
      iterations: iterations,
    );
    final key = encrypt.Key(keyBytes);
    final encrypter = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.gcm),
    );
    final decrypted = encrypter.decryptBytes(
      encrypt.Encrypted(cipherBytes),
      iv: encrypt.IV(ivBytes),
      associatedData: _passphraseAad,
    );
    return Uint8List.fromList(decrypted);
  }
}
