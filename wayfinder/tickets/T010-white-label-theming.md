---
id: T010
title: "White-label customization spec — per-venue theming"
type: grilling
status: open
assigned: -
blocked-by: [T003, T007]
blocks: []
---

## Question

What can a Venue owner customize about their TableLens experience, and how is that customization stored, applied, and previewed?

Resolve:

1. **Customizable elements**: Which of the following are customizable per Venue in v1?
   - Primary brand colour (used in buttons, tab bars, highlights)
   - Logo (shown on the AR Viewer header and order confirmation screen)
   - Venue name (shown in the AR Viewer header)
   - Background/accent colour
   - Font choice (from a curated list of 3–5 Google Fonts)

2. **Storage**: Theme settings are stored as a JSON column on the `venues` table (e.g. `{ "primary_color": "#E63946", "logo_url": "...", "font": "Outfit" }`). Confirm schema from T002.

3. **Application in Flutter**: How does the Flutter Web AR Viewer apply the venue theme? (Flutter's `ThemeData` generated from the JSON on app boot, before first frame?)

4. **Preview in Admin Panel**: Does the Admin Panel show a live preview of how the AR Viewer will look with the current theme settings?

5. **Default theme**: What is the default TableLens theme (colours, font) shown before a venue customizes?

6. **Limits for v1**: What customization is deliberately deferred to v2 to keep v1 scope tight? (e.g. custom CSS, full colour palette, custom splash screen)

Produce: written spec of the theming system + the JSON schema for the `theme` column.
