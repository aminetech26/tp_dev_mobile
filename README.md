# Mes tâches — TP 2 : données distantes (REST, état asynchrone, architecture)

HAI912I · Développement mobile avancé, IoT et embarqué · 2026–2027

## Vidéo de démonstration

▶️ [Voir la vidéo](https://drive.google.com/file/d/130bSNXj6NBgDfaULVPhSwlz9gFQNH7y3/view?usp=sharing)

## Projet

Gestionnaire de tâches en Flutter. Depuis le TP 2, les tâches ne vivent plus en mémoire : elles sont lues et modifiées
sur le **service REST local** fourni (`serveur_taches`). L'interface n'affiche que ce que le service a confirmé.

Fonctionnalités réalisées :

- liste des tâches lue sur le service (`GET /taches`), avec quatre états : chargement, vide, données, erreur
  (« Réessayer ») ; bouton « Rafraîchir » ;
- compteur « à faire », statistiques et filtres du TP 1, calculés sur la même source de vérité ;
- création (`POST`, formulaire du TP 1 et ses règles), coche depuis la liste et depuis le détail (`PUT`), suppression
  par glissement ou depuis le détail (`DELETE`, avec « Annuler ») ; chaque opération attend la confirmation du service,
  un échec laisse les données inchangées et affiche un message ;
- bonus E1 : lectures réessayées automatiquement (transport ou 5xx), au plus 3 fois, délai doublé (0,5 s, 1 s, 2 s) ;
  l'écran affiche « Nouvel essai n/3… » ;
- bonus E2 : coche optimiste avec retour arrière, activable par l'icône éclair de la barre (désactivée par défaut :
  coche confirmée de C2) ;
- bonus E3 : modification d'une tâche depuis le détail (`PUT`) ;
- échecs typés : transport, refus (400/404), panne (5xx), réponse illisible, avec un message par famille.

Trinôme : `GUERRAICHE AHMED AMINE` (`22620396`, IASD), `IDRI AYA` (`22620640`, IASD), `BEKKOUCHE AIMEN`
(*numéro à compléter*, GL)

## Organisation

```
lib/
  main.dart                    adresseTaches (TACHES_URL) ; racine de composition : construit et injecte
                               http.Client → ServiceTaches → DepotTachesRest → TachesVM (provider)
  modele/taches.dart           modèle du TP 1 (Tache, Priorite, Echeance…), tacheDepuisJson, tacheVersJson
  donnees/service_taches.dart  la seule classe qui parle HTTP et manipule du JSON ; délai d'attente ; erreurs typées
  donnees/erreurs_taches.dart  ErreurTaches (classe scellée) : EchecTransport, Refus, PanneService,
                               ReponseIllisible ; le message affiché à l'utilisateur
  donnees/depot_taches.dart    DepotTaches (interface) et DepotTachesRest (via le service)
  etat/taches_vm.dart          TachesVM (ChangeNotifier) : seule source de vérité ; EtatListe (4 états) ; filtres
  etat/reessai.dart            PolitiqueReessai (E1) : quelles erreurs réessayer, délais, attente injectable
  ecrans/                      liste, détail, formulaire ; messages.dart (SnackBar d'erreur, suppression)
  widgets/                     tuile, étiquette de priorité, mise en page
  theme/                       thème Carbon
test/
  service_test.dart            ServiceTaches avec un MockClient (sans serveur)
  taches_vm_test.dart          TachesVM avec un faux dépôt
  ecrans_test.dart             tests de widgets des écrans (TP 1 et TP 2), avec le faux dépôt
  modele_test.dart             modèle, tacheDepuisJson, tacheVersJson
  tuile_tache_test.dart, widget_test.dart
  faux_depot.dart              FauxDepot : implémente DepotTaches, en mémoire, échecs à la demande
  donnees_exemple.dart         les six tâches d'exemple (données des tests)
android/app/src/debug/         HTTP non chiffré autorisé vers 10.0.2.2, en débogage seulement
```

Les dépendances vont dans un seul sens : écrans → `TachesVM` → `DepotTaches` → `ServiceTaches` → service REST.

## Technologies

| Paquet | Rôle |
| --- | --- |
| `http` | client HTTP ; `MockClient` (`package:http/testing.dart`) dans les tests |
| `provider` | fournit le `TachesVM` (`ChangeNotifier`) aux écrans |
| `material_ui` | composants Material (paquet séparé depuis Flutter 3.47) |
| `flutter_test`, `flutter_lints` | tests et analyse |

## Environnement

