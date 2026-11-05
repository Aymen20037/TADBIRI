import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Une traduction manquante est un bug visible par l'utilisateur : un ecran
/// arabe avec des libelles francais n'est pas "partiellement traduit", il est
/// casse. Ce test compare les cles des deux fichiers ARB.
void main() {
  Map<String, dynamic> readArb(String path) {
    final file = File(path);
    expect(file.existsSync(), isTrue, reason: 'Fichier ARB manquant: $path');
    return json.decode(file.readAsStringSync()) as Map<String, dynamic>;
  }

  Set<String> messageKeys(Map<String, dynamic> arb) =>
      arb.keys.where((key) => !key.startsWith('@')).toSet();

  test('les ARB francais et arabe exposent exactement les memes cles', () {
    final fr = readArb('lib/core/localization/l10n/app_fr.arb');
    final ar = readArb('lib/core/localization/l10n/app_ar.arb');

    final frKeys = messageKeys(fr);
    final arKeys = messageKeys(ar);

    expect(
      frKeys.difference(arKeys),
      isEmpty,
      reason: 'Cles presentes en francais mais absentes en arabe',
    );
    expect(
      arKeys.difference(frKeys),
      isEmpty,
      reason: 'Cles presentes en arabe mais absentes en francais',
    );
  });

  test('aucune traduction vide', () {
    for (final path in [
      'lib/core/localization/l10n/app_fr.arb',
      'lib/core/localization/l10n/app_ar.arb',
    ]) {
      final arb = readArb(path);
      for (final key in messageKeys(arb)) {
        final value = arb[key];
        expect(
          value is String && value.trim().isNotEmpty,
          isTrue,
          reason: 'Traduction vide pour "$key" dans $path',
        );
      }
    }
  });

  test('les placeholders declares existent dans les deux langues', () {
    final fr = readArb('lib/core/localization/l10n/app_fr.arb');
    final ar = readArb('lib/core/localization/l10n/app_ar.arb');

    final frWithPlaceholders = fr.keys.where(
      (key) => key.startsWith('@') && fr[key] is Map,
    );
    for (final metaKey in frWithPlaceholders) {
      final messageKey = metaKey.substring(1);
      expect(ar.containsKey(messageKey), isTrue);
      expect(
        ar.containsKey(metaKey),
        isTrue,
        reason: 'Meta $metaKey manquante en arabe',
      );
    }
  });
}
