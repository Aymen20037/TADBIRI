/// Cle **publique** de signature des licences TADBIRI (Ed25519).
///
/// La cle privee correspondante n'est jamais presente dans l'application : elle
/// est conservee hors du depot (`.keys/license_private.key`) et n'est utilisee
/// que par `tools/license_tool.dart` pour emettre des licences.
///
/// Regenerer une paire de cles invalide **toutes** les licences deja emises :
/// cette operation ne doit etre faite qu'en connaissance de cause.
const String licensePublicKeyBase64 =
    'bA3WENipnybnHyPsx6KAdTdIHVsmtz33QOdGQWhLlfk=';
