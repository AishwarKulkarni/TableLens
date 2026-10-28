---
id: T016
title: "White-label theming & admin settings"
type: task
status: ready-for-agent
assigned: -
blocked-by: [T013]
blocks: [T017]
---

# T016: White-Label Theming & Admin Settings

<!-- label: wayfinder:ticket:T016 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
Venue settings screen (`/admin/settings`) empowering venue owners to manage venue details and customize their white-label visual brand. Allows selecting a Primary Brand Accent Color from 8 curated presets or custom hex code, calculating W3C relative luminance contrast (`onPrimary`), uploading a brand logo image to the `venue-assets` storage bucket, previewing the live styling on an interactive mobile mockup card, and persisting changes to `venues.theme`.

**Blocked by:** [T013](T013-auth-and-venue-onboarding.md)

**Status:** ready-for-agent

## Acceptance Criteria

- [ ] `/admin/settings` screen with editable Venue Name, read-only immutable Venue Slug with "Copy Live URL" button, and read-only Owner Email.
- [ ] Theme customization panel with:
  - 8 curated dining preset color chips (Warm Coral, Bistro Crimson, Saffron Gold, Botanical Emerald, Rustic Terracotta, Ocean Teal, Espresso Bronze, Midnight Luxe).
  - Custom hex text input validated against `^#[0-9A-Fa-f]{6}$`.
  - W3C relative luminance contrast computation that guarantees button text is dark charcoal (`#111827`) if luminance > 0.4, or crisp white (`#FFFFFF`) otherwise.
- [ ] Brand logo file uploader (PNG, WEBP, JPEG ≤ 2 MB) that uploads to `venue-assets/{venue_id}/logo.{ext}`.
- [ ] "Remove Logo" and "Reset to Default" buttons.
- [ ] Side-by-side interactive mobile mockup card rendering live accent color and logo changes before saving.
- [ ] "Save Settings" button persists theme JSON to `venues.theme` and updates venue name.
- [ ] Tests verify hex regex validation, luminance contrast threshold calculation, theme persistence, and logo upload invocation.

