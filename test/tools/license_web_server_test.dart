// Tests du serveur web du License Manager (premier increment).
//
// Serveur demarre sur un port ephemere, base en memoire, paire de cles
// Ed25519 jetable (le verificateur de production n'est jamais utilise :
// `verifierFactory` injecte la cle publique jetable). Aucune licence
// commerciale n'est emise ici.
import 'dart:convert';
import 'dart:io';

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
    final setCookie = response.headers[HttpHeaders.setCookieHeader];
    if (setCookie != null && setCookie.isNotEmpty) {
      _cookie = setCookie.first.split(';').first;
    }
    final parsed = raw.isEmpty
        ? <String, Object?>{}
        : jsonDecode(raw) as Map<String, Object?>;
    return (response.statusCode, parsed);
  }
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

  test('la page d\'accueil sert l\'interface', () async {
    final request = await HttpClient().getUrl(
      Uri.parse('http://127.0.0.1:${server.port}/'),
    );
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    expect(response.statusCode, HttpStatus.ok);
    expect(body, contains('TADBIRI'));
    expect(body, contains('Tableau de bord'));
  });

  test('le tableau de bord exige une session', () async {
    final (status, body) = await client.call('GET', '/api/dashboard');
    expect(status, HttpStatus.unauthorized);
    expect(body['error'], isNotNull);
  });

  test('login : mot de passe incorrect refuse, puis connexion reussie',
      () async {
    final (badStatus, _) = await client.call('POST', '/api/login',
        body: {'username': 'admin', 'password': 'mauvais-mdp'});
    expect(badStatus, HttpStatus.unauthorized);

    final (status, body) = await client.call('POST', '/api/login',
        body: {'username': 'admin', 'password': 'admin1234'});
    expect(status, HttpStatus.ok);
    expect(body['username'], 'admin');

    final (meStatus, me) = await client.call('GET', '/api/me');
    expect(meStatus, HttpStatus.ok);
    expect(me['username'], 'admin');
  });

  test('tableau de bord : memes chiffres que le CLI, base vide', () async {
    await client.call('POST', '/api/login',
        body: {'username': 'admin', 'password': 'admin1234'});
    final (status, body) = await client.call('GET', '/api/dashboard');
    expect(status, HttpStatus.ok);
    expect(body['customers'], 0);
    expect(body['orders'], 0);
    expect(body['licenses'], 0);
    expect(body['revenuePaidCents'], 0);
    expect(body['ordersPaid'], 0);
    expect(body['ordersPending'], 0);
    expect(body['licensesActive'], 0);
    expect(body['licensesTransferred'], 0);
    expect(body['supportOngoing'], 0);
    expect(body['supportEnded'], 0);
  });

  test('prix : 400 DH par defaut, modifiable, historique conserve',
      () async {
    await client.call('POST', '/api/login',
        body: {'username': 'admin', 'password': 'admin1234'});
    final (_, price) = await client.call('GET', '/api/price');
    final current = price['current'] as Map<String, Object?>;
    expect(current['priceCents'], 40000);
    expect(current['currency'], 'MAD');

    final (status, updated) = await client.call('POST', '/api/price',
        body: {'price': '450'});
    expect(status, HttpStatus.ok);
    expect(updated['priceCents'], 45000);

    final (_, after) = await client.call('GET', '/api/price');
    final history = after['history'] as List<Object?>;
    expect(history, hasLength(2));
  });

  test('parcours complet : client, commande figee a 400 DH, licence v2',
      () async {
    await client.call('POST', '/api/login',
        body: {'username': 'admin', 'password': 'admin1234'});

    final (cStatus, customer) = await client.call('POST', '/api/customers',
        body: {
          'name': 'Fatima Zahra',
          'businessName': 'Epicerie Al Baraka',
          'city': 'Casablanca',
          'phone': '0661000000',
        });
    expect(cStatus, HttpStatus.created);
    final customerId = customer['id'] as String;

    // Le prix actuel passe a 450 DH apres la creation de la commande :
    // la commande doit garder 400 DH.
    final (oStatus, order) = await client.call('POST', '/api/orders',
        body: {
          'customerId': customerId,
          'paymentStatus': 'paid',
          'paymentMethod': 'especes',
        });
    expect(oStatus, HttpStatus.created);
    expect(order['pricePaidCents'], 40000);
    expect(order['orderNumber'], 'TDB-2026-0001');
    final orderNumber = order['orderNumber'] as String;

    await client.call('POST', '/api/price', body: {'price': '450'});
    final (_, again) = await client.call('GET', '/api/orders');
    final orders = again['orders'] as List<Object?>;
    final kept = orders.first as Map<String, Object?>;
    expect(kept['pricePaidCents'], 40000);

    final (iStatus, issued) = await client.call(
      'POST',
      '/api/licenses/issue',
      body: {'order': orderNumber, 'installationId': 'TEST-DEVICE-001'},
    );
    expect(iStatus, HttpStatus.created);
    final token = issued['token'] as String;
    expect(token, startsWith('TDB1.'));
    expect(issued['updatesUntil'], isNotNull);

    // Les listes ne contiennent jamais le jeton complet.
    final (_, list) = await client.call('GET', '/api/licenses');
    final licenses = list['licenses'] as List<Object?>;
    expect(licenses, hasLength(1));
    final listed = licenses.first as Map<String, Object?>;
    expect(listed['tokenMasked'], isNotNull);
    expect(listed.containsKey('token'), isFalse);
    expect(jsonEncode(list), isNot(contains(token)));

    // Verification du jeton emis, avec le meme appareil.
    final (vStatus, verified) = await client.call(
      'POST',
      '/api/licenses/verify',
      body: {'token': token, 'installationId': 'TEST-DEVICE-001'},
    );
    expect(vStatus, HttpStatus.ok);
    expect(verified['valid'], isTrue);
    expect(verified['licenseId'], issued['licenseId']);
    expect(verified['product'], 'TADBIRI');

    // Verification avec un autre appareil : invalide.
    final (_, other) = await client.call(
      'POST',
      '/api/licenses/verify',
      body: {'token': token, 'installationId': 'AUTRE-APPAREIL'},
    );
    expect(other['valid'], isFalse);

    final (_, stats) = await client.call('GET', '/api/dashboard');
    expect(stats['customers'], 1);
    expect(stats['orders'], 1);
    expect(stats['licenses'], 1);
    expect(stats['revenuePaidCents'], 40000);
    expect(stats['ordersPaid'], 1);
    expect(stats['licensesActive'], 1);
    expect(stats['supportOngoing'], 1);
  });

  test('deconnexion : le tableau de bord redevient inaccessible', () async {
    await client.call('POST', '/api/login',
        body: {'username': 'admin', 'password': 'admin1234'});
    final (status, _) = await client.call('POST', '/api/logout', body: {});
    expect(status, HttpStatus.ok);
    final (afterStatus, _) = await client.call('GET', '/api/dashboard');
    expect(afterStatus, HttpStatus.unauthorized);
  });

  test('creation du premier admin via /api/setup quand la base est vide',
      () async {
    final emptyDb = AdminDatabase.openInMemory();
    addTearDown(emptyDb.close);
    final setupWeb = LicenseWebServer(db: emptyDb, webDir: 'tools/web');
    final setupServer = await setupWeb.start(host: '127.0.0.1', port: 0);
    addTearDown(() => setupServer.close(force: true));
    final setupClient = _Client(
      Uri.parse('http://127.0.0.1:${setupServer.port}'),
    );
    final (status, body) = await setupClient.call('POST', '/api/setup',
        body: {'username': 'admin', 'password': 'admin1234'});
    expect(status, HttpStatus.ok);
    expect(body['username'], 'admin');
    final (meStatus, me) = await setupClient.call('GET', '/api/me');
    expect(meStatus, HttpStatus.ok);
    expect(me['username'], 'admin');
  });
}
