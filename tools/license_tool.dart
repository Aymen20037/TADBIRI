// Outil de licence TADBIRI (developpement / editeur uniquement).
//
// Ce script n'est JAMAIS embarque dans l'application : il detient la cle privee.
// L'application ne contient que la cle publique et verifie les signatures.
//
// Usage :
//   dart run tools/license_tool.dart init
//       -> cree .keys/license_private.key (a sauvegarder, jamais commitee)
//       -> affiche la cle publique a coller dans lib/core/security/license_keys.dart
//
//   dart run tools/license_tool.dart issue
//       -> licence v2 perpetuelle (defaut commercial) : droit d'utilisation
//          permanent, mises a jour 12 mois a compter de l'achat.
//
//   dart run tools/license_tool.dart issue --installation <installId> --customer "Nom"
//       -> licence liee a une installation precise
//
//   dart run tools/license_tool.dart issue --days 365
//       -> licence limitee explicite (expiresAt = +365 jours) ; a eviter
//          pour l'offre commerciale, qui est permanente.
//
// Options : --edition, --days (0 = perpetuelle, defaut), --updates-months
//           (defaut 12), --purchased-at (ms epoch ou YYYY-MM-DD),
//           --customer, --installation, --id (identifiant de licence),
//           --version (version produit, defaut 0.1.x),
//           --product (defaut TADBIRI), --country (defaut MA),
//           --license-type (permanent|limited, defaut derive de --days),
//           --max-devices (defaut 1), --key-id (defaut key-20261203),
//           --app-version-min, --app-version-max (defaut = --version).
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';

import 'license_issuer.dart'
    show
        issueLicenseToken,
        loadLicenseSigningKeyPair,
        licensePrivateKeyFile;

const String keyDirectory = '.keys';
const String privateKeyFile = licensePrivateKeyFile;
const String tokenPrefix = 'TDB1';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    _usage();
    exit(64);
  }

  final command = args.first;
  final options = _parseOptions(args.skip(1).toList());

  switch (command) {
    case 'init':
      await _init();
    case 'issue':
      await _issue(options);
    case 'verify':
      await _verify(options);
    default:
      _usage();
      exit(64);
  }
}

void _usage() {
  stdout.writeln(
    'Usage:\n'
    '  dart run tools/license_tool.dart init\n'
    '  dart run tools/license_tool.dart issue [--edition standard] '
    '[--days 0] [--updates-months 12] [--customer "Nom"] '
    '[--installation <id>]\n'
    '  dart run tools/license_tool.dart verify --key <jeton> '
    '[--installation <id>] [--app-version <version>]',
  );
}

String _formatDate(DateTime? date) =>
    date == null ? '—' : date.toUtc().toIso8601String().substring(0, 10);

/// Verifie une cle **avec la cle publique embarquee dans l'application**.
///
/// Sert au support : confirmer qu'une cle vendue est bien celle qui sera
/// acceptee sur l'appareil du client (meme code de verification).
Future<void> _verify(Map<String, String> options) async {
  final token = options['key'];
  if (token == null || token.isEmpty) {
    stderr.writeln('Option --key <jeton> manquante');
    exit(64);
  }

  final verifier = LicenseVerifier(
    installationId: options['installation'] ?? 'verification',
    appVersion: options['app-version'],
  );
  final result = await verifier.verify(token);

  if (result.isValid) {
    final payload = result.payload!;
    final now = DateTime.now().toUtc();
    stdout.writeln('VALIDE');
    stdout.writeln('  Licence     : ${payload.licenseId}');
    stdout.writeln('  Format      : v${payload.schemaVersion}');
    stdout.writeln('  Produit     : ${payload.product} (${payload.country})');
    stdout.writeln('  Type        : ${payload.licenseType}');
    stdout.writeln('  Edition     : ${payload.edition}');
    stdout.writeln('  Version     : ${payload.purchasedVersion}');
    stdout.writeln(
      '  Achetee le  : ${_formatDate(payload.purchasedAt)}',
    );
    stdout.writeln(
      '  Expiration  : ${payload.expiresAt == null ? 'jamais (perpetuelle)' : _formatDate(payload.expiresAt)}',
    );
    stdout.writeln(
      '  Mises a jour: ${_formatDate(payload.updatesUntil)}'
      '${payload.updatesUntil == null ? '' : payload.isUpdatesExpiredAt(now) ? ' (terminees — l\'application reste utilisable)' : ' (en cours)'}',
    );
    stdout.writeln(
      '  App min/max : ${payload.appVersionMin ?? '—'} / ${payload.appVersionMax ?? '—'}',
    );
    stdout.writeln('  Cle         : ${payload.keyId ?? '— (v1)'}');
    stdout.writeln('  Appareil    : ${payload.installationId ?? 'non lie'}');
    exit(0);
  }

  stdout.writeln('INVALIDE');
  stdout.writeln('  Raison : ${result.reason} (${result.message})');
  exit(1);
}

