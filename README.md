# Mes tâches — TP 1

Gestionnaire de tâches en Flutter : liste filtrée, détail, formulaire de création, tests. Données en mémoire.

Binôme : `GUERRAICHE AHMED AMINE` (`22620396`), `IDRI AYA` (`22620640`)

## Architecture

```
lib/
  main.dart
  donnees/exemples.dart   tâches d'exemple (JSON)
  modele/taches.dart      modèle et fonctions du contrat
  ecrans/                 liste, détail, formulaire
  widgets/                tuile, étiquette de priorité, mise en page
  theme/                  thème Carbon
test/                     tests unitaires et de widgets
```

## Environnement

- Windows 11, Flutter 3.50.1, Dart 3.14.0

## Plateformes

- Web : Chrome

## Installation

```
flutter create --platforms=web,android .
flutter pub get
```

## Exécution et tests

```
flutter run -d chrome
flutter test
flutter analyze
flutter build web
```

## Liens

- Dépôt Git : `https://github.com/aminetech26/tp_dev_mobile.git`
- Vidéo : `https://drive.google.com/file/d/1wHz5MmwIpvyBruXdcBgyMgSc_zFcMAS4/view?usp=sharing`
