import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';

/// Informations du commerce : ce qui sera imprime sur les factures et recus.
class ShopSettingsScreen extends ConsumerStatefulWidget {
  const ShopSettingsScreen({super.key});

  @override
  ConsumerState<ShopSettingsScreen> createState() => _ShopSettingsScreenState();
}

class _ShopSettingsScreenState extends ConsumerState<ShopSettingsScreen> {
  late final Future<ShopSetting> _initial;
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _ice = TextEditingController();
  final TextEditingController _rc = TextEditingController();
  final TextEditingController _ifNumber = TextEditingController();
  final TextEditingController _patente = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initial = _load();
  }

  Future<ShopSetting> _load() async {
    final settings = await ref
        .read(appSettingsDaoProvider)
        .ensureShopSettings();
    _name.text = settings.shopName;
    _phone.text = settings.phone ?? '';
    _email.text = settings.email ?? '';
    _city.text = settings.city ?? '';
    _address.text = settings.address ?? '';
    _ice.text = settings.ice ?? '';
    _rc.text = settings.rc ?? '';
    _ifNumber.text = settings.ifNumber ?? '';
    _patente.text = settings.patente ?? '';
    return settings;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _email,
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

  Future<void> _save() async {
    final l10n = context.l10n;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = l10n.commonRequired);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    await ref
        .read(appSettingsDaoProvider)
        .updateShopSettings(
          ShopSettingsCompanion(
            shopName: Value(_name.text.trim()),
            phone: Value(_nullIfEmpty(_phone.text)),
            email: Value(_nullIfEmpty(_email.text)),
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
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.shopSaved)));
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsShop)),
      body: FutureBuilder<ShopSetting>(
        future: _initial,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(l10n.errorTitle));
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              TextField(
                controller: _name,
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
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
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
              Text(
                l10n.onboardingFiscalHint,
                style: Theme.of(context).textTheme.labelMedium,
              ),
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
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.commonSave),
              ),
            ],
          );
        },
      ),
    );
  }
}
