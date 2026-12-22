import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../etat/taches_vm.dart';
import '../modele/taches.dart';
import '../theme/theme_carbon.dart';
import '../widgets/indicateur_priorite.dart';
import '../widgets/page_centree.dart';
import '../widgets/panneau.dart';
import 'ecran_formulaire.dart';
import 'messages.dart';

/// Le détail d'une tâche, lu dans l'état partagé (aucune copie).
class EcranDetail extends StatelessWidget {
  const EcranDetail({super.key, required this.id, required this.aujourdhui});

  final String id;
  final DateTime aujourdhui;

  Future<void> _basculer(BuildContext context, Tache tache) async {
    final navigateur = Navigator.of(context);
    final messager = ScaffoldMessenger.of(context);
    final erreur = await context.read<TachesVM>().cocher(tache);
    if (erreur == null) {
      navigateur.pop();
    } else {
      afficherErreur(messager, erreur);
    }
  }

  Future<void> _supprimer(BuildContext context, Tache tache) async {
    final navigateur = Navigator.of(context);
    if (await supprimerTache(context, tache)) {
      navigateur.pop();
    }
  }

  Future<void> _modifier(BuildContext context, Tache tache) async {
    final navigateur = Navigator.of(context);
    final enregistree = await navigateur.push<bool>(
      MaterialPageRoute(
        builder: (context) => EcranFormulaire(tacheInitiale: tache),
      ),
    );
    if (enregistree ?? false) {
      navigateur.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TachesVM>();
    final tache = vm.tache(id);

    return Scaffold(
      appBar: AppBar(title: const Text('Détail de la tâche')),
      body: tache == null
          ? Center(
              child: vm.etat is EtatChargement
                  ? const CircularProgressIndicator()
                  : const Text(
                      'Cette tâche n\'existe plus.',
                      style: TextStyle(color: CouleursCarbon.gris70),
                    ),
            )
          : _contenu(context, tache, occupe: vm.enCours(id)),
    );
  }

  Widget _contenu(BuildContext context, Tache tache, {required bool occupe}) {
    final enRetard = estEnRetard(tache, aujourdhui: aujourdhui);
    final note = tache.note;

    return PageCentree(
      largeurMax: 720,
      child: Panneau(
        padding: const EdgeInsets.all(Espacement.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tache.titre, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: Espacement.m),
            const Divider(),
            _Ligne(
              libelle: 'Priorité',
              child: Align(
                alignment: Alignment.centerLeft,
                child: IndicateurPriorite(priorite: tache.priorite),
              ),
            ),
            const Divider(),
            _Ligne(
              libelle: 'Échéance',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(libelleEcheance(tache.echeance)),
                  if (enRetard)
                    const Text(
                      'En retard',
                      style: TextStyle(
                        color: CouleursCarbon.rouge60,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
            const Divider(),
            _Ligne(
              libelle: 'Note',
              child: Text(
                note ?? 'aucune note',
                style: TextStyle(
                  color: note == null ? CouleursCarbon.gris50 : null,
                ),
              ),
            ),
            const Divider(),
            _Ligne(
              libelle: 'État',
              child: Text(tache.faite ? 'Faite' : 'À faire'),
            ),
            const Divider(),
            const SizedBox(height: Espacement.l),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Espacement.xs,
              runSpacing: Espacement.xs,
              children: [
                TextButton.icon(
                  onPressed: occupe ? null : () => _supprimer(context, tache),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Supprimer'),
                ),
                OutlinedButton.icon(
                  onPressed: occupe ? null : () => _modifier(context, tache),
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Modifier'),
                ),
                FilledButton.icon(
                  onPressed: occupe ? null : () => _basculer(context, tache),
                  icon: Icon(tache.faite ? Icons.undo : Icons.check, size: 18),
                  label: Text(
                    tache.faite ? 'Marquer à faire' : 'Marquer comme faite',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.libelle, required this.child});

  final String libelle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Espacement.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              libelle,
              style: const TextStyle(color: CouleursCarbon.gris70),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