Map<String, String> _parseOptions(List<String> args) {
  final result = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg.startsWith('--') && i + 1 < args.length) {
      result[arg.substring(2)] = args[i + 1];
      i++;
    }
  }
  return result;
}

/// Accepte un horodatage en millisecondes ou une date `YYYY-MM-DD`.
DateTime? _parseDate(String? value) {
  if (value == null || value.isEmpty) {
    return null;
  }
  final millis = int.tryParse(value);
  if (millis != null) {
    return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }
  return DateTime.tryParse(value)?.toUtc();
}

Future<void> _init() async {
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPair();
  final privateBytes = await keyPair.extractPrivateKeyBytes();
  final publicKey = await keyPair.extractPublicKey();

  Directory(keyDirectory).createSync(recursive: true);
  File(privateKeyFile).writeAsStringSync(base64Encode(privateBytes));

  stdout.writeln('Cle privee ecrite dans $privateKeyFile');
  stdout.writeln('NE PAS COMMITER ce fichier (.keys/ est ignore par Git).');
  stdout.writeln('');
  stdout.writeln('Cle publique a coller dans license_keys.dart :');
  stdout.writeln(base64Encode(publicKey.bytes));
}

Future<void> _issue(Map<String, String> options) async {
  // L'emission est factorisee dans tools/license_issuer.dart : le License
  // Manager reutilise exactement le meme code de signature (ADR-26).
  final keyPair = await loadLicenseSigningKeyPair().catchError((Object e) {
    stderr.writeln(
      'Cle privee introuvable ($privateKeyFile). Lancez d\'abord : '
      'dart run tools/license_tool.dart init',
    );
    exit(66);
  });

  final days = int.tryParse(options['days'] ?? '0') ?? 0;
  final updatesMonths =
      int.tryParse(
        options['updates-months'] ?? '$licenseUpdatesMonths',
      ) ??
      licenseUpdatesMonths;

  final issuance = await issueLicenseToken(
    keyPair: keyPair,
    days: days,
    updatesMonths: updatesMonths,
    edition: options['edition'] ?? 'standard',
    version: options['version'] ?? '0.1.x',
    licenseId: options['id'],
    purchasedAt: _parseDate(options['purchased-at']),
    licenseType: options['license-type'],
    maxDevices: int.tryParse(options['max-devices'] ?? '1') ?? 1,
    product: options['product'] ?? licenseProduct,
    country: options['country'] ?? licenseCountry,
    keyId: options['key-id'] ?? currentLicenseKeyId,
    appVersionMin: options['app-version-min'],
    appVersionMax: options['app-version-max'],
    customer: options['customer'],
    installationId: options['installation'],
  );

  stdout.writeln('Licence  : ${issuance.licenseId}');
  stdout.writeln('Format   : v2 (${issuance.licenseType})');
  stdout.writeln('Edition  : ${options['edition'] ?? 'standard'}');
  stdout.writeln(
    'Expire   : ${issuance.days > 0 ? "${issuance.days} jours" : 'jamais (perpetuelle)'}',
  );
  stdout.writeln('Mises a jour : ${issuance.updatesMonths} mois');
  if (issuance.installationId != null) {
    stdout.writeln('Appareil : ${issuance.installationId}');
  }
  stdout.writeln('');
  stdout.writeln(issuance.token);
}
