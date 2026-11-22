import 'package:material_ui/material_ui.dart';

import '../theme/theme_carbon.dart';

class Panneau extends StatelessWidget {
  const Panneau({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Espacement.m),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: CouleursCarbon.blanc,
        border: Border.all(color: CouleursCarbon.gris20),
      ),
      child: child,
    );
  }
}
