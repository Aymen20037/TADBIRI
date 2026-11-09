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

**Critère de sortie** : le scénario du cahier des charges (§11) passe de bout en bout, y compris
l'annulation et l'encaissement ultérieur d'une créance.

---

## Phase 5 — Gestion financière

Caisse (ouverture/fermeture, écart), dépenses, factures/devis/bons/reçus PDF (avec vérification du rendu
arabe), rapports et statistiques (ventes, achats, bénéfices, top/flop produits, stock, créances, dettes),
exports.

---

## Phase 6 — Sécurité et commercialisation

Utilisateurs et permissions effectives, journal d'audit exploitable, sauvegarde/restauration testées,
système de licence complet (activation, changement d'appareil, récupération), optimisation des
performances (index, requêtes), tests sur appareils réels, préparation des builds Android (AAB signé) et
iOS (CI macOS).

---

## Rappels de méthode

- Un module à la fois ; pas de refonte globale sans ADR.
- Aucun bouton sans action réelle ; aucune donnée de démonstration non identifiée.
- Chaque règle métier nouvelle est ajoutée aux documents `docs/`.
- Les tests de base de données utilisent une base **en mémoire** ; les tests d'intégration un appareil.
