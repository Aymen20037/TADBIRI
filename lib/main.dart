import 'bootstrap.dart';

/// Point d'entree de TADBIRI.
///
/// Toute l'initialisation (base de donnees, langue, verification) se trouve dans
/// `bootstrap.dart` : `main` reste volontairement minimal.
Future<void> main() => bootstrap();
