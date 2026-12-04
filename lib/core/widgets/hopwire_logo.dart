import 'package:flutter/material.dart';
import 'package:hopwire/app/theme/app_colors.dart';
import 'package:hopwire/app/theme/hopwire_theme_extension.dart';

/// Hopwire logo mark: rounded tile, an "H" made of two posts and a bar,
/// with a teal node at top-left and a violet node at bottom-right.
/// Ported from the 24x24 SVG in the Stitch export.
class HopwireLogo extends StatelessWidget {
  const HopwireLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    final h = context.hopwire;
    return CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(fill: h.elevated, stroke: h.border),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.fill, required this.stroke});

  final Color fill;
  final Color stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24; // SVG viewBox is 24x24

    final tile = RRect.fromRectAndRadius(
      Rect.fromLTWH(2 * s, 2 * s, 20 * s, 20 * s),
      Radius.circular(5 * s),
    );
    canvas.drawRRect(tile, Paint()..color = fill);
    canvas.drawRRect(
      tile,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s
        ..color = stroke,
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * s
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primaryAccent;
    canvas.drawLine(Offset(7 * s, 8 * s), Offset(7 * s, 16 * s), line);
    canvas.drawLine(Offset(17 * s, 8 * s), Offset(17 * s, 16 * s), line);
    canvas.drawLine(Offset(7 * s, 12 * s), Offset(17 * s, 12 * s), line);

    canvas.drawCircle(
      Offset(7 * s, 8 * s),
      2 * s,
      Paint()..color = AppColors.secondaryAccent,
    );
    canvas.drawCircle(
      Offset(17 * s, 16 * s),
      2 * s,
      Paint()..color = AppColors.primaryAccent,
    );
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.fill != fill || old.stroke != stroke;
}
