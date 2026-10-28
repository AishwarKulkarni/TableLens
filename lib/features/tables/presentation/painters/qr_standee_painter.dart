import 'package:flutter/material.dart';
import '../../domain/qr_standee_config.dart';
import '../../services/qr_export_service.dart';

/// Flutter CustomPainter that renders a print-ready 300 DPI TableLens standee.
/// Used both for on-screen interactive widget previews and off-screen rasterization to PNG.
class QrStandeePainter extends CustomPainter {
  final QrStandeeConfig config;
  final Color backgroundColor;
  final Color primaryTextColor;
  final Color accentColor;
  final Color qrModuleColor;

  QrStandeePainter({
    required this.config,
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.primaryTextColor = const Color(0xFF0F172A),
    this.accentColor = const Color(0xFF6366F1), // Indigo
    this.qrModuleColor = const Color(0xFF0F172A),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / config.widthPx;
    canvas.save();
    canvas.scale(scale, scale);

    final layout = QrExportService.calculateLayout(config);
    final w = config.widthPx.toDouble();
    final h = config.heightPx.toDouble();

    // 1. Draw Card Background
    final bgPaint = Paint()..color = backgroundColor;
    final cardRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w, h),
      const Radius.circular(32),
    );
    canvas.drawRRect(cardRRect, bgPaint);

    // Subtle outer border
    final borderPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawRRect(cardRRect, borderPaint);

    // 2. Draw Header Brand ("TABLELENS")
    _drawText(
      canvas: canvas,
      text: 'TABLELENS',
      fontSize: 32,
      fontWeight: FontWeight.w800,
      color: accentColor,
      letterSpacing: 4.0,
      center:
          Offset(w / 2, (layout.headerRect.top + layout.headerRect.bottom) / 2),
    );

    // 3. Draw Venue Name
    _drawText(
      canvas: canvas,
      text: config.venueName.toUpperCase(),
      fontSize: 48,
      fontWeight: FontWeight.w700,
      color: primaryTextColor,
      letterSpacing: 1.5,
      center: Offset(w / 2,
          (layout.venueTitleRect.top + layout.venueTitleRect.bottom) / 2),
    );

    // 4. Draw Table Number Badge Pill
    final pillRect = Rect.fromLTRB(
      layout.tablePillRect.left,
      layout.tablePillRect.top,
      layout.tablePillRect.right,
      layout.tablePillRect.bottom,
    );
    final pillRRect =
        RRect.fromRectAndRadius(pillRect, Radius.circular(pillRect.height / 2));
    final pillPaint = Paint()..color = const Color(0xFFF1F5F9);
    canvas.drawRRect(pillRRect, pillPaint);

    _drawText(
      canvas: canvas,
      text: config.tableBadgeText,
      fontSize: 36,
      fontWeight: FontWeight.w900,
      color: primaryTextColor,
      letterSpacing: 2.0,
      center: pillRect.center,
    );

    // 5. Draw QR Code Frame
    final qrBoxRect = Rect.fromLTRB(
      layout.qrBoxRect.left,
      layout.qrBoxRect.top,
      layout.qrBoxRect.right,
      layout.qrBoxRect.bottom,
    );
    final qrBoxRRect =
        RRect.fromRectAndRadius(qrBoxRect, const Radius.circular(24));
    final qrBoxBg = Paint()..color = Colors.white;
    final qrBoxBorder = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(qrBoxRRect, qrBoxBg);
    canvas.drawRRect(qrBoxRRect, qrBoxBorder);

    // In widget mode or full render, draw finder patterns & placeholder grid
    _drawFinderPattern(
        canvas, qrBoxRect.left + 40, qrBoxRect.top + 40, 80, qrModuleColor);
    _drawFinderPattern(
        canvas, qrBoxRect.right - 120, qrBoxRect.top + 40, 80, qrModuleColor);
    _drawFinderPattern(
        canvas, qrBoxRect.left + 40, qrBoxRect.bottom - 120, 80, qrModuleColor);

    // 6. Draw 3-Step Customer CTAs
    final ctaTop = layout.ctaSectionRect.top;
    final steps = [
      '1. ${config.ctaStep1}',
      '2. ${config.ctaStep2}',
      '3. ${config.ctaStep3}',
    ];

    for (int i = 0; i < steps.length; i++) {
      final stepY = ctaTop + (i * 54.0);
      _drawText(
        canvas: canvas,
        text: steps[i],
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF334155),
        center: Offset(w / 2, stepY),
      );
    }

    // 7. Draw Footer URL
    _drawText(
      canvas: canvas,
      text: config.displayUrlText,
      fontSize: 22,
      fontWeight: FontWeight.w500,
      color: const Color(0xFF64748B),
      letterSpacing: 1.0,
      center:
          Offset(w / 2, (layout.footerRect.top + layout.footerRect.bottom) / 2),
    );

    canvas.restore();
  }

  void _drawFinderPattern(
      Canvas canvas, double x, double y, double size, Color color) {
    final outerPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(x, y, size, size), outerPaint);

    final innerWhite = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final innerMargin = size * (1.0 / 7.0);
    canvas.drawRect(
      Rect.fromLTWH(x + innerMargin, y + innerMargin, size - 2 * innerMargin,
          size - 2 * innerMargin),
      innerWhite,
    );

    final centerPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final centerMargin = size * (2.0 / 7.0);
    canvas.drawRect(
      Rect.fromLTWH(x + centerMargin, y + centerMargin, size - 2 * centerMargin,
          size - 2 * centerMargin),
      centerPaint,
    );
  }

  void _drawText({
    required Canvas canvas,
    required String text,
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
    required Offset center,
    double letterSpacing = 0.0,
  }) {
    final textSpan = TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Roboto',
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    final offset = Offset(center.dx - (textPainter.width / 2),
        center.dy - (textPainter.height / 2));
    textPainter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant QrStandeePainter oldDelegate) {
    return oldDelegate.config != config;
  }
}
