import 'package:material_ui/material_ui.dart';

import '../theme/theme_carbon.dart';

class PageCentree extends StatelessWidget {
  const PageCentree({super.key, required this.largeurMax, required this.child});

  final double largeurMax;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(Espacement.m),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: contraintes.maxHeight - 2 * Espacement.m,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: largeurMax),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
