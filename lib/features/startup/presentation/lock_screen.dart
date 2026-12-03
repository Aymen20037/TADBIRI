import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/localization/l10n_extensions.dart';
import '../../../core/security/auth_service.dart';
import '../../../core/security/pin_hasher.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/pin_pad.dart';
import '../application/app_session.dart';

/// Ecran de verrouillage : un PIN est exige avant d'acceder aux donnees.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _pin = '';
  String? _error;
  int _remainingAttempts = AuthService.maxAttempts;
  int _lockSeconds = 0;
  bool _busy = false;
  Timer? _timer;
  late final Future<List<User>> _users;
  String? _selectedUserId;

  @override
  void initState() {
    super.initState();
    _selectedUserId = ref.read(appSessionProvider).adminUserId;
    _users = ref.read(usersDaoProvider).allActive();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown(int seconds) {
    _timer?.cancel();
    setState(() {
      _lockSeconds = seconds;
      _pin = '';
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _lockSeconds -= 1;
        if (_lockSeconds <= 0) {
          _lockSeconds = 0;
          _error = null;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _submit() async {
    if (_busy || _pin.length < PinHasher.minLength) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });

    final attempt = await ref
        .read(authServiceProvider)
        .verifyPin(_pin, userId: _selectedUserId);

    if (!mounted) {
      return;
    }

    final l10n = context.l10n;
    switch (attempt.outcome) {
      case AuthOutcome.success:
        setState(() => _busy = false);
        ref
            .read(appSessionProvider.notifier)
            .unlock(userId: attempt.user!.id, role: attempt.user!.role);
      case AuthOutcome.locked:
        setState(() {
          _busy = false;
          _pin = '';
          _error = l10n.pinLockedFor(attempt.lockedFor?.inSeconds ?? 0);
        });
        _startCountdown(attempt.lockedFor?.inSeconds ?? 0);
      case AuthOutcome.wrongPin:
        final lock = attempt.lockedFor;
        setState(() {
          _busy = false;
          _pin = '';
          _remainingAttempts = attempt.remainingAttempts;
          _error = lock != null
              ? l10n.pinLockedFor(lock.inSeconds)
              : l10n.pinAttemptsLeft(attempt.remainingAttempts);
        });
        if (lock != null) {
          _startCountdown(lock.inSeconds);
        }
      case AuthOutcome.noUser:
        setState(() {
          _busy = false;
          _error = l10n.errorTitle;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locked = _lockSeconds > 0;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/images/logo.png', width: 96, height: 96),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.lockSubtitle, style: theme.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  l10n.pinEnterTitle,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                FutureBuilder<List<User>>(
                  future: _users,
                  builder: (context, snapshot) {
                    final users = snapshot.data ?? const <User>[];
                    if (users.length <= 1) return const SizedBox.shrink();
                    final selected =
                        users.any((user) => user.id == _selectedUserId)
                        ? _selectedUserId
                        : users.first.id;
                    _selectedUserId = selected;
                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: DropdownButtonFormField<String>(
                        initialValue: selected,
                        decoration: InputDecoration(
                          labelText: l10n.securityUser,
                          prefixIcon: const Icon(Icons.person_outline),
                        ),
                        items: [
                          for (final user in users)
                            DropdownMenuItem(
                              value: user.id,
                              child: Text(user.fullName),
                            ),
                        ],
                        onChanged: locked || _busy
                            ? null
                            : (value) => setState(() {
                                _selectedUserId = value;
                                _pin = '';
                                _error = null;
                              }),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                PinDots(
                  length: PinHasher.maxLength,
                  filled: _pin.length,
                  hasError: _error != null,
                ),
                SizedBox(
                  height: 48,
                  child: Center(
                    child: _error == null
                        ? Text(
                            l10n.pinAttemptsLeft(_remainingAttempts),
                            style: theme.textTheme.labelMedium,
                          )
                        : Text(
                            _error!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.error,
                            ),
                            textAlign: TextAlign.center,
                          ),
                  ),
                ),
                PinPad(
                  enabled: !locked && !_busy,
                  onDigit: (digit) {
                    if (_pin.length >= PinHasher.maxLength) {
                      return;
                    }
                    setState(() {
                      _pin += digit;
                      _error = null;
                    });
                  },
                  onBackspace: () {
                    if (_pin.isEmpty) {
                      return;
                    }
                    setState(() {
                      _pin = _pin.substring(0, _pin.length - 1);
                      _error = null;
                    });
                  },
                  submitEnabled:
                      _pin.length >= PinHasher.minLength && !locked && !_busy,
                  onSubmit: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
