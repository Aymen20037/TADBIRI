/// Cle **publique** de signature des licences TADBIRI (Ed25519).
///
/// La cle privee correspondante n'est jamais presente dans l'application : elle
/// est conservee hors du depot (`.keys/license_private.key`) et n'est utilisee
/// que par `tools/license_tool.dart` pour emettre des licences.
///
/// Regenerer une paire de cles invalide **toutes** les licences deja emises :
/// cette operation ne doit etre faite qu'en connaissance de cause.
///
/// Rotation d'urgence 2026-12-03 : l'ancienne cle privee etait versionnee
/// publiquement sur GitHub (compromise). Cette cle publique remplace
/// l'ancienne ; les licences emises avec l'ancienne cle ne valident plus.
const String licensePublicKeyBase64 =
    'oqr8r78UIa8HWEpZ6fON1Sf/GNyH5oBoI19QAuYhJSw=';
