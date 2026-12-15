import '../../domain/entities/restaurant_profile.dart';
import 'qr_encoder.dart';
import 'qr_sheet_exporter_stub.dart'
    if (dart.library.js_interop) 'qr_sheet_exporter_web.dart' as platform;

class QrTableCardData {
  final String tableLabel;
  final String url;
  final QrMatrix matrix;

  const QrTableCardData({
    required this.tableLabel,
    required this.url,
    required this.matrix,
  });
}

class QrSheetBuilder {
  static String escapeHtml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  static String buildSvg(
    QrMatrix matrix, {
    int quietZone = 4,
    String darkColor = '#111827',
  }) {
    final total = matrix.size + quietZone * 2;
    final buffer = StringBuffer()
      ..write('<svg xmlns="http://www.w3.org/2000/svg" ')
      ..write('viewBox="0 0 $total $total" ')
      ..write('shape-rendering="crispEdges" role="img" aria-label="Table QR code">')
      ..write('<rect width="$total" height="$total" fill="#ffffff"/>');

    for (var r = 0; r < matrix.size; r++) {
      for (var c = 0; c < matrix.size; c++) {
        if (matrix.isDark(r, c)) {
          final x = c + quietZone;
          final y = r + quietZone;
          buffer.write(
            '<rect x="$x" y="$y" width="1" height="1" fill="$darkColor"/>',
          );
        }
      }
    }
    buffer.write('</svg>');
    return buffer.toString();
  }

  static String buildPrintableHtml({
    required RestaurantProfile profile,
    required List<QrTableCardData> cards,
  }) {
    final safeName = escapeHtml(profile.name);
    final safeLocation = escapeHtml(profile.location);
    final safeLogoUrl = _safeImageUrl(profile.logoUrl);

    final cardsMarkup = StringBuffer();
    for (final card in cards) {
      final safeTable = escapeHtml(card.tableLabel);
      final safeUrl = escapeHtml(card.url);
      final svg = buildSvg(card.matrix);
      final logoHtml = safeLogoUrl != null
          ? '<img class="logo" src="$safeLogoUrl" alt="$safeName logo" />'
          : '<div class="logo-fallback" aria-hidden="true">TL</div>';

      cardsMarkup.writeln('''
        <article class="card">
          <div class="brand">
            $logoHtml
            <div class="brand-meta">
              <div class="brand-name">$safeName</div>
              <div class="brand-location">$safeLocation</div>
            </div>
          </div>
          <div class="table-pill">Table $safeTable</div>
          <div class="qr-frame">
            $svg
            <div class="qr-center-logo">$logoHtml</div>
          </div>
          <div class="scan-hint">Scan to view menu &amp; order</div>
          <div class="url">$safeUrl</div>
        </article>
      ''');
    }

    return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>$safeName — Table QR Sheet</title>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:wght@600&amp;family=Outfit:wght@400;600;700&amp;display=swap" />
  <style>
    * { box-sizing: border-box; }
    body {
      margin: 0;
      padding: 24px;
      font-family: Outfit, sans-serif;
      background: #fafafa;
      color: #1a1a1a;
    }
    .sheet-header {
      max-width: 980px;
      margin: 0 auto 20px auto;
      display: flex;
      justify-content: space-between;
      align-items: baseline;
      border-bottom: 1px solid #ededed;
      padding-bottom: 12px;
    }
    .sheet-header h1 {
      margin: 0;
      font-family: Fraunces, serif;
      font-size: 20px;
      font-weight: 600;
    }
    .sheet-header p {
      margin: 0;
      font-size: 13px;
      color: #6b7280;
    }
    .grid {
      max-width: 980px;
      margin: 0 auto;
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
      gap: 16px;
    }
    .card {
      background: #ffffff;
      border: 1px solid #e5e7eb;
      border-radius: 16px;
      padding: 16px;
      display: flex;
      flex-direction: column;
      align-items: center;
      text-align: center;
      break-inside: avoid;
      page-break-inside: avoid;
    }
    .brand {
      display: flex;
      align-items: center;
      gap: 8px;
      width: 100%;
      margin-bottom: 10px;
      text-align: left;
    }
    .logo, .logo-fallback {
      width: 32px;
      height: 32px;
      border-radius: 50%;
      object-fit: cover;
      flex-shrink: 0;
      border: 1px solid #ededed;
    }
    .logo-fallback {
      display: flex;
      align-items: center;
      justify-content: center;
      background: #ffe8f3;
      color: #d4006a;
      font-weight: 700;
      font-size: 12px;
    }
    .brand-meta {
      min-width: 0;
    }
    .brand-name {
      font-family: Fraunces, serif;
      font-size: 13px;
      font-weight: 600;
      color: #1a1a1a;
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
    }
    .brand-location {
      font-size: 11px;
      color: #6b7280;
      white-space: nowrap;
      overflow: hidden;
      text-overflow: ellipsis;
    }
    .table-pill {
      display: inline-block;
      background: #ffe8f3;
      color: #d4006a;
      border-radius: 999px;
      padding: 4px 12px;
      font-size: 13px;
      font-weight: 700;
      margin-bottom: 10px;
    }
    .qr-frame {
      position: relative;
      width: 164px;
      height: 164px;
      padding: 6px;
      border: 1px solid #ededed;
      border-radius: 12px;
      background: #ffffff;
      margin-bottom: 10px;
    }
    .qr-frame svg {
      width: 100%;
      height: 100%;
      display: block;
    }
    .qr-center-logo {
      position: absolute;
      top: 50%;
      left: 50%;
      transform: translate(-50%, -50%);
      width: 42px;
      height: 42px;
      border-radius: 50%;
      background: #ffffff;
      padding: 4px;
      display: flex;
      align-items: center;
      justify-content: center;
      box-shadow: 0 2px 6px rgba(0, 0, 0, 0.14);
    }
    .qr-center-logo .logo,
    .qr-center-logo .logo-fallback {
      width: 100%;
      height: 100%;
      border: none;
    }
    .scan-hint {
      font-size: 12px;
      font-weight: 600;
      color: #374151;
      margin-bottom: 4px;
    }
    .url {
      font-size: 10px;
      color: #6b7280;
      word-break: break-all;
    }
    @media print {
      body {
        background: #ffffff;
        padding: 12px;
      }
      .sheet-header {
        margin-bottom: 14px;
      }
    }
  </style>
</head>
<body>
  <header class="sheet-header">
    <h1>$safeName — Table QR Codes</h1>
    <p>$safeLocation</p>
  </header>
  <main class="grid">
    ${cardsMarkup.toString()}
  </main>
</body>
</html>''';
  }

  static String? _safeImageUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('https://') ||
        lower.startsWith('http://') ||
        lower.startsWith('data:image/')) {
      return escapeHtml(trimmed);
    }
    return null;
  }
}

class QrSheetExporter {
  static Future<void> downloadHtmlSheet({
    required String filename,
    required String htmlContent,
  }) =>
      platform.downloadHtmlSheet(filename: filename, htmlContent: htmlContent);

  static Future<void> printHtmlSheet({
    required String htmlContent,
  }) =>
      platform.printHtmlSheet(htmlContent: htmlContent);
}
