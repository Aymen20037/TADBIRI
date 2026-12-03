# TADBIRI — Plan de développement par phases

Chaque phase se termine par : `flutter analyze` sans erreur, tests verts, et un compte rendu
(fichiers créés/modifiés, tests réalisés, problèmes, prochaine étape). Aucune phase ne démarre sans
validation de la précédente.

---

## Phase 0 — Environnement ✅ TERMINÉE

| Tâche | État |
|---|---|
| Analyse de la machine, des outils, du dossier | ✅ |
| Proposition d'architecture + modèle de données + ADR | ✅ |
| Installation toolchain locale (`.toolchain/`) | ✅ Flutter 3.47.9, JDK 21, MinGit, SDK Android |
| `flutter doctor`, SDK Android, licences | ✅ licences acceptées, Platform 35/36 + Build-Tools 36 |
| `flutter create` + structure de dossiers | ✅ |
| Dépôt Git initial | ✅ |

**Sortie** : `flutter analyze` sans erreur, `flutter test` vert, `flutter build apk --debug` réussi.

---

## Phase 1 — Socle applicatif ✅ TERMINÉE

1. ✅ `pubspec.yaml` avec dépendances vérifiées, `analysis_options.yaml` strict, `generate: true`.
2. ✅ Thème : palette officielle, Inter / Noto Sans Arabic embarquées, `AppCard`, `EmptyState`, `PhaseChip`.
3. ✅ Localisation ARB fr/ar, sélecteur de langue **persisté en base**, RTL vérifié par test.
4. ✅ Navigation GoRouter + `StatefulShellRoute` (5 onglets), menu secondaire honnête (modules désactivés
   avec leur phase), écran Paramètres > Langue fonctionnel.
5. ✅ `AppDatabase` v1 : 10 tables, PRAGMA `foreign_keys`, index uniques partiels, données de référence,
   DAO de paramètres.
6. ✅ `Money`, `Quantity`, `AppFailure`, arrondis centralisés.
7. ✅ Tests : 35 tests (valeurs, base de données, parité ARB, RTL) + 4 captures de référence.
8. ✅ Documentation à jour (`README`, `docs/`).

**Non fait volontairement** : POS, ventes, stock réel, PDF, licence fonctionnelle, sauvegarde.

---

## Phase 2 — Onboarding et cadre de l'application ✅ TERMINÉE

- ✅ Splash natif (Android, y compris Android 12) + logo de marque ; icônes Android/iOS générées.
- ✅ Assistant en 4 étapes : langue → commerce (nom, téléphone, adresse, ville, ICE/RC/IF/patente) →
  PIN → licence. Chaque étape est persistée dès sa validation.
- ✅ Activation de licence Ed25519 **réelle**, hors ligne, avec clé privée hors application
  (`tools/license_tool.dart`) et tests des cas d'échec.
- ✅ PIN administrateur (PBKDF2 100 000 itérations) + verrouillage progressif + écran de déverrouillage.
- ✅ Porte de session unique : onboarding → licence → verrou → application (fonction pure testée).
- ✅ Tableau de bord branché sur des **requêtes réelles** : produits, valeur du stock (CUMP), ruptures,
  stock faible. Les indicateurs de vente restent explicitement en phase 4.
- ✅ Réglages fonctionnels : informations du commerce, langue, sécurité (PIN), licence, à propos.
- ✅ Schéma v2 (users, licenses, audit_logs) + migration v1→v2 testée avec conservation des données.

**Critère de sortie atteint** : parcours première ouverture → configuration → PIN → licence → tableau de
bord, vérifié par tests (dont un test de parcours qui pilote réellement les écrans) et par captures.

**Point ouvert** : licence obligatoire dès l'installation (pas de période d'essai) — décision commerciale
à confirmer par le client.

---

## Phase 3 — Catalogue et stock ✅ TERMINÉE

- ✅ Produits : 4 niveaux de prix (détail, demi-gros, gros, carton), photo, code-barres + code-barres
  carton, unités par carton, seuil d'alerte, suivi de stock optionnel.
