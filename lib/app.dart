import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localization/gen/app_localizations.dart';
import 'core/localization/locale_controller.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/app_theme.dart';

/// Racine de l'application.
///
/// Le theme et la famille de police dependent de la langue : l'arabe utilise
/// Noto Sans Arabic, le francais Inter.
class TadbiriApp extends ConsumerWidget {
  const TadbiriApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light(locale),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
