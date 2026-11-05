import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/security/pin_hasher.dart';

void main() {
  // Iterations reduites : les tests doivent rester rapides, la securite reelle
  // est verifiee par le fait que le nombre d'iterations est stocke en base.
  const hasher = PinHasher(iterations: 1000);

  group('PinHasher', () {
    test(
      'derive un PIN avec un sel aleatoire different a chaque fois',
      () async {
        final first = await hasher.hash('1234');
        final second = await hasher.hash('1234');

        expect(first.saltBase64, isNot(second.saltBase64));
        expect(first.hashBase64, isNot(second.hashBase64));
        expect(first.iterations, 1000);
      },
    );

    test('verifie un PIN correct', () async {
      final credentials = await hasher.hash('123456');

      final ok = await hasher.verify(
        pin: '123456',
        hashBase64: credentials.hashBase64,
        saltBase64: credentials.saltBase64,
        iterations: credentials.iterations,
      );

      expect(ok, isTrue);
    });

    test('rejette un PIN incorrect', () async {
      final credentials = await hasher.hash('1234');

      final ok = await hasher.verify(
        pin: '1235',
        hashBase64: credentials.hashBase64,
        saltBase64: credentials.saltBase64,
        iterations: credentials.iterations,
      );

      expect(ok, isFalse);
    });

    test('rejette une empreinte corrompue sans lever d\'exception', () async {
      final ok = await hasher.verify(
        pin: '1234',
        hashBase64: 'pas-du-base64!!',
        saltBase64: 'non-plus',
        iterations: 1000,
      );

      expect(ok, isFalse);
    });

    test('refuse un PIN hors format', () async {
      expect(() => hasher.hash('12'), throwsFormatException);
      expect(() => hasher.hash('1234567'), throwsFormatException);
      expect(() => hasher.hash('12ab'), throwsFormatException);
      expect(() => hasher.hash(''), throwsFormatException);
    });

    test('valide les formats de PIN', () {
      expect(PinHasher.isValidPin('1234'), isTrue);
      expect(PinHasher.isValidPin('123456'), isTrue);
      expect(PinHasher.isValidPin('123'), isFalse);
      expect(PinHasher.isValidPin('1234567'), isFalse);
      expect(PinHasher.isValidPin('12 34'), isFalse);
    });
  });
}
