import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/modele/taches.dart';
import 'package:mes_taches/theme/theme_carbon.dart';
import 'package:mes_taches/widgets/tuile_tache.dart';

void main() {
  Future<void> afficher(
    WidgetTester tester,
    Tache tache, {
    required DateTime aujourdhui,
    VoidCallback? onCocher,
    VoidCallback? onOuvrir,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TuileTache(
            tache: tache,
            aujourdhui: aujourdhui,
            onCocher: onCocher ?? () {},
            onOuvrir: onOuvrir ?? () {},
          ),
        ),
      ),
    );
  }

  final dentiste = Tache(
    id: 't4',
    titre: 'Appeler le dentiste',
    echeance: EcheanceDate(DateTime(2026, 11, 20)),
  );

  // Une tâche en retard est affichée en rouge.
  testWidgets('une tâche en retard est signalée en rouge', (tester) async {
    await afficher(tester, dentiste, aujourdhui: DateTime(2026, 11, 21));

    final sousTitre = tester.widget<Text>(
      find.text('pour le 20/11 · en retard'),
    );
    expect(sousTitre.style?.color, CouleursCarbon.rouge60);
  });

  // Le jour même, la tâche n'est pas en retard.
  testWidgets("une tâche à échéance aujourd'hui n'est pas en retard", (
    tester,
  ) async {
    await afficher(tester, dentiste, aujourdhui: DateTime(2026, 11, 20, 18));

    final sousTitre = tester.widget<Text>(find.text('pour le 20/11'));
    expect(sousTitre.style?.color, isNot(CouleursCarbon.rouge60));
  });

  // Une tâche faite a son titre barré.
  testWidgets('le titre est barré si la tâche est faite', (tester) async {
    await afficher(
      tester,
      dentiste.copyWith(faite: true),
      aujourdhui: DateTime(2026, 11, 21),
    );

    final titre = tester.widget<Text>(find.text('Appeler le dentiste'));
    expect(titre.style?.decoration, TextDecoration.lineThrough);
    expect(find.text('pour le 20/11'), findsOneWidget);
  });

  // La tuile affiche la priorité.
  testWidgets('la tuile affiche la priorité', (tester) async {
    await afficher(tester, dentiste, aujourdhui: DateTime(2026, 11, 20));

    expect(find.text('Normale'), findsOneWidget);
  });

  // Cocher et ouvrir appellent les bonnes fonctions.
  testWidgets('les événements remontent par les fonctions de rappel', (
    tester,
  ) async {
    var coche = 0;
    var ouvert = 0;
    await afficher(
      tester,
      dentiste,
      aujourdhui: DateTime(2026, 11, 20),
      onCocher: () => coche++,
      onOuvrir: () => ouvert++,
    );

    await tester.tap(find.byType(Checkbox));
    expect(coche, 1);
    expect(ouvert, 0);

    await tester.tap(find.text('Appeler le dentiste'));
    expect(ouvert, 1);
  });
}
