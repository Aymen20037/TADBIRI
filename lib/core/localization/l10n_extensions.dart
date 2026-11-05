import 'package:flutter/material.dart';

import 'gen/app_localizations.dart';

/// Raccourci de localisation : `context.l10n.navSales`.
///
/// Evite de repeter `AppLocalizations.of(context)` dans chaque widget et rend
/// les oublis de localisation visibles a la relecture.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
