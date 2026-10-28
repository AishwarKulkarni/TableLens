---
id: T009
title: "QR code generation + table URL spec"
type: task
status: done
assigned: -
blocked-by: [T002, T003]
blocks: []
---

# T009: QR Code Generation + Table URL Specification

<!-- label: wayfinder:ticket:T009 -->

## Executive Summary

This specification governs the generation, formatting, visual design, error correction, and delivery of physical QR standees for dining tables in TableLens.

Every physical table in a restaurant is equipped with a high-visibility, scannable QR standee that routes customers directly to the venue's web-based AR menu. This document details the exact canonical URL scheme, QR matrix parameters, 300 DPI print-ready standee layout, client-side PNG and PDF export pipelines, scanning geometry calculations, and the implemented Flutter widgets.

---

## 🔗 1. Canonical URL Scheme & Formatting

### Canonical Payload
Each printed table QR code encodes a clean, parameter-free URL:
```
https://{BASE_URL}/v/{venue-slug}/table/{table-number}
```

Example:
```
https://tablelens.app/v/trattoria-bella/table/4
```

### Formatting Rules & Constraints
1. **Zero Tracking Parameters**: No query parameters (`?table=4`, `?source=qr`, UTM tags) are baked into the QR payload. Keeping the encoded string length under 55 characters ensures the QR matrix remains at **Version 4 ($33 \times 33$ modules)**, maximizing individual module size for instant autofocus under dim candlelit restaurant lighting.
2. **Venue Slug Validation**: Strictly conforms to the database constraint `chk_venue_slug_format`:
   ```regex
   ^[a-z0-9]+(?:-[a-z0-9]+)*$
   ```
   Only lowercase alphanumeric characters and single internal hyphens are permitted. No uppercase letters, spaces, or consecutive hyphens.
3. **Table Number Validation**: Must be a positive integer $\ge 1$.
4. **Environment Parameterization**:
   - Production: Defaults to `tablelens.app` via `--dart-define=BASE_URL=tablelens.app`.
   - Local/Staging Development: Falls back to `Uri.base.origin` (e.g. `localhost:3000`), allowing development test scanning without baking staging hostnames into production cards.
5. **Hybrid Subdomain Compatibility**: If a user opens `https://trattoria-bella.tablelens.app/table/4`, the app's `TableUrlService.normalizeToCanonicalPath()` immediately converts it to `/v/trattoria-bella/table/4` for unified `go_router` handling.

---

## 🖨️ 2. Printable Standee Card Anatomy & Layout

The single table export produces a **300 DPI high-resolution PNG** ($1200 \times 1800\text{ px}$), corresponding to a standard **4" $\times$ 6" ($101.6 \times 152.4\text{ mm}$)** or **A6 ($105 \times 148\text{ mm}$)** table tent card.

```
+-----------------------------------------------------------------------------+
| 300 DPI TABLE STANDEE (1200 x 1800 px)                                      |
+-----------------------------------------------------------------------------+
|                                                                             |
|                                [ TABLELENS ]                                |
|                        (Letter Spacing 4.0, Indigo)                         |
|                                                                             |
|                              TRATTORIA BELLA                                |
|                        (Bold 48px, Deep Slate #0F172A)                      |
|                                                                             |
|                            +-----------------+                              |
|                            |     TABLE 4     |                              |
|                            +-----------------+                              |
|                                                                             |
|                    +---------------------------------+                      |
|                    |  +-----+                   +-----+  |                  |
|                    |  | ■ ■ |                   | ■ ■ |  |                  |
|                    |  | ■ ■ |                   | ■ ■ |  |                  |
|                    |  +-----+                   +-----+  |                  |
|                    |                                 |                      |
|                    |          QR CODE MATRIX         |                      |
|                    |        (680 x 680 px Area)      |                      |
|                    |         Version 4 (33x33)       |                      |
|                    |                                 |                      |
|                    |  +-----+                        |                      |
|                    |  | ■ ■ |                        |                      |
|                    |  | ■ ■ |                        |                      |
|                    |  +-----+                        |                      |
|                    +---------------------------------+                      |
|                                                                             |
|                      1. Scan with your phone camera                         |
|                      2. Explore dishes in 3D AR on table                    |
|                      3. Send order directly to kitchen                      |
|                                                                             |
|                     tablelens.app/v/trattoria-bella/table/4                 |
|                                                                             |
+-----------------------------------------------------------------------------+
```

### Proportional Layout Geometry
| Element | Top Offset | Bottom Offset | Dimensions / Style |
|---|---|---|---|
| **Header Brand** | $4.5\%$ ($81\text{ px}$) | $11.0\%$ ($198\text{ px}$) | `TABLELENS` in Indigo (`#6366F1`), font size 32, letter spacing 4.0 |
| **Venue Name** | $12.0\%$ ($216\text{ px}$) | $19.0\%$ ($342\text{ px}$) | Uppercase, font size 48, font weight 700, Slate (`#0F172A`) |
| **Table Pill Badge** | $20.5\%$ ($369\text{ px}$) | $27.0\%$ ($486\text{ px}$) | Rounded pill background (`#F1F5F9`), `TABLE {N}`, font size 36, weight 900 |
| **QR Code Container** | $29.0\%$ ($522\text{ px}$) | $66.8\%$ ($1202\text{ px}$) | $680 \times 680\text{ px}$ white card, 24px corner radius, `#CBD5E1` border |
| **Customer 3-Step CTA** | $70.3\%$ ($1265\text{ px}$) | $88.0\%$ ($1584\text{ px}$) | 3 numbered instructions, font size 26, slate-gray (`#334155`), 54px line stride |
| **Footer URL** | $90.0\%$ ($1620\text{ px}$) | $96.0\%$ ($1728\text{ px}$) | Clean monospace URL, font size 22, muted slate (`#64748B`) |

