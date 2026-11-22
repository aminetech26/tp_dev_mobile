import 'package:material_ui/material_ui.dart';

import '../modele/taches.dart';
import '../theme/theme_carbon.dart';

class IndicateurPriorite extends StatelessWidget {
  const IndicateurPriorite({super.key, required this.priorite});

  final Priorite priorite;

  @override
  Widget build(BuildContext context) {
    final (fond, texte) = switch (priorite) {
      Priorite.haute => (CouleursCarbon.rouge20, CouleursCarbon.rouge80),
      Priorite.normale => (CouleursCarbon.bleu20, CouleursCarbon.bleu70),
      Priorite.basse => (CouleursCarbon.gris20, CouleursCarbon.gris80),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        priorite.libelle,
        style: TextStyle(
          color: texte,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
