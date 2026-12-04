# TADBIRI License Manager — interface web locale (premier et second incréments)

**Version :** second incrément, 2026-12-04 (ADR-28, ADR-29)
**Outil :** `tools/license_web_server.dart` + interface statique `tools/web/`
**Base :** la même base administrative que le CLI (`tadbiri-admin.db`),
jamais versionnée. Le CLI (`tools/license_manager.dart`) continue de
fonctionner sur la même base, sans changement.

## 1. Pourquoi un serveur local ?

Un navigateur seul ne peut pas lire le fichier SQLite local
`tadbiri-admin.db`, ni la clé privée `.keys/license_private.key`. L'interface
web a donc besoin d'un petit serveur, **local uniquement** :

- il écoute seulement sur `127.0.0.1` (localhost), jamais sur le réseau ;
- aucune donnée n'est envoyée sur Internet, tout est hors ligne ;
- il sert l'interface web et une petite API JSON ;
- il réutilise le code existant, sans le réécrire : `tools/admin_db.dart`
  (base, 9 tables), `tools/admin_auth.dart` (mot de passe PBKDF2,
  verrouillage progressif, session 8 h) et `tools/license_issuer.dart`
  (émission v2, clé privée hors dépôt).

Aucune nouvelle dépendance externe : le serveur utilise `dart:io`
(`HttpServer`) uniquement, l'interface est en HTML/CSS/JavaScript sans
framework. Aucun serveur distant, aucun paiement en ligne.

## 2. Lancement

```powershell
cd C:\Users\DELL\Downloads\TADBIRI
dart run tools/license_web_server.dart
```

Puis ouvrir dans le navigateur : **http://127.0.0.1:8080**

Options :

```powershell
# Autre base (par exemple une base de test) et autre port
dart run tools/license_web_server.dart --db test-admin.db --port 8081
```

Le serveur affiche son adresse au démarrage. Pour l'arrêter : `Ctrl+C`
dans le terminal. Tant que le serveur tourne, le terminal reste occupé :
ouvrez un second terminal pour les autres commandes.

> ⚠️ Ne jamais lancer le serveur avec `--host 0.0.0.0` : le programme
> refuse tout hôte autre que `127.0.0.1` / `localhost`, pour que
> l'interface ne soit jamais exposée sur le réseau local ou Internet.

## 3. Première connexion

- **Si un administrateur existe déjà** (créé avec le CLI `init`) :
  connectez-vous avec le même nom d'utilisateur et le même mot de passe.
  La session web dure 8 h (cookie HttpOnly, en mémoire).
- **Si aucun administrateur n'existe** : la page de connexion propose
  « Créer le premier compte ». C'est l'équivalent web de
  `license_manager.dart init` : nom d'utilisateur, mot de passe de
  8 caractères minimum. Vous êtes ensuite connecté directement.

Après 5 mots de passe incorrects, le compte est verrouillé 30 s, puis le
délai double à chaque échec supplémentaire (plafonné à 15 min) — la même
règle que le CLI.

## 4. Pages

### Tableau de bord

Les mêmes chiffres que le CLI `dashboard` : clients, commandes, licences
émises, chiffre d'affaires (commandes payées uniquement), commandes
payées / en attente, licences actives / transférées, assistances en cours
/ terminées.

### Clients

Liste des clients (nom, commerce, ville, téléphone, date de création) et
formulaire d'ajout. Le bouton « + Commande » d'une ligne ouvre la page
des commandes avec le client déjà sélectionné.

### Commandes

Liste des commandes (numéro, client, prix payé figé, paiement, mises à
jour +12 mois, assistance +7 jours) et formulaire de création. Le prix
exceptionnel se saisit à la commande uniquement : il ne modifie pas le
prix actuel. Le bouton « Marquer payée » enregistre le paiement
manuellement (aucune donnée bancaire stockée).

### Licences

- **Liste** : licence, commande, client, appareil, type (v2,
  permanente), mises à jour, statut. Seule la version masquée du jeton
  est affichée : le jeton complet n'est jamais stocké ni listé.
- **Émettre une licence** : choisir la commande, saisir l'identifiant
  d'installation copié sur l'appareil du client, cliquer sur
  « Émettre la licence ». Le fichier `.tdbl` se télécharge ensuite avec
  le bouton « Télécharger le fichier .tdbl » : **téléchargez-le
  immédiatement**, le jeton complet n'est renvoyé que dans cette réponse
  et n'est conservé nulle part.
