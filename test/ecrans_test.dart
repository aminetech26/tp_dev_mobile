import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/etat/reessai.dart';
import 'package:mes_taches/main.dart';

import 'faux_depot.dart';

/// Lance l'application sur un faux dépôt neuf (aucun réseau), puis laisse
/// le chargement initial se terminer. Renvoie le dépôt, pour les assertions.
Future<FauxDepot> lancer(
  WidgetTester tester, {
  Size taille = const Size(800, 1600),
  FauxDepot? depot,
  PolitiqueReessai reessai = PolitiqueReessai.aucune,
}) async {
  tester.view.physicalSize = taille;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final faux = depot ?? FauxDepot();
  await tester.pumpWidget(MesTachesApp(depot: faux, reessai: reessai));
  await tester.pump();
  if (faux.attente == null) {
    // Fin des animations (apparition du bouton « Ajouter »). Pas pendant un
    // chargement retenu : l'indicateur tourne sans fin.
    await tester.pumpAndSettle();
  }
  return faux;
}

Finder caseDe(String titre) => find.descendant(
  of: find.widgetWithText(ListTile, titre),
  matching: find.byType(Checkbox),
);

void main() {
  // Cocher une tâche dans la liste met à jour le compteur.
  testWidgets('B2 : cocher puis décocher une tâche met à jour le compteur', (
    tester,
  ) async {
    await lancer(tester);
    expect(find.text('5 à faire'), findsOneWidget);

    await tester.tap(caseDe('Relire le CM 01'));
    await tester.pump();
    expect(find.text('4 à faire'), findsOneWidget);

    await tester.tap(caseDe('Relire le CM 01'));
    await tester.pump();
    expect(find.text('5 à faire'), findsOneWidget);
  });

  // Les filtres changent la liste affichée, pas le compteur.
  testWidgets('C1 : les trois filtres, avec un compteur global', (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Faites'));
    await tester.pump();
    expect(find.text('Installer Flutter'), findsOneWidget);
    expect(find.text('Relire le CM 01'), findsNothing);
    expect(find.text('5 à faire'), findsOneWidget);

    await tester.tap(find.text('À faire'));
    await tester.pump();
    expect(find.text('Installer Flutter'), findsNothing);
    expect(find.byType(Checkbox), findsNWidgets(5));

    await tester.tap(caseDe('Relire le CM 01'));
    await tester.pump();
    expect(find.text('Relire le CM 01'), findsNothing);
    expect(find.text('4 à faire'), findsOneWidget);

    await tester.tap(find.text('Faites'));
    await tester.pump();
    await tester.tap(caseDe('Relire le CM 01'));
    await tester.pump();
    await tester.tap(find.text('À faire'));
    await tester.pump();
    expect(find.text('Relire le CM 01'), findsOneWidget);

    await tester.tap(find.text('Toutes'));
    await tester.pump();
    expect(find.byType(Checkbox), findsNWidgets(6));
  });

  // Un filtre sans résultat affiche un message.
  testWidgets('C3 : un message remplace une liste filtrée vide', (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Faites'));
    await tester.pump();
    await tester.tap(caseDe('Installer Flutter'));
    await tester.pump();

    expect(find.text('Aucune tâche faite'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  // Le détail montre tous les champs ; le retour ne change rien.
  testWidgets("D1 : le détail affiche tout le contenu d'une tâche", (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Faire les courses'));
    await tester.pumpAndSettle();

    expect(find.text('Détail de la tâche'), findsOneWidget);
    expect(find.text('Faire les courses'), findsOneWidget);
    expect(find.text('Basse'), findsOneWidget);
    expect(find.text('sans échéance'), findsOneWidget);
    expect(find.text('pain, lait, café'), findsOneWidget);
    expect(find.text('À faire'), findsOneWidget);
    expect(find.text('Marquer comme faite'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Détail de la tâche'), findsNothing);
    expect(find.text('5 à faire'), findsOneWidget);
  });

  // Une tâche sans note affiche « aucune note ».
  testWidgets('D1 : une tâche sans note affiche « aucune note »', (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Renouveler le passeport'));
    await tester.pumpAndSettle();

    expect(find.text('aucune note'), findsOneWidget);
    expect(find.text('pour le 15/1'), findsOneWidget);
  });

  // Marquer depuis le détail modifie la bonne tâche malgré le filtre.
  testWidgets(
    'D2 : avec le filtre « À faire », marquer la 2e tâche affichée depuis le détail',
    (tester) async {
      await lancer(tester);

      await tester.tap(find.text('À faire'));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(ListTile).at(1),
          matching: find.text('Appeler le dentiste'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byType(ListTile).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marquer comme faite'));
      await tester.pumpAndSettle();

      expect(find.text('Appeler le dentiste'), findsNothing);
      expect(find.text('4 à faire'), findsOneWidget);

      await tester.tap(find.text('Faites'));
      await tester.pump();
      expect(find.text('Appeler le dentiste'), findsOneWidget);
      expect(find.text('Installer Flutter'), findsOneWidget);
    },
  );

  // « Marquer à faire » remet une tâche faite dans le compteur.
  testWidgets('D2 : « Marquer à faire » depuis le détail', (tester) async {
    await lancer(tester);

    await tester.tap(find.text('Installer Flutter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marquer à faire'));
    await tester.pumpAndSettle();

    expect(find.text('6 à faire'), findsOneWidget);
  });

  // Le formulaire refuse un titre vide ou trop long et une note trop longue.
  testWidgets('E2 : un formulaire invalide est refusé et reste ouvert', (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(find.text('Le titre est obligatoire'), findsOneWidget);
    expect(find.text('Nouvelle tâche'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Titre'), '   ');
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(find.text('Le titre est obligatoire'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Titre'),
      'a' * 61,
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(find.text('Le titre fait 60 caractères au plus'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Note (facultative)'),
      'n' * 201,
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(find.text('La note fait 200 caractères au plus'), findsOneWidget);

    expect(find.text('Nouvelle tâche'), findsOneWidget);
  });

  // Une tâche valide avec échéance est ajoutée à la liste.
  testWidgets("E1 : une tâche valide, avec échéance, apparaît dans la liste", (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Titre'),
      '  Acheter du pain  ',
    );
    await tester.tap(find.text('Haute'));
    await tester.pump();

    await tester.tap(find.text('Choisir une date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final maintenant = DateTime.now();
    final libelle = 'pour le ${maintenant.day}/${maintenant.month}';
    expect(find.text(libelle), findsOneWidget);

    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle tâche'), findsNothing);
    expect(find.text('Acheter du pain'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Acheter du pain'),
        matching: find.text(libelle),
      ),
      findsOneWidget,
    );
    expect(find.text('6 à faire'), findsOneWidget);
  });

  // Le retour sans enregistrer n'ajoute aucune tâche.
  testWidgets("E1 : revenir en arrière sans enregistrer n'ajoute rien", (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Titre'),
      'Brouillon',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Brouillon'), findsNothing);
    expect(find.text('5 à faire'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(6));
  });

  // À 360 px, rien ne déborde et un titre long tient sur une ligne.
  testWidgets(
    'C3 : écran de 360 px, titre long sur une ligne, sans débordement',
    (tester) async {
      await lancer(tester, taille: const Size(360, 800));
      const long = 'Un titre vraiment très long pour tester la mise en page !!';

      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Titre'), long);
      await tester.ensureVisible(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle tâche'), findsNothing);

      await tester.scrollUntilVisible(
        find.text(long),
        100,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();

      final texte = tester.widget<Text>(find.text(long));
      expect(texte.maxLines, 1);
      expect(texte.overflow, TextOverflow.ellipsis);

      await tester.tap(find.text(long));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text(long)).maxLines, isNull);
    },
  );

  // À 1280 px, la liste, le détail et le formulaire ne débordent pas.
  testWidgets('C3 : écran large de 1280 px, sans débordement', (tester) async {
    await lancer(tester, taille: const Size(1280, 800));
    expect(find.text('5 à faire'), findsOneWidget);

    await tester.tap(find.text('Relire le CM 01'));
    await tester.pumpAndSettle();
    expect(find.text('Détail de la tâche'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle tâche'), findsOneWidget);
  });

  // Le bouton « Annuler » du formulaire n'ajoute aucune tâche.
  testWidgets('E1 : le bouton « Annuler » du formulaire n\'ajoute rien', (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Titre'),
      'Brouillon',
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle tâche'), findsNothing);
    expect(find.text('Brouillon'), findsNothing);
    expect(find.text('5 à faire'), findsOneWidget);
  });

  // Modifier une tâche remplace la tâche existante.
  testWidgets('G1 : modifier une tâche depuis le détail, même formulaire', (
    tester,
  ) async {
    await lancer(tester);

    await tester.tap(find.text('Faire les courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();

    expect(find.text('Modifier la tâche'), findsOneWidget);
    expect(find.text('Faire les courses'), findsOneWidget);
    expect(find.text('pain, lait, café'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Faire les courses'),
      'Faire le marché',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Faire le marché'), findsOneWidget);
    expect(find.text('Faire les courses'), findsNothing);
    expect(find.byType(ListTile), findsNWidgets(6));
    expect(find.text('5 à faire'), findsOneWidget);
  });

  // Supprimer puis annuler remet la tâche à sa place.
  testWidgets('G2 : supprimer puis annuler remet la tâche à sa place', (
    tester,
  ) async {
    await lancer(tester);

    final avantY = tester.getTopLeft(find.text('Relire le CM 01')).dy;
    final apresY = tester.getTopLeft(find.text('Appeler le dentiste')).dy;

    await tester.drag(find.text('Faire les courses'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Faire les courses'), findsNothing);
    expect(find.text('4 à faire'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('5 à faire'), findsOneWidget);

    final y = tester.getTopLeft(find.text('Faire les courses')).dy;
    expect(y, greaterThan(avantY));
    expect(y, lessThan(apresY));
  });

  // ---------------------------------------------------------------- TP 2

  // Tant que le dépôt ne répond pas, l'indicateur de chargement est affiché.
  testWidgets('B2 : chargement affiche un indicateur, puis la liste', (
    tester,
  ) async {
    final depot = FauxDepot()..attente = Completer<void>();
    await lancer(tester, depot: depot);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Chargement des tâches…'), findsOneWidget);
    expect(find.text('Ajouter'), findsNothing);

    depot.attente!.complete();
    depot.attente = null;
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('5 à faire'), findsOneWidget);
  });

  // L'état d'erreur affiche le message et « Réessayer », qui recharge.
  testWidgets('B2 : erreur affiche « Réessayer », qui recharge la liste', (
    tester,
  ) async {
    final depot = FauxDepot()
      ..prochainEchec = const EchecTransport('connexion refusée');
    await lancer(tester, depot: depot);

    expect(
      find.text(const EchecTransport('connexion refusée').message),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);

    await tester.tap(find.text('Réessayer'));
    await tester.pump();

    expect(find.text('Réessayer'), findsNothing);
    expect(find.text('5 à faire'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(6));
  });

  // Un service sans tâche affiche l'état vide.
  testWidgets('B2 : un service sans tâche affiche le message de liste vide', (
    tester,
  ) async {
    await lancer(tester, depot: FauxDepot([]));

    expect(find.text('Aucune tâche'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
    expect(find.text('Ajouter'), findsOneWidget);
  });

  // Une coche refusée laisse la case et le compteur inchangés, avec un message.
  testWidgets('C2 : coche refusée, case inchangée et message affiché', (
    tester,
  ) async {
    final depot = await lancer(tester);
    depot.prochainEchec = const PanneService(500, 'panne simulée du serveur');

    await tester.tap(caseDe('Relire le CM 01'));
    await tester.pump();

    expect(find.text(const PanneService(500, '').message), findsOneWidget);
    expect(find.text('5 à faire'), findsOneWidget);
    expect(tester.widget<Checkbox>(caseDe('Relire le CM 01')).value, isFalse);
  });

  // La coche depuis le détail est envoyée au service.
  testWidgets('C2 : coche depuis le détail envoyée au service (PUT)', (
    tester,
  ) async {
    final depot = await lancer(tester);

    await tester.tap(find.text('Appeler le dentiste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marquer comme faite'));
    await tester.pumpAndSettle();

    expect(depot.appels, contains('remplacer t4'));
    expect(depot.taches.firstWhere((t) => t.id == 't4').faite, isTrue);
    expect(find.text('4 à faire'), findsOneWidget);
  });

  // Un refus (400) garde le formulaire ouvert, avec ses saisies.
  testWidgets('C1 : création refusée, formulaire ouvert avec ses saisies', (
    tester,
  ) async {
    final depot = await lancer(tester);

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Titre'),
      'Acheter du pain',
    );
    depot.prochainEchec = const Refus(400, '« title » : 60 caractères au plus');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle tâche'), findsOneWidget);
    expect(find.text('Acheter du pain'), findsOneWidget);
    expect(
      find.text(
        'Le service a refusé la demande : « title » : 60 caractères au plus',
      ),
      findsOneWidget,
    );
    expect(depot.taches, hasLength(6));
  });

  // La tâche créée est celle du service, avec son identifiant.
  testWidgets('C1 : la tâche créée reçoit l\'identifiant du service', (
    tester,
  ) async {
    final depot = await lancer(tester);

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Titre'),
      'Réviser le CM 02',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(depot.taches.last.id, 't7');
    expect(find.text('Réviser le CM 02'), findsOneWidget);
  });

  // Une suppression en échec laisse la tâche à sa place.
  testWidgets('C3 : suppression en échec, la tâche reste à sa place', (
    tester,
  ) async {
    final depot = await lancer(tester);
    depot.prochainEchec = const EchecTransport('connexion refusée');

    await tester.drag(find.text('Faire les courses'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Faire les courses'), findsOneWidget);
    expect(find.text('5 à faire'), findsOneWidget);
    expect(find.text(const EchecTransport('').message), findsOneWidget);
  });

  // Supprimer depuis le détail ferme le détail.
  testWidgets('C3 : supprimer depuis le détail ferme le détail', (
    tester,
  ) async {
    final depot = await lancer(tester);

    await tester.tap(find.text('Faire les courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(find.text('Détail de la tâche'), findsNothing);
    expect(find.text('Faire les courses'), findsNothing);
    expect(find.text('4 à faire'), findsOneWidget);
    expect(depot.appels, contains('supprimer t3'));
  });

  // Une modification refusée garde le formulaire ouvert.
  testWidgets('E3 : modification refusée, formulaire ouvert', (tester) async {
    final depot = await lancer(tester);

    await tester.tap(find.text('Faire les courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Faire les courses'),
      'Faire le marché',
    );
    depot.prochainEchec = const PanneService(503, 'indisponible');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Modifier la tâche'), findsOneWidget);
    expect(find.text(const PanneService(503, '').message), findsOneWidget);
    expect(depot.taches[2].titre, 'Faire les courses');
  });

  // Pendant un réessai automatique, l'écran le montre, puis la liste arrive.
  testWidgets('E1 : l\'écran montre le réessai, puis affiche la liste', (
    tester,
  ) async {
    final attente = Completer<void>();
    final depot = FauxDepot()
      ..prochainEchec = const EchecTransport('connexion refusée');
    // Pas de lancer() : son pumpAndSettle attendrait l'indicateur sans fin.
    await tester.pumpWidget(
      MesTachesApp(
        depot: depot,
        reessai: PolitiqueReessai(attendre: (_) => attente.future),
      ),
    );
    await tester.pump();

    expect(find.text('Nouvel essai 1/3…'), findsOneWidget);
    expect(
      find.text(const EchecTransport('connexion refusée').message),
      findsOneWidget,
    );

    attente.complete();
    await tester.pumpAndSettle();
    expect(find.text('5 à faire'), findsOneWidget);
    expect(depot.appels, ['lister', 'lister']);
  });

  // Coche optimiste refusée : la case revient à son état, avec un message.
  testWidgets('E2 : coche optimiste refusée, retour arrière et message', (
    tester,
  ) async {
    final depot = await lancer(tester);
    await tester.tap(find.byTooltip('Coche optimiste (E2) : désactivée'));
    await tester.pump();
    expect(find.byTooltip('Coche optimiste (E2) : activée'), findsOneWidget);

    depot
      ..attente = Completer<void>()
      ..prochainEchec = const PanneService(500, 'panne simulée du serveur');
    await tester.tap(caseDe('Relire le CM 01'));
    await tester.pump();
    expect(tester.widget<Checkbox>(caseDe('Relire le CM 01')).value, isTrue);
    expect(find.text('4 à faire'), findsOneWidget);

    depot.attente!.complete();
    depot.attente = null;
    await tester.pump();
    await tester.pump();
    expect(tester.widget<Checkbox>(caseDe('Relire le CM 01')).value, isFalse);
    expect(find.text('5 à faire'), findsOneWidget);
    expect(find.text(const PanneService(500, '').message), findsOneWidget);
  });
}
