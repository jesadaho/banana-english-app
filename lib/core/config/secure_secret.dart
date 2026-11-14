import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Holds a sensitive value (e.g. an API key) encrypted in memory.
///
/// The plaintext is never retained as a `String`; it is XOR-masked with a
/// per-instance random key generated at runtime and only decrypted on demand
/// via [reveal]. This is defence-in-depth against casual memory inspection —
/// not a substitute for server-side secret management.
class SecureSecret {
  SecureSecret._(this._masked, this._key, this.isEmpty);

  factory SecureSecret.fromString(String value) {
    final bytes = utf8.encode(value);
    final random = Random.secure();
    final key = Uint8List.fromList(
      List<int>.generate(bytes.length, (_) => random.nextInt(256)),
    );
    final masked = Uint8List(bytes.length);
    for (var i = 0; i < bytes.length; i++) {
      masked[i] = bytes[i] ^ key[i];
    }
    return SecureSecret._(masked, key, value.trim().isEmpty);
  }

  final Uint8List _masked;
  final Uint8List _key;

  /// Whether the original plaintext was empty/blank.
  final bool isEmpty;

  /// Decrypts and returns the plaintext. Call transiently and avoid retaining
  /// the result any longer than necessary.
  String reveal() {
    final bytes = Uint8List(_masked.length);
    for (var i = 0; i < _masked.length; i++) {
      bytes[i] = _masked[i] ^ _key[i];
    }
    return utf8.decode(bytes);
  }
}
