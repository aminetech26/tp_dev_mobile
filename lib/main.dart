import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'donnees/depot_taches.dart';
import 'donnees/service_taches.dart';
import 'ecrans/ecran_liste.dart';
import 'etat/reessai.dart';
import 'etat/taches_vm.dart';
import 'theme/theme_carbon.dart';

/// L'adresse de base du service, le seul endroit où elle est écrite.
const adresseTaches = String.fromEnvironment(
  'TACHES_URL',
  defaultValue: 'http://localhost:8080/',
);

/// Racine de composition : les objets sont construits ici, puis injectés.
void main() {
  final service = ServiceTaches(
    client: http.Client(),
    adresse: Uri.parse(adresseTaches),
  );
  runApp(MesTachesApp(depot: DepotTachesRest(service)));
}

class MesTachesApp extends StatelessWidget {
  const MesTachesApp({
    super.key,
    required this.depot,
    this.reessai = const PolitiqueReessai(),
  });

  final DepotTaches depot;

  /// Le réessai automatique des lectures (E1) ; les tests en injectent un.
  final PolitiqueReessai reessai;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // Créé une seule fois : la liste est lue à la création de l'état.
      create: (_) => TachesVM(depot, reessai: reessai)..charger(),
      child: MaterialApp(
        title: 'Mes tâches',
        debugShowCheckedModeBanner: false,
        theme: themeCarbon(),
        home: const EcranListe(),
      ),
    );
  }
}
