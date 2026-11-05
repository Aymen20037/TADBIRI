/// Erreurs metier typees.
///
/// Regles :
/// - les DAO/repositories convertissent les erreurs techniques (SQLite, parsing)
///   en [AppFailure] ;
/// - l'interface utilisateur ne montre jamais un message technique brut ;
/// - chaque echec porte un [code] stable, utilisable par les tests.
sealed class AppFailure implements Exception {
  const AppFailure(this.code, this.debugMessage);

  final String code;
  final String debugMessage;

  @override
  String toString() => '$runtimeType($code): $debugMessage';
}

/// Donnee saisie invalide (champ + regle).
final class ValidationFailure extends AppFailure {
  ValidationFailure(this.field, String debugMessage)
      : super('validation.${field.name}', debugMessage);

  final ValidationField field;
}

/// Entite introuvable (produit supprime, vente inexistante...).
final class NotFoundFailure extends AppFailure {
  NotFoundFailure(String entity, String debugMessage)
      : super('not_found.$entity', debugMessage);
}

/// Conflit metier : unicite, stock insuffisant, caisse deja ouverte.
final class ConflictFailure extends AppFailure {
  ConflictFailure(this.reason, String debugMessage)
      : super('conflict.${reason.name}', debugMessage);

  final ConflictReason reason;
}

/// Action interdite pour l'utilisateur courant.
final class PermissionFailure extends AppFailure {
  const PermissionFailure(String permission, String debugMessage)
      : super('permission.$permission', debugMessage);
}

/// Defaillance technique (base de donnees, fichier, impression).
final class InfrastructureFailure extends AppFailure {
  const InfrastructureFailure(String operation, String debugMessage)
      : super('infrastructure.$operation', debugMessage);
}

enum ValidationField {
  amount,
  quantity,
  name,
  phone,
  barcode,
  price,
  date,
  pin,
  required_,
  other,
}

enum ConflictReason {
  duplicateBarcode,
  duplicateName,
  insufficientStock,
  cashSessionOpen,
  noOpenCashSession,
  immutableSale,
  other,
}
