import 'package:material_ui/material_ui.dart';

import 'ecrans/ecran_liste.dart';
import 'theme/theme_carbon.dart';

void main() => runApp(const MesTachesApp());

class MesTachesApp extends StatelessWidget {
  const MesTachesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mes tâches',
      debugShowCheckedModeBanner: false,
      theme: themeCarbon(),
      home: const EcranListe(),
    );
  }
}
