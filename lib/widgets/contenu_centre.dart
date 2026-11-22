import 'package:material_ui/material_ui.dart';

class ContenuCentre extends StatelessWidget {
  const ContenuCentre({
    super.key,
    required this.largeurMax,
    required this.child,
  });

  final double largeurMax;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: largeurMax),
        child: child,
      ),
    );
  }
}
