import 'dart:convert';
import 'dart:typed_data';

enum QrErrorCorrectionLevel { low, medium, quartile, high }

class QrMatrix {
  final int version;
  final int size;
  final QrErrorCorrectionLevel ecLevel;
  final List<bool> modules;

  const QrMatrix({
    required this.version,
    required this.size,
    required this.ecLevel,
    required this.modules,
  });

  bool isDark(int row, int col) {
    if (row < 0 || row >= size || col < 0 || col >= size) {
      return false;
    }
    return modules[row * size + col];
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
  static const int _maxVersion = 10;

  static QrMatrix encode(
    String data, {
    QrErrorCorrectionLevel ecLevel = QrErrorCorrectionLevel.medium,
  }) {
    if (data.isEmpty) {
      throw ArgumentError('QR payload cannot be empty.');
    }

    final payloadBytes = Uint8List.fromList(utf8.encode(data));
    final version = _selectVersion(payloadBytes.length, ecLevel);
    final spec = _versionSpecs[version]![ecLevel]!;
    final size = 17 + 4 * version;

    final dataCodewords = _encodeBytePayload(payloadBytes, version, spec);
    final interleaved = _buildErrorCorrectedStream(dataCodewords, spec);

    final functionMask = List<bool>.filled(size * size, false);
    final baseMatrix = List<bool>.filled(size * size, false);

    _placeFunctionPatterns(baseMatrix, functionMask, version, size);

    final bits = _toBitStream(interleaved, _remainderBits[version]!);
    _placeDataBits(baseMatrix, functionMask, bits, size);

    var bestMask = 0;
    var bestPenalty = 1 << 30;
    List<bool>? bestModules;

    for (var mask = 0; mask < 8; mask++) {
      final candidate = List<bool>.from(baseMatrix);
      _applyMask(candidate, functionMask, size, mask);
      _placeFormatInfo(candidate, size, ecLevel, mask);
      if (version >= 7) {
        _placeVersionInfo(candidate, size, version);
      }
      final penalty = _evaluatePenalty(candidate, size);
      if (penalty < bestPenalty) {
        bestPenalty = penalty;
        bestMask = mask;
        bestModules = candidate;
      }
    }

    assert(bestMask >= 0 && bestModules != null);
    return QrMatrix(
      version: version,
      size: size,
      ecLevel: ecLevel,
      modules: List<bool>.unmodifiable(bestModules!),
    );
  }

  static int _selectVersion(int byteLength, QrErrorCorrectionLevel ecLevel) {
    for (var version = 1; version <= _maxVersion; version++) {
      final spec = _versionSpecs[version]![ecLevel]!;
      final headerBits = 4 + (version <= 9 ? 8 : 16);
      final totalDataBits = spec.totalDataCodewords * 8;
      if (headerBits + byteLength * 8 <= totalDataBits) {
        return version;
      }
    }
    throw ArgumentError(
      'Payload of $byteLength UTF-8 bytes exceeds QR Version $_maxVersion '
      'capacity for ${ecLevel.name}.',
    );
  }

  static Uint8List _encodeBytePayload(
    Uint8List bytes,
    int version,
    _QrVersionEcSpec spec,
  ) {
    final totalDataCodewords = spec.totalDataCodewords;
    final totalDataBits = totalDataCodewords * 8;
    final bitBuffer = <int>[];

    void appendBits(int value, int count) {
      for (var i = count - 1; i >= 0; i--) {
        bitBuffer.add((value >> i) & 1);
      }
    }

    appendBits(0x4, 4);
    appendBits(bytes.length, version <= 9 ? 8 : 16);
    for (final byte in bytes) {
      appendBits(byte, 8);
    }

    final terminatorBits = (totalDataBits - bitBuffer.length).clamp(0, 4);
    for (var i = 0; i < terminatorBits; i++) {
      bitBuffer.add(0);
    }
    while (bitBuffer.length % 8 != 0) {
      bitBuffer.add(0);
    }

    final codewords = Uint8List(totalDataCodewords);
    final dataCwCount = bitBuffer.length ~/ 8;
    for (var i = 0; i < dataCwCount; i++) {
      var cw = 0;
      for (var b = 0; b < 8; b++) {
        cw = (cw << 1) | bitBuffer[i * 8 + b];
      }
      codewords[i] = cw;
    }

    var padIndex = 0;
    for (var i = dataCwCount; i < totalDataCodewords; i++) {
      codewords[i] = padIndex.isEven ? 0xEC : 0x11;
      padIndex++;
    }
    return codewords;
  }

  static Uint8List _buildErrorCorrectedStream(
    Uint8List dataCodewords,
    _QrVersionEcSpec spec,
  ) {
    final dataBlocks = <Uint8List>[];
    final ecBlocks = <Uint8List>[];
    final generator = _ReedSolomonGf256.generatorPolynomial(spec.ecPerBlock);

    var offset = 0;
    for (var i = 0; i < spec.group1Blocks; i++) {
      final block = dataCodewords.sublist(offset, offset + spec.group1DataCw);
      offset += spec.group1DataCw;
      dataBlocks.add(block);
      ecBlocks.add(_ReedSolomonGf256.computeParity(block, generator));
    }
    for (var i = 0; i < spec.group2Blocks; i++) {
      final block = dataCodewords.sublist(offset, offset + spec.group2DataCw);
      offset += spec.group2DataCw;
      dataBlocks.add(block);
      ecBlocks.add(_ReedSolomonGf256.computeParity(block, generator));
    }

    final totalLength =
        spec.totalDataCodewords + spec.totalBlocks * spec.ecPerBlock;
    final output = Uint8List(totalLength);
    var outIdx = 0;

    final maxDataLen = spec.group2Blocks > 0
        ? spec.group2DataCw
        : spec.group1DataCw;
    for (var col = 0; col < maxDataLen; col++) {
      for (final block in dataBlocks) {
        if (col < block.length) {
          output[outIdx++] = block[col];
        }
      }
    }
    for (var col = 0; col < spec.ecPerBlock; col++) {
      for (final ec in ecBlocks) {
        output[outIdx++] = ec[col];
      }
    }

    return output;
  }

  static List<bool> _toBitStream(Uint8List codewords, int remainderBits) {
    final bits = List<bool>.filled(codewords.length * 8 + remainderBits, false);
    var idx = 0;
    for (final cw in codewords) {
      for (var bit = 7; bit >= 0; bit--) {
        bits[idx++] = ((cw >> bit) & 1) == 1;
      }
    }
    return bits;
  }

  static void _placeFunctionPatterns(
    List<bool> matrix,
    List<bool> functionMask,
    int version,
    int size,
  ) {
    void setFn(int r, int c, bool dark) {
      final idx = r * size + c;
      matrix[idx] = dark;
      functionMask[idx] = true;
    }

    void drawFinder(int top, int left) {
      for (var dr = -1; dr <= 7; dr++) {
        for (var dc = -1; dc <= 7; dc++) {
          final r = top + dr;
          final c = left + dc;
          if (r < 0 || r >= size || c < 0 || c >= size) continue;
          final isSeparator = dr == -1 || dr == 7 || dc == -1 || dc == 7;
          if (isSeparator) {
            setFn(r, c, false);
          } else {
            final onOuter = dr == 0 || dr == 6 || dc == 0 || dc == 6;
            final inCenter = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4;
            setFn(r, c, onOuter || inCenter);
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, size - 7);
    drawFinder(size - 7, 0);

    final centers = _alignmentCenters[version]!;
    for (final rCenter in centers) {
      for (final cCenter in centers) {
        if ((rCenter <= 8 && cCenter <= 8) ||
            (rCenter <= 8 && cCenter >= size - 8) ||
            (rCenter >= size - 8 && cCenter <= 8)) {
          continue;
        }
        for (var dr = -2; dr <= 2; dr++) {
          for (var dc = -2; dc <= 2; dc++) {
            final onBorder = dr == -2 || dr == 2 || dc == -2 || dc == 2;
            final isCenter = dr == 0 && dc == 0;
            setFn(rCenter + dr, cCenter + dc, onBorder || isCenter);
          }
        }
      }
    }

    for (var i = 8; i < size - 8; i++) {
      final dark = i.isEven;
      setFn(6, i, dark);
      setFn(i, 6, dark);
    }

    // Reserve format info coordinates (filled after masking) and fixed dark module.
    for (var i = 0; i <= 8; i++) {
      if (i != 6) {
        setFn(8, i, false);
        setFn(i, 8, false);
      }
    }
    for (var i = size - 8; i < size; i++) {
      setFn(8, i, false);
      setFn(i, 8, false);
    }
    setFn(4 * version + 9, 8, true);

    if (version >= 7) {
      for (var i = 0; i < 6; i++) {
        for (var j = 0; j < 3; j++) {
          setFn(i, size - 11 + j, false);
          setFn(size - 11 + j, i, false);
        }
      }
    }
  }

  static void _placeDataBits(
    List<bool> matrix,
    List<bool> functionMask,
    List<bool> bits,
    int size,
  ) {
    // ISO/IEC 18004 zigzag traversal: two columns per strip, skipping col 6 timing.
    var bitIdx = 0;
    var upward = true;
    for (var rightCol = size - 1; rightCol >= 1; rightCol -= 2) {
      if (rightCol == 6) {
        rightCol--;
      }
      for (var step = 0; step < size; step++) {
        final row = upward ? (size - 1 - step) : step;
        for (var offset = 0; offset < 2; offset++) {
          final col = rightCol - offset;
          final idx = row * size + col;
          if (!functionMask[idx] && bitIdx < bits.length) {
            matrix[idx] = bits[bitIdx++];
          }
        }
      }
      upward = !upward;
    }
  }

  static void _applyMask(
    List<bool> matrix,
    List<bool> functionMask,
    int size,
    int mask,
  ) {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final idx = r * size + c;
        if (functionMask[idx]) continue;
        final invert = switch (mask) {
          0 => (r + c) % 2 == 0,
          1 => r % 2 == 0,
          2 => c % 3 == 0,
          3 => (r + c) % 3 == 0,
          4 => ((r ~/ 2) + (c ~/ 3)) % 2 == 0,
          5 => ((r * c) % 2) + ((r * c) % 3) == 0,
          6 => (((r * c) % 2) + ((r * c) % 3)) % 2 == 0,
          7 => (((r + c) % 2) + ((r * c) % 3)) % 2 == 0,
          _ => false,
        };
        if (invert) {
          matrix[idx] = !matrix[idx];
        }
      }
    }
  }

  static void _placeFormatInfo(
    List<bool> matrix,
    int size,
    QrErrorCorrectionLevel ecLevel,
    int mask,
  ) {
    final ecBits = switch (ecLevel) {
      QrErrorCorrectionLevel.low => 1,
      QrErrorCorrectionLevel.medium => 0,
      QrErrorCorrectionLevel.quartile => 3,
      QrErrorCorrectionLevel.high => 2,
    };
    final data = (ecBits << 3) | (mask & 0x7);
    // BCH(15, 5) generator polynomial 0x537, masked with 0x5412.
    var rem = data << 10;
    for (var i = 14; i >= 10; i--) {
      if ((rem & (1 << i)) != 0) {
        rem ^= 0x537 << (i - 10);
      }
    }
    final formatBits = ((data << 10) | rem) ^ 0x5412;

    for (var i = 0; i < 15; i++) {
      final dark = ((formatBits >> i) & 1) == 1;

      if (i < 6) {
        matrix[i * size + 8] = dark;
      } else if (i < 8) {
        matrix[(i + 1) * size + 8] = dark;
      } else {
        matrix[8 * size + (14 - i + (i >= 9 ? 0 : 1))] = dark;
      }

      if (i < 8) {
        matrix[8 * size + (size - 1 - i)] = dark;
      } else {
        matrix[(size - 15 + i) * size + 8] = dark;
      }
    }
  }

  static void _placeVersionInfo(List<bool> matrix, int size, int version) {
    // BCH(18, 6) generator polynomial 0x1F25 (no XOR mask).
    var rem = version << 12;
    for (var i = 17; i >= 12; i--) {
      if ((rem & (1 << i)) != 0) {
        rem ^= 0x1F25 << (i - 12);
      }
    }
    final versionBits = (version << 12) | rem;

    for (var i = 0; i < 18; i++) {
      final dark = ((versionBits >> i) & 1) == 1;
      final a = i ~/ 3;
      final b = size - 11 + (i % 3);
      matrix[a * size + b] = dark;
      matrix[b * size + a] = dark;
    }
  }

  static int _evaluatePenalty(List<bool> matrix, int size) {
    var penalty = 0;

    // N1: 5+ consecutive same-color modules in rows and columns.
    for (var r = 0; r < size; r++) {
      var runColor = matrix[r * size];
      var runLength = 1;
      for (var c = 1; c < size; c++) {
        final color = matrix[r * size + c];
        if (color == runColor) {
          runLength++;
        } else {
          if (runLength >= 5) penalty += 3 + (runLength - 5);
          runColor = color;
          runLength = 1;
        }
      }
      if (runLength >= 5) penalty += 3 + (runLength - 5);
    }

    for (var c = 0; c < size; c++) {
      var runColor = matrix[c];
      var runLength = 1;
      for (var r = 1; r < size; r++) {
        final color = matrix[r * size + c];
        if (color == runColor) {
          runLength++;
        } else {
          if (runLength >= 5) penalty += 3 + (runLength - 5);
          runColor = color;
          runLength = 1;
        }
      }
      if (runLength >= 5) penalty += 3 + (runLength - 5);
    }

    // N2: 2x2 uniform blocks.
    for (var r = 0; r < size - 1; r++) {
      for (var c = 0; c < size - 1; c++) {
        final color = matrix[r * size + c];
        if (matrix[r * size + c + 1] == color &&
            matrix[(r + 1) * size + c] == color &&
            matrix[(r + 1) * size + c + 1] == color) {
          penalty += 3;
        }
      }
    }

    // N3: 1:1:3:1:1 dark-light-dark-light-dark finder-like ratio with 4 light padding.
    bool matchesPatternAt(int r, int c, int dr, int dc, List<int> pattern) {
      for (var i = 0; i < pattern.length; i++) {
        final rr = r + dr * i;
        final cc = c + dc * i;
        if (matrix[rr * size + cc] != (pattern[i] == 1)) {
          return false;
        }
      }
      return true;
    }

    const patternA = [1, 0, 1, 1, 1, 0, 1, 0, 0, 0, 0];
    const patternB = [0, 0, 0, 0, 1, 0, 1, 1, 1, 0, 1];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c <= size - 11; c++) {
        if (matchesPatternAt(r, c, 0, 1, patternA) ||
            matchesPatternAt(r, c, 0, 1, patternB)) {
          penalty += 40;
        }
      }
    }
    for (var c = 0; c < size; c++) {
      for (var r = 0; r <= size - 11; r++) {
        if (matchesPatternAt(r, c, 1, 0, patternA) ||
            matchesPatternAt(r, c, 1, 0, patternB)) {
          penalty += 40;
        }
      }
    }

    // N4: deviation of dark module ratio from 50%.
    var darkCount = 0;
    for (final m in matrix) {
      if (m) darkCount++;
    }
    final percent = (darkCount * 100) ~/ (size * size);
    final prevMultiple = (percent ~/ 5) * 5;
    final nextMultiple = prevMultiple + 5;
    final prevDist = (prevMultiple - 50).abs() ~/ 5;
    final nextDist = (nextMultiple - 50).abs() ~/ 5;
    penalty += (prevDist < nextDist ? prevDist : nextDist) * 10;

    return penalty;
  }