- **Vérifier un jeton** : coller le jeton (630 caractères environ) et,
  si besoin, l'identifiant d'installation. Le résultat est `VALIDE` ou
  `INVALIDE` avec un message compréhensible (même vérificateur que
  l'application et que le CLI).

### Prix

Prix actuel (400 DH, MAD par défaut) et formulaire de modification, avec
date d'application optionnelle. L'historique complet est affiché en
dessous. Changer le prix actuel ne modifie jamais le prix des commandes
déjà enregistrées ni les licences déjà émises.

### Transfert d'appareil (second incrément)

Sur la page Licences : choisir une licence active, saisir le nouvel
identifiant d'installation copié sur le nouvel appareil, indiquer un
motif si besoin, puis « Transférer la licence ». Une nouvelle licence
est émise pour le nouvel appareil, avec téléchargement immédiat du
nouveau fichier `.tdbl` (**téléchargez-le tout de suite**, le jeton
complet n'est renvoyé que dans cette réponse et n'est conservé nulle
part). L'ancienne licence est marquée « transférée » dans le suivi, et
l'historique des transferts est affiché en dessous, avec les appareils
et le journal de chaque licence (cliquer sur l'identifiant d'une licence
dans la liste).

> ⚠️ En mode hors ligne, l'ancienne licence n'est **pas révoquée à
> distance** : elle reste techniquement valable sur l'ancien appareil.
> Le transfert est un suivi administratif (ancienne licence marquée
> `transferred`, nouvel appareil enregistré, historique conservé), pas
> une révocation.

### Outils : export, sauvegarde, restauration, versions (second incrément)

- **Export CSV** : boutons Clients, Commandes, Licences. Même format
  que le CLI (`;` comme séparateur). Les jetons complets ne sont jamais
  exportés : seule la version masquée figure dans le fichier.
- **Sauvegarde** : bouton « Télécharger la sauvegarde (.db) ». La base
  est contrôlée (intégrité SQLite) avant la copie, comme dans le CLI.
  Conservez le fichier hors du PC, avec la clé privée, jamais dans Git.
- **Restauration** : choisir un fichier `.db`, cocher la case « Je
  confirme : la base actuelle sera remplacée », puis « Restaurer la
  base ». Le fichier est contrôlé (intégrité + base administrative
  TADBIRI) avant de remplacer la base actuelle ; un fichier invalide est
  refusé sans toucher à la base. **Après une restauration, la session
  web est fermée : reconnectez-vous** avec le mot de passe de la base
  restaurée.
- **Versions de l'application** : enregistrer une version (numéro,
  build, type debug/release, chemin de l'APK, notes) et consulter la
  liste, comme `release add/list` en CLI.

## 5. API JSON (pour référence)

Toutes les routes `/api/*` sauf `/api/me`, `/api/login` et `/api/setup`
exigent la session (cookie). Réponses en JSON.

| Route | Méthode | Rôle |
|---|---|---|
| `/api/me` | GET | Administrateur connecté (ou `null`) |
| `/api/login` | POST | `{username, password}` → session |
| `/api/setup` | POST | Créer le premier admin (base vide seulement) |
| `/api/logout` | POST | Fermer la session |
| `/api/dashboard` | GET | Chiffres du tableau de bord |
| `/api/price` | GET / POST | Prix actuel, historique / modifier |
| `/api/pricing` | GET | Historique des prix |
| `/api/customers` | GET / POST | Liste / ajout d'un client |
| `/api/orders` | GET / POST | Liste / création d'une commande |
| `/api/orders/:id/pay` | POST | Marquer une commande payée |
| `/api/licenses` | GET | Liste des licences (jetons masqués) |
| `/api/licenses/issue` | POST | Émettre une licence (jeton renvoyé une fois) |
| `/api/licenses/verify` | POST | Vérifier un jeton |
| `/api/licenses/transfer` | POST | Transférer une licence (`{licenseId, newInstallationId, reason}` → nouvelle licence, jeton renvoyé une fois) |
| `/api/licenses/:id` | GET | Détail : licence, appareils, journal, transferts |
| `/api/transfers` | GET | Historique des transferts |
| `/api/export/:type` | GET | Export CSV (`customers`, `orders`, `licenses`) en téléchargement |
| `/api/backup` | GET | Sauvegarde `.db` en téléchargement |
| `/api/restore` | POST | Restauration (multipart : fichier `backup` + champ `confirm=oui`) |
| `/api/releases` | GET / POST | Liste / ajout d'une version de l'application |

Erreurs : `401` session requise, `400` données invalides (message en
français), `423` compte verrouillé, `409` administrateur déjà existant.

## 6. Sécurité

- Le serveur n'écoute que sur localhost ; le navigateur et le serveur
  sont sur le même PC.
- Session web par cookie HttpOnly (en mémoire, 8 h), distincte de la
  session fichier du CLI (`<base>.session`) : se connecter sur le web
  ne connecte pas le CLI, et inversement.
- La clé privée de signature reste dans `.keys/license_private.key`,
  jamais dans Git, jamais dans une réponse, jamais dans un journal.
- Les mots de passe administrateurs sont hashés (PBKDF2), jamais en
  clair, jamais dans une réponse.
- Le jeton complet d'une licence n'apparaît que dans la réponse
  immédiate d'émission ou de transfert ; les listes, les exports et les
  journaux ne contiennent que la version masquée.
- La base administrative, ses sauvegardes (`.db`) et les fichiers
  `.tdbl` sont ignorés par Git (voir `.gitignore`).

## 7. Limites connues (second incrément)

- La taille maximale d'un fichier de restauration est de 50 Mo.
- Le mot de passe de la base de test et celui de la base réelle sont
  indépendants : `--db test-admin.db` a son propre administrateur.
- La session web est en mémoire : redémarrer le serveur déconnecte
  l'administrateur (il suffit de se reconnecter).
- La restauration ferme toutes les sessions web : après une restauration,
  il faut se reconnecter avec le mot de passe de la base restaurée.
  Sauvegarde et restauration sont refusées sur une base en mémoire
  (tests) : elles exigent un fichier de base.
- Une seule session par navigateur : ouvrir l'interface dans un second
  navigateur demande une nouvelle connexion.
- Le serveur est mono-utilisateur local : il n'est pas prévu pour
  plusieurs administrateurs simultanés à distance (pas de serveur
  distant, par conception).
