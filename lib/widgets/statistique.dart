import 'package:material_ui/material_ui.dart';

import '../theme/theme_carbon.dart';

class Statistique extends StatelessWidget {
  const Statistique({
    super.key,
    required this.libelle,
    required this.valeur,
    required this.couleur,
  });

  final String libelle;
  final int valeur;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Espacement.s,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: CouleursCarbon.blanc,
        border: Border(top: BorderSide(color: couleur, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            libelle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: CouleursCarbon.gris70),
          ),
          const SizedBox(height: 4),
          Text(
            '$valeur',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w300),
          ),
        ],
      ),
    );
  }
}
