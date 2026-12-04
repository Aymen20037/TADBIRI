# TADBIRI — Décisions techniques (ADR)

Chaque décision est datée, motivée, et accompagnée de ses conséquences. Une décision se remplace par une
nouvelle ADR, jamais par un changement silencieux du code.

---

## ADR-01 — Une seule base de code Flutter (Android + iOS)

**Décision** : un projet Flutter unique (`tadbiri`), plateformes générées `android` et `ios` (+ `windows`
uniquement comme cible de test de bureau, désactivable).
**Pourquoi** : le cahier des charges exige Android et iOS ; Flutter garantit un code métier commun.
**Conséquence** : pas de fonctionnalité dépendant d'une API Android-only ; tout plugin doit déclarer les
deux plateformes. La compilation iOS exigera un Mac ou une CI macOS (contrainte Apple).

---

## ADR-02 — Riverpod **sans génération de code**

**Décision** : `flutter_riverpod` 3.x, providers écrits à la main (`Provider`, `NotifierProvider`,
`AsyncNotifierProvider`). Pas de `riverpod_generator`.
**Pourquoi** : `build_runner` est déjà imposé par Drift. Ajouter une seconde chaîne de génération
complique la boucle de développement pour un gain (autoDispose/familles typées) qui s'obtient aussi à la
main. Moins de magie = plus facile à comprendre et à déboguer.
**Conséquence** : quelques lignes de plus par provider. Si le projet dépasse ~200 providers, la question
pourra être réévaluée (nouvelle ADR).

---

## ADR-03 — Drift + `drift_flutter`, sans `sqlite3_flutter_libs`

**Décision** : `drift` 2.x, ouverture via `drift_flutter` (`driftDatabase(name: 'tadbiri')`), tests via
`NativeDatabase.memory()`.
**Pourquoi** : requêtes typées, migrations versionnées, streams réactifs, excellent support des
transactions. `drift_flutter` gère le chemin de la base (documents) et l'isolate.
**Important (vérifié le 05/11/2026)** : `sqlite3_flutter_libs` est en fin de vie
(`0.6.0+eol`, « Not used anymore, update to version 3.x of package:sqlite3 »). On **n'ajoute pas**
cette dépendance : `sqlite3` 3.x embarque les bibliothèques natives via les native assets.
**Conséquence** : à valider au premier `flutter test` (SQLite natif sous Windows). En cas d'échec,
plan B documenté : provider de test qui charge `sqlite3.dll` explicitement.

---

## ADR-04 — Clés primaires TEXT UUID v7

**Décision** : `id TEXT` contenant un UUID v7 pour toutes les entités métier.
**Pourquoi** : générables **hors ligne** sans coordination, ordonnées dans le temps (bon pour les index
B-tree), et prêtes pour une future synchronisation multi-appareils. Les entiers auto-incrémentés
provoquent des collisions dès qu'on ajoute un second appareil.
**Conséquence** : index un peu plus volumineux qu'un INTEGER ; toute jointure reste néanmoins sur un
index unique. Les migrations ne doivent jamais dépendre des valeurs d'`id`.

---

## ADR-05 — Montants en centimes (`INTEGER`), quantités en milli-unités (`INTEGER`)

**Décision** : aucun `REAL`/`double` pour l'argent ni les quantités stockées. `Money` (centimes),
`Quantity` (milli-unités) sont des value objects avec parsing/formatage/arrondi centralisés.
**Pourquoi** : `0.1 + 0.2 != 0.3` en binaire ; sur des milliers de lignes, les écarts deviennent des
litiges de caisse. Les entiers sont exacts et indexables.
**Conséquence** : conversions explicites aux frontières (saisie clavier, import Excel, PDF). Arrondi
défini une seule fois : demi vers le haut (`divideRound`).

---

## ADR-06 — Valorisation du stock au CUMP

**Décision** : coût moyen pondéré par produit, recalculé à chaque réception (voir `02-modele-de-donnees.md` §15).
**Pourquoi** : standard, simple à expliquer au commerçant, robuste aux variations de prix fournisseurs,
bien plus simple que FIFO (pas de suivi de lots) et plus stable que « dernier prix ».
**Conséquence** : le CUMP est un champ `products.cost_avg_centimes` mis à jour dans la transaction de
réception. Le coût est **figé** dans chaque ligne de vente (`cost_unit_centimes`) pour que l'historique ne
change jamais rétroactivement.

---

## ADR-07 — Périmètre V1 : un magasin, une caisse ouverte à la fois

