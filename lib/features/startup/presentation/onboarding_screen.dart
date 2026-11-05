import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/localization/gen/app_localizations.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/security/pin_hasher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/pin_pad.dart';
import '../../licensing/domain/license.dart';
import '../../licensing/presentation/license_activation_view.dart';
import '../../startup/application/app_session.dart';

/// Cle de persistance de la fin de la configuration initiale.
const String onboardingCompletedKey = 'onboarding.completed';

/// Assistant de premiere ouverture.
///
/// Quatre etapes, chacune enregistree en base des qu'elle est validee : une
/// fermeture brutale de l'application ne fait pas perdre la saisie precedente.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _stepCount = 4;

  int _step = 0;
  bool _busy = false;
  String? _error;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _ice = TextEditingController();
  final TextEditingController _rc = TextEditingController();
  final TextEditingController _ifNumber = TextEditingController();
  final TextEditingController _patente = TextEditingController();

  String _currentPin = '';
  String _firstPin = '';
  bool _confirmingPin = false;
  String? _pinError;
  String? _adminUserId;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _city,
      _address,
      _ice,
      _rc,
      _ifNumber,
      _patente,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  // --- Navigation entre etapes ---------------------------------------------

  Future<void> _continue() async {
    if (_step == 0) {
      setState(() {
        _step = 1;
        _error = null;
      });
      return;
    }
    if (_step == 1) {
      await _saveShop();
      return;
    }
    if (_step == 2) {
      await _submitPin();
    }
  }

  void _back() {
    if (_step == 0) {
      return;
    }
    setState(() {
      _step -= 1;
      _error = null;
    });
  }

  // --- Etape commerce ------------------------------------------------------

  Future<void> _saveShop() async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l10n.commonRequired);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    await ref
        .read(appSettingsDaoProvider)
        .updateShopSettings(
          ShopSettingsCompanion(
            shopName: Value(name),
            phone: Value(_nullIfEmpty(_phone.text)),
            city: Value(_nullIfEmpty(_city.text)),
            address: Value(_nullIfEmpty(_address.text)),
            ice: Value(_nullIfEmpty(_ice.text)),
            rc: Value(_nullIfEmpty(_rc.text)),
            ifNumber: Value(_nullIfEmpty(_ifNumber.text)),
            patente: Value(_nullIfEmpty(_patente.text)),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
        );

    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _step = 2;
    });
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  // --- Etape PIN -----------------------------------------------------------

  void _onDigit(String digit) {
    if (_currentPin.length >= PinHasher.maxLength) {
      return;
    }
    setState(() {
      _currentPin += digit;
      _pinError = null;
    });
  }

  void _onBackspace() {
    if (_currentPin.isEmpty) {
      return;
    }
    setState(() {
      _currentPin = _currentPin.substring(0, _currentPin.length - 1);
      _pinError = null;
    });
  }

  Future<void> _submitPin() async {
    final l10n = context.l10n;
    if (!PinHasher.isValidPin(_currentPin)) {
      setState(() => _pinError = l10n.onboardingPinLength);
      return;
    }

    if (!_confirmingPin) {
      setState(() {
        _firstPin = _currentPin;
        _currentPin = '';
        _confirmingPin = true;
        _pinError = null;
      });
      return;
    }

    if (_currentPin != _firstPin) {
      setState(() {
        _pinError = l10n.onboardingPinMismatch;
        _currentPin = '';
        _firstPin = '';
        _confirmingPin = false;
      });
      return;
    }

    setState(() {
      _busy = true;
      _pinError = null;
    });

    final user = await ref
        .read(authServiceProvider)
        .setAdminPin(pin: _firstPin, fullName: _name.text.trim());

    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _adminUserId = user.id;
      _step = 3;
      _currentPin = '';
    });
  }

  // --- Etape licence -------------------------------------------------------

  Future<void> _onLicenseActivated(LicenseState license) async {
    final dao = ref.read(appSettingsDaoProvider);
    await dao.write(onboardingCompletedKey, 'true');

    final session = ref.read(appSessionProvider.notifier);
    session.licenseActivated(license);
    session.completeOnboarding(pinCreated: true, adminUserId: _adminUserId);
    // La redirection vers le tableau de bord est declenchee par le changement
    // d'etat de session (voir app_router.dart).
  }

  // --- Rendu ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final titles = [
      l10n.onboardingStepLanguage,
      l10n.onboardingStepShop,
      l10n.onboardingStepPin,
      l10n.onboardingStepLicense,
    ];

    return Scaffold(
      appBar: AppBar(
        leading: _step == 0
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _busy ? null : _back,
                tooltip: l10n.commonBack,
              ),
        title: Text(titles[_step]),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_step + 1) / _stepCount,
            backgroundColor: AppColors.border,
            minHeight: 4,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: switch (_step) {
                  0 => _buildWelcome(theme, l10n),
                  1 => _buildShopForm(theme, l10n),
                  2 => _buildPinStep(theme, l10n),
                  _ => _buildLicenseStep(theme, l10n),
                },
              ),
            ),
            if (_step < 3)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    FilledButton(
                      onPressed: _busy ? null : _continue,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.commonContinue),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcome(ThemeData theme, AppLocalizations l10n) {
    final locale = ref.watch(localeControllerProvider);
    final controller = ref.read(localeControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Image.asset('assets/images/logo.png', width: 132, height: 132),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.onboardingWelcomeTitle,
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.onboardingWelcomeBody,
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        _LanguageCard(
          label: l10n.languageFrench,
          selected: locale.languageCode == 'fr',
          onTap: () => unawaited(controller.setLocale(const Locale('fr'))),
        ),
        const SizedBox(height: AppSpacing.xs),
        _LanguageCard(
          label: l10n.languageArabic,
          selected: locale.languageCode == 'ar',
          onTap: () => unawaited(controller.setLocale(const Locale('ar'))),
        ),
      ],
    );
  }

  Widget _buildShopForm(ThemeData theme, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: '${l10n.onboardingShopName} *',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(labelText: l10n.onboardingPhone),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _city,
          decoration: InputDecoration(labelText: l10n.onboardingCity),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _address,
          decoration: InputDecoration(labelText: l10n.onboardingAddress),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.onboardingFiscalHint, style: theme.textTheme.labelMedium),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: _ice,
          decoration: InputDecoration(labelText: l10n.onboardingIce),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _rc,
          decoration: InputDecoration(labelText: l10n.onboardingRc),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _ifNumber,
          decoration: InputDecoration(labelText: l10n.onboardingIf),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _patente,
          decoration: InputDecoration(labelText: l10n.onboardingPatente),
        ),
      ],
    );
  }

  Widget _buildPinStep(ThemeData theme, AppLocalizations l10n) {
    const maxLength = PinHasher.maxLength;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _confirmingPin ? l10n.onboardingPinConfirm : l10n.onboardingPinTitle,
          style: theme.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.onboardingPinBody,
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        PinDots(
          length: maxLength,
          filled: _currentPin.length,
          hasError: _pinError != null,
        ),
        if (_pinError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _pinError!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        PinPad(
          enabled: !_busy,
          onDigit: _onDigit,
          onBackspace: _onBackspace,
          submitEnabled: _currentPin.length >= PinHasher.minLength,
          onSubmit: _submitPin,
        ),
      ],
    );
  }

  Widget _buildLicenseStep(ThemeData theme, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.licenseTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        LicenseActivationView(
          onActivated: (license) {
            unawaited(_onLicenseActivated(license));
          },
        ),
      ],
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? const Color(0x141769E8) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
              if (selected)
                const Icon(Icons.check_circle, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
