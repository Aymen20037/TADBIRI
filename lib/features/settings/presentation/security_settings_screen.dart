import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/security/pin_hasher.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../startup/application/app_session.dart';

/// Securite locale : changement de PIN et verrouillage immediat.
class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  ConsumerState<SecuritySettingsScreen> createState() =>
      _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState
    extends ConsumerState<SecuritySettingsScreen> {
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _changePin() async {
    final l10n = context.l10n;
    final currentPin = _current.text.trim();
    final newPin = _next.text.trim();
    final confirmation = _confirm.text.trim();

    if (!PinHasher.isValidPin(newPin)) {
      setState(() => _error = l10n.onboardingPinLength);
      return;
    }
    if (newPin != confirmation) {
      setState(() => _error = l10n.onboardingPinMismatch);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final attempt = await ref.read(authServiceProvider).verifyPin(currentPin);
    if (!mounted) {
      return;
    }

    if (!attempt.isSuccess) {
      setState(() {
        _busy = false;
        _error = attempt.lockedFor != null
            ? l10n.pinLockedFor(attempt.lockedFor!.inSeconds)
            : l10n.pinWrong;
      });
      return;
    }

    await ref
        .read(authServiceProvider)
        .setAdminPin(pin: newPin, userId: attempt.user!.id);

    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _current.clear();
      _next.clear();
      _confirm.clear();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.pinChanged)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final session = ref.watch(appSessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsSecurity)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (session.hasAdminPin)
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.lock_clock_outlined),
                title: Text(l10n.settingsLockNow),
                onTap: () => ref.read(appSessionProvider.notifier).lock(),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.securityChangePin,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _current,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: PinHasher.maxLength,
                  decoration: InputDecoration(
                    labelText: l10n.securityCurrentPin,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _next,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: PinHasher.maxLength,
                  decoration: InputDecoration(
                    labelText: l10n.securityNewPin,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _confirm,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: PinHasher.maxLength,
                  decoration: InputDecoration(
                    labelText: l10n.onboardingPinConfirm,
                    counterText: '',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: _busy ? null : _changePin,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.commonSave),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
