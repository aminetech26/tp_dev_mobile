import 'package:material_ui/material_ui.dart';

import '../modele/taches.dart';
import '../theme/theme_carbon.dart';
import 'indicateur_priorite.dart';

class TuileTache extends StatelessWidget {
  const TuileTache({
    super.key,
    required this.tache,
    required this.aujourdhui,
    required this.onCocher,
    required this.onOuvrir,
    this.enCours = false,
  });

  final Tache tache;

  final DateTime aujourdhui;

  /// Vrai pendant une opération sur la tâche : la case est désactivée.
  final bool enCours;

  final VoidCallback onCocher;
  final VoidCallback onOuvrir;

  @override
  Widget build(BuildContext context) {
    final enRetard = estEnRetard(tache, aujourdhui: aujourdhui);
    final couleurEcheance = enRetard
        ? CouleursCarbon.rouge60
        : CouleursCarbon.gris70;

    return ListTile(
      onTap: onOuvrir,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Espacement.s,
        vertical: 4,
      ),
      leading: Checkbox(
        value: tache.faite,
        onChanged: enCours ? null : (_) => onCocher(),
      ),
      title: Text(
        tache.titre,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: tache.faite ? CouleursCarbon.gris50 : CouleursCarbon.gris100,
          decoration: tache.faite ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(
              enRetard ? Icons.warning_amber : Icons.event,
              size: 16,
              color: couleurEcheance,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                enRetard
                    ? '${libelleEcheance(tache.echeance)} · en retard'
                    : libelleEcheance(tache.echeance),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: couleurEcheance),
              ),
            ),
            if (tache.note != null) ...[
              const SizedBox(width: Espacement.xs),
              const Icon(Icons.notes, size: 16, color: CouleursCarbon.gris50),
            ],
          ],
        ),
      ),
      trailing: IndicateurPriorite(priorite: tache.priorite),
    );
  }
}
