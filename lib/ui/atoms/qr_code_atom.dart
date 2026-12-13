import 'package:flutter/material.dart';
import '../../core/qr/qr_encoder.dart';

class QrCodeAtom extends StatelessWidget {
  final QrMatrix matrix;
  final double size;
  final int quietZoneModules;
  final Color darkColor;
  final Color lightColor;
  final String? semanticLabel;

  const QrCodeAtom({
    super.key,
    required this.matrix,
    this.size = 160,
    this.quietZoneModules = 4,
    this.darkColor = const Color(0xFF111827),
    this.lightColor = Colors.white,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? 'QR Code',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          size: Size.square(size),
          painter: _QrCodePainter(
            matrix: matrix,
            quietZoneModules: quietZoneModules,
            darkColor: darkColor,
            lightColor: lightColor,
          ),
        ),
      ),
    );
  }
}

class _QrCodePainter extends CustomPainter {
  final QrMatrix matrix;
  final int quietZoneModules;
  final Color darkColor;
  final Color lightColor;

  const _QrCodePainter({
    required this.matrix,
    required this.quietZoneModules,
    required this.darkColor,
    required this.lightColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = lightColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final totalModules = matrix.size + quietZoneModules * 2;
    final side = size.shortestSide;
    final cellSize = side / totalModules;
    final offsetX = (size.width - side) / 2;
    final offsetY = (size.height - side) / 2;

    final darkPaint = Paint()
      ..color = darkColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var r = 0; r < matrix.size; r++) {
      for (var c = 0; c < matrix.size; c++) {
        if (!matrix.isDark(r, c)) continue;
        final gx = c + quietZoneModules;
        final gy = r + quietZoneModules;
        final left = offsetX + (gx * cellSize).roundToDouble();
        final top = offsetY + (gy * cellSize).roundToDouble();
        final right = offsetX + ((gx + 1) * cellSize).roundToDouble();
        final bottom = offsetY + ((gy + 1) * cellSize).roundToDouble();
        canvas.drawRect(
          Rect.fromLTRB(left, top, right, bottom),
          darkPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrCodePainter oldDelegate) {
    return oldDelegate.matrix != matrix ||
        oldDelegate.quietZoneModules != quietZoneModules ||
        oldDelegate.darkColor != darkColor ||
        oldDelegate.lightColor != lightColor;
  }
}
