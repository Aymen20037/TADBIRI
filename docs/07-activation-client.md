# TADBIRI — Activation client hors ligne : import `.tdbl` + QR code

**Date :** 2026-12-04 — **Décision :** ADR-27 (`docs/03-decisions.md`)
**Statut :** implémenté dans le clone, vérifié par `flutter analyze` et
`flutter test` ici (voir `RAPPORT_ACTIVATION_CLIENT.md`).

## 1. Parcours utilisateur

Le commerçant n'a plus besoin de recopier un jeton de ~600 caractères.
Trois voies, toutes hors ligne, sans serveur :

1. **Import d'un fichier `.tdbl` (recommandé).** Sur l'écran d'activation
   (assistant de démarrage) ou dans Réglages > Licence (« Activer une
   autre clé »), bouton « Importer un fichier `.tdbl » : le sélecteur de
   fichiers du téléphone s'ouvre, le commerçant choisit le fichier reçu
   (par exemple `licence.tdbl`). La vérification est **automatique et
   immédiate** : si la licence est valide, elle est activée ; sinon un
   message compréhensible s'affiche et rien n'est écrit en base.
2. **Collage manuel (solution de secours).** Le champ de saisie et le
   bouton « Activer » sont conservés tels quels.
3. **QR code de l'identifiant d'installation.** Sur l'écran d'activation
   comme dans Réglages > Licence, un QR code affiche l'identifiant
   d'installation : le commerçant le présente à l'émetteur de la licence,
   qui le scanne au lieu de recopier l'identifiant. Boutons « Copier
   l'identifiant » (écran d'activation) et « Enregistrer le QR code »
   (PNG, fond blanc, via le sélecteur de fichiers).

## 2. Format `.tdbl`

Un fichier `.tdbl` est un fichier **texte contenant le jeton**
`TDB1.<payload base64url>.<signature Ed25519 base64url>`, tel qu'écrit
par le License Manager (`license issue --out licence.tdbl` : jeton suivi
d'un retour à la ligne).

L'extraction (`lib/features/licensing/domain/license_file.dart`,
`extractLicenseToken`) est tolérante : espaces, retours à la ligne, BOM
et texte autour du jeton sont acceptés ; un jeton coupé sur plusieurs
lignes est ressoudé. Elle ne vérifie **pas** la signature : c'est le rôle
de `LicenseVerifier`, appelé ensuite par `LicenseService.activate` — une
seule implémentation de la vérification pour les trois voies.

## 3. Messages d'erreur (FR/AR, jamais techniques)

| Situation | Message affiché |
|---|---|
| Fichier vide | « Le fichier choisi est vide » |
| Fichier sans jeton (mauvais fichier) | « Ce fichier n'est pas un fichier de licence .tdbl » |
| Jeton tronqué | « Cette clé n'est pas valide » |
| Licence invalide / signature incorrecte | « Cette clé n'est pas valide » / « Signature de licence invalide » |
| Licence d'un autre appareil | « Cette licence est liée à un autre appareil » |
| Licence d'un autre produit | « Cette licence est destinée à un autre produit » |
| Licence expirée (limitée) | « Cette licence a expiré » |
| Version non prise en charge | « Version de licence non prise en charge » |

Les chaînes sont dans `lib/core/localization/l10n/app_fr.arb` et
`app_ar.arb` (`licenseImportFile`, `licenseFileEmpty`,
`licenseFileUnsupported`, `licenseProductMismatch`, `licenseQrTitle`,
`licenseQrHint`, `licenseQrSave`, `licenseQrSaved`,
`licenseQrSaveFailed`) ; le mappage est dans
`lib/features/licensing/presentation/license_messages.dart`
(`licenseFailureMessage`, `licenseFileFailureMessage`).

## 4. Fichiers

| Fichier | Rôle |
|---|---|
| `lib/features/licensing/domain/license_file.dart` | Extraction pure du jeton depuis un contenu `.tdbl` |
| `lib/features/licensing/presentation/license_file_picker.dart` | Sélection du fichier via `file_picker` (déjà présent) |
| `lib/features/licensing/presentation/installation_qr_card.dart` | QR code (`qr_flutter`), copie, export PNG |
| `lib/features/licensing/presentation/license_activation_view.dart` | Bouton d'import + section QR (identifiant depuis `appSessionProvider`) |
| `lib/features/settings/presentation/license_settings_screen.dart` | Carte QR sous la carte d'identifiant |
| `pubspec.yaml` | `qr_flutter: ^4.1.0` (seule dépendance ajoutée ; `qr` 3.0.3 déjà transitif) |
| `test/features/licensing/license_file_test.dart` | 9 tests d'extraction |
| `test/features/licensing/license_activation_test.dart` | 11 tests widget (QR, import, collage manuel) |

## 5. Limites connues

- Le QR code contient l'identifiant d'installation, pas la licence : il
  sert à **demander** une licence, pas à l'activer. L'activation passe
  toujours par le fichier `.tdbl` ou le collage du jeton.
- L'export du QR code utilise le sélecteur de fichiers du système
  (`FilePicker.saveFile`) : pas de partage direct (`share_plus` non
  ajouté, volontairement).
- Le rendu réel du QR code (lisibilité par un lecteur de codes-barres) et
  le sélecteur de fichiers Android doivent être confirmés sur un appareil
  réel : ici, seule la logique (contenu du QR, PNG valide) est testée.
