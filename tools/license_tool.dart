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
//   dart run tools/license_tool.dart issue --edition standard --days 3650
//       -> imprime un jeton de licence signe
//
//   dart run tools/license_tool.dart issue --installation <installId> --customer "Nom"
//       -> licence liee a une installation precise
//
// Options : --edition, --days (0 = perpetuelle), --customer, --installation,
//           --id (identifiant de licence), --version (version produit).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';

const String keyDirectory = '.keys';
const String privateKeyFile = '$keyDirectory/license_private.key';
const String tokenPrefix = 'TDB1';
const String defaultProductVersion = '0.1.x';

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
    '[--days 3650] [--customer "Nom"] [--installation <id>]\n'
    '  dart run tools/license_tool.dart verify --key <jeton> [--installation <id>]',
  );
}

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
  );
  final result = await verifier.verify(token);

  if (result.isValid) {
    final payload = result.payload!;
    stdout.writeln('VALIDE');
    stdout.writeln('  Licence     : ${payload.licenseId}');
    stdout.writeln('  Edition     : ${payload.edition}');
    stdout.writeln('  Version     : ${payload.purchasedVersion}');
    stdout.writeln(
      '  Expiration  : ${payload.expiresAt ?? 'jamais (perpetuelle)'}',
    );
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
  final file = File(privateKeyFile);
  if (!file.existsSync()) {
    stderr.writeln(
      'Cle privee introuvable ($privateKeyFile). Lancez d\'abord : '
      'dart run tools/license_tool.dart init',
    );
    exit(66);
  }

  final seed = base64Decode(file.readAsStringSync().trim());
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPairFromSeed(seed);

  final now = DateTime.now().toUtc();
  final days = int.tryParse(options['days'] ?? '3650') ?? 3650;
  final edition = options['edition'] ?? 'standard';
  final version = options['version'] ?? defaultProductVersion;
  final licenseId = options['id'] ?? _randomId();

  final payload = <String, Object?>{
    'v': 1,
    'licenseId': licenseId,
    'edition': edition,
    'productVersion': version,
    'issuedAt': now.millisecondsSinceEpoch,
    'expiresAt': days > 0
        ? now.add(Duration(days: days)).millisecondsSinceEpoch
        : null,
    'customer': options['customer'],
    'installationId': options['installation'],
  };

  final payloadSegment = base64UrlEncode(utf8.encode(jsonEncode(payload)))
      .replaceAll('=', '');
  final signature = await algorithm.sign(
    utf8.encode(payloadSegment),
    keyPair: keyPair,
  );
  final signatureSegment = base64UrlEncode(signature.bytes).replaceAll('=', '');

  final token = '$tokenPrefix.$payloadSegment.$signatureSegment';

  stdout.writeln('Licence  : $licenseId');
  stdout.writeln('Edition  : $edition');
  stdout.writeln(
    'Expire   : ${days > 0 ? "$days jours" : 'jamais (perpetuelle)'}',
  );
  if (options['installation'] != null) {
    stdout.writeln('Appareil : ${options['installation']}');
  }
  stdout.writeln('');
  stdout.writeln(token);
}

String _randomId() {
  final random = Random.secure();
  final bytes = List<int>.generate(10, (_) => random.nextInt(256));
  return base64UrlEncode(bytes).replaceAll('=', '');
}
