import 'package:material_ui/material_ui.dart';

/// The AIUB One tile, without the dark disc around it in the picture.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});

  final double size;

  /// How much of the picture's width the tile takes.
  static const _tile = 0.745;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * 0.24),
    child: SizedBox.square(
      dimension: size,
      child: Transform.scale(
        scale: 1 / _tile,
        child: Image.asset(
          'assets/images/logo.png',
          excludeFromSemantics: true,
        ),
      ),
    ),
  );
}
