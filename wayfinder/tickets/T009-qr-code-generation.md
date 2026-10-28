---
id: T009
title: "QR code generation + table URL spec"
type: task
status: open
assigned: -
blocked-by: [T002, T003]
blocks: []
---

## Question

How are QR codes generated, formatted, and delivered to Venue owners?

Resolve and implement:

1. **Exact URL format**: Based on T003's routing decision, confirm the canonical URL encoded in each QR code. Example: `https://pizza-palace.tablelens.app/table/3` or `https://tablelens.app/pizza-palace/table/3`.

2. **QR generation in Flutter**: Which package generates QR codes in Flutter Web? (`qr_flutter` is the standard). Confirm it works in Flutter Web (canvas rendering).

3. **Printable PNG export**: The Admin Panel has a "Download QR" button per Table. This must produce a PNG with:
   - The QR code (large, scannable)
   - The venue name and table number as text below
   - Ideally the TableLens logo/branding
   How is PNG export from Flutter Web implemented? (`dart:html` canvas `toDataUrl`? `screenshot` package?)

4. **QR code size / error correction**: What error correction level (M or Q) and minimum pixel size ensures the QR is scannable when printed on a small card (e.g. 5×5 cm)?

5. **Bulk download**: Can the venue owner download all table QR codes as a ZIP? (V1 requirement or fog?)

Produce: implementation spec + code for the QR generation widget and PNG export function.
