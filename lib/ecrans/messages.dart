import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../donnees/erreurs_taches.dart';
import '../etat/taches_vm.dart';
import '../modele/taches.dart';

/// Affiche le message d'un échec dans un SnackBar.
void afficherErreur(ScaffoldMessengerState messager, ErreurTaches erreur) {
  messager
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(erreur.message)));
}

/// Demande la suppression de [tache] au service. Renvoie vrai après la
/// confirmation (et propose « Annuler »), faux après un échec (message).
Future<bool> supprimerTache(BuildContext context, Tache tache) async {
  final vm = context.read<TachesVM>();
  final messager = ScaffoldMessenger.of(context);
  final erreur = await vm.supprimer(tache);
  if (erreur != null) {
    afficherErreur(messager, erreur);
    return false;
  }
  messager
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('« ${tache.titre} » supprimée'),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () async {
            final erreur = await vm.annulerSuppression();
            if (erreur != null) {
              afficherErreur(messager, erreur);
            }
          },
        ),
      ),
    );
  return true;
}