  static const Map<int, int> _remainderBits = {
    1: 0,
    2: 7,
    3: 7,
    4: 7,
    5: 7,
    6: 7,
    7: 0,
    8: 0,
    9: 0,
    10: 0,
  };

  static const Map<int, List<int>> _alignmentCenters = {
    1: [],
    2: [6, 18],
    3: [6, 22],
    4: [6, 26],
    5: [6, 30],
    6: [6, 34],
    7: [6, 22, 38],
    8: [6, 24, 42],
    9: [6, 26, 46],
    10: [6, 28, 50],
  };

  static const Map<int, Map<QrErrorCorrectionLevel, _QrVersionEcSpec>>
  _versionSpecs = {
    1: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(7, 1, 19, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(10, 1, 16, 0, 0),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(13, 1, 13, 0, 0),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(17, 1, 9, 0, 0),
    },
    2: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(10, 1, 34, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(16, 1, 28, 0, 0),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(22, 1, 22, 0, 0),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(28, 1, 16, 0, 0),
    },
    3: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(15, 1, 55, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(26, 1, 44, 0, 0),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(18, 2, 17, 0, 0),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(22, 2, 13, 0, 0),
    },
    4: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(20, 1, 80, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(18, 2, 32, 0, 0),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(26, 2, 24, 0, 0),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(16, 4, 9, 0, 0),
    },
    5: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(26, 1, 108, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(24, 2, 43, 0, 0),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(18, 2, 15, 2, 16),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(22, 2, 11, 2, 12),
    },
    6: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(18, 2, 68, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(16, 4, 27, 0, 0),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(24, 4, 19, 0, 0),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(28, 4, 15, 0, 0),
    },
    7: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(20, 2, 78, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(18, 4, 31, 0, 0),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(18, 2, 14, 4, 15),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(26, 4, 13, 1, 14),
    },
    8: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(24, 2, 97, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(22, 2, 38, 2, 39),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(22, 4, 18, 2, 19),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(26, 4, 14, 2, 15),
    },
    9: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(30, 2, 116, 0, 0),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(22, 3, 36, 2, 37),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(20, 4, 16, 4, 17),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(24, 4, 12, 4, 13),
    },
    10: {
      QrErrorCorrectionLevel.low: _QrVersionEcSpec(18, 2, 68, 2, 69),
      QrErrorCorrectionLevel.medium: _QrVersionEcSpec(26, 4, 43, 1, 44),
      QrErrorCorrectionLevel.quartile: _QrVersionEcSpec(24, 6, 19, 2, 20),
      QrErrorCorrectionLevel.high: _QrVersionEcSpec(28, 6, 15, 2, 16),
    },
  };
}

