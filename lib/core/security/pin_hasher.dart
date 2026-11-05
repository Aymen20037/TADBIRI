import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Derivation et verification du PIN local.
///
/// Choix : PBKDF2-HMAC-SHA256, 100 000 iterations, sel aleatoire de 16 octets
/// par compte. Ce n'est pas un mot de passe : un PIN de 4-6 chiffres reste
/// attaquable hors ligne (10^6 possibilites). C'est pourquoi le verrouillage
/// progressif apres echecs est **indispensable** et fait partie du service.
///
/// Reference : ADR-16 (docs/03-decisions.md).
class PinHasher {
  const PinHasher({this.iterations = 100000});

  final int iterations;

  static const int saltLength = 16;
  static const int derivedKeyBits = 256;

  /// Longueur minimale et maximale d'un PIN.
  static const int minLength = 4;
  static const int maxLength = 6;

  static bool isValidPin(String pin) {
    return RegExp('^[0-9]{$minLength,$maxLength}\$').hasMatch(pin);
  }

  Future<PinCredentials> hash(String pin) async {
    if (!isValidPin(pin)) {
      throw const FormatException('Le PIN doit contenir de 4 a 6 chiffres');
    }
    final random = Random.secure();
    final saltBytes = List<int>.generate(
      saltLength,
      (_) => random.nextInt(256),
    );
    final key = await _derive(pin, saltBytes, iterations);
    return PinCredentials(
      hashBase64: base64Encode(key),
      saltBase64: base64Encode(saltBytes),
      iterations: iterations,
    );
  }

  /// Verification a temps constant : on compare les octets derives, jamais les
  /// chaines, et on parcourt toujours toute la longueur.
  Future<bool> verify({
    required String pin,
    required String hashBase64,
    required String saltBase64,
    required int iterations,
  }) async {
    final List<int> expected;
    final List<int> saltBytes;
    try {
      expected = base64Decode(hashBase64);
      saltBytes = base64Decode(saltBase64);
    } on FormatException {
      return false;
    }
    final actual = await _derive(pin, saltBytes, iterations);
    return _constantTimeEquals(actual, expected);
  }

  Future<List<int>> _derive(String pin, List<int> salt, int iterations) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: derivedKeyBits,
    );
    final key = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }
}

class PinCredentials {
  const PinCredentials({
    required this.hashBase64,
    required this.saltBase64,
    required this.iterations,
  });

  final String hashBase64;
  final String saltBase64;
  final int iterations;
}
