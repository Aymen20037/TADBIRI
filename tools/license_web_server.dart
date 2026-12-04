// TADBIRI License Manager — interface web locale (premier + second
// increment).
//
// Serveur HTTP local uniquement (ADR-28, ADR-29) : un navigateur ne peut
// pas lire le fichier SQLite `tadbiri-admin.db` ni la cle privee
// `.keys/license_private.key`. Ce serveur, lance sur le PC de
// l'administrateur, sert l'interface web statique (`tools/web/`) et une
// petite API JSON ; il reutilise le code existant sans le reecrire :
// `tools/admin_db.dart` (base, 9 tables), `tools/admin_auth.dart`
// (mot de passe PBKDF2, verrouillage progressif, session 8 h) et
// `tools/license_issuer.dart` (emission v2, cle privee hors depot).
//
// Usage :
//   dart run tools/license_web_server.dart [--db <base>] [--port 8080]
//   puis ouvrir http://127.0.0.1:8080 dans le navigateur.
//
// Regles de securite :
// - ecoute uniquement sur 127.0.0.1 (localhost) : aucune exposition reseau,
//   aucune donnee envoyee sur Internet, tout hors ligne ;
// - session web par cookie HttpOnly (en memoire, 8 h), distincte de la
//   session fichier du CLI (`<base>.session`) ;
// - le jeton complet d'une licence n'est renvoye que dans la reponse
//   immediate d'emission ou de transfert (pour telecharger le fichier
//   .tdbl) ; les listes ne contiennent que la version masquee, jamais le
//   jeton, jamais la cle privee, jamais un mot de passe.
//
// Premier increment : connexion, tableau de bord, clients (liste + ajout),
// commandes (liste + ajout + paiement), licences (liste + emission avec
// telechargement .tdbl + verification), prix actuel et historique.
// Second increment (ADR-29) : transfert d'appareil, export CSV,
// sauvegarde et restauration, versions de l'application.
//
// Voir `docs/08-license-manager-web.md`.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import 'package:tadbiri/features/licensing/domain/license.dart';

import 'admin_auth.dart';
import 'admin_db.dart';
import 'license_issuer.dart';

/// Nom du cookie de session web.
const String webSessionCookieName = 'tadbiri_admin_session';

/// Port par defaut du serveur local.
const int defaultWebPort = 8080;

/// Hote par defaut : localhost uniquement, jamais 0.0.0.0.
const String defaultWebHost = '127.0.0.1';

final class _WebSession {
  const _WebSession({required this.username, required this.expiresAt});

  final String username;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().toUtc().isAfter(expiresAt);
}

/// Resultat d'une lecture multipart : champs texte + premier fichier.
final class _MultipartUpload {
  const _MultipartUpload({
    required this.fields,
    required this.fileBytes,
    required this.fileName,
  });

  final Map<String, String> fields;
  final List<int>? fileBytes;
  final String? fileName;
}

/// Serveur web du License Manager.
///
/// Une instance = une base administrative ouverte (la meme que le CLI,
/// `tadbiri-admin.db` par defaut) + des sessions web en memoire.
/// Le serveur est mono-isolat : les requetes sont traitees
/// sequentiellement, la connexion SQLite est partagee sans concurrence.
class LicenseWebServer {
  LicenseWebServer({
    required AdminDatabase db,
    String? webDir,
    String? dbPath,
    Future<SimpleKeyPair> Function()? signingKeyPairLoader,
    LicenseVerifier Function(String installationId)? verifierFactory,
  }) : _db = db,
       _auth = AdminAuth(db),
       _dbPath = dbPath ?? db.path,
       _webDir = webDir ?? _findWebDir(),
       _signingKeyPairLoader =
           signingKeyPairLoader ?? loadLicenseSigningKeyPair,
       _verifierFactory = verifierFactory;

  // Non finaux : la restauration ferme la base et la rouvre sur le
  // fichier restaure ; les sessions web sont alors invalidees.
  AdminDatabase _db;
  AdminAuth _auth;

  /// Chemin du fichier de base (`:memory:` pour une base en memoire :
  /// sauvegarde et restauration sont alors refusees).
  final String _dbPath;
  final String _webDir;
  final Future<SimpleKeyPair> Function() _signingKeyPairLoader;
  final LicenseVerifier Function(String installationId)? _verifierFactory;

  final Map<String, _WebSession> _sessions = {};

  AdminDatabase get db => _db;

  /// Demarre le serveur sur [host]:[port] (`port` 0 = port ephemere,
  /// utile pour les tests) et renvoie le [HttpServer].
  Future<HttpServer> start({String host = defaultWebHost, int port = defaultWebPort}) async {
    final server = await HttpServer.bind(host, port);
    server.listen(_handle);
    return server;
  }