---

## 🔍 3. QR Size, Error Correction & Scanning Geometry

### Error Correction Level Selection
- **Standard Table Standee**: **Level M (15% error recovery)**
  - *Rationale*: Level M provides the optimal balance for restaurants. Level L (7%) is too fragile against table grease, water drops, or thumb wear. Level H (30%) inflates module count to Version 5+ ($37 \times 37$ modules), making individual modules small and difficult to resolve in low lighting.
  - At Level M, our 48–52 character canonical URL comfortably fits in **Version 4 ($33 \times 33$ modules)**.
- **Center-Logo Variant (Optional)**: **Level Q (25% error recovery)**
  - Required if a custom venue logo or AR icon overlays the center $15\%\text{--}20\%$ of the QR matrix.

### Physical Size & Distance Calculations
- **Industry Standard Ratio**: $10:1$ scanning distance to QR matrix width ratio.
- **Physical Size on Standee**:
  $$\text{QR Width} = \frac{680\text{ px}}{300\text{ DPI}} \times 2.54\text{ cm/inch} = 5.76\text{ cm}$$
- **Module Pixel Resolution**:
  $$\text{Total Units} = 33\text{ modules} + (2 \times 4\text{ quiet zone}) = 41\text{ units}$$
  $$\text{Module Size} = \frac{680\text{ px}}{41} = 16.58\text{ px per module}$$
- **Maximum Reliable Scanning Distance**:
  $$5.76\text{ cm} \times 10 = 57.6\text{ cm}$$
  Easily exceeds the standard seated dining table reach of $35\text{--}45\text{ cm}$.

---

## 📦 4. Export Architecture & Delivery Options

### Option A: Single Download ("Download PNG (300 DPI)")
- **Trigger**: Click `Download PNG (300 DPI)` on any table card in `/admin/tables`.
- **Off-Screen Rendering Pipeline**:
  ```mermaid
  sequenceDiagram
      actor User as Venue Owner
      participant UI as TableQrStandeeCard
      participant Svc as QrExportService
      participant Canvas as ui.PictureRecorder
      participant DL as FileDownloadAdapter
      participant Browser as Web Browser
  
      User->>UI: Tap "Download PNG (300 DPI)"
      UI->>Svc: downloadStandee(config)
      Svc->>Canvas: Record QrStandeePainter at 1200x1800 px
      Canvas->>Svc: picture.toImage() -> toByteData(PNG)
      Svc->>DL: downloadFile(bytes, filename, "image/png")
      DL->>Browser: Trigger Blob URL anchor download
      Browser-->>User: File saved: tablelens_{venue}_table_{n}_qr.png
  ```
- **Wasm-Safe Web Download**: Modern Flutter Web implementation avoids deprecated `dart:html` and uses `package:web` (`web.HTMLAnchorElement`, `web.URL.createObjectURL(blob)`, `web.document.body.appendChild(anchor)`).

### Option B: Batch Export ("Download All QRs" - A4 PDF Sheet)
- **Primary V1 Bulk Export Format**: A4 PDF document generated client-side via `pdf: ^3.10.8` and `printing: ^5.11.0`.
- **Page Layout**: $2 \times 2$ grid (4 standees per A4 sheet, approx $105 \times 148\text{ mm}$ A6 format per standee).
- **Trimming Guides**: Light dashed lines (`---`) printed between cards for cutting with paper cutters or scissors.
- **Why PDF over ZIP**: Eliminates friction for restaurant owners—one click downloads an immediately printable multi-page document that prints cleanly on standard office A4 printers without third-party design software.

---

## 💻 5. Code Implementation & Seam Verification

The implementation is verified via Test-Driven Development across four distinct seams:

1. **Seam 1 (`TableUrlService`)**: [lib/core/utils/table_url_service.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/lib/core/utils/table_url_service.dart)
   - Tested in [test/table_url_service_test.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/test/table_url_service_test.dart) (8 passing tests).
2. **Seam 2 (`QrStandeeConfig`)**: [lib/features/tables/domain/qr_standee_config.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/lib/features/tables/domain/qr_standee_config.dart)
   - Tested in [test/qr_standee_config_test.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/test/qr_standee_config_test.dart) (5 passing tests).
3. **Seam 3 (`QrMatrixService`)**: [lib/features/tables/services/qr_matrix_service.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/lib/features/tables/services/qr_matrix_service.dart)
   - Tested in [test/qr_matrix_service_test.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/test/qr_matrix_service_test.dart) (4 passing tests).
4. **Seam 4 (`QrExportService` & `FileDownloadAdapter`)**: [lib/features/tables/services/qr_export_service.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/lib/features/tables/services/qr_export_service.dart)
   - Tested in [test/qr_export_service_test.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/test/qr_export_service_test.dart) (3 passing tests).
5. **Presentation Components**:
   - Canvas Standee Painter: [lib/features/tables/presentation/painters/qr_standee_painter.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/lib/features/tables/presentation/painters/qr_standee_painter.dart)
   - Admin Interactive Card: [lib/features/tables/presentation/widgets/table_qr_standee_card.dart](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/lib/features/tables/presentation/widgets/table_qr_standee_card.dart)