class _QrVersionEcSpec {
  final int ecPerBlock;
  final int group1Blocks;
  final int group1DataCw;
  final int group2Blocks;
  final int group2DataCw;

  const _QrVersionEcSpec(
    this.ecPerBlock,
    this.group1Blocks,
    this.group1DataCw,
    this.group2Blocks,
    this.group2DataCw,
  );

  int get totalBlocks => group1Blocks + group2Blocks;

  int get totalDataCodewords =>
      group1Blocks * group1DataCw + group2Blocks * group2DataCw;
}

class _ReedSolomonGf256 {
  static final Uint8List _exp = _buildExpTable();
  static final Uint8List _log = _buildLogTable(_exp);

  static Uint8List _buildExpTable() {
    // Primitive polynomial x^8 + x^4 + x^3 + x^2 + 1 (0x11D).
    final table = Uint8List(512);
    var value = 1;
    for (var i = 0; i < 255; i++) {
      table[i] = value;
      table[i + 255] = value;
      value <<= 1;
      if (value >= 256) {
        value ^= 0x11D;
      }
    }
    table[510] = table[0];
    table[511] = table[1];
    return table;
  }

  static Uint8List _buildLogTable(Uint8List exp) {
    final table = Uint8List(256);
    for (var i = 0; i < 255; i++) {
      table[exp[i]] = i;
    }
    return table;
  }

  static int multiply(int a, int b) {
    if (a == 0 || b == 0) return 0;
    return _exp[_log[a] + _log[b]];
  }

  static Uint8List generatorPolynomial(int degree) {
    var poly = Uint8List.fromList([1]);
    for (var i = 0; i < degree; i++) {
      final next = Uint8List(poly.length + 1);
      final root = _exp[i];
      for (var j = 0; j < poly.length; j++) {
        next[j] ^= poly[j];
        next[j + 1] ^= multiply(poly[j], root);
      }
      poly = next;
    }
    return poly;
  }

  static Uint8List computeParity(Uint8List data, Uint8List generator) {
    final ecCount = generator.length - 1;
    final buffer = Uint8List(data.length + ecCount);
    buffer.setRange(0, data.length, data);

    for (var i = 0; i < data.length; i++) {
      final factor = buffer[i];
      if (factor == 0) continue;
      for (var j = 0; j < generator.length; j++) {
        buffer[i + j] ^= multiply(generator[j], factor);
      }
    }

    return Uint8List.fromList(buffer.sublist(data.length));
  }
}
