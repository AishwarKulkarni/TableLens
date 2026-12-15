import 'dart:convert';
import 'dart:typed_data';

import 'package:qr_flutter/qr_flutter.dart';

enum QrErrorCorrectionLevel { low, medium, quartile, high }

class QrMatrix {
  final QrCode qrCode;
  final QrImage _qrImage;
  final QrErrorCorrectionLevel ecLevel;

  QrMatrix._(this.qrCode, this._qrImage, this.ecLevel);

  int get version => qrCode.typeNumber;

  int get size => _qrImage.moduleCount;

  List<bool> get modules => List<bool>.generate(
        size * size,
        (i) => _qrImage.isDark(i ~/ size, i % size),
        growable: false,
      );

  bool isDark(int row, int col) {
    if (row < 0 || row >= size || col < 0 || col >= size) {
      return false;
    }
    return _qrImage.isDark(row, col);
  }
}

class QrTableLinkBuilder {
  static String buildTableUrl({
    required String baseUrl,
    required String tableLabel,
    String? tenantSlug,
  }) {
    final trimmedBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final trimmedTable = tableLabel.trim();
    if (trimmedBase.isEmpty) {
      throw ArgumentError('Base URL cannot be empty.');
    }
    if (trimmedTable.isEmpty) {
      throw ArgumentError('Table label cannot be empty.');
    }

    final encodedTable = Uri.encodeComponent(trimmedTable);
    final trimmedTenant = tenantSlug?.trim();
    if (trimmedTenant != null &&
        trimmedTenant.isNotEmpty &&
        trimmedTenant != 'saffron-spice') {
      final encodedTenant = Uri.encodeComponent(trimmedTenant);
      return '$trimmedBase/$encodedTenant/table/$encodedTable';
    }
    return '$trimmedBase/table/$encodedTable';
  }

  static List<String> parseTableLabels({
    int? startTable,
    int? endTable,
    String? customLabels,
  }) {
    if (customLabels != null && customLabels.trim().isNotEmpty) {
      final labels = customLabels
          .split(RegExp(r'[,\n]+'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (labels.isEmpty) {
        throw ArgumentError('Enter at least one table label.');
      }
      final seen = <String>{};
      return [
        for (final label in labels)
          if (seen.add(label)) label,
      ];
    }

    if (startTable == null || endTable == null) {
      throw ArgumentError('Specify a start and end table number.');
    }
    if (startTable < 1 || endTable < startTable) {
      throw ArgumentError(
        'End table must be greater than or equal to start table (min 1).',
      );
    }
    if (endTable - startTable + 1 > 200) {
      throw ArgumentError('Generate at most 200 table QR codes at once.');
    }
    return [for (var i = startTable; i <= endTable; i++) '$i'];
  }
}

class QrEncoder {
  static QrMatrix encode(
    String data, {
    QrErrorCorrectionLevel ecLevel = QrErrorCorrectionLevel.medium,
  }) {
    if (data.isEmpty) {
      throw ArgumentError('QR payload cannot be empty.');
    }

    final payloadBytes = Uint8List.fromList(utf8.encode(data));
    final pkgEcLevel = _toPackageEcLevel(ecLevel);
    try {
      final qrCode = QrCode.fromUint8List(
        data: payloadBytes,
        errorCorrectLevel: pkgEcLevel,
      );
      final qrImage = QrImage(qrCode);
      return QrMatrix._(qrCode, qrImage, ecLevel);
    } on InputTooLongException catch (e) {
      throw ArgumentError(e.message);
    }
  }

  static int _toPackageEcLevel(QrErrorCorrectionLevel ecLevel) {
    return switch (ecLevel) {
      QrErrorCorrectionLevel.low => QrErrorCorrectLevel.L,
      QrErrorCorrectionLevel.medium => QrErrorCorrectLevel.M,
      QrErrorCorrectionLevel.quartile => QrErrorCorrectLevel.Q,
      QrErrorCorrectionLevel.high => QrErrorCorrectLevel.H,
    };
  }
}
