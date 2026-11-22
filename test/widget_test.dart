import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/main.dart';

void main() {
  // L'application démarre et affiche son titre.
  testWidgets("l'application démarre et affiche son titre", (tester) async {
    await tester.pumpWidget(const MesTachesApp());

    expect(find.text('Mes tâches'), findsOneWidget);
  });
}