  // -------------------------------------------------------------------------
  // Routage
  // -------------------------------------------------------------------------

  Future<void> _handle(HttpRequest request) async {
    try {
      final path = request.uri.path;
      if (path == '/' || path == '/index.html') {
        await _serveStatic(request, 'index.html', 'text/html; charset=utf-8');
        return;
      }
      if (path == '/app.js') {
        await _serveStatic(request, 'app.js', 'text/javascript; charset=utf-8');
        return;
      }
      if (path == '/style.css') {
        await _serveStatic(request, 'style.css', 'text/css; charset=utf-8');
        return;
      }
      if (path == '/favicon.ico') {
        request.response.statusCode = HttpStatus.noContent;
        await request.response.close();
        return;
      }
      if (path.startsWith('/api/')) {
        await _handleApi(request, path);
        return;
      }
      _json(request, HttpStatus.notFound, {'error': 'Page introuvable.'});
    } on Object catch (e) {
      // Jamais de trace technique brute au navigateur.
      stderr.writeln('Erreur serveur web : $e');
      _json(request, HttpStatus.internalServerError, {
        'error': 'Erreur interne du serveur. Reessayez.',
      });
    }
  }

  Future<void> _serveStatic(HttpRequest request, String file, String type) async {
    final target = File('$_webDir/$file');
    if (!await target.exists()) {
      _json(request, HttpStatus.notFound, {'error': 'Fichier introuvable.'});
      return;
    }
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.parse(type)
      ..headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    await request.response.addStream(target.openRead());
    await request.response.close();
  }

  // -------------------------------------------------------------------------
  // API JSON
  // -------------------------------------------------------------------------

  Future<void> _handleApi(HttpRequest request, String path) async {
    final method = request.method;
    final username = _sessionUsername(request);

    // Routes publiques (sans session).
    if (path == '/api/me' && method == 'GET') {
      _json(request, HttpStatus.ok, {'username': username});
      return;
    }
    if (path == '/api/login' && method == 'POST') {
      await _login(request);
      return;
    }
    if (path == '/api/setup' && method == 'POST') {
      await _setup(request);
      return;
    }
    if (path == '/api/logout' && method == 'POST') {
      _logout(request);
      return;
    }

    // Toutes les autres routes exigent une session administrateur.
    if (username == null) {
      _json(request, HttpStatus.unauthorized, {
        'error': 'Session administrateur requise. Connectez-vous.',
      });
      return;
    }

    switch ((method, path)) {
      case ('GET', '/api/dashboard'):
        _json(request, HttpStatus.ok, _dashboardJson());
      case ('GET', '/api/price'):
        _json(request, HttpStatus.ok, _priceJson());
      case ('GET', '/api/pricing'):
        _json(request, HttpStatus.ok, {
          'history': _db.pricingHistory().map(_pricingJson).toList(),
        });
      case ('POST', '/api/price'):
        await _setPrice(request, username);
      case ('GET', '/api/customers'):
        _json(request, HttpStatus.ok, {
          'customers': _db.listCustomers().map(_customerJson).toList(),
        });
      case ('POST', '/api/customers'):
        await _createCustomer(request);
      case ('GET', '/api/orders'):
        _json(request, HttpStatus.ok, {
          'orders': _db.listOrders().map(_orderJson).toList(),
        });
      case ('POST', '/api/orders'):
        await _createOrder(request);
      case ('GET', '/api/licenses'):
        _json(request, HttpStatus.ok, {
          'licenses': _db.listLicenses().map(_licenseJson).toList(),
        });
      case ('POST', '/api/licenses/issue'):
        await _issueLicense(request, username);
      case ('POST', '/api/licenses/verify'):
        await _verifyLicense(request);
      case ('POST', '/api/licenses/transfer'):
        await _transferLicense(request, username);
      case ('GET', '/api/transfers'):
        _json(request, HttpStatus.ok, {
          'transfers': _db.listTransfers().map(_transferJson).toList(),
        });
      case ('GET', '/api/backup'):
        await _downloadBackup(request);
      case ('POST', '/api/restore'):
        await _restoreBackup(request);
      case ('GET', '/api/releases'):
        _json(request, HttpStatus.ok, {
          'releases': _db.listReleases().map(_releaseJson).toList(),
        });
      case ('POST', '/api/releases'):
        await _createRelease(request);
      default:
        if (method == 'GET' && path.startsWith('/api/export/')) {
          await _exportCsv(request, path.substring('/api/export/'.length));
          return;
        }
        if (method == 'GET' && path.startsWith('/api/licenses/')) {
          await _licenseDetail(request, path.substring('/api/licenses/'.length));
          return;
        }
        if (method == 'POST' &&
            path.startsWith('/api/orders/') &&
            path.endsWith('/pay')) {
          await _payOrder(request, path);
          return;
        }
        _json(request, HttpStatus.notFound, {'error': 'Route inconnue.'});
    }
  }

