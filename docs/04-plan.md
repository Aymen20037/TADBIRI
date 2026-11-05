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

## Phase 2 — Onboarding et cadre de l'application (prochaine étape proposée)

- Écran de démarrage (logo, chargement).
- Assistant de configuration du commerce (nom, logo, adresse, téléphone, ICE/RC/IF, devise, langue).
- Activation de licence : interface + validation cryptographique réelle (jeton signé Ed25519).
- Authentification locale : création du PIN admin, verrouillage, verrouillage progressif après échecs.
- Tableau de bord : cartes d'indicateurs branchées sur des requêtes réelles (vides au départ).
- Menu secondaire complet.

**Critère de sortie** : parcours complet première ouverture → configuration → PIN → tableau de bord.

---

## Phase 3 — Catalogue et stock

Catégories, unités, produits (4 niveaux de prix, photo, code-barres, carton), variantes,
recherche + scan, mouvements de stock (entrées/sorties/ajustements), seuils et alertes,
inventaire, import CSV, historique des mouvements.

**Critère de sortie** : scénario complet produit → entrée de stock → alerte de rupture, avec
mouvements historisés et tests base de données.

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
