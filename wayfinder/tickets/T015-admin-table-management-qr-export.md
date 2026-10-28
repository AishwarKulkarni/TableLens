---
id: T015
title: "Table management & standee export integration"
type: task
status: ready-for-agent
assigned: -
blocked-by: [T013]
blocks: []
---

# T015: Table Management & Standee Export Integration

<!-- label: wayfinder:ticket:T015 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
Admin Panel table management (`/admin/tables`) integrating the existing T009 standee generation pipeline. Allows venue owners to create tables with auto-incrementing numbers, view existing tables with quick QR previews, delete unused tables (blocked if orders exist via `ON DELETE RESTRICT`), download single 300 DPI high-resolution PNG standees, and export all table QR cards into a print-ready A4 PDF.

**Blocked by:** [T013](T013-auth-and-venue-onboarding.md)

**Status:** ready-for-agent

## Acceptance Criteria

- [ ] Table list/grid view showing table number, direct menu URL, QR preview thumbnail, and action buttons.
- [ ] "Add Table" button creates a new table auto-incremented to `MAX(table_number) + 1` with optional manual override.
- [ ] Table deletion safety: table deletion action is disabled or triggers a clear error if the table has historical orders attached.
- [ ] Single table "Download Standee PNG" button invokes `QrExportService.generateStandeePngBytes` and triggers browser download of the 300 DPI A6 image.
- [ ] Header "Export All QRs (PDF)" button invokes `QrExportService.generateBatchPdfBytes` and triggers browser download of the print-ready A4 PDF ($2 \times 2$ grid with dashed cut lines).
- [ ] Direct link button `View Live Menu` opens `/v/:slug/table/:tableNumber` in a new browser tab.
- [ ] Tests verify table auto-increment calculation, order-presence delete restriction, and PNG/PDF export trigger calls.

