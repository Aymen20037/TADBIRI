import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/app_settings_dao.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/licenses_dao.dart';
import 'package:tadbiri/core/database/database_providers.dart';
import 'package:tadbiri/core/localization/gen/app_localizations.dart';
import 'package:tadbiri/core/security/installation.dart';
import 'package:tadbiri/features/licensing/data/license_service.dart';
import 'package:tadbiri/features/licensing/domain/license.dart';
import 'package:tadbiri/features/licensing/presentation/installation_qr_card.dart';
import 'package:tadbiri/features/licensing/presentation/license_activation_view.dart';
import 'package:tadbiri/features/startup/application/app_session.dart';

import '../../helpers/test_database.dart';

/// Tests de l'activation client hors ligne (ADR-27) :
/// - QR code de l'identifiant d'installation (contenu + export PNG) ;
/// - import `.tdbl` (valide, vide, mauvais format, tronque, autre appareil,
///   autre produit, annulation) avec verification automatique ;
/// - collage manuel conserve comme solution de secours.
///
/// Les jetons sont signes avec une paire de cles jetable : la cle publique
/// de production n'est jamais utilisee dans les tests.
void main() {
  late AppDatabase database;
  late LicenseService service;
  late SimpleKeyPair keyPair;
  late String publicKeyBase64;
  late String installationId;

  setUpAll(() async {
    keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    publicKeyBase64 = base64Encode(publicKey.bytes);
  });

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    service = LicenseService(
      licensesDao: LicensesDao(database),
      auditDao: AuditDao(database),
      installation: InstallationService(AppSettingsDao(database)),
      verifierFactory: (id) => LicenseVerifier.withPublicKey(
        installationId: id,
        publicKeyBase64: publicKeyBase64,
      ),
    );
    // Identifiant resolu une fois : c'est celui que la vue affiche (QR) et
    // celui auquel les jetons de test sont lies, comme au demarrage reel.
    installationId = await service.installationId();
  });

  tearDown(() async {
    await database.close();
  });

  Future<String> token({
    String? deviceId,
    String product = 'TADBIRI',
  }) async {
    final payload = {
      'v': 2,
      'schemaVersion': 2,
      'licenseId': 'lic-test',
      'edition': 'standard',
      'product': product,
      'country': 'MA',
      'licenseType': 'permanent',
      'maxDevices': 1,
      'productVersion': '0.1.x',
      'issuedAt': DateTime.utc(2026, 1, 1).millisecondsSinceEpoch,
      'purchasedAt': DateTime.utc(2026, 1, 1).millisecondsSinceEpoch,
      'updatesUntil': DateTime.utc(2027, 1, 1).millisecondsSinceEpoch,
      'appVersionMin': null,
      'appVersionMax': '0.1.x',
      'keyId': 'key-20261203',
      'expiresAt': null,
      'customer': 'Test',
      'installationId': deviceId,
    };
    final segment = base64UrlEncode(
      utf8.encode(jsonEncode(payload)),
    ).replaceAll('=', '');
    final signature = await Ed25519().sign(
      utf8.encode(segment),
      keyPair: keyPair,
    );
    return 'TDB1.$segment.${base64UrlEncode(signature.bytes).replaceAll('=', '')}';
  }

  Widget appHarness(Widget child) {
    return ProviderScope(
      overrides: [
        licenseServiceProvider.overrideWithValue(service),
        initialSessionProvider.overrideWithValue(
          AppSessionState(
            onboardingCompleted: true,
            license: const LicenseState.none(),
            hasAdminPin: false,
            locked: false,
            installationId: installationId,
          ),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  Future<void> pumpActivation(
    WidgetTester tester, {
    Future<String?> Function()? pickFile,
    ValueChanged<LicenseState>? onActivated,
  }) async {
    await tester.pumpWidget(
      appHarness(
        LicenseActivationView(
          onActivated: onActivated ?? (_) {},
          pickLicenseFileContent: pickFile,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Touche un bouton qui peut se trouver sous la ligne de flottaison :
  /// la carte QR allonge la vue, il faut d'abord faire défiler.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('QR code de l\'installation', () {
    testWidgets('affiche un QR code contenant l\'identifiant', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: InstallationQrCard(installationId: installationId),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // La carte reçoit bien l'identifiant et rend un QR code.
      final card = tester.widget<InstallationQrCard>(
        find.byType(InstallationQrCard),
      );
      expect(card.installationId, installationId);
      expect(find.byType(QrImageView), findsOneWidget);
      // Le même identifiant s'encode bien en QR avec les paramètres du
      // widget (version auto, correction M) : le QR affiché le contient.
      // (`QrImageView` n'expose pas son `data` en lecture.)
      final validation = QrValidator.validate(
        data: installationId,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
      );
      expect(validation.isValid, isTrue);
      expect(validation.qrCode, isNotNull);
      expect(find.text('QR code de l\'installation'), findsOneWidget);
    });

    testWidgets('enregistre le QR code en PNG', (tester) async {
      final saved = <({String fileName, Uint8List bytes})>[];
      Future<String?> fakeSave({
        required String fileName,
        required Uint8List bytes,
      }) async {
        saved.add((fileName: fileName, bytes: bytes));
        return '/tmp/tadbiri-installation-qr.png';
      }

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: InstallationQrCard(
              installationId: installationId,
              saveFile: fakeSave,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Enregistrer le QR code'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer le QR code'));
      // La capture `RepaintBoundary.toImage()` exige la zone asynchrone
      // reelle : sans `runAsync`, la fausse horloge des tests ne la
      // laisse jamais se terminer (probleme de test uniquement, pas de
      // l'application : sur appareil, la rasterisation est reelle).
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pumpAndSettle();

      expect(saved, hasLength(1));
      expect(saved.single.fileName, endsWith('.png'));
      // Signature PNG : 0x89 'P' 'N' 'G'.
      expect(saved.single.bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      expect(find.text('QR code enregistré'), findsOneWidget);
    });
  });

  group('import de fichier .tdbl', () {
    testWidgets('active automatiquement une licence .tdbl valide', (
      tester,
    ) async {
      LicenseState? activated;
      final valid = await token(deviceId: installationId);

      await pumpActivation(
        tester,
        pickFile: () async => '$valid\n',
        onActivated: (state) => activated = state,
      );

      await tapVisible(tester, find.text('Importer un fichier .tdbl'));

      expect(activated, isNotNull);
      expect(activated!.isUsable, isTrue);
      expect(activated!.payload!.licenseId, 'lic-test');
    });

    testWidgets('la vue affiche le QR code de l\'installation', (
      tester,
    ) async {
      await pumpActivation(tester, pickFile: () async => null);

      expect(find.byType(QrImageView), findsOneWidget);
      expect(
        tester
            .widget<InstallationQrCard>(find.byType(InstallationQrCard))
            .installationId,
        installationId,
      );
      expect(find.text('Copier l’identifiant'), findsOneWidget);
    });

    testWidgets('signale un fichier .tdbl vide sans rien ecrire', (
      tester,
    ) async {
      var activated = false;

      await pumpActivation(
        tester,
        pickFile: () async => '',
        onActivated: (_) => activated = true,
      );

      await tapVisible(tester, find.text('Importer un fichier .tdbl'));

      expect(find.text('Le fichier choisi est vide'), findsOneWidget);
      expect(activated, isFalse);
      expect((await service.load()).status, LicenseStateStatus.none);
    });

    testWidgets('signale un fichier qui n\'est pas un .tdbl', (
      tester,
    ) async {
      var activated = false;

      await pumpActivation(
        tester,
        pickFile: () async => 'bonjour, ceci est un texte',
        onActivated: (_) => activated = true,
      );

      await tapVisible(tester, find.text('Importer un fichier .tdbl'));

      expect(
        find.text('Ce fichier n\'est pas un fichier de licence .tdbl'),
        findsOneWidget,
      );
      expect(activated, isFalse);
    });

    testWidgets('signale un jeton tronque comme cle invalide', (
      tester,
    ) async {
      var activated = false;

      await pumpActivation(
        tester,
        pickFile: () async => 'TDB1.abc',
        onActivated: (_) => activated = true,
      );

      await tapVisible(tester, find.text('Importer un fichier .tdbl'));

      expect(find.text('Cette clé n\'est pas valide'), findsOneWidget);
      expect(activated, isFalse);
    });

    testWidgets('refuse une licence .tdbl pour un autre appareil', (
      tester,
    ) async {
      var activated = false;
      final otherDevice = await token(deviceId: 'autre-installation');

      await pumpActivation(
        tester,
        pickFile: () async => otherDevice,
        onActivated: (_) => activated = true,
      );

      await tapVisible(tester, find.text('Importer un fichier .tdbl'));

      expect(
        find.text('Cette licence est liée à un autre appareil'),
        findsOneWidget,
      );
      expect(activated, isFalse);
    });

    testWidgets('refuse une licence .tdbl pour un autre produit', (
      tester,
    ) async {
      var activated = false;
      final otherProduct = await token(
        deviceId: installationId,
        product: 'AUTRE-PRODUIT',
      );

      await pumpActivation(
        tester,
        pickFile: () async => otherProduct,
        onActivated: (_) => activated = true,
      );

      await tapVisible(tester, find.text('Importer un fichier .tdbl'));

      expect(
        find.text('Cette licence est destinée à un autre produit'),
        findsOneWidget,
      );
      expect(activated, isFalse);
    });

    testWidgets('une annulation ne montre aucune erreur', (tester) async {
      var activated = false;

      await pumpActivation(
        tester,
        pickFile: () async => null,
        onActivated: (_) => activated = true,
      );

      await tapVisible(tester, find.text('Importer un fichier .tdbl'));

      expect(find.text('Cette clé n\'est pas valide'), findsNothing);
      expect(activated, isFalse);
    });
  });

  group('collage manuel (solution de secours)', () {
    testWidgets('active toujours une licence collee manuellement', (
      tester,
    ) async {
      LicenseState? activated;
      final valid = await token(deviceId: installationId);

      await pumpActivation(
        tester,
        pickFile: () async => null,
        onActivated: (state) => activated = state,
      );

      await tester.enterText(find.byType(TextField), valid);
      await tapVisible(tester, find.text('Activer'));

      expect(activated, isNotNull);
      expect(activated!.isUsable, isTrue);
    });
  });
}