- ✅ Variantes (taille/couleur/format) avec stock propre et ajout depuis la fiche produit.
- ✅ Catégories et unités : création, renommage, archivage ; unités personnalisées.
- ✅ Recherche (nom, nom arabe, référence, code-barres) + filtres Tous / Stock faible / Rupture.
- ✅ Scan de codes-barres (mobile_scanner) avec **repli manuel** si la caméra est indisponible.
- ✅ Mouvements de stock historisés (entrée, sortie, ajustement, perte) : le cache et le grand livre
  sont écrits dans la même transaction, avec contrôle de cohérence.
- ✅ Inventaire : photographie du stock théorique, saisie du comptage, clôture générant **un mouvement
  par écart** (aucune quantité écrasée en silence).
- ✅ Import CSV avec détection des colonnes par en-tête (4, 5 ou 7 colonnes), aperçu avant import et
  comptage des lignes rejetées.
- ✅ Schéma v3 (mouvements, inventaire) + migrations v1→v3 et v2→v3 testées.

**Critère de sortie atteint** : produit → stock initial → sortie → alerte de rupture, historique complet
et contrôle de cohérence, vérifiés par tests (dont un test de parcours complet du stock).

**Reste ouvert** : stock négatif (autorisé par défaut), remise maximale par rôle, arrondi, numérotation —
décisions métier à confirmer avant la phase 4.

---

## Phase 4 — Opérations commerciales

POS complet (panier, quantités, remises, client, tarifs), validation transactionnelle de la vente,
paiements partiels, ventes à crédit, achats et réceptions, fournisseurs, clients, créances et dettes.

### État actuel — terminé

- ✅ Schéma v4 : clients, fournisseurs, ventes, lignes, achats, lignes et paiements.
- ✅ Migrations v1/v2/v3 → v4, contraintes métier, index et immutabilité des totaux validés.
- ✅ Calcul partagé des totaux (quantités décimales, remises, TVA incluse, coût et arrondis).
- ✅ Vente atomique, crédit, limite de crédit, encaissement ultérieur et annulation compensatoire.
- ✅ Commandes, réceptions partielles, paiements fournisseurs et CUMP.
- ✅ Protection contre les doubles encaissements/réceptions et conservation des modes au remboursement.
- ✅ Historique réel des ventes dans l'onglet Ventes, en français et en arabe.
- ✅ POS fonctionnel : recherche nom/code-barres, variantes, panier, quantités décimales selon l'unité,
  tarifs, client, remise globale et paiement complet/partiel/crédit.
- ✅ Écrans clients et fournisseurs : création, modification, recherche, solde et historique.
- ✅ Écran achats : commande, réception, règlement total/partiel, annulation et historique.
- ✅ Encaissement ultérieur et annulation d'une vente accessibles depuis l'historique.
- ✅ Indicateurs commerciaux : chiffre d'affaires, encaissé net, créances, marge brute et dette fournisseur.
- ✅ Scénario POS de bout en bout et navigation `/sales/new` couverts par des tests widgets.

**Décision appliquée** : la dette fournisseur naît à la réception. Un paiement antérieur est enregistré
comme avance et une réception partielle ne crée qu'une dette proportionnelle aux quantités reçues.

**Critère de sortie** : le scénario du cahier des charges (§11) passe de bout en bout, y compris
l'annulation et l'encaissement ultérieur d'une créance.

---

## Phase 5 — Gestion financière

Caisse (ouverture/fermeture, écart), dépenses, factures/devis/bons/reçus PDF (avec vérification du rendu
arabe), rapports et statistiques (ventes, achats, bénéfices, top/flop produits, stock, créances, dettes),
exports.

### État actuel — incrément 1 terminé

- ✅ Schéma v5 additif : sessions et mouvements de caisse, dépenses, documents et lignes figées.
- ✅ Migration v1/v2/v3/v4 → v5 testée sans perte des données commerciales.
- ✅ Ouverture/fermeture de caisse, solde théorique, comptage et écart.
- ✅ Entrées/sorties manuelles et rattachement automatique des paiements espèces à la caisse ouverte.
- ✅ Dépenses transactionnelles ; une dépense espèces exige une caisse ouverte et crée sa sortie.
- ✅ Écrans Caisse et Dépenses en français/arabe, avec chargement, vide et erreur.
- ✅ Première synthèse réelle : ventes, achats reçus, dépenses, marge, résultat, créances et dettes.
- ✅ Socle caisse/dépenses conservé et complété par l'incrément documentaire ci-dessous.

