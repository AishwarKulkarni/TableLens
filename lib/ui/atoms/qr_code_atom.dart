import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/qr/qr_encoder.dart';

class QrCodeAtom extends StatelessWidget {
  final QrMatrix matrix;
  final double size;
  final int quietZoneModules;
  final Color darkColor;
  final Color lightColor;
  final String? semanticLabel;
  final Widget? centerLogo;

  const QrCodeAtom({
    super.key,
    required this.matrix,
    this.size = 160,
    this.quietZoneModules = 4,
    this.darkColor = const Color(0xFF111827),
    this.lightColor = Colors.white,
    this.semanticLabel,
    this.centerLogo,
  });

  @override
  Widget build(BuildContext context) {
    final totalModules = matrix.size + quietZoneModules * 2;
    final quietZonePadding = size * (quietZoneModules / totalModules);

    final qrView = QrImageView.withQr(
      qr: matrix.qrCode,
      size: size,
      padding: EdgeInsets.all(quietZonePadding),
      backgroundColor: lightColor,
      eyeStyle: QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: darkColor,
      ),
      dataModuleStyle: QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: darkColor,
      ),
      semanticsLabel: semanticLabel ?? 'QR Code',
    );

    if (centerLogo == null) {
      return qrView;
    }

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          qrView,
          Container(
            padding: EdgeInsets.all(size * 0.03),
            decoration: BoxDecoration(
              color: lightColor,
              shape: BoxShape.circle,
            ),
            child: centerLogo!,
          ),
        ],
      ),
    );
  }
}
