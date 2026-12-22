import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/main.dart';

import 'faux_depot.dart';

void main() {
  // L'application démarre et affiche son titre.
  testWidgets("l'application démarre et affiche son titre", (tester) async {
    await tester.pumpWidget(MesTachesApp(depot: FauxDepot()));

    expect(find.text('Mes tâches'), findsOneWidget);
  });
}
