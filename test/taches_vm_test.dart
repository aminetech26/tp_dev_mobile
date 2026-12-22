import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/etat/reessai.dart';
import 'package:mes_taches/etat/taches_vm.dart';
import 'package:mes_taches/modele/taches.dart';

import 'faux_depot.dart';

/// Laisse s'exécuter les tâches asynchrones en attente.
Future<void> laisserPasser() => Future<void>.delayed(Duration.zero);

/// Enregistre la suite des états du ViewModel : l'état courant, puis chaque
/// nouvel état notifié.
List<Type> suivreEtats(TachesVM vm) {
  final etats = <Type>[vm.etat.runtimeType];
  vm.addListener(() {
    if (etats.isEmpty || etats.last != vm.etat.runtimeType) {
      etats.add(vm.etat.runtimeType);
    }
  });
  return etats;
}

void main() {
  group('charger', () {
    test('chargement réussi : chargement, puis données', () async {
      final vm = TachesVM(FauxDepot());
      final etats = suivreEtats(vm);

      await vm.charger();

      expect(etats, [EtatChargement, EtatDonnees]);
      expect(vm.taches, hasLength(6));
      expect(vm.resume, (faites: 1, total: 6));
    });

    test('chargement vide : chargement, puis vide', () async {
      final vm = TachesVM(FauxDepot([]));
      final etats = suivreEtats(vm);

      await vm.charger();

      expect(etats, [EtatChargement, EtatVide]);
      expect(vm.taches, isEmpty);
    });

    test('chargement en échec : chargement, puis erreur typée', () async {
      final depot = FauxDepot()
        ..prochainEchec = const EchecTransport('connexion refusée');
      final vm = TachesVM(depot, reessai: PolitiqueReessai.aucune);
      final etats = suivreEtats(vm);

      await vm.charger();

      expect(etats, [EtatChargement, EtatErreur]);
      expect((vm.etat as EtatErreur).erreur, isA<EchecTransport>());
    });

    test('réessayer après un échec affiche les données', () async {
      final depot = FauxDepot()
        ..prochainEchec = const PanneService(500, 'panne simulée');
      final vm = TachesVM(depot, reessai: PolitiqueReessai.aucune);
      await vm.charger();
      expect(vm.etat, isA<EtatErreur>());

      await vm.charger();
      expect(vm.etat, isA<EtatDonnees>());
    });

    test(
      'l\'état reste « chargement » tant que le dépôt ne répond pas',
      () async {
        final depot = FauxDepot()..attente = Completer<void>();
        final vm = TachesVM(depot);

        final chargement = vm.charger();
        await laisserPasser();
        expect(vm.etat, isA<EtatChargement>());

        depot.attente!.complete();
        await chargement;
        expect(vm.etat, isA<EtatDonnees>());
      },
    );
  });

  group('cocher', () {
    test('coche confirmée : la tâche reçue remplace l\'ancienne', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot);
      await vm.charger();
      final avant = vm.tache('t2')!;

      final erreur = await vm.cocher(avant);

      expect(erreur, isNull);
      expect(vm.tache('t2')!.faite, isTrue);
      expect(identical(vm.tache('t2'), avant), isFalse);
      expect(vm.resume, (faites: 2, total: 6));
      expect(depot.appels, ['lister', 'remplacer t2']);
    });

    test('coche refusée : état inchangé, message produit', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot);
      await vm.charger();
      final avant = vm.taches;
      depot.prochainEchec = const PanneService(500, 'panne simulée du serveur');

      final erreur = await vm.cocher(vm.tache('t2')!);

      expect(erreur, isA<PanneService>());
      expect(erreur!.message, contains('panne'));
      expect(vm.taches, avant);
      expect(vm.tache('t2')!.faite, isFalse);
    });

    test(
      'tâche disparue du service (404) : message puis rechargement',
      () async {
        final depot = FauxDepot();
        final vm = TachesVM(depot);
        await vm.charger();
        depot.taches.removeWhere((tache) => tache.id == 't2');

        final erreur = await vm.cocher(vm.tache('t2')!);

        expect(erreur, isA<Refus>());
        expect(erreur!.message, 'Cette tâche n\'existe plus sur le service.');
        expect(depot.appels, ['lister', 'remplacer t2', 'lister']);
        expect(vm.tache('t2'), isNull);
      },
    );

    test('une seconde coche pendant la première n\'est pas envoyée', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot);
      await vm.charger();
      depot.attente = Completer<void>();
      final tache = vm.tache('t2')!;

      final premiere = vm.cocher(tache);
      await laisserPasser();
      expect(vm.enCours('t2'), isTrue);
      await vm.cocher(tache);
      depot.attente!.complete();
      await premiere;

      expect(depot.appels.where((a) => a == 'remplacer t2'), hasLength(1));
      expect(vm.enCours('t2'), isFalse);
    });
  });

  group('réessai automatique (E1)', () {
    /// Une politique qui enregistre les délais demandés, sans attendre.
    (PolitiqueReessai, List<Duration>) sansAttente() {
      final delais = <Duration>[];
      return (
        PolitiqueReessai(attendre: (delai) async => delais.add(delai)),
        delais,
      );
    }

    test('deux échecs de transport, puis les données ; délai doublé', () async {
      final (reessai, delais) = sansAttente();
      final depot = FauxDepot()
        ..echecsSuivants.addAll(const [
          EchecTransport('connexion refusée'),
          EchecTransport('connexion refusée'),
        ]);
      final vm = TachesVM(depot, reessai: reessai);
      final numeros = <int?>[];
      vm.addListener(() {
        if (vm.etat case EtatChargement(:final reessai)) {
          numeros.add(reessai?.numero);
        }
      });

      await vm.charger();

      expect(vm.etat, isA<EtatDonnees>());
      expect(depot.appels, ['lister', 'lister', 'lister']);
      expect(delais, const [Duration(milliseconds: 500), Duration(seconds: 1)]);
      expect(numeros, [1, 2]);
    });

    test('pannes répétées : trois réessais au plus, puis l\'erreur', () async {
      final (reessai, delais) = sansAttente();
      final depot = FauxDepot()
        ..echecsSuivants.addAll([
          for (var i = 0; i < 5; i++) const PanneService(500, 'panne simulée'),
        ]);
      final vm = TachesVM(depot, reessai: reessai);

      await vm.charger();

      expect(depot.appels, hasLength(4)); // 1 essai + 3 réessais
      expect(delais, const [
        Duration(milliseconds: 500),
        Duration(seconds: 1),
        Duration(seconds: 2),
      ]);
      expect((vm.etat as EtatErreur).erreur, isA<PanneService>());
    });

    test('un refus (4xx) n\'est pas réessayé', () async {
      final (reessai, delais) = sansAttente();
      final depot = FauxDepot()..prochainEchec = const Refus(404, 'absent');
      final vm = TachesVM(depot, reessai: reessai);

      await vm.charger();

      expect(depot.appels, ['lister']);
      expect(delais, isEmpty);
      expect(vm.etat, isA<EtatErreur>());
    });

    test('une réponse illisible n\'est pas réessayée', () async {
      final (reessai, delais) = sansAttente();
      final depot = FauxDepot()
        ..prochainEchec = const ReponseIllisible('JSON tronqué');
      final vm = TachesVM(depot, reessai: reessai);

      await vm.charger();

      expect(depot.appels, ['lister']);
      expect(delais, isEmpty);
    });

    test('une écriture en échec n\'est pas réessayée', () async {
      final (reessai, delais) = sansAttente();
      final depot = FauxDepot();
      final vm = TachesVM(depot, reessai: reessai);
      await vm.charger();
      depot.prochainEchec = const PanneService(500, 'panne simulée');

      final erreur = await vm.cocher(vm.tache('t2')!);

      expect(erreur, isA<PanneService>());
      expect(depot.appels, ['lister', 'remplacer t2']);
      expect(delais, isEmpty);
    });
  });

  group('coche optimiste (E2)', () {
    test('la coche s\'affiche avant la réponse, puis est confirmée', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot, cocheOptimiste: true);
      await vm.charger();
      depot.attente = Completer<void>();

      final coche = vm.cocher(vm.tache('t2')!);
      await laisserPasser();
      expect(vm.tache('t2')!.faite, isTrue); // avant la réponse
      expect(vm.resume, (faites: 2, total: 6));
      expect(vm.enCours('t2'), isTrue);

      depot.attente!.complete();
      expect(await coche, isNull);
      expect(vm.tache('t2')!.faite, isTrue);
      expect(depot.taches.firstWhere((t) => t.id == 't2').faite, isTrue);
    });

    test('échec : retour à l\'état précédent, erreur renvoyée', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot, cocheOptimiste: true);
      await vm.charger();
      final avant = vm.taches;
      depot
        ..attente = Completer<void>()
        ..prochainEchec = const PanneService(500, 'panne simulée du serveur');

      final coche = vm.cocher(vm.tache('t2')!);
      await laisserPasser();
      expect(vm.tache('t2')!.faite, isTrue);

      depot.attente!.complete();
      final erreur = await coche;

      expect(erreur, isA<PanneService>());
      expect(vm.tache('t2')!.faite, isFalse);
      expect(vm.taches, avant);
      expect(vm.resume, (faites: 1, total: 6));
    });

    test('mode confirmé : rien ne change avant la réponse', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot);
      await vm.charger();
      depot.attente = Completer<void>();

      final coche = vm.cocher(vm.tache('t2')!);
      await laisserPasser();
      expect(vm.tache('t2')!.faite, isFalse);

      depot.attente!.complete();
      await coche;
      expect(vm.tache('t2')!.faite, isTrue);
    });
  });

  group('créer et supprimer', () {
    test('création confirmée : la tâche du service est ajoutée', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot);
      await vm.charger();

      final erreur = await vm.ajouter(
        const Tache(id: '', titre: 'Réviser', priorite: Priorite.haute),
      );

      expect(erreur, isNull);
      expect(vm.taches.last.id, 't7');
      expect(vm.taches.last.titre, 'Réviser');
      expect(vm.taches, hasLength(7));
    });

    test('création dans une liste vide : vide, puis données', () async {
      final vm = TachesVM(FauxDepot([]));
      await vm.charger();
      expect(vm.etat, isA<EtatVide>());

      await vm.ajouter(const Tache(id: '', titre: 'Première'));
      expect(vm.etat, isA<EtatDonnees>());
    });

    test('création refusée : état inchangé, erreur renvoyée', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot);
      await vm.charger();
      depot.prochainEchec = const Refus(
        400,
        '« title » : ne doit pas être vide',
      );

      final erreur = await vm.ajouter(const Tache(id: '', titre: ' '));

      expect(erreur, isA<Refus>());
      expect(vm.taches, hasLength(6));
    });

    test('suppression confirmée, puis annulée à la même place', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot);
      await vm.charger();

      expect(await vm.supprimer(vm.tache('t3')!), isNull);
      expect(vm.tache('t3'), isNull);
      expect(depot.taches, hasLength(5));

      expect(await vm.annulerSuppression(), isNull);
      expect(vm.taches[2].titre, 'Faire les courses');
      expect(vm.taches[2].id, 't7');
    });

    test('suppression en échec : la tâche reste à sa place', () async {
      final depot = FauxDepot();
      final vm = TachesVM(depot);
      await vm.charger();
      depot.prochainEchec = const EchecTransport('connexion refusée');

      final erreur = await vm.supprimer(vm.tache('t3')!);

      expect(erreur, isA<EchecTransport>());
      expect(vm.taches[2].id, 't3');
    });

    test('supprimer la dernière tâche donne l\'état vide', () async {
      final vm = TachesVM(FauxDepot([const Tache(id: 't1', titre: 'Seule')]));
      await vm.charger();

      await vm.supprimer(vm.tache('t1')!);
      expect(vm.etat, isA<EtatVide>());
    });
  });

  group('modifier (E3)', () {
    test(
      'modification confirmée : la tâche reçue remplace l\'ancienne',
      () async {
        final vm = TachesVM(FauxDepot());
        await vm.charger();

        final erreur = await vm.remplacer(
          vm.tache('t3')!.copyWith(titre: 'Faire le marché'),
        );

        expect(erreur, isNull);
        expect(vm.tache('t3')!.titre, 'Faire le marché');
        expect(vm.taches, hasLength(6));
      },
    );
  });

  group('filtres', () {
    test('les filtres lisent la même source que le compteur', () async {
      final vm = TachesVM(FauxDepot());
      await vm.charger();

      vm.choisirFiltre(Filtre.faites);
      expect(vm.visibles.map((t) => t.id), ['t1']);

      await vm.cocher(vm.tache('t2')!);
      expect(vm.visibles.map((t) => t.id), ['t1', 't2']);

      vm.choisirFiltre(Filtre.aFaire);
      expect(vm.visibles, hasLength(4));
    });
  });
}