**Décision** : mono-boutique, mono-session de caisse (index unique partiel `WHERE status='open'`).
**Pourquoi** : cible réelle = commerce de détail avec un comptoir. Le multi-caisse/multi-dépôt multiplie
les cas de bord (transferts, comptages partiels) sans nécessité immédiate.
**Conséquence** : le schéma garde `cash_sessions.user_id` et `stock_movements.variant_id`, donc une
évolution vers plusieurs caisses/dépôts reste possible par migration (ajout de `location_id`).

---

## ADR-08 — Immuabilité des transactions validées, correction par compensation

**Décision** : aucune suppression physique, aucune modification silencieuse. Annulation = changement de
statut + mouvements compensatoires + entrée d'audit.
**Pourquoi** : exigence explicite du cahier des charges ; sans cela, un stock ou un solde ne sont plus
explicables six mois plus tard.
**Conséquence** : les écrans affichent l'historique complet (y compris annulations) ; les rapports
excluent les ventes `cancelled` et intègrent les mouvements compensatoires.

---

## ADR-09 — Stock suivi au niveau de la variante, avec variante par défaut

**Décision** : `product_variants` porte `stock_milli` ; chaque produit reçoit automatiquement une
variante `is_default = 1`. Le POS et le catalogue agrègent au niveau produit.
**Pourquoi** : les magasins de vêtements/chaussures ont besoin d'un stock par taille/couleur, alors
qu'une épicerie n'a qu'un seul « modèle ». Un seul chemin de code évite les branches `if (hasVariants)`
partout, sources de bugs.
**Conséquence** : toute écriture de stock passe par `variant_id`. L'UI affiche le stock produit
(Σ variantes) et permet d'ouvrir le détail par variante.

---

## ADR-10 — Licence hors ligne, signée, honnête sur ses limites

