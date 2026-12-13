import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/core/qr/qr_encoder.dart';
import 'package:table_lens/core/qr/qr_sheet_exporter.dart';
import 'package:table_lens/domain/entities/restaurant_profile.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/ui/atoms/elapsed_time_atom.dart';
import 'package:table_lens/ui/atoms/qr_code_atom.dart';
import 'package:table_lens/ui/atoms/service_request_badge_atom.dart';
import 'package:table_lens/ui/molecules/qr_table_card_molecule.dart';

void main() {
  group('QrEncoder ISO/IEC 18004 compliance', () {
    test('rejects empty payload and payloads exceeding version 10 capacity', () {
      expect(() => QrEncoder.encode(''), throwsArgumentError);
      expect(
        () => QrEncoder.encode('A' * 272, ecLevel: QrErrorCorrectionLevel.low),
        throwsArgumentError,
      );
      expect(
        () => QrEncoder.encode('A' * 120, ecLevel: QrErrorCorrectionLevel.high),
        throwsArgumentError,
      );
    });

    test('produces deterministic matrix for identical inputs', () {
      const url = 'https://app.tablelens.com/table/12';
      final m1 = QrEncoder.encode(url);
      final m2 = QrEncoder.encode(url);

      expect(m1.version, equals(m2.version));
      expect(m1.size, equals(m2.size));
      expect(m1.modules, equals(m2.modules));
    });

    test('places finder patterns, separators, timing, and dark module accurately', () {
      for (final versionInput in [
        ('https://t.co/1', 1),
        ('https://t.co/table/12', 2),
        ('https://app.tablelens.com/table/12', 3),
        ('A' * 120, 7),
        ('A' * 160, 9),
      ]) {
        final matrix = QrEncoder.encode(
          versionInput.$1,
          ecLevel: QrErrorCorrectionLevel.medium,
        );
        expect(matrix.version, equals(versionInput.$2));
        final s = matrix.size;
        expect(s, equals(17 + 4 * matrix.version));

        _expectFinderAt(matrix, 0, 0);
        _expectFinderAt(matrix, 0, s - 7);
        _expectFinderAt(matrix, s - 7, 0);

        for (var i = 0; i < 8; i++) {
          expect(matrix.isDark(7, i), isFalse);
          expect(matrix.isDark(i, 7), isFalse);
          expect(matrix.isDark(7, s - 8 + i), isFalse);
          expect(matrix.isDark(i, s - 8), isFalse);
          expect(matrix.isDark(s - 8, i), isFalse);
          expect(matrix.isDark(s - 8 + i, 7), isFalse);
        }

        for (var i = 8; i < s - 8; i++) {
          expect(matrix.isDark(6, i), equals(i.isEven));
          expect(matrix.isDark(i, 6), equals(i.isEven));
        }

        expect(matrix.isDark(4 * matrix.version + 9, 8), isTrue);
      }
    });

    test('places alignment patterns for versions 2 through 10', () {
      final v2 = QrEncoder.encode('https://t.co/table/12');
      expect(v2.version, equals(2));
      _expectAlignmentAt(v2, 18, 18);

      final v7 = QrEncoder.encode('A' * 120, ecLevel: QrErrorCorrectionLevel.medium);
      expect(v7.version, equals(7));
      for (final center in const [
        (6, 22),
        (22, 6),
        (22, 22),
        (22, 38),
        (38, 22),
        (38, 38),
      ]) {
        _expectAlignmentAt(v7, center.$1, center.$2);
      }
    });

    test('encodes valid BCH(15,5) format info and BCH(18,6) version info', () {
      for (final ec in QrErrorCorrectionLevel.values) {
        final m = QrEncoder.encode('https://app.tablelens.com/table/5', ecLevel: ec);
        final (copy1, copy2) = _readFormatInfo(m);
        expect(copy1, equals(copy2));

        final unmasked = copy1 ^ 0x5412;
        expect(_bchRemainder(unmasked, 0x537, 14, 10), equals(0));

        final decodedEcBits = (unmasked >> 13) & 0x3;
        final expectedEcBits = switch (ec) {
          QrErrorCorrectionLevel.low => 1,
          QrErrorCorrectionLevel.medium => 0,
          QrErrorCorrectionLevel.quartile => 3,
          QrErrorCorrectionLevel.high => 2,
        };
        expect(decodedEcBits, equals(expectedEcBits));
      }

      // Version 7..10 version info verification.
      for (final len in [120, 150, 180, 210]) {
        final m = QrEncoder.encode('A' * len, ecLevel: QrErrorCorrectionLevel.medium);
        expect(m.version, greaterThanOrEqualTo(7));
        expect(m.version, lessThanOrEqualTo(10));

        final (topRight, bottomLeft) = _readVersionInfo(m);
        expect(topRight, equals(bottomLeft));
        expect(_bchRemainder(topRight, 0x1F25, 17, 12), equals(0));
        expect(topRight >> 12, equals(m.version));
      }
    });

    test('round-trips byte payload and passes GF(256) Reed-Solomon syndrome checks across v1..v10', () {
      final payloads = <String>[
        'https://t.co/5', // V1
        'https://app.tablelens.com/table/12', // V2
        'https://app.tablelens.com/saffron-spice/table/table-42', // V3
        'https://orders.example.com/saffron-spice/table/18?ref=qr_stand_a', // V4
        'K' * 80, // V5 M (2 blocks) / V5 Q (group1 + group2 blocks)
        'L' * 100, // V6 M (4 blocks)
        'M' * 120, // V7 M (4 blocks)
        'N' * 150, // V8 M (group1 + group2 blocks)
        'P' * 180, // V9 M (group1 + group2 blocks)
        'Q' * 210, // V10 M (group1 + group2 blocks, 16-bit char count)
        'Table 5 • Saffron & Spice — Bengaluru 🇮🇳', // UTF-8 multi-byte
      ];

      for (final payload in payloads) {
        for (final ec in QrErrorCorrectionLevel.values) {
          final byteLen = utf8.encode(payload).length;
          if (byteLen > 119 && ec == QrErrorCorrectionLevel.high) continue;
          if (byteLen > 151 && ec == QrErrorCorrectionLevel.quartile) continue;
          if (byteLen > 213 && ec == QrErrorCorrectionLevel.medium) continue;

          final matrix = QrEncoder.encode(payload, ecLevel: ec);
          final decoded = _decodeAndVerifySyndromes(matrix);
          expect(decoded, equals(payload), reason: 'Failed for len=$byteLen, ec=$ec');
        }
      }
    });
  });

  group('QrTableLinkBuilder', () {
    test('builds normalized table URLs for default and explicit tenants', () {
      expect(
        QrTableLinkBuilder.buildTableUrl(
          baseUrl: 'https://menu.saffronspice.in///',
          tableLabel: '5',
        ),
        equals('https://menu.saffronspice.in/table/5'),
      );
      expect(
        QrTableLinkBuilder.buildTableUrl(
          baseUrl: 'https://menu.saffronspice.in',
          tableLabel: 'Patio 1',
          tenantSlug: 'saffron-spice',
        ),
        equals('https://menu.saffronspice.in/table/Patio%201'),
      );
      expect(
        QrTableLinkBuilder.buildTableUrl(
          baseUrl: 'https://app.tablelens.com/',
          tableLabel: 'A2',
          tenantSlug: 'bistro-42',
        ),
        equals('https://app.tablelens.com/bistro-42/table/A2'),
      );
    });

    test('parses numeric table ranges and deduplicated custom labels', () {
      expect(
        QrTableLinkBuilder.parseTableLabels(startTable: 1, endTable: 4),
        equals(['1', '2', '3', '4']),
      );
      expect(
        QrTableLinkBuilder.parseTableLabels(
          customLabels: 'A1, A2\nPatio-1, A1',
        ),
        equals(['A1', 'A2', 'Patio-1']),
      );
      expect(
        () => QrTableLinkBuilder.parseTableLabels(startTable: 5, endTable: 2),
        throwsArgumentError,
      );
      expect(
        () => QrTableLinkBuilder.parseTableLabels(startTable: 1, endTable: 250),
        throwsArgumentError,
      );
    });
  });

  group('QrSheetBuilder', () {
    test('renders SVG with 4-module quiet zone and dark rect modules', () {
      final matrix = QrEncoder.encode('https://app.tablelens.com/table/1');
      final svg = QrSheetBuilder.buildSvg(matrix);
      final expectedViewBox = matrix.size + 8;

      expect(svg, contains('viewBox="0 0 $expectedViewBox $expectedViewBox"'));
      expect(svg, contains('<rect width="$expectedViewBox" height="$expectedViewBox" fill="#ffffff"/>'));
      expect(svg, contains('width="1" height="1"'));
    });

    test('HTML-escapes all interpolated fields and blocks unsafe logo URLs', () {
      const maliciousProfile = RestaurantProfile(
        id: 't1',
        name: 'Saffron & <script>alert(1)</script>',
        location: 'Bengaluru "Indiranagar" & \'100ft\'',
        logoUrl: 'javascript:alert(2)',
        heroImageUrl: '',
      );
      final card = QrTableCardData(
        tableLabel: '5<img src=x onerror=alert(3)>',
        url: 'https://app.tablelens.com/table/5?a=1&b="2"',
        matrix: QrEncoder.encode('https://app.tablelens.com/table/5'),
      );

      final html = QrSheetBuilder.buildPrintableHtml(
        profile: maliciousProfile,
        cards: [card],
      );

      expect(html, isNot(contains('<script>alert(1)</script>')));
      expect(html, isNot(contains('javascript:alert(2)')));
      expect(html, isNot(contains('<img src=x')));
      expect(html, contains('Saffron &amp; &lt;script&gt;alert(1)&lt;/script&gt;'));
      expect(html, contains('Bengaluru &quot;Indiranagar&quot; &amp; &#39;100ft&#39;'));
      expect(html, contains('Table 5&lt;img src=x onerror=alert(3)&gt;'));
      expect(html, contains('https://app.tablelens.com/table/5?a=1&amp;b=&quot;2&quot;'));
      expect(html, contains('<svg '));
    });
  });

  group('M4a Atomic UI components', () {
    test('ElapsedTimeAtom.formatElapsed formats durations accurately', () {
      final now = DateTime(2026, 12, 9, 12, 0, 0);
      expect(
        ElapsedTimeAtom.formatElapsed(now.subtract(const Duration(seconds: 20)), now: now),
        equals('Just now'),
      );
      expect(
        ElapsedTimeAtom.formatElapsed(now.subtract(const Duration(minutes: 3)), now: now),
        equals('3m'),
      );
      expect(
        ElapsedTimeAtom.formatElapsed(
          now.subtract(const Duration(hours: 1, minutes: 12)),
          now: now,
        ),
        equals('1h 12m'),
      );
      expect(
        ElapsedTimeAtom.formatElapsed(now.subtract(const Duration(hours: 2)), now: now),
        equals('2h'),
      );
    });

    testWidgets('renders QrCodeAtom, ServiceRequestBadgeAtom, and QrTableCardMolecule', (tester) async {
      final matrix = QrEncoder.encode('https://app.tablelens.com/table/7');
      const profile = RestaurantProfile(
        id: 'saffron-spice',
        name: 'Saffron & Spice',
        location: 'Indiranagar, Bengaluru',
        logoUrl: '',
        heroImageUrl: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const ServiceRequestBadgeAtom(
                    status: ServiceRequestStatus.pending,
                    type: ServiceRequestType.requestCheck,
                  ),
                  ElapsedTimeAtom(
                    timestamp: DateTime(2026, 12, 9, 11, 55),
                    referenceTime: DateTime(2026, 12, 9, 12, 0),
                  ),
                  QrCodeAtom(matrix: matrix, size: 120),
                  QrTableCardMolecule(
                    profile: profile,
                    tableLabel: '7',
                    url: 'https://app.tablelens.com/table/7',
                    matrix: matrix,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Request Bill'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('5m'), findsOneWidget);
      expect(find.text('Table 7'), findsOneWidget);
      expect(find.text('Saffron & Spice'), findsOneWidget);
      expect(find.text('https://app.tablelens.com/table/7'), findsOneWidget);
    });
  });
}

void _expectFinderAt(QrMatrix m, int top, int left) {
  for (var r = 0; r < 7; r++) {
    for (var c = 0; c < 7; c++) {
      final onOuter = r == 0 || r == 6 || c == 0 || c == 6;
      final inCenter = r >= 2 && r <= 4 && c >= 2 && c <= 4;
      expect(
        m.isDark(top + r, left + c),
        equals(onOuter || inCenter),
        reason: 'Finder mismatch at ($top+$r, $left+$c)',
      );
    }
  }
}

void _expectAlignmentAt(QrMatrix m, int cr, int cc) {
  for (var dr = -2; dr <= 2; dr++) {
    for (var dc = -2; dc <= 2; dc++) {
      final onBorder = dr == -2 || dr == 2 || dc == -2 || dc == 2;
      final isCenter = dr == 0 && dc == 0;
      expect(
        m.isDark(cr + dr, cc + dc),
        equals(onBorder || isCenter),
        reason: 'Alignment mismatch at ($cr+$dr, $cc+$dc)',
      );
    }
  }
}

(int, int) _readFormatInfo(QrMatrix m) {
  final s = m.size;
  var copy1 = 0;
  for (var i = 0; i < 6; i++) {
    if (m.isDark(i, 8)) copy1 |= (1 << i);
  }
  if (m.isDark(7, 8)) copy1 |= (1 << 6);
  if (m.isDark(8, 8)) copy1 |= (1 << 7);
  if (m.isDark(8, 7)) copy1 |= (1 << 8);
  for (var i = 9; i < 15; i++) {
    if (m.isDark(8, 14 - i)) copy1 |= (1 << i);
  }

  var copy2 = 0;
  for (var i = 0; i < 8; i++) {
    if (m.isDark(8, s - 1 - i)) copy2 |= (1 << i);
  }
  for (var i = 8; i < 15; i++) {
    if (m.isDark(s - 15 + i, 8)) copy2 |= (1 << i);
  }

  return (copy1, copy2);
}

(int, int) _readVersionInfo(QrMatrix m) {
  final s = m.size;
  var topRight = 0;
  var bottomLeft = 0;
  for (var i = 0; i < 18; i++) {
    final a = i ~/ 3;
    final b = s - 11 + (i % 3);
    if (m.isDark(a, b)) topRight |= (1 << i);
    if (m.isDark(b, a)) bottomLeft |= (1 << i);
  }
  return (topRight, bottomLeft);
}

int _bchRemainder(int value, int poly, int highBit, int degree) {
  var rem = value;
  for (var i = highBit; i >= degree; i--) {
    if ((rem & (1 << i)) != 0) {
      rem ^= poly << (i - degree);
    }
  }
  return rem;
}

String _decodeAndVerifySyndromes(QrMatrix m) {
  final (fmt1, _) = _readFormatInfo(m);
  final unmaskedFmt = fmt1 ^ 0x5412;
  final mask = (unmaskedFmt >> 10) & 0x7;
  final s = m.size;

  final fn = List<bool>.filled(s * s, false);
  for (var r = 0; r < 9; r++) {
    for (var c = 0; c < 9; c++) {
      fn[r * s + c] = true;
    }
  }
  for (var r = 0; r < 9; r++) {
    for (var c = s - 8; c < s; c++) {
      fn[r * s + c] = true;
    }
  }
  for (var r = s - 8; r < s; r++) {
    for (var c = 0; c < 9; c++) {
      fn[r * s + c] = true;
    }
  }
  for (var i = 8; i < s - 8; i++) {
    fn[6 * s + i] = true;
    fn[i * s + 6] = true;
  }
  const alignmentCenters = <int, List<int>>{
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
  for (final rc in alignmentCenters[m.version]!) {
    for (final cc in alignmentCenters[m.version]!) {
      if ((rc <= 8 && cc <= 8) ||
          (rc <= 8 && cc >= s - 8) ||
          (rc >= s - 8 && cc <= 8)) {
        continue;
      }
      for (var dr = -2; dr <= 2; dr++) {
        for (var dc = -2; dc <= 2; dc++) {
          fn[(rc + dr) * s + (cc + dc)] = true;
        }
      }
    }
  }
  if (m.version >= 7) {
    for (var i = 0; i < 6; i++) {
      for (var j = 0; j < 3; j++) {
        fn[i * s + (s - 11 + j)] = true;
        fn[(s - 11 + j) * s + i] = true;
      }
    }
  }

  final rawBits = <int>[];
  var upward = true;
  for (var rightCol = s - 1; rightCol >= 1; rightCol -= 2) {
    if (rightCol == 6) rightCol--;
    for (var step = 0; step < s; step++) {
      final r = upward ? (s - 1 - step) : step;
      for (var off = 0; off < 2; off++) {
        final c = rightCol - off;
        if (fn[r * s + c]) continue;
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
        final bit = m.isDark(r, c) != invert;
        rawBits.add(bit ? 1 : 0);
      }
    }
    upward = !upward;
  }

  final totalCw = rawBits.length ~/ 8;
  final codewords = Uint8List(totalCw);
  for (var i = 0; i < totalCw; i++) {
    var cw = 0;
    for (var b = 0; b < 8; b++) {
      cw = (cw << 1) | rawBits[i * 8 + b];
    }
    codewords[i] = cw;
  }

  final spec = _testVersionSpecs[m.version]![m.ecLevel]!;
  expect(codewords.length, equals(spec.$2 + spec.$1 * (spec.$3 + spec.$4)));

  final g1 = spec.$3;
  final g2 = spec.$4;
  final d1 = spec.$5;
  final d2 = spec.$6;
  final ecCount = spec.$1;
  final totalBlocks = g1 + g2;

  final dataBlocks = [
    for (var i = 0; i < g1; i++) Uint8List(d1),
    for (var i = 0; i < g2; i++) Uint8List(d2),
  ];
  final ecBlocks = [for (var i = 0; i < totalBlocks; i++) Uint8List(ecCount)];

  var idx = 0;
  final maxD = g2 > 0 ? d2 : d1;
  for (var col = 0; col < maxD; col++) {
    for (var b = 0; b < totalBlocks; b++) {
      if (col < dataBlocks[b].length) {
        dataBlocks[b][col] = codewords[idx++];
      }
    }
  }
  for (var col = 0; col < ecCount; col++) {
    for (var b = 0; b < totalBlocks; b++) {
      ecBlocks[b][col] = codewords[idx++];
    }
  }

  for (var b = 0; b < totalBlocks; b++) {
    final fullBlock = Uint8List.fromList([...dataBlocks[b], ...ecBlocks[b]]);
    _assertZeroReedSolomonSyndromes(fullBlock, ecCount);
  }

  final dataStream = <int>[];
  for (final block in dataBlocks) {
    for (final cw in block) {
      for (var bit = 7; bit >= 0; bit--) {
        dataStream.add((cw >> bit) & 1);
      }
    }
  }

  var pos = 0;
  int readBits(int count) {
    var v = 0;
    for (var i = 0; i < count; i++) {
      v = (v << 1) | dataStream[pos++];
    }
    return v;
  }

  expect(readBits(4), equals(4)); // Byte mode
  final countBits = m.version <= 9 ? 8 : 16;
  final length = readBits(countBits);
  final outBytes = <int>[for (var i = 0; i < length; i++) readBits(8)];
  return utf8.decode(outBytes);
}

void _assertZeroReedSolomonSyndromes(Uint8List codeword, int ecCount) {
  final exp = Uint8List(512);
  final log = Uint8List(256);
  var val = 1;
  for (var i = 0; i < 255; i++) {
    exp[i] = val;
    exp[i + 255] = val;
    log[val] = i;
    val <<= 1;
    if (val >= 256) val ^= 0x11D;
  }

  int mul(int a, int b) => (a == 0 || b == 0) ? 0 : exp[log[a] + log[b]];

  for (var rootIdx = 0; rootIdx < ecCount; rootIdx++) {
    final alpha = exp[rootIdx];
    var syndrome = 0;
    for (final c in codeword) {
      syndrome = mul(syndrome, alpha) ^ c;
    }
    expect(syndrome, equals(0), reason: 'Non-zero RS syndrome at root alpha^$rootIdx');
  }
}

// (ecPerBlock, totalDataCw, g1Blocks, g2Blocks, g1DataCw, g2DataCw)
const Map<int, Map<QrErrorCorrectionLevel, (int, int, int, int, int, int)>>
_testVersionSpecs = {
  1: {
    QrErrorCorrectionLevel.low: (7, 19, 1, 0, 19, 0),
    QrErrorCorrectionLevel.medium: (10, 16, 1, 0, 16, 0),
    QrErrorCorrectionLevel.quartile: (13, 13, 1, 0, 13, 0),
    QrErrorCorrectionLevel.high: (17, 9, 1, 0, 9, 0),
  },
  2: {
    QrErrorCorrectionLevel.low: (10, 34, 1, 0, 34, 0),
    QrErrorCorrectionLevel.medium: (16, 28, 1, 0, 28, 0),
    QrErrorCorrectionLevel.quartile: (22, 22, 1, 0, 22, 0),
    QrErrorCorrectionLevel.high: (28, 16, 1, 0, 16, 0),
  },
  3: {
    QrErrorCorrectionLevel.low: (15, 55, 1, 0, 55, 0),
    QrErrorCorrectionLevel.medium: (26, 44, 1, 0, 44, 0),
    QrErrorCorrectionLevel.quartile: (18, 34, 2, 0, 17, 0),
    QrErrorCorrectionLevel.high: (22, 26, 2, 0, 13, 0),
  },
  4: {
    QrErrorCorrectionLevel.low: (20, 80, 1, 0, 80, 0),
    QrErrorCorrectionLevel.medium: (18, 64, 2, 0, 32, 0),
    QrErrorCorrectionLevel.quartile: (26, 48, 2, 0, 24, 0),
    QrErrorCorrectionLevel.high: (16, 36, 4, 0, 9, 0),
  },
  5: {
    QrErrorCorrectionLevel.low: (26, 108, 1, 0, 108, 0),
    QrErrorCorrectionLevel.medium: (24, 86, 2, 0, 43, 0),
    QrErrorCorrectionLevel.quartile: (18, 62, 2, 2, 15, 16),
    QrErrorCorrectionLevel.high: (22, 46, 2, 2, 11, 12),
  },
  6: {
    QrErrorCorrectionLevel.low: (18, 136, 2, 0, 68, 0),
    QrErrorCorrectionLevel.medium: (16, 108, 4, 0, 27, 0),
    QrErrorCorrectionLevel.quartile: (24, 76, 4, 0, 19, 0),
    QrErrorCorrectionLevel.high: (28, 60, 4, 0, 15, 0),
  },
  7: {
    QrErrorCorrectionLevel.low: (20, 156, 2, 0, 78, 0),
    QrErrorCorrectionLevel.medium: (18, 124, 4, 0, 31, 0),
    QrErrorCorrectionLevel.quartile: (18, 88, 2, 4, 14, 15),
    QrErrorCorrectionLevel.high: (26, 66, 4, 1, 13, 14),
  },
  8: {
    QrErrorCorrectionLevel.low: (24, 194, 2, 0, 97, 0),
    QrErrorCorrectionLevel.medium: (22, 154, 2, 2, 38, 39),
    QrErrorCorrectionLevel.quartile: (22, 110, 4, 2, 18, 19),
    QrErrorCorrectionLevel.high: (26, 86, 4, 2, 14, 15),
  },
  9: {
    QrErrorCorrectionLevel.low: (30, 232, 2, 0, 116, 0),
    QrErrorCorrectionLevel.medium: (22, 182, 3, 2, 36, 37),
    QrErrorCorrectionLevel.quartile: (20, 132, 4, 4, 16, 17),
    QrErrorCorrectionLevel.high: (24, 100, 4, 4, 12, 13),
  },
  10: {
    QrErrorCorrectionLevel.low: (18, 274, 2, 2, 68, 69),
    QrErrorCorrectionLevel.medium: (26, 216, 4, 1, 43, 44),
    QrErrorCorrectionLevel.quartile: (24, 154, 6, 2, 19, 20),
    QrErrorCorrectionLevel.high: (28, 122, 6, 2, 15, 16),
  },
};
