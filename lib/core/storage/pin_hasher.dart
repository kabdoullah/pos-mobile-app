import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Hachage local d'un PIN : PBKDF2-HMAC-SHA256 salé, au format
/// auto-descriptif `pbkdf2_sha256$<itérations>$<hex>`. Partagé par l'ancien
/// PIN de l'appareil ([PinStorage]) et les vérificateurs des membres
/// ([MemberPinVerifierStorage]).
abstract final class PinHasher {
  /// Préfixe du format actuel (les anciens hash SHA-256 ne l'ont pas).
  static const String prefix = 'pbkdf2_sha256';

  /// Nombre d'itérations PBKDF2 : dérivation volontairement lente.
  static const int iterations = 150000;

  /// Nouveau sel aléatoire (32 octets, en hex).
  static String newSalt() {
    final rng = Random.secure();
    return List<int>.generate(
      32,
      (_) => rng.nextInt(256),
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Hash de [pin] avec [salt] (hex).
  static String hash(String pin, String salt) {
    final derived = _pbkdf2(
      password: utf8.encode(pin),
      salt: _hexDecode(salt),
      keyLength: 32,
    );
    final hex = derived.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '$prefix\$$iterations\$$hex';
  }

  /// True si [stored] est au format actuel.
  static bool isCurrentFormat(String stored) => stored.startsWith('$prefix\$');

  /// True si [pin] correspond à [stored] (comparaison à temps constant).
  static bool matches(
    String pin, {
    required String salt,
    required String stored,
  }) => isCurrentFormat(stored) && _constantTimeEquals(hash(pin, salt), stored);

  /// PBKDF2-HMAC-SHA256 (RFC 8018) sur la primitive HMAC éprouvée de `crypto`.
  static List<int> _pbkdf2({
    required List<int> password,
    required List<int> salt,
    required int keyLength,
  }) {
    final hmac = Hmac(sha256, password);
    const hLen = 32;
    final blockCount = (keyLength / hLen).ceil();
    final output = <int>[];

    for (var i = 1; i <= blockCount; i++) {
      // INT(i) : index du bloc en entier big-endian sur 4 octets.
      final indexBytes = [
        (i >> 24) & 0xff,
        (i >> 16) & 0xff,
        (i >> 8) & 0xff,
        i & 0xff,
      ];
      var u = hmac.convert([...salt, ...indexBytes]).bytes;
      final block = List<int>.of(u);
      for (var j = 1; j < iterations; j++) {
        u = hmac.convert(u).bytes;
        for (var k = 0; k < hLen; k++) {
          block[k] ^= u[k];
        }
      }
      output.addAll(block);
    }

    return output.sublist(0, keyLength);
  }

  static List<int> _hexDecode(String hex) => [
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];

  /// Égalité à temps constant : empêche les attaques temporelles.
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}