  // -------------------------------------------------------------------------
  // Authentification web (cookie HttpOnly, 8 h)
  // -------------------------------------------------------------------------

  Future<void> _login(HttpRequest request) async {
    final body = await _readJson(request);
    final username = (body['username'] as String?)?.trim() ?? '';
    final password = body['password'] as String? ?? '';
    if (username.isEmpty || password.isEmpty) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Nom d\'utilisateur et mot de passe requis.',
      });
      return;
    }
    final result = await _auth.verify(username: username, password: password);
    switch (result.outcome) {
      case AdminAuthOutcome.success:
        _setSessionCookie(request, result.username!);
        _json(request, HttpStatus.ok, {'username': result.username});
      case AdminAuthOutcome.locked:
        _json(request, 423, {
          'error':
              'Compte verrouille. Reessayez dans '
              '${result.lockedFor!.inSeconds} s.',
          'lockedSeconds': result.lockedFor!.inSeconds,
        });
      case AdminAuthOutcome.wrongPassword:
        _json(request, HttpStatus.unauthorized, {
          'error':
              'Mot de passe incorrect '
              '(${result.remainingAttempts} essai(s) restant(s)).',
          'remainingAttempts': result.remainingAttempts,
        });
      case AdminAuthOutcome.noUser:
        _json(request, HttpStatus.unauthorized, {
          'error': 'Administrateur inconnu.',
        });
    }
  }

  /// Creation du premier administrateur, uniquement si la base n'en a
  /// aucun (equivalent web de `license_manager.dart init`).
  Future<void> _setup(HttpRequest request) async {
    if (_db.hasAdmin) {
      _json(request, HttpStatus.conflict, {
        'error': 'Un administrateur existe deja. Connectez-vous.',
      });
      return;
    }
    final body = await _readJson(request);
    final username = (body['username'] as String?)?.trim() ?? '';
    final password = body['password'] as String? ?? '';
    try {
      await _auth.createAdmin(username: username, password: password);
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
      return;
    } on StateError catch (e) {
      _json(request, HttpStatus.conflict, {'error': e.message});
      return;
    }
    _setSessionCookie(request, username);
    _json(request, HttpStatus.ok, {'username': username});
  }

  void _logout(HttpRequest request) {
    final token = _sessionToken(request);
    if (token != null) _sessions.remove(token);
    request.response.headers.add(HttpHeaders.setCookieHeader,
        '$webSessionCookieName=; HttpOnly; Path=/; SameSite=Lax; Max-Age=0');
    _json(request, HttpStatus.ok, {'ok': true});
  }

  void _setSessionCookie(HttpRequest request, String username) {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final token = base64UrlEncode(bytes).replaceAll('=', '');
    _sessions[token] = _WebSession(
      username: username,
      expiresAt: DateTime.now().toUtc().add(adminSessionValidity),
    );
    request.response.headers.add(HttpHeaders.setCookieHeader,
        '$webSessionCookieName=$token; HttpOnly; Path=/; SameSite=Lax; '
        'Max-Age=${adminSessionValidity.inSeconds}');
  }

  String? _sessionToken(HttpRequest request) {
    final cookies = request.headers[HttpHeaders.cookieHeader];
    if (cookies == null) return null;
    for (final header in cookies) {
      for (final part in header.split(';')) {
        final trimmed = part.trim();
        if (trimmed.startsWith('$webSessionCookieName=')) {
          return trimmed.substring(webSessionCookieName.length + 1);
        }
      }
    }
    return null;
  }

  String? _sessionUsername(HttpRequest request) {
    final token = _sessionToken(request);
    if (token == null) return null;
    final session = _sessions[token];
    if (session == null || session.isExpired) {
      _sessions.remove(token);
      return null;
    }
    return session.username;
  }

  // -------------------------------------------------------------------------
  // Tableau de bord, prix, clients, commandes, licences
  // -------------------------------------------------------------------------

  Map<String, Object?> _dashboardJson() {
    final s = _db.dashboard();
    return {
      'customers': s.customers,
      'orders': s.orders,
      'licenses': s.licenses,
      'revenuePaidCents': s.revenuePaidCents,
      'revenuePaid': formatCents(s.revenuePaidCents),
      'ordersPaid': s.ordersPaid,
      'ordersPending': s.ordersPending,
      'licensesActive': s.licensesActive,
      'licensesTransferred': s.licensesTransferred,
      'supportOngoing': s.supportOngoing,
      'supportEnded': s.supportEnded,
    };
  }

  Map<String, Object?> _priceJson() {
    final current = _db.currentPrice();
    return {
      'current': _pricingJson(current),
      'history': _db.pricingHistory().map(_pricingJson).toList(),
    };
  }

  Future<void> _setPrice(HttpRequest request, String username) async {
    final body = await _readJson(request);
    final priceRaw = body['price'];
    if (priceRaw == null || priceRaw.toString().trim().isEmpty) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Prix requis (ex. 450).',
      });
      return;
    }
    try {
      final effectiveFrom = _parseDate(body['effectiveFrom']);
      final entry = _db.setPrice(
        priceCents: dhToCents(priceRaw.toString()),
        currency: (body['currency'] as String?)?.trim().isEmpty == true
            ? adminDefaultCurrency
            : (body['currency'] as String?)?.trim() ?? adminDefaultCurrency,
        effectiveFrom: effectiveFrom,
        createdBy: username,
      );
      _json(request, HttpStatus.ok, _pricingJson(entry));
    } on FormatException catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    }
  }

  Future<void> _createCustomer(HttpRequest request) async {
    final body = await _readJson(request);
    try {
      final customer = _db.createCustomer(
        name: _string(body, 'name'),
        businessName: _string(body, 'businessName'),
        city: _string(body, 'city'),
        phone: _string(body, 'phone'),
        address: _optionalString(body, 'address'),
        notes: _optionalString(body, 'notes'),
      );
      _json(request, HttpStatus.created, _customerJson(customer));
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    }
  }

  Future<void> _createOrder(HttpRequest request) async {
    final body = await _readJson(request);
    try {
      final priceRaw = body['price'];
      final order = _db.createOrder(
        customerId: _string(body, 'customerId'),
        priceCents: priceRaw == null || priceRaw.toString().trim().isEmpty
            ? null
            : dhToCents(priceRaw.toString()),
        currency: _optionalString(body, 'currency'),
        paymentStatus: _optionalString(body, 'paymentStatus') ?? 'pending',
        paymentMethod: _optionalString(body, 'paymentMethod'),
      );
      _json(request, HttpStatus.created, _orderJson(order));
    } on FormatException catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    }
  }

  Future<void> _payOrder(HttpRequest request, String path) async {
    final id = path.substring('/api/orders/'.length, path.length - '/pay'.length);
    final body = await _readJson(request);
    try {
      final order = _db.markOrderPaid(
        orderId: _resolveOrderId(id),
        paymentMethod: _optionalString(body, 'paymentMethod'),
      );
      _json(request, HttpStatus.ok, _orderJson(order));
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    }
  }

  Future<void> _issueLicense(HttpRequest request, String username) async {
    final body = await _readJson(request);
    final orderRef = _optionalString(body, 'order');
    final installationId = _optionalString(body, 'installationId');
    if (orderRef == null || orderRef.isEmpty) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Commande requise (numero, ex. TDB-2026-0001).',
      });
      return;
    }
    if (installationId == null || installationId.isEmpty) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Identifiant d\'installation requis.',
      });
      return;
    }
    try {
      final orderId = _resolveOrderId(orderRef);
      final keyPair = await _signingKeyPairLoader();
      final result = await _db.issueLicense(
        orderId: orderId,
        installationId: installationId,
        keyPair: keyPair,
        adminUsername: username,
        verifyWith: _verifierFactory == null
            ? null
            : (id) => _verifierFactory(id),
      );
      // Le jeton complet n'est renvoye qu'ici, pour telecharger le
      // fichier .tdbl immediatement : il n'est jamais stocke, ni
      // renvoye par les listes.
      _json(request, HttpStatus.created, {
        'licenseId': result.license.id,
        'orderNumber': _db.getOrder(orderId)?.orderNumber,
        'installationId': installationId,
        'updatesUntil': _isoDate(result.license.updatesUntil),
        'token': result.token,
        'tokenMasked': result.license.tokenMasked,
        'fileName': 'licence-${result.license.id}.tdbl',
      });
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    } on StateError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    }
  }

  Future<void> _verifyLicense(HttpRequest request) async {
    final body = await _readJson(request);
    final token = (body['token'] as String?)?.trim() ?? '';
    final installationId =
        (body['installationId'] as String?)?.trim() ?? 'verification';
    if (token.isEmpty) {
      _json(request, HttpStatus.badRequest, {'error': 'Jeton requis.'});
      return;
    }
    final verifier = _verifierFactory == null
        ? LicenseVerifier(installationId: installationId)
        : _verifierFactory(installationId);
    final result = await verifier.verify(token);
    if (!result.isValid) {
      _json(request, HttpStatus.ok, {
        'valid': false,
        'reason': result.reason?.name,
        'message': result.message,
      });
      return;
    }
    final p = result.payload!;
    _json(request, HttpStatus.ok, {
      'valid': true,
      'licenseId': p.licenseId,
      'product': p.product,
      'country': p.country,
      'licenseType': p.licenseType,
      'updatesUntil': _isoDate(p.updatesUntil),
      'keyId': p.keyId,
    });
  }

  // -------------------------------------------------------------------------
  // Second increment (ADR-29) : transfert, export CSV, sauvegarde /
  // restauration, versions de l'application. Chaque handler reutilise le
  // code CLI existant (AdminDatabase) sans le reecrire.
  // -------------------------------------------------------------------------

  /// Transfert d'appareil : nouvelle licence pour le nouvel appareil,
  /// ancienne licence marquee `transferred`. Le jeton complet de la
  /// nouvelle licence n'est renvoye qu'ici, pour telecharger le .tdbl.
  Future<void> _transferLicense(HttpRequest request, String username) async {
    final body = await _readJson(request);
    final licenseId = _optionalString(body, 'licenseId');
    final newInstallationId = _optionalString(body, 'newInstallationId');
    final reason = _optionalString(body, 'reason');
    if (licenseId == null || licenseId.isEmpty) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Licence requise.',
      });
      return;
    }
    if (newInstallationId == null || newInstallationId.isEmpty) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Nouvel identifiant d\'installation requis.',
      });
      return;
    }
    try {
      final keyPair = await _signingKeyPairLoader();
      final result = await _db.transferLicense(
        licenseId: licenseId,
        newInstallationId: newInstallationId,
        keyPair: keyPair,
        reason: reason,
        adminUsername: username,
        verifyWith: _verifierFactory == null
            ? null
            : (id) => _verifierFactory(id),
      );
      _json(request, HttpStatus.created, {
        'oldLicenseId': licenseId,
        'licenseId': result.license.id,
        'newInstallationId': newInstallationId,
        'updatesUntil': _isoDate(result.license.updatesUntil),
        'token': result.token,
        'tokenMasked': result.license.tokenMasked,
        'fileName': 'licence-${result.license.id}.tdbl',
      });
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    } on StateError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    }
  }

  /// Detail d'une licence : appareils, journal et transferts associes.
  /// Le jeton complet n'y figure jamais (version masquee uniquement).
  Future<void> _licenseDetail(HttpRequest request, String id) async {
    final license = _db.getLicense(Uri.decodeComponent(id));
    if (license == null) {
      _json(request, HttpStatus.notFound, {
        'error': 'Licence introuvable : $id',
      });
      return;
    }
    final transfers = _db
        .listTransfers()
        .where((t) => t.licenseId == license.id)
        .map(_transferJson)
        .toList();
    _json(request, HttpStatus.ok, {
      'license': _licenseJson(license),
      'devices': _db
          .devicesForLicense(license.id)
          .map(_deviceJson)
          .toList(),
      'events': _db
          .listEvents(licenseId: license.id)
          .map(_eventJson)
          .toList(),
      'transfers': transfers,
    });
  }

  /// Export CSV d'une table (`customers`, `orders` ou `licenses`), meme
  /// format que le CLI. Les jetons complets ne sont jamais exportes.
  Future<void> _exportCsv(HttpRequest request, String type) async {
    final table = switch (type) {
      'customers' => 'CUSTOMERS',
      'orders' => 'ORDERS',
      'licenses' => 'LICENSES',
      _ => null,
    };
    if (table == null) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Export possible : customers, orders, licenses.',
      });
      return;
    }
    try {
      final csv = _db.exportCsv(table);
      final stamp = _isoDate(DateTime.now().toUtc());
      _download(
        request,
        utf8.encode(csv),
        'text/csv; charset=utf-8',
        'export-$type-$stamp.csv',
      );
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    }
  }

  /// Sauvegarde : copie de la base apres controle d'integrite (meme code
  /// que le CLI), telechargee comme fichier `.db`. Refusee sur une base
  /// en memoire.
  Future<void> _downloadBackup(HttpRequest request) async {
    if (_dbPath == ':memory:') {
      _json(request, HttpStatus.badRequest, {
        'error': 'Impossible de sauvegarder une base en memoire.',
      });
      return;
    }
    final stamp = _isoDate(DateTime.now().toUtc());
    final tmp = await Directory.systemTemp.createTemp('tadbiri-backup-');
    try {
      final outPath = '${tmp.path}/sauvegarde-tadbiri-admin-$stamp.db';
      _db.backupTo(outPath);
      final bytes = await File(outPath).readAsBytes();
      _download(
        request,
        bytes,
        'application/octet-stream',
        'sauvegarde-tadbiri-admin-$stamp.db',
      );
    } on StateError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    } finally {
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    }
  }

  /// Restauration : le fichier `.db` est envoye en multipart (champ
  /// `backup`), avec une confirmation explicite (champ `confirm` =
  /// `oui`). Le fichier est controle (integrite + base administrative)
  /// avant de remplacer la base actuelle, comme dans le CLI. La base
  /// ouverte est fermee puis rouverte sur le fichier restaure, et
  /// toutes les sessions web sont invalidees : il faut se reconnecter.
  Future<void> _restoreBackup(HttpRequest request) async {
    if (_dbPath == ':memory:') {
      _json(request, HttpStatus.badRequest, {
        'error': 'Impossible de restaurer une base en memoire.',
      });
      return;
    }
    final upload = await _readMultipart(request);
    final confirm = (upload.fields['confirm'] ?? '').trim().toLowerCase();
    if (confirm != 'oui' && confirm != 'yes' && confirm != 'true') {
      _json(request, HttpStatus.badRequest, {
        'error':
            'Restauration non confirmee : cochez la case de confirmation.',
      });
      return;
    }
    final fileBytes = upload.fileBytes;
    if (fileBytes == null || fileBytes.isEmpty) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Fichier de sauvegarde requis.',
      });
      return;
    }
    final tmp = await Directory.systemTemp.createTemp('tadbiri-restore-');
    try {
      final tmpPath = '${tmp.path}/sauvegarde.db';
      await File(tmpPath).writeAsBytes(fileBytes);
      // Controle + copie par le code existant ; en cas d'erreur, la base
      // actuelle n'est pas touchee : on la rouvre simplement.
      _db.close();
      try {
        AdminDatabase.restoreFrom(tmpPath, _dbPath);
        _db = AdminDatabase.open(_dbPath);
        _auth = AdminAuth(_db);
        _sessions.clear();
      } catch (e) {
        _db = AdminDatabase.open(_dbPath);
        _auth = AdminAuth(_db);
        rethrow;
      }
      _json(request, HttpStatus.ok, {
        'ok': true,
        'message':
            'Base restauree. Reconnectez-vous : la session a ete fermee.',
      });
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    } on StateError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    } finally {
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    }
  }

  /// Versions de l'application : liste et ajout (meme code que le CLI).
  Future<void> _createRelease(HttpRequest request) async {
    final body = await _readJson(request);
    final version = _optionalString(body, 'version');
    final type = _optionalString(body, 'type');
    final buildRaw = body['buildNumber'];
    if (version == null || version.isEmpty) {
      _json(request, HttpStatus.badRequest, {'error': 'Version requise.'});
      return;
    }
    final buildNumber = buildRaw is num
        ? buildRaw.toInt()
        : int.tryParse(buildRaw?.toString() ?? '');
    if (buildNumber == null) {
      _json(request, HttpStatus.badRequest, {
        'error': 'Numero de build requis (entier).',
      });
      return;
    }
    try {
      final release = _db.recordAppRelease(
        version: version,
        buildNumber: buildNumber,
        type: type ?? 'release',
        apkPath: _optionalString(body, 'apkPath'),
        notes: _optionalString(body, 'notes'),
      );
      _json(request, HttpStatus.created, _releaseJson(release));
    } on ArgumentError catch (e) {
      _json(request, HttpStatus.badRequest, {'error': e.message});
    }
  }

  String _resolveOrderId(String ref) {
    final byNumber = _db.getOrderByNumber(ref);
    if (byNumber != null) return byNumber.id;
    final byId = _db.getOrder(ref);
    if (byId != null) return byId.id;
    throw ArgumentError('Commande introuvable : $ref');
  }

  // -------------------------------------------------------------------------
  // Serialisation JSON (jamais de jeton complet, jamais de mot de passe)
  // -------------------------------------------------------------------------

  Map<String, Object?> _pricingJson(PricingEntry e) => {
    'id': e.id,
    'priceCents': e.priceCents,
    'price': formatCents(e.priceCents),
    'currency': e.currency,
    'effectiveFrom': _isoDate(e.effectiveFrom),
    'createdAt': _isoDate(e.createdAt),
    'createdBy': e.createdBy,
  };

  Map<String, Object?> _customerJson(AdminCustomer c) => {
    'id': c.id,
    'name': c.name,
    'businessName': c.businessName,
    'city': c.city,
    'phone': c.phone,
    'address': c.address,
    'notes': c.notes,
    'createdAt': _isoDate(c.createdAt),
  };

  Map<String, Object?> _orderJson(AdminOrder o) {
    final customer = _db.getCustomer(o.customerId);
    return {
      'id': o.id,
      'orderNumber': o.orderNumber,
      'customerId': o.customerId,
      'customerName': customer?.name,
      'businessName': customer?.businessName,
      'product': o.product,
      'pricePaidCents': o.pricePaidCents,
      'pricePaid': formatCents(o.pricePaidCents),
      'currency': o.currency,
      'orderDate': _isoDate(o.orderDate),
      'paymentStatus': o.paymentStatus,
      'paymentMethod': o.paymentMethod,
      'paidAt': o.paidAt == null ? null : _isoDate(o.paidAt!),
      'updatesStart': _isoDate(o.updatesStart),
      'updatesEnd': _isoDate(o.updatesEnd),
      'supportStart': _isoDate(o.supportStart),
      'supportEnd': _isoDate(o.supportEnd),
    };
  }

  Map<String, Object?> _licenseJson(AdminLicense l) {
    final order = l.orderId == null ? null : _db.getOrder(l.orderId!);
    final customer = l.customerId == null
        ? null
        : _db.getCustomer(l.customerId!);
    return {
      'id': l.id,
      'orderNumber': order?.orderNumber,
      'customerName': customer?.name,
      'installationId': l.installationId,
      'tokenMasked': l.tokenMasked,
      'schemaVersion': l.schemaVersion,
      'product': l.product,
      'country': l.country,
      'licenseType': l.licenseType,
      'maxDevices': l.maxDevices,
      'issuedAt': _isoDate(l.issuedAt),
      'purchasedAt': _isoDate(l.purchasedAt),
      'updatesUntil': _isoDate(l.updatesUntil),
      'expiresAt': _isoDate(l.expiresAt),
      'appVersionMin': l.appVersionMin,
      'appVersionMax': l.appVersionMax,
      'keyId': l.keyId,
      'status': l.status,
      'createdAt': _isoDate(l.createdAt),
    };
  }

  Map<String, Object?> _transferJson(LicenseTransfer t) => {
    'id': t.id,
    'licenseId': t.licenseId,
    'oldInstallationId': t.oldInstallationId,
    'newInstallationId': t.newInstallationId,
    'reason': t.reason,
    'transferredAt': _isoDate(t.transferredAt),
    'adminUsername': t.adminUsername,
  };

  Map<String, Object?> _deviceJson(AdminDevice d) => {
    'id': d.id,
    'licenseId': d.licenseId,
    'installationId': d.installationId,
    'status': d.status,
    'associatedAt': _isoDate(d.associatedAt),
    'releasedAt': d.releasedAt == null ? null : _isoDate(d.releasedAt!),
  };

  Map<String, Object?> _eventJson(LicenseEvent e) => {
    'id': e.id,
    'licenseId': e.licenseId,
    'eventType': e.eventType,
    'detail': e.detail,
    'createdAt': _isoDate(e.createdAt),
    'adminUsername': e.adminUsername,
  };

  Map<String, Object?> _releaseJson(AppRelease r) => {
    'id': r.id,
    'version': r.version,
    'buildNumber': r.buildNumber,
    'type': r.type,
    'apkPath': r.apkPath,
    'createdAt': _isoDate(r.createdAt),
    'notes': r.notes,
  };

  // -------------------------------------------------------------------------
  // Utilitaires HTTP / JSON
  // -------------------------------------------------------------------------

  static String _findWebDir() {
    final candidates = <String>[
      // Lance via `dart run tools/license_web_server.dart` : le script est
      // dans tools/, l'interface est dans tools/web/.
      '${File(Platform.script.toFilePath()).parent.path}/web',
      // Tests : le repertoire courant est la racine du projet.
      '${Directory.current.path}/tools/web',
      'tools/web',
    ];
    for (final candidate in candidates) {
      if (File('$candidate/index.html').existsSync()) return candidate;
    }
    return candidates.first;
  }

  Future<Map<String, Object?>> _readJson(HttpRequest request) async {
    final raw = await utf8.decoder.bind(request).join();
    if (raw.trim().isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) return {};
    return decoded;
  }

  void _json(HttpRequest request, int status, Map<String, Object?> body) {
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..headers.set(HttpHeaders.cacheControlHeader, 'no-store')
      ..write(jsonEncode(body))
      ..close();
  }

  /// Reponse de telechargement : octets + `Content-Disposition: attachment`.
  void _download(
    HttpRequest request,
    List<int> bytes,
    String contentType,
    String fileName,
  ) {
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.parse(contentType)
      ..headers.set(HttpHeaders.cacheControlHeader, 'no-store')
      ..headers.set(
        HttpHeaders.contentDisposition,
        'attachment; filename="$fileName"',
      )
      ..headers.contentLength = bytes.length
      ..add(bytes)
      ..close();
  }

  /// Lecture d'un envoi `multipart/form-data` (restauration) sans
  /// dependance externe. Renvoie les champs texte et le premier fichier.
  /// Les octets du fichier sont extraits sans decodage texte, pour ne
  /// pas corrompre une base SQLite.
  Future<_MultipartUpload> _readMultipart(HttpRequest request) async {
    final boundary = request.headers.contentType?.parameters['boundary'];
    if (boundary == null || boundary.isEmpty) {
      throw ArgumentError('Envoi multipart attendu (fichier .db).');
    }
    final bytes = await request.fold<List<int>>(
      <int>[],
      (acc, chunk) => acc..addAll(chunk),
    );
    const maxBytes = 50 * 1024 * 1024;
    if (bytes.length > maxBytes) {
      throw ArgumentError('Fichier trop volumineux (limite : 50 Mo).');
    }
    final delimiter = utf8.encode('--$boundary');
    final fields = <String, String>{};
    List<int>? fileBytes;
    String? fileName;
    var cursor = 0;
    while (true) {
      final start = _indexOf(bytes, delimiter, cursor);
      if (start < 0) break;
      var partStart = start + delimiter.length;
      // Derniere limite : `--boundary--`.
      if (partStart + 2 <= bytes.length &&
          bytes[partStart] == 45 &&
          bytes[partStart + 1] == 45) {
        break;
      }
      // Sauter le CRLF apres la limite.
      if (partStart + 2 <= bytes.length &&
          bytes[partStart] == 13 &&
          bytes[partStart + 1] == 10) {
        partStart += 2;
      }
      final headerEnd = _indexOf(
        bytes,
        const [13, 10, 13, 10],
        partStart,
      );
      if (headerEnd < 0) break;
      final headers = latin1.decode(bytes.sublist(partStart, headerEnd));
      final bodyStart = headerEnd + 4;
      final next = _indexOf(bytes, delimiter, bodyStart);
      if (next < 0) break;
      var bodyEnd = next;
      // Retirer le CRLF qui precede la limite suivante.
      if (bodyEnd >= 2 &&
          bytes[bodyEnd - 2] == 13 &&
          bytes[bodyEnd - 1] == 10) {
        bodyEnd -= 2;
      }
      final name = RegExp(r'name="([^"]*)"').firstMatch(headers)?.group(1);
      final file = RegExp(r'filename="([^"]*)"')
          .firstMatch(headers)
          ?.group(1);
      if (name != null) {
        if (file != null) {
          fileBytes = bytes.sublist(bodyStart, bodyEnd);
          fileName = file;
        } else {
          fields[name] = utf8.decode(bytes.sublist(bodyStart, bodyEnd)).trim();
        }
      }
      cursor = next;
    }
    return _MultipartUpload(fields: fields, fileBytes: fileBytes, fileName: fileName);
  }

  int _indexOf(List<int> bytes, List<int> pattern, int from) {
    outer:
    for (var i = from; i + pattern.length <= bytes.length; i++) {
      for (var j = 0; j < pattern.length; j++) {
        if (bytes[i + j] != pattern[j]) continue outer;
      }
      return i;
    }
    return -1;
  }

  String _string(Map<String, Object?> body, String key) =>
      (body[key] as String?)?.trim() ?? '';

  String? _optionalString(Map<String, Object?> body, String key) {
    final value = (body[key] as String?)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text)?.toUtc();
  }

  static String _isoDate(DateTime? date) =>
      date == null ? '' : date.toIso8601String().substring(0, 10);
}

