// Tests du serveur web du License Manager (second increment, ADR-29) :
// transfert d'appareil, export CSV, sauvegarde / restauration, versions.
//
// Meme montage que le premier increment : serveur sur un port ephemere,
// base en memoire (sauf pour la sauvegarde / restauration, qui exige un
// fichier), paire de cles Ed25519 jetable. Aucune licence commerciale
// n'est emise ici.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';

import '../../tools/admin_auth.dart';
import '../../tools/admin_db.dart';
import '../../tools/license_web_server.dart';

Future<(SimpleKeyPair, String)> _testKeyPair() async {
  final keyPair = await Ed25519().newKeyPair();
  final publicKey = await keyPair.extractPublicKey();
  return (keyPair, base64Encode(publicKey.bytes));
}

final class _Client {
  _Client(this.base);

  final Uri base;
  final _http = HttpClient();
  String? _cookie;

  Future<(int, Map<String, Object?>)> call(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool withCookie = true,
  }) async {
    final request = await _http.openUrl(method, base.resolve(path));
    request.headers.contentType = ContentType.json;
    if (withCookie && _cookie != null) {
      request.headers.set(HttpHeaders.cookieHeader, _cookie!);
    }
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    final raw = await response.transform(utf8.decoder).join();
    _storeCookie(response);
    final parsed = raw.isEmpty
        ? <String, Object?>{}
        : jsonDecode(raw) as Map<String, Object?>;
    return (response.statusCode, parsed);
  }

  /// Appel brut (telechargement binaire, envoi multipart) : renvoie le
  /// statut, les en-tetes et les octets de la reponse.
  Future<(int, HttpHeaders, List<int>)> callRaw(
    String method,
    String path, {
    List<int>? body,
    String? contentType,
    bool withCookie = true,
  }) async {
    final request = await _http.openUrl(method, base.resolve(path));
    if (contentType != null) {
      request.headers.set(HttpHeaders.contentTypeHeader, contentType);
    }
    if (withCookie && _cookie != null) {
      request.headers.set(HttpHeaders.cookieHeader, _cookie!);
    }
    if (body != null) request.add(body);
    final response = await request.close();
    final bytes = await response.fold<List<int>>(
      <int>[],
      (acc, chunk) => acc..addAll(chunk),
    );
    _storeCookie(response);
    return (response.statusCode, response.headers, bytes);
  }

  void _storeCookie(HttpClientResponse response) {
    final setCookie = response.headers[HttpHeaders.setCookieHeader];
    if (setCookie != null && setCookie.isNotEmpty) {
      _cookie = setCookie.first.split(';').first;
    }
  }

  Future<void> login() async {
    final (status, _) = await call('POST', '/api/login',
        body: {'username': 'admin', 'password': 'admin1234'});
    expect(status, HttpStatus.ok);
  }

  /// Parcours : client + commande payee + licence emise. Renvoie
  /// (numero de commande, identifiant de licence, jeton).
  Future<(String, String, String)> issueLicense({
    String installationId = 'TEST-DEVICE-001',
  }) async {
    final (_, customer) = await call('POST', '/api/customers', body: {
      'name': 'Fatima Zahra',
      'businessName': 'Epicerie Al Baraka',
      'city': 'Casablanca',
      'phone': '0661000000',
    });
    final (_, order) = await call('POST', '/api/orders', body: {
      'customerId': customer['id'],
      'paymentStatus': 'paid',
      'paymentMethod': 'especes',
    });
    final orderNumber = order['orderNumber'] as String;
    final (status, issued) = await call('POST', '/api/licenses/issue',
        body: {'order': orderNumber, 'installationId': installationId});
    expect(status, HttpStatus.created);
    return (
      orderNumber,
      issued['licenseId'] as String,
      issued['token'] as String,
    );
  }
}

