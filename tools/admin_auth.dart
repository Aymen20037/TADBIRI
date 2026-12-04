// Authentification administrateur locale du License Manager.
//
// Motif repris du projet (ADR-16, `lib/core/security/pin_hasher.dart` et
// `auth_service.dart`) : PBKDF2-HMAC-SHA256, 100 000 iterations, sel
// aleatoire de 16 octets, comparaison a temps constant, verrouillage
// progressif apres 5 echecs (30 s, puis doublement, plafonne a 15 min).
// Difference : ici c'est un **mot de passe** (8 caracteres minimum), pas
// un PIN de 4-6 chiffres — le PIN est trop faible pour un outil qui detient
// la cle de signature des licences.
//
// Le mot de passe n'est jamais stocke en clair, jamais dans Git, jamais
// journalise. La session locale est un fichier JSON a cote de la base
// (`<base>.session`, droits 0600 quand le systeme le permet), valable 8 h.
//
// Decision a confirmer par Aymen (ADR-26) : ce mecanisme simple suffit
// pour un outil mono-administrateur hors ligne ; une gestion multi-admin
// avec roles pourra etre ajoutee plus tard sans changer la base.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'admin_db.dart';

/// Duree de validite d'une session administrateur.
const Duration adminSessionValidity = Duration(hours: 8);

/// Nombre d'echecs avant le premier verrouillage.
const int adminMaxAttempts = 5;

/// Longueur minimale du mot de passe administrateur.
const int adminMinPasswordLength = 8;

final class AdminAuthResult {
  const AdminAuthResult._({
    required this.outcome,
    this.username,
    this.remainingAttempts = 0,
    this.lockedFor,
  });

  const AdminAuthResult.success(String username)
    : this._(outcome: AdminAuthOutcome.success, username: username);

  const AdminAuthResult.wrongPassword({required int remainingAttempts})
    : this._(
        outcome: AdminAuthOutcome.wrongPassword,
        remainingAttempts: remainingAttempts,
      );

  const AdminAuthResult.locked(Duration remaining)
    : this._(outcome: AdminAuthOutcome.locked, lockedFor: remaining);

  const AdminAuthResult.noUser() : this._(outcome: AdminAuthOutcome.noUser);

  final AdminAuthOutcome outcome;
  final String? username;
  final int remainingAttempts;
  final Duration? lockedFor;

  bool get isSuccess => outcome == AdminAuthOutcome.success;
}

enum AdminAuthOutcome { success, wrongPassword, locked, noUser }

class AdminAuth {
  AdminAuth(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AdminDatabase _db;
  final DateTime Function() _clock;

  static const int _iterations = 100000;

  /// Duree de verrouillage : 30 s, puis double a chaque echec supplementaire,
  /// plafonnee a 15 minutes (meme regle que `AuthService`).
  static Duration lockDurationFor(int failedAttempts) {
    if (failedAttempts < adminMaxAttempts) return Duration.zero;
    final extra = min(failedAttempts - adminMaxAttempts, 5);
    final seconds = min(30 * pow(2, extra).toInt(), 900);
    return Duration(seconds: seconds);
  }

  bool get hasAdmin => _db.hasAdmin;

  Future<void> createAdmin({
    required String username,
    required String password,
  }) async {
    final name = username.trim();
    if (name.isEmpty) {
      throw ArgumentError('Le nom d\'utilisateur est obligatoire.');
    }
    if (password.length < adminMinPasswordLength) {
      throw ArgumentError(
        'Le mot de passe doit contenir au moins $adminMinPasswordLength caracteres.',
      );
    }
    if (_db.getAdminUser(name) != null) {
      throw StateError('Cet administrateur existe deja : $name');
    }
    final credentials = await _hash(password);
    _db.createAdminUser(
      username: name,
      passwordHash: credentials.hashBase64,
      salt: credentials.saltBase64,
      iterations: credentials.iterations,
    );
  }

  Future<AdminAuthResult> verify({
    required String username,
    required String password,
  }) async {
    final now = _clock();
    final user = _db.getAdminUser(username.trim());
    if (user == null) return const AdminAuthResult.noUser();

    if (user.lockedUntil != null && now.isBefore(user.lockedUntil!)) {
      return AdminAuthResult.locked(user.lockedUntil!.difference(now));
    }

    final isValid = await _verifyPassword(
      password: password,
      hashBase64: user.passwordHash,
      saltBase64: user.salt,
      iterations: user.iterations,
    );
    if (isValid) {
      _db.resetAdminFailures(user.username);
      return AdminAuthResult.success(user.username);
    }

    final attempts = user.failedAttempts + 1;
    final lock = lockDurationFor(attempts);
    _db.updateAdminFailures(
      username: user.username,
      failedAttempts: attempts,
      lockedUntil: lock > Duration.zero ? now.add(lock) : null,
    );
    return AdminAuthResult.wrongPassword(
      remainingAttempts: max(0, adminMaxAttempts - attempts),
    );
  }

  Future<({String hashBase64, String saltBase64, int iterations})> _hash(
    String password,
  ) async {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final key = await _derive(password, salt, _iterations);
    return (
      hashBase64: base64Encode(key),
      saltBase64: base64Encode(salt),
      iterations: _iterations,
    );
  }

  Future<bool> _verifyPassword({
    required String password,
    required String hashBase64,
    required String saltBase64,
    required int iterations,
  }) async {
    final List<int> expected;
    final List<int> salt;
    try {
      expected = base64Decode(hashBase64);
      salt = base64Decode(saltBase64);
    } on FormatException {
      return false;
    }
    final actual = await _derive(password, salt, iterations);
    if (actual.length != expected.length) return false;
    var difference = 0;
    for (var i = 0; i < actual.length; i++) {
      difference |= actual[i] ^ expected[i];
    }
    return difference == 0;
  }

  Future<List<int>> _derive(
    String password,
    List<int> salt,
    int iterations,
  ) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  // -------------------------------------------------------------------------
  // Session locale
  // -------------------------------------------------------------------------

  /// Chemin du fichier de session pour une base donnee.
  static String sessionPathFor(String dbPath) => '$dbPath.session';

  static void writeSession(
    String sessionPath,
    String username, {
    DateTime? now,
  }) {
    final at = (now ?? DateTime.now()).toUtc();
    final file = File(sessionPath);
    file.writeAsStringSync(
      jsonEncode({
        'username': username,
        'expiresAt':
            at.add(adminSessionValidity).millisecondsSinceEpoch,
      }),
    );
    _restrictPermissions(file);
  }

  /// Nom d'utilisateur de la session si elle est encore valable, sinon null.
  static String? readSessionUsername(String sessionPath, {DateTime? now}) {
    final file = File(sessionPath);
    if (!file.existsSync()) return null;
    try {
      final data =
          jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final username = data['username'] as String?;
      final expiresAt = data['expiresAt'] as int?;
      if (username == null || expiresAt == null) return null;
      final at = (now ?? DateTime.now()).toUtc();
      if (at.millisecondsSinceEpoch > expiresAt) return null;
      return username;
    } on Object {
      return null;
    }
  }

  static void clearSession(String sessionPath) {
    final file = File(sessionPath);
    if (file.existsSync()) file.deleteSync();
  }

  /// Droits 0600 quand le systeme le permet (ignore sous Windows).
  static void _restrictPermissions(File file) {
    try {
      Process.runSync('chmod', ['600', file.path]);
    } on Object {
      // Windows : pas de chmod, le fichier reste dans le dossier local.
    }
  }
}
