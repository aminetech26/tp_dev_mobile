import 'package:material_ui/material_ui.dart';

import '../modele/taches.dart';
import '../theme/theme_carbon.dart';
import '../widgets/page_centree.dart';
import '../widgets/indicateur_priorite.dart';
import '../widgets/panneau.dart';
import 'ecran_formulaire.dart';

class EcranDetail extends StatelessWidget {
  const EcranDetail({super.key, required this.tache, required this.aujourdhui});

  final Tache tache;
  final DateTime aujourdhui;

  void _basculer(BuildContext context) {
    Navigator.pop(context, tache.copyWith(faite: !tache.faite));
  }

  Future<void> _modifier(BuildContext context) async {
    final modifiee = await Navigator.push<Tache>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            EcranFormulaire(id: tache.id, tacheInitiale: tache),
      ),
    );
    if (!context.mounted || modifiee == null) {
      return;
    }
    Navigator.pop(context, modifiee);
  }

  @override
  Widget build(BuildContext context) {
    final enRetard = estEnRetard(tache, aujourdhui: aujourdhui);
    final note = tache.note;

    return Scaffold(
      appBar: AppBar(title: const Text('Détail de la tâche')),
      body: PageCentree(
        largeurMax: 720,
        child: Panneau(
          padding: const EdgeInsets.all(Espacement.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tache.titre,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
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
                  OutlinedButton.icon(
                    onPressed: () => _modifier(context),
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Modifier'),
                  ),
                  FilledButton.icon(
                    onPressed: () => _basculer(context),
                    icon: Icon(
                      tache.faite ? Icons.undo : Icons.check,
                      size: 18,
                    ),
                    label: Text(
                      tache.faite ? 'Marquer à faire' : 'Marquer comme faite',
                    ),
                  ),
                ],
              ),
            ],
          ),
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