- Système : Windows 10 Pro (10.0.19045)
- Flutter 3.50.2 (canal stable), Dart 3.14.2, DevTools 2.61.0
- Éditeur : Visual Studio Code *(version à compléter)*, extensions Flutter et Dart
- Navigateur : Google Chrome

## Service

Le service fourni se lance dans un **second terminal**, laissé ouvert, depuis un chemin court et sans accents :

```
cd serveur_taches
dart pub get                                  # une seule fois
dart run bin/serveur_taches.dart              # http://localhost:8080/taches
dart run bin/serveur_taches.dart --port 8081 --latence 1500 --vide
```

Scénarios d'échec (dans un navigateur) : `http://localhost:8080/scenario/<nom>` avec `normal`, `lent`, `bloque`,
`erreur`, `invalide`, `inattendu` ; `http://localhost:8080/reinitialiser` ; `http://localhost:8080/vider`.

Si le port 8080 est déjà pris (« Impossible d'écouter sur le port 8080 » ; sur notre machine, par le listener Oracle
`TNSLSNR`), lancer le service avec `--port 8081` et l'application avec
`--dart-define=TACHES_URL=http://localhost:8081/`.

L'application lit l'adresse de base dans la définition `TACHES_URL` (par défaut `http://localhost:8080/`, garder le
« / » final) :

| Cible | Adresse |
| --- | --- |
| Chrome | `http://localhost:8080/` (défaut) |
| Émulateur Android | `http://10.0.2.2:8080/` |
| Téléphone réel | `http://<IP de la machine>:8080/`, service lancé avec `--hote 0.0.0.0` |

## Installation (depuis une copie propre)

```
flutter create --platforms=web,android .
flutter pub get
```

`flutter create` ne remplace pas les fichiers existants ; il recrée seulement ce qui manque (dossiers de plateforme).

## Exécution et tests

```
flutter run -d chrome                                           # service sur le port 8080
flutter run -d chrome --dart-define=TACHES_URL=http://localhost:8081/
flutter run -d emulator-5554 --dart-define=TACHES_URL=http://10.0.2.2:8080/
flutter test            # aucun test n'utilise le service ni le réseau : à lancer service arrêté
flutter analyze
dart format .
flutter build web
```

Ce que couvrent les tests :

- `service_test.dart` : lecture de la liste (UTF-8), création (méthode, URL, corps sans `id`, tâche renvoyée),
  remplacement, suppression ; 400/404 → `Refus` avec le message du service ; 500 → `PanneService` ; JSON tronqué ou hors
  contrat, statut inattendu → `ReponseIllisible` ; `ClientException` et délai dépassé → `EchecTransport` ;
- `modele_test.dart` : `tacheVersJson` et l'aller-retour avec `tacheDepuisJson`, avec et sans échéance et note ;
- `taches_vm_test.dart` : suite des états (chargement → données, vide ou erreur, puis réessayer) ; coche confirmée ou
  refusée ; 404 et rechargement ; création, suppression et annulation ; une seule opération à la fois par tâche ;
  modification (E3) ; filtres ; réessai automatique avec délais injectés (E1) ; coche optimiste et retour arrière (E2) ;
- `ecrans_test.dart` : les scénarios du TP 1, plus les états chargement, vide et erreur (« Réessayer » recharge),
  les échecs de coche, de création, de suppression et de modification, la suppression depuis le détail.

## Limites

- Annuler une suppression recrée la tâche (`POST`) : le service lui attribue un **nouvel identifiant**, et après un
  rechargement elle apparaît en fin de liste (ordre de création du service).
- Plateformes essayées : Chrome (Windows 10) uniquement. **Android non testé** (ni émulateur, ni téléphone) : la
  configuration réseau de débogage (`10.0.2.2`) est en place, mais n'a pas été vérifiée sur un appareil.
- Avec le réessai (E1), un service arrêté ou en panne n'affiche l'erreur qu'après environ 3,5 s (trois réessais) ; en
  scénario « bloque », chaque essai attend son délai de 10 s.

## Utilisation de l'IA

Nous avons utilisé **Claude** (Anthropic) uniquement comme aide pour **comprendre les notions** abordées dans ce TP
(programmation asynchrone en Dart, services REST et JSON, architecture vue / ViewModel / dépôt / service, `provider`,
classes scellées, réessai et mise à jour optimiste, tests avec doublures).

## Liens

- Dépôt Git : `https://github.com/aminetech26/tp_dev_mobile.git` (branche `tp2`)
- Vidéo : [voir la vidéo](https://drive.google.com/file/d/130bSNXj6NBgDfaULVPhSwlz9gFQNH7y3/view?usp=sharing)