**Décision** : licence = jeton **signé Ed25519** (payload : clé, édition, version, date d'émission,
identifiant d'installation), vérifié par une **clé publique embarquée** dans l'app. L'activation peut se
faire une fois en ligne (ou par code fourni avec l'achat) ; ensuite tout fonctionne hors ligne.
Le jeton lie l'installation à une empreinte d'appareil (identifiant d'installation généré au premier
lancement et conservé dans `flutter_secure_storage`, pas l'IMEI/IDFA).
**Pourquoi** : une clé privée serveur ne peut pas être extraite d'un APK ; la signature empêche la
fabrication de licences arbitraires. Une vérification 100 % locale reste contournable par un attaquant
motivé (root, patch binaire) — c'est vrai de **toutes** les apps hors ligne.
**Conséquence** : le système vise à empêcher le partage trivial de clés, pas à être inviolable. Le module
`licensing` est isolé derrière une interface (`LicenseValidator`) pour changer de stratégie sans toucher
au reste. Aucune fonctionnalité locale ne dépend d'un appel réseau **après** activation.
**Ce qu'on ne fera pas** : stocker une clé privée dans l'app, ou promettre une protection absolue.

> **Mise à jour (implémentation, phase 2)** : le jeton est au format
> `TDB1.<payload base64url>.<signature Ed25519 base64url>`, la signature portant sur le texte du segment
> payload (une re-sérialisation JSON ne peut donc pas invalider une licence valide). La clé publique est
> dans `lib/core/security/license_keys.dart` ; la clé privée n'existe que dans `.keys/` (ignorée par Git)
> et sert à `tools/license_tool.dart`. L'identifiant d'installation est stocké dans `app_kv` (et non
> `flutter_secure_storage` pour l'instant — voir ADR-22). La vérification est testée contre : signature
> falsifiée, contenu modifié, licence expirée, licence d'un autre appareil, jeton malformé.

---

## ADR-11 — Sauvegarde : archive ZIP vérifiable, restauration validée

**Décision** : sauvegarde = ZIP contenant `tadbiri.sqlite` (copie cohérente obtenue par
`VACUUM INTO` / API de backup SQLite), `manifest.json` (version de schéma, date, appareil, compteurs)
et `checksums.sha256`. Restauration : vérification du checksum, contrôle de version de schéma, migration
si nécessaire, sauvegarde préalable automatique de la base courante.
**Pourquoi** : une simple copie de fichier pendant une écriture WAL peut produire une base corrompue.
**Conséquence** : la restauration est une opération sensible protégée par PIN admin ; elle est testée
automatiquement (créer → sauvegarder → modifier → restaurer → comparer).

---

## ADR-12 — Import CSV, export XLSX (`excel`)

**Décision** : import de produits/clients en **CSV** (robuste, tolérant, modèle téléchargeable) ;
export en **XLSX** via `excel` 4.0.6.
**Pourquoi** : `excel` n'a pas été publié depuis 2024 et contraint `archive` en 3.x ; il sait néanmoins
lire/écrire de vrais fichiers Excel, ce qui est attendu par les commerçants. Le CSV côté import évite de
dépendre d'un parseur XLSX fragile pour une opération critique.
**Conséquence** : `archive` restera résolu en 3.x (contrainte transitive). Tout accès à `excel` est isolé
dans `shared/services/export_service.dart` ; s'il devient inmaintenable, on le remplace sans impact.

---

## ADR-13 — Localisation par ARB générés, polices embarquées

**Décision** : `gen-l10n` (ARB fr/ar), `flutter: generate: true`, polices **embarquées**
(`Inter` pour le latin, `Noto Sans Arabic` pour l'arabe). Pas de `google_fonts`.
**Pourquoi** : exigence offline absolue ; `google_fonts` télécharge les polices à l'exécution — exclu.
**Conséquence** : assets ~1–2 Mo, licence OFL à joindre. Le thème choisit la famille selon la locale, avec
`fontFamilyFallback` pour les chiffres/dates.

---

## ADR-14 — Aucun serveur en V1 ; schéma prêt pour la synchronisation

**Décision** : zéro backend, zéro compte. Sync = hors périmètre V1, mais : UUID, `updated_at`,
`deleted_at`, numérotation par appareil sont en place.
**Pourquoi** : respecte l'exigence offline-first et évite un coût d'exploitation avant d'avoir des
utilisateurs.

---

## ADR-15 — Erreurs typées, messages localisés

**Décision** : hiérarchie `AppFailure` + `failureMessages` (clé ARB). Les DAO ne lèvent jamais une
`AppFailure` : la conversion se fait dans les repositories.
**Pourquoi** : l'UI ne doit pas afficher un message SQLite brut, et les tests doivent pouvoir vérifier un
type d'échec précis.

---

## ADR-16 — PIN : PBKDF2-HMAC-SHA256 (paquet `cryptography`)

**Décision** : hachage PBKDF2-HMAC-SHA256, sel aléatoire 16 octets par utilisateur, ≥ 100 000 itérations,
comparaison à temps constant. Clé maîtresse de chiffrement (si activée plus tard) dans
`flutter_secure_storage`.
**Pourquoi** : pas de dépendance native supplémentaire, disponible sur toutes les plateformes, suffisant
pour un code PIN local à 4–6 chiffres couplé à une limitation des tentatives (verrouillage progressif).
Argon2 serait préférable cryptographiquement mais ajoute une dépendance native à valider sur deux OS.
**Conséquence** : `pin_iterations` est stocké par utilisateur → augmentation future possible sans casser
les anciens hachages (re-hachage à la connexion).

---

## ADR-17 — PDF générés à la demande ; arabe à valider tôt

**Décision** : documents PDF générés depuis la base via `pdf` + impression via `printing`, polices
embarquées (Noto Sans Arabic pour l'arabe).
**Risque identifié** : le rendu de l'arabe (ligatures, RTL) dans la génération PDF Dart doit être
**vérifié par un test visuel dès la Phase 5**, pas supposé. Si le rendu est incorrect, options : autre
moteur de rendu, ou génération côté natif. Ce point est consigné comme risque, pas comme acquis.

---

## ADR-18 — Pas de `freezed` / `json_serializable` pour l'instant

**Décision** : entités écrites à la main (constructeurs `const`, `copyWith` ciblés), pas de générateur
`freezed`.
**Pourquoi** : `build_runner` est déjà sollicité par Drift ; les entités du domain sont peu nombreuses au
début. On évite la triple génération (drift + freezed + json).
**Conséquence** : réévaluer si le nombre d'entités explose ; c'est une décision réversible.

---

## ADR-19 — Verrouillage progressif du PIN appliqué dans le service, pas dans l'écran

**Décision** : les règles d'échec (compteur, délai croissant 30 s → 15 min, plafond) vivent dans
`AuthService`, jamais dans un widget. Le service écrit `failed_attempts` et `locked_until` en base.
**Pourquoi** : un PIN de 4–6 chiffres est attaquable hors ligne (10⁶ combinaisons). La seule protection
réelle est la limitation d'essais ; si elle est dans l'interface, elle est contournable et impossible à
tester.
**Conséquence** : le verrouillage survit à un redémarrage de l'application (il est en base, pas en
mémoire). Un succès remet le compteur à zéro. Testé : 5 échecs → verrou, délai exponentiel, refus du bon
PIN pendant le verrou, déblocage après expiration.

---

## ADR-20 — Porte de session unique : onboarding → licence → PIN → application

**Décision** : une seule fonction pure (`resolveSessionRedirect`) décide de la destination autorisée,
et `GoRouter.redirect` l'applique. Les écrans de démarrage sont hors de la coquille de navigation.
**Pourquoi** : il suffit d'un écran oublié pour laisser entrer un utilisateur sans licence ou sans PIN.
Centraliser la règle évite cette classe de bug et la rend testable sans interface.
**Conséquence** : tant que la configuration n'est pas terminée, même l'écran d'activation est inaccessible
(on ne peut pas activer une licence avant d'avoir un commerce). Après un démarrage à froid, une
application protégée par PIN est verrouillée.

---

## ADR-21 — Assets de marque générés par script, source unique

**Décision** : un seul fichier source (`tools/brand/logo_source.png`) et un script
(`tools/generate_brand_assets.py`) produisent : logo in-app, icônes Android (legacy + adaptive), icônes
iOS (toutes tailles, opaques), logo du splash natif.
**Pourquoi** : régénérer 25 fichiers à la main est une source d'incohérence ; le script documente aussi les
pièges (fond transparent à composer sur blanc, coins à recadrer, zone sûre de l'icône adaptative).
**Conséquence** : après un changement de logo, lancer le script puis `flutter test --update-goldens`.
Les captures de référence (golden tests) servent de garde-fou visuel.

---

## ADR-22 — Pas de `flutter_secure_storage` en phase 2

**Décision** : l'identifiant d'installation et la licence sont stockés dans la base / `app_kv`.
**Pourquoi** : ces valeurs ne sont pas secrètes (la licence est signée, l'identifiant n'est pas une donnée
personnelle). Ajouter un plugin natif maintenant obligerait à le configurer sur deux plateformes sans
bénéfice de sécurité démontrable.
**Conséquence** : `flutter_secure_storage` reste prévu pour un futur secret réellement sensible
(chiffrement de la base, clé de synchronisation). Décision réversible, documentée pour ne pas laisser
croire que la sécurité est « déjà terminée ».

---

## ADR-23 — Permissions locales centralisées et rôles fixes en V1

**Décision** : les rôles `admin`, `manager`, `cashier` et `employee` utilisent une matrice de permissions
centralisée. La navigation refuse les routes non autorisées et les écrans n'affichent que les modules
accessibles. Les mots de passe restent des PIN PBKDF2 propres à chaque compte.
**Pourquoi** : une matrice unique évite que chaque écran interprète différemment un rôle. Des rôles
configurables augmenteraient fortement la complexité sans besoin validé pour la V1 hors ligne.
**Conséquence** : toute nouvelle route sensible doit déclarer sa permission dans le routeur. Le dernier
administrateur ne peut pas être désactivé ou rétrogradé.

---

## ADR-24 — Identités de signature absentes du dépôt

**Décision** : le build Android release lit le keystore et ses mots de passe dans
`android/key.properties`; la CI reçoit ces valeurs par secrets. Les certificats Apple restent dans
l'environnement macOS de publication. Aucun secret ni keystore de production n'est généré ou versionné.
**Pourquoi** : l'identité de signature appartient à l'éditeur et conditionne toutes les mises à jour
futures. Une clé improvisée ou commise dans Git serait un risque commercial irréversible.
**Conséquence** : l'APK debug reste générable localement ; l'AAB signé et l'archive iOS nécessitent les
identités officielles du propriétaire.

---

## ADR-25 — Format de licence v2 et séparation des droits (commercialisation)

**Décision** : le format de licence passe en v2 (`schemaVersion` 2, champ `v` conservé
pour compatibilité) avec les champs commerciaux du cahier des charges : `product`
(`TADBIRI`), `country` (`MA`), `licenseType` (`permanent` / `limited`), `maxDevices`
(1), `purchasedAt` distinct de `issuedAt`, `updatesUntil` (`purchasedAt` + 12 mois),
`appVersionMin` / `appVersionMax`, `keyId` (`key-20261203` pour la clé en service
depuis la rotation d'urgence du 2026-12-03). Le vérificateur accepte toujours les
licences v1 (8 champs) ; l'outil `tools/license_tool.dart` n'émet plus que du v2,
par défaut perpétuel (`--days 0`) avec 12 mois de mises à jour.
**Pourquoi** : le format v1 confondait droit d'utilisation et durée (`expiresAt`
bloquait l'application), sans champ de mises à jour ni d'identifiant de clé. Le
modèle commercial exige l'inverse : utilisation permanente, mises à jour 12 mois
sans blocage, assistance 7 jours hors licence.
**Conséquence** : trois droits séparés. (1) Utilisation : permanente, vérifiée
hors ligne, liée à un appareil ; seul un `expiresAt` explicite d'une licence
limitée peut la rendre inutilisable. (2) Mises à jour : `updatesUntil` vérifié
indépendamment, exposé dans l'état de licence (`updatesExpired`) et dans
Réglages > Licence, sans jamais bloquer l'usage ni l'accès aux données.
(3) Assistance 7 jours : suivi commercial uniquement, dans le License Manager ;
aucun champ dans la licence, aucun blocage. La table `licenses` passe en
schéma v8 (migration additive, sans perte). Le contrôle de compatibilité de
version (`appVersionMin` / `appVersionMax`, joker `x` admis) ne s'applique que
quand la version de l'application en cours est fournie au vérificateur.

---

## ADR-26 — License Manager : CLI Dart d'abord, base administrative separee

**Décision** : le License Manager est d'abord un outil en ligne de commande
Dart (`tools/license_manager.dart`, approuve par Aymen le 2026-12-04), qui
etend `tools/license_tool.dart` sans casser ses commandes `init` / `issue` /
`verify`. Sa base SQLite (`tadbiri-admin.db`) est **separee** de la base des
commerces, construite avec `package:sqlite3` directement (pas de Drift :
l'outil est un script Dart pur, sans generation de code), avec les 9 tables
du cahier des charges : CUSTOMERS, ORDERS, LICENSES, DEVICES,
LICENSE_TRANSFERS, LICENSE_EVENTS, APP_RELEASES, ADMIN_USERS,
PRICING_HISTORY. Le code d'emission de licence est factorise dans
`tools/license_issuer.dart` (une seule source de verite pour le payload v2
et la signature Ed25519) ; `license_tool.dart` et le Manager l'utilisent
tous les deux.
**Pourquoi** : le projet n'a pas de support Flutter Desktop
(`android/` et `ios/` uniquement) ; une CLI reutilise la signature et le
verificateur v2 deja testes, fonctionne avec `dart run` sur le PC Windows
d'Aymen, et le modele de donnees reste reutilisable plus tard par une
interface Flutter Desktop sans reecrire la logique.
**Conséquence** : prix actuel 400 DH (MAD) configurable avec historique,
prix paye fige par commande (jamais modifie retroactivement), prix
exceptionnel uniquement au niveau de la commande ; mises a jour +12 mois
et assistance +7 jours calculees a la commande ; le jeton complet n'est
jamais stocke ni journalise (masque uniquement) ; authentification admin
locale par mot de passe PBKDF2-HMAC-SHA256 (100 000 iterations, sel
aleatoire, verrouillage progressif apres 5 echecs, session 8 h) — meme
motif que ADR-16, mais avec un mot de passe (8 caracteres minimum) et non
un PIN de 4-6 chiffres, trop faible pour un outil qui detient la cle de
signature. La base administrative, ses sauvegardes, les sessions et les
fichiers `.tdbl` sont ignores par Git. Une interface Flutter Desktop
pourra etre ajoutee plus tard sur la meme base.
---

## ADR-27 — Activation client hors ligne : import `.tdbl` + QR code

**Décision** : l'activation se fait par trois voies, toutes hors ligne et
sans serveur : import d'un fichier `.tdbl` (recommandé), collage manuel du
jeton (conservé comme solution de secours), et QR code de l'identifiant
d'installation à présenter à l'émetteur. Le fichier `.tdbl` est un fichier
**texte contenant le jeton** `TDB1.<payload>.<signature>` (écrit par le
License Manager avec `license issue --out licence.tdbl`) ; l'extraction
tolère espaces, retours à la ligne, BOM et texte autour du jeton, et
ressoude un jeton coupé sur plusieurs lignes. Le QR code contient
uniquement l'identifiant d'installation (UUID, pas un secret) et peut être
enregistré en PNG (fond blanc) via `FilePicker.saveFile`.
**Pourquoi** : le collage manuel d'un jeton de ~600 caractères est source
d'erreurs pour un commerçant non technique ; le fichier et le QR code
suppriment la saisie. Une seule dépendance ajoutée, `qr_flutter` 4.1.0
(`qr` 3.0.3 était déjà transitif via `mobile_scanner`) ; `file_picker`
était déjà présent (import CSV, sauvegarde). Aucun ajout de `share_plus` :
l'export passe par le sélecteur de fichiers déjà utilisé ailleurs.
**Conséquence** : une seule implémentation de la vérification
(`LicenseService.activate`, signature re-vérifiée) pour les trois voies ;
les erreurs restent des phrases compréhensibles FR/AR, jamais d'erreur
technique brute ; un fichier illisible n'écrit rien en base ; le QR code
n'expose que l'identifiant d'installation.
---

## ADR-28 — License Manager : interface web locale (serveur Dart sur localhost)

**Décision** : après validation du CLI par Aymen (2026-12-04), qui le
trouve peu professionnel pour gérer et consulter, le License Manager
reçoit une interface web dans le navigateur, servie par un serveur local
Dart (`tools/license_web_server.dart`, `HttpServer` de `dart:io` uniquement,
aucune nouvelle dépendance). Le serveur écoute uniquement sur
`127.0.0.1:8080` (configurable) et sert l'interface statique
(`tools/web/index.html`, `app.js`, `style.css`, sans framework JS) et une
API JSON. Un navigateur seul ne peut pas lire `tadbiri-admin.db` ni
`.keys/license_private.key` : le serveur local est donc obligatoire, mais
il n'y a aucun serveur distant et aucune donnée ne quitte le PC.
**Pourquoi** : Aymen a choisi l'interface web dans le navigateur plutôt
que Flutter Desktop Windows. Le serveur réutilise `tools/admin_db.dart`,
`tools/admin_auth.dart` et `tools/license_issuer.dart` sans les réécrire ;
le CLI continue de fonctionner sur la même base, sans changement.
**Conséquence** : premier incrément — connexion admin (même compte et
même mot de passe que le CLI, session web par cookie HttpOnly en mémoire,
8 h, même verrouillage progressif), création du premier admin via
`/api/setup` quand la base est vide, tableau de bord (mêmes chiffres que
le CLI), clients (liste + ajout), commandes (liste + ajout + paiement),
licences (liste + émission avec téléchargement `.tdbl` + vérification),
prix actuel et historique. Le jeton complet n'est renvoyé que dans la
réponse immédiate d'émission ; les listes ne montrent que la version
masquée. Transfert, export CSV et sauvegarde/restauration restent en CLI
(second incrément). La session web est en mémoire : redémarrer le serveur
déconnecte.

## ADR-29 — License Manager web : transfert, export, sauvegarde, restauration, versions

**Décision** : second incrément de l'interface web (2026-12-04), demandé
par Aymen pour compléter le premier incrément : transfert d'appareil,
export CSV, sauvegarde et restauration, versions de l'application, dans
le navigateur. Toutes les routes exigent la session admin web. Le code
réutilisé est celui du CLI, sans réécriture : `AdminDatabase.transferLicense`
(nouvelle licence pour le nouvel appareil, ancienne marquée `transferred`,
historique conservé), `exportCsv` (même format, jetons masqués seulement),
`backupTo` / `restoreFrom` (contrôle d'intégrité + vérification de base
administrative avant remplacement), `recordAppRelease` / `listReleases`.

**Conséquence** : la page Licences gagne un formulaire de transfert (avec
avertissement visible : pas de révocation distante en mode hors ligne),
l'historique des transferts et le détail d'une licence (appareils,
journal, transferts). Une nouvelle page Outils regroupe l'export CSV
(clients, commandes, licences en téléchargement), la sauvegarde (fichier
`.db` en téléchargement) et la restauration (envoi multipart, confirmation
explicite obligatoire, limite 50 Mo). La restauration ferme la base
ouverte puis la rouvre sur le fichier restauré et invalide toutes les
sessions web : il faut se reconnecter. Le jeton complet n'est renvoyé que
dans la réponse immédiate d'émission ou de transfert. Sauvegarde et
restauration sont refusées sur une base en mémoire. Aucune nouvelle
dépendance. Tests : 6 nouveaux tests web (14 au total pour le serveur),
suite complète 262/270, les 8 échecs restants sont les tests golden
préexistants.