### État actuel — incrément 2 terminé

- ✅ Factures, devis, bons de commande, bons de livraison et reçus créés depuis les données réelles.
- ✅ Instantanés complets des lignes, tiers, commerce, unités, totaux, paiements et restes dus.
- ✅ Migration v5 → v6 additive pour compléter les instantanés, testée sans perte de documents.
- ✅ PDF A4 et reçu A5 avec logo, polices embarquées Inter/Noto Sans Arabic et textes mixtes.
- ✅ Prévisualisation, impression et partage via `printing` ; enregistrement XLSX via le sélecteur natif.
- ✅ Rapports Top/Flop réels par quantité, chiffre d'affaires et marge, filtrables par période/catégorie ;
  ventes annulées exclues et stock volontairement dissocié du classement commercial.
- ✅ Export XLSX structuré : ventes, achats, dépenses, produits, stock, clients, fournisseurs,
  Top/Flop et synthèse financière, avec conservation des caractères français/arabe.
- ✅ Rendus PDF français et arabe générés, convertis en PNG et vérifiés visuellement.
- ✅ 190 tests et analyse statique sans anomalie à la clôture de la Phase 5.

**Critère de sortie atteint** : documents consultables et imprimables, historique figé, rapports et
exports issus de SQLite, rendu bilingue vérifié. La Phase 5 est terminée.

---

## Phase 6 — Sécurité et commercialisation

Utilisateurs et permissions effectives, journal d'audit exploitable, sauvegarde/restauration testées,
système de licence complet (activation, changement d'appareil, récupération), optimisation des
performances (index, requêtes), tests sur appareils réels, préparation des builds Android (AAB signé) et
iOS (CI macOS).

### État actuel — implémentation fonctionnelle terminée

- ✅ Quatre rôles locaux (administrateur, gérant, caissier, employé) et matrice de permissions
  centralisée ; routes et modules masqués/refusés selon la session active.
- ✅ Gestion des utilisateurs : création, profil/rôle, activation, réinitialisation du PIN, unicité du
  nom d'utilisateur, interdiction de désactiver son propre compte ou le dernier administrateur.
- ✅ Sélection du compte au déverrouillage et authentification PBKDF2 conservée par utilisateur.
- ✅ Journal d'audit exploitable : 500 événements récents, recherche et détail avant/après.
- ✅ Sauvegarde `.tdbk` cohérente par `VACUUM INTO`, manifest et SHA-256 ; validation d'intégrité,
  restauration protégée par PIN administrateur et copie de sécurité automatique.
- ✅ Test d'intégration sur fichier réel : sauvegarder → modifier → restaurer → rouvrir et comparer.
- ✅ Licence : identifiant d'installation consultable et copiable, et procédure explicite de récupération
  ou changement d'appareil par émission d'un nouveau jeton signé.
- ✅ Schéma v7 non destructif et migrations v1 à v6 → v7 testées ; index ciblés sur utilisateurs,
  audit, ventes, achats et paiements.
- ✅ Signature Android de production externalisée (`key.properties`) ; CI Android pour AAB signé et
  CI macOS pour validation iOS sans signature.
- ✅ 196 tests, 8 captures de référence bilingues et analyse statique sans anomalie.

**Validation externe restante avant publication** : essais manuels sur appareils Android/iOS réels,
fourniture du keystore de production Android et des certificats/profils Apple. Ces éléments dépendent
du matériel et des identités de signature du propriétaire et ne sont pas créés dans le dépôt.

---

## Rappels de méthode

- Un module à la fois ; pas de refonte globale sans ADR.
- Aucun bouton sans action réelle ; aucune donnée de démonstration non identifiée.
- Chaque règle métier nouvelle est ajoutée aux documents `docs/`.
- Les tests de base de données utilisent une base **en mémoire** ; les tests d'intégration un appareil.