/// Corps multipart avec un fichier `backup` et un champ `confirm`.
(Uint8List, String) _multipartBackup(List<int> fileBytes,
    {String confirm = 'oui'}) {
  const boundary = '----tadbiri-test-boundary';
  final out = BytesBuilder();
  void field(String name, String value) {
    out.add(utf8.encode(
      '--$boundary\r\n'
      'Content-Disposition: form-data; name="$name"\r\n\r\n'
      '$value\r\n',
    ));
  }

  field('confirm', confirm);
  out.add(utf8.encode(
    '--$boundary\r\n'
    'Content-Disposition: form-data; name="backup"; '
    'filename="sauvegarde.db"\r\n'
    'Content-Type: application/octet-stream\r\n\r\n',
  ));
  out.add(fileBytes);
  out.add(utf8.encode('\r\n--$boundary--\r\n'));
  return (
    out.takeBytes(),
    'multipart/form-data; boundary=$boundary',
  );
}

void main() {
  late AdminDatabase db;
  late HttpServer server;
  late _Client client;
  late SimpleKeyPair keyPair;
  late String publicKeyBase64;

  setUp(() async {
    db = AdminDatabase.openInMemory();
    (keyPair, publicKeyBase64) = await _testKeyPair();
    final auth = AdminAuth(db);
    await auth.createAdmin(username: 'admin', password: 'admin1234');
    final web = LicenseWebServer(
      db: db,
      webDir: 'tools/web',
      signingKeyPairLoader: () async => keyPair,
      verifierFactory: (installationId) =>
          LicenseVerifier.withPublicKey(
            installationId: installationId,
            publicKeyBase64: publicKeyBase64,
          ),
    );
    server = await web.start(host: '127.0.0.1', port: 0);
    client = _Client(Uri.parse('http://127.0.0.1:${server.port}'));
  });

  tearDown(() async {
    await server.close(force: true);
    db.close();
  });

  test('transfert et export exigent une session', () async {
    final (tStatus, _) = await client.call('POST', '/api/licenses/transfer',
        body: {
          'licenseId': 'x',
          'newInstallationId': 'NOUVEL-APPAREIL',
        });
    expect(tStatus, HttpStatus.unauthorized);
    final (eStatus, _, _) = await client.callRaw('GET', '/api/export/customers');
    expect(eStatus, HttpStatus.unauthorized);
    final (bStatus, _, _) = await client.callRaw('GET', '/api/backup');
    expect(bStatus, HttpStatus.unauthorized);
  });

  test('transfert : nouvelle licence, ancienne marquee transferee, '
      'historique conserve', () async {
    await client.login();
    final (_, licenseId, token) =
        await client.issueLicense(installationId: 'APPAREIL-A');

    final (status, transferred) = await client.call(
      'POST',
      '/api/licenses/transfer',
      body: {
        'licenseId': licenseId,
        'newInstallationId': 'APPAREIL-B',
        'reason': 'Téléphone remplacé',
      },
    );
    expect(status, HttpStatus.created);
    final newToken = transferred['token'] as String;
    expect(newToken, startsWith('TDB1.'));
    expect(newToken, isNot(token));
    expect(transferred['oldLicenseId'], licenseId);
    final newLicenseId = transferred['licenseId'] as String;

    // La nouvelle licence verifie sur le nouvel appareil, pas sur l'ancien.
    final (_, validNew) = await client.call('POST', '/api/licenses/verify',
        body: {'token': newToken, 'installationId': 'APPAREIL-B'});
    expect(validNew['valid'], isTrue);
    final (_, validOld) = await client.call('POST', '/api/licenses/verify',
        body: {'token': newToken, 'installationId': 'APPAREIL-A'});
    expect(validOld['valid'], isFalse);

    // L'ancienne licence est transferee, la nouvelle est active.
    final (_, list) = await client.call('GET', '/api/licenses');
    final licenses = list['licenses'] as List<Object?>;
    expect(licenses, hasLength(2));
    final byId = {
      for (final l in licenses) (l as Map<String, Object?>)['id']: l,
    };
    expect((byId[licenseId] as Map)['status'], 'transferred');
    expect((byId[newLicenseId] as Map)['status'], 'active');
    // Aucun jeton complet dans les listes.
    expect(jsonEncode(list), isNot(contains(newToken)));

    // Historique des transferts.
    final (_, transfers) = await client.call('GET', '/api/transfers');
    final rows = transfers['transfers'] as List<Object?>;
    expect(rows, hasLength(1));
    final row = rows.first as Map<String, Object?>;
    expect(row['licenseId'], licenseId);
    expect(row['oldInstallationId'], 'APPAREIL-A');
    expect(row['newInstallationId'], 'APPAREIL-B');
    expect(row['reason'], 'Téléphone remplacé');

    // Detail d'une licence : appareils, journal, transferts.
    final (dStatus, detail) =
        await client.call('GET', '/api/licenses/$newLicenseId');
    expect(dStatus, HttpStatus.ok);
    final devices = detail['devices'] as List<Object?>;
    expect(devices, hasLength(1));
    expect((devices.first as Map)['installationId'], 'APPAREIL-B');
    final events = detail['events'] as List<Object?>;
    expect(
      events.any((e) =>
          (e as Map)['eventType'] == 'license.transferred'),
      isTrue,
    );
    expect(jsonEncode(detail), isNot(contains(newToken)));

    // Un transfert vers le meme appareil est refuse.
    final (sameStatus, sameBody) = await client.call(
      'POST',
      '/api/licenses/transfer',
      body: {
        'licenseId': newLicenseId,
        'newInstallationId': 'APPAREIL-B',
      },
    );
    expect(sameStatus, HttpStatus.badRequest);
    expect(sameBody['error'], isNotNull);

    // Une licence transferee ne peut pas etre transferee a nouveau.
    final (againStatus, _) = await client.call(
      'POST',
      '/api/licenses/transfer',
      body: {
        'licenseId': licenseId,
        'newInstallationId': 'APPAREIL-C',
      },
    );
    expect(againStatus, HttpStatus.badRequest);
  });

  test('export CSV : memes donnees que le CLI, jetons masques seulement',
      () async {
    await client.login();
    final (_, _, token) =
        await client.issueLicense(installationId: 'TEST-DEVICE-001');

    final (status, headers, bytes) =
        await client.callRaw('GET', '/api/export/licenses');
    expect(status, HttpStatus.ok);
    expect(headers.contentType?.mimeType, 'text/csv');
    expect(
      headers.value('content-disposition'),
      contains('export-licenses-'),
    );
    final csv = utf8.decode(bytes);
    expect(csv, contains('token_masked'));
    expect(csv, isNot(contains(token)));

    final (_, _, customersBytes) =
        await client.callRaw('GET', '/api/export/customers');
    expect(utf8.decode(customersBytes), contains('Fatima Zahra'));

    final (_, _, ordersBytes) =
        await client.callRaw('GET', '/api/export/orders');
    expect(utf8.decode(ordersBytes), contains('TDB-2026-0001'));

    final (badStatus, _, badBytes) =
        await client.callRaw('GET', '/api/export/inconnu');
    expect(badStatus, HttpStatus.badRequest);
    expect(utf8.decode(badBytes), contains('Export possible'));
  });

  test('versions : ajout et liste, type invalide refuse', () async {
    await client.login();
    final (status, release) = await client.call('POST', '/api/releases',
        body: {
          'version': '0.1.0',
          'buildNumber': 2,
          'type': 'release',
          'apkPath': 'build/app-release.apk',
        });
    expect(status, HttpStatus.created);
    expect(release['version'], '0.1.0');
    expect(release['buildNumber'], 2);

    final (_, list) = await client.call('GET', '/api/releases');
    final releases = list['releases'] as List<Object?>;
    expect(releases, hasLength(1));

    final (badStatus, badBody) = await client.call('POST', '/api/releases',
        body: {'version': '0.2.0', 'buildNumber': 3, 'type': 'beta'});
    expect(badStatus, HttpStatus.badRequest);
    expect(badBody['error'], isNotNull);
  });

  test('sauvegarde refusee sur une base en memoire', () async {
    await client.login();
    final (status, _, backupBytes) =
        await client.callRaw('GET', '/api/backup');
    expect(status, HttpStatus.badRequest);
    expect(backupBytes, isNotEmpty);
  });

  test('sauvegarde et restauration sur une base fichier', () async {
    // Base fichier temporaire, avec son propre serveur.
    final tmp = await Directory.systemTemp.createTemp('tadbiri-web-test-');
    addTearDown(() => tmp.delete(recursive: true));
    final dbPath = '${tmp.path}/admin.db';
    final fileDb = AdminDatabase.open(dbPath);
    addTearDown(fileDb.close);
    final (fileKeyPair, filePublicKey) = await _testKeyPair();
    await AdminAuth(fileDb)
        .createAdmin(username: 'admin', password: 'admin1234');
    final fileWeb = LicenseWebServer(
      db: fileDb,
      webDir: 'tools/web',
      signingKeyPairLoader: () async => fileKeyPair,
      verifierFactory: (installationId) =>
          LicenseVerifier.withPublicKey(
            installationId: installationId,
            publicKeyBase64: filePublicKey,
          ),
    );
    final fileServer = await fileWeb.start(host: '127.0.0.1', port: 0);
    addTearDown(() => fileServer.close(force: true));
    final fileClient =
        _Client(Uri.parse('http://127.0.0.1:${fileServer.port}'));
    await fileClient.login();

    // Un client, puis sauvegarde.
    await fileClient.call('POST', '/api/customers', body: {
      'name': 'Client A',
      'businessName': 'Commerce A',
      'city': 'Rabat',
      'phone': '0661000001',
    });
    final (bStatus, bHeaders, backupBytes) =
        await fileClient.callRaw('GET', '/api/backup');
    expect(bStatus, HttpStatus.ok);
    expect(bHeaders.contentType?.mimeType, 'application/octet-stream');
    expect(
      bHeaders.value('content-disposition'),
      contains('sauvegarde-tadbiri-admin-'),
    );
    // En-tete magique SQLite.
    expect(utf8.decode(backupBytes.sublist(0, 15)), 'SQLite format 3');

    // Un second client apres la sauvegarde : il doit disparaitre apres
    // restauration.
    await fileClient.call('POST', '/api/customers', body: {
      'name': 'Client B',
      'businessName': 'Commerce B',
      'city': 'Fes',
      'phone': '0661000002',
    });
    final (_, before) = await fileClient.call('GET', '/api/customers');
    expect((before['customers'] as List).length, 2);

    // Sans confirmation : refusee, base inchangee.
    final (noConfirmBody, noConfirmType) =
        _multipartBackup(backupBytes, confirm: '');
    final (ncStatus, _, _) = await fileClient.callRaw(
      'POST',
      '/api/restore',
      body: noConfirmBody,
      contentType: noConfirmType,
    );
    expect(ncStatus, HttpStatus.badRequest);

    // Fichier invalide : refuse, base inchangee.
    final (badBody, badType) =
        _multipartBackup(utf8.encode('ceci n\'est pas une base'));
    final (badStatus, _, _) = await fileClient.callRaw(
      'POST',
      '/api/restore',
      body: badBody,
      contentType: badType,
    );
    expect(badStatus, HttpStatus.badRequest);

    // Restauration de la sauvegarde : seul le client A subsiste, et la
    // session web est fermee (il faut se reconnecter).
    final (body, type) = _multipartBackup(backupBytes);
    final (rStatus, _, rBody) = await fileClient.callRaw(
      'POST',
      '/api/restore',
      body: body,
      contentType: type,
    );
    expect(rStatus, HttpStatus.ok);
    expect(utf8.decode(rBody), contains('restauree'));

    final (afterStatus, _) = await fileClient.call('GET', '/api/dashboard');
    expect(afterStatus, HttpStatus.unauthorized);

    await fileClient.login();
    final (_, after) = await fileClient.call('GET', '/api/customers');
    final customers = after['customers'] as List<Object?>;
    expect(customers, hasLength(1));
    expect(
      (customers.first as Map<String, Object?>)['name'],
      'Client A',
    );
  });
}