/// Point d'entree : `dart run tools/license_web_server.dart`.
///
/// Options : `--db <base>` (defaut : `tadbiri-admin.db`, la meme base que
/// le CLI), `--port <port>` (defaut : 8080), `--host <hote>` (defaut :
/// 127.0.0.1, localhost uniquement).
Future<void> main(List<String> args) async {
  var dbPath = defaultAdminDbPath;
  var port = defaultWebPort;
  var host = defaultWebHost;
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--db' && i + 1 < args.length) dbPath = args[++i];
    if (args[i] == '--port' && i + 1 < args.length) {
      port = int.tryParse(args[++i]) ?? defaultWebPort;
    }
    if (args[i] == '--host' && i + 1 < args.length) host = args[++i];
    if (args[i] == '--help' || args[i] == '-h') {
      stdout.writeln(
        'TADBIRI License Manager — interface web locale.\n'
        'Usage : dart run tools/license_web_server.dart '
        '[--db <base>] [--port 8080] [--host 127.0.0.1]\n'
        'Puis ouvrir http://127.0.0.1:8080 dans le navigateur.',
      );
      return;
    }
  }
  if (host != '127.0.0.1' && host != 'localhost') {
    stderr.writeln(
      'Refuse : le serveur ne doit ecouter que sur localhost '
      '(127.0.0.1).',
    );
    exit(64);
  }
  final db = AdminDatabase.open(dbPath);
  final server = LicenseWebServer(db: db);
  try {
    final bound = await server.start(host: host, port: port);
    stdout.writeln(
      'TADBIRI License Manager — interface web : '
      'http://127.0.0.1:${bound.port} (base : $dbPath)',
    );
    stdout.writeln(
      'Serveur local uniquement, aucune donnee envoyee sur Internet. '
      'Arreter avec Ctrl+C.',
    );
    // Le serveur tourne tant que le processus vit.
    await Future<void>.delayed(const Duration(days: 3650));
  } finally {
    db.close();
  }
}
