import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/main.dart';

Future<void> lancer(
  WidgetTester tester, {
  Size taille = const Size(800, 1600),
}) async {
  tester.view.physicalSize = taille;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MesTachesApp());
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
}
