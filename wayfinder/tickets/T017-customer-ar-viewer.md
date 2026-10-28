---
id: T017
title: "Customer AR viewer — model viewer, fallback & swipe navigation"
type: task
status: ready-for-agent
assigned: -
blocked-by: [T012, T014, T016]
blocks: [T018]
---

# T017: Customer AR Viewer — Model Viewer, Fallback & Swipe Navigation

<!-- label: wayfinder:ticket:T017 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
The customer-facing AR menu viewer (`/v/:slug/table/:id`). Hydrates venue details, active theme tokens, categories, and dishes. Displays full-bleed camera feed with the 3D GLB dish model overlaid via `model_viewer_plus`, supporting horizontal swipe gestures to cycle dishes within a category, top category pill tabs, smooth fallback to Studio 3D Backdrop Mode when camera access is denied, and photo fallback when no 3D model is present.

**Blocked by:** [T012](T012-core-shell-routing-gateway.md), [T014](T014-admin-menu-management.md), [T016](T016-white-label-theming-admin-settings.md)

**Status:** ready-for-agent

## Acceptance Criteria

- [ ] Route `/v/:slug/table/:id` hydrates venue, table number, and active menu items.
- [ ] Header renders venue logo (or text name if logo null), Table Number badge, and white-label accent styling.
- [ ] Full-bleed camera feed background requesting user camera permissions.
- [ ] Primary 3D rendering using `model_viewer_plus`:
  - Positioned lower-center (48% y-offset).
  - 1.0–1.5 rpm auto-rotation, drag-to-orbit, pinch-to-scale.
  - Serves GLB via `src` and USDZ via `ios-src` on iOS devices.
- [ ] Horizontal swipe gesture (drag >40px or velocity >300 dp/s) cycles through dishes in current category with animated transition.
- [ ] Top horizontal scrollable category pill bar switches active category and resets dish index to 0.
- [ ] Bottom frosted glass card displays dish name, description, currency-formatted price, and availability status.
- [ ] Sold-out dishes display a translucent "Sold Out" badge and disabled add button.
- [ ] Fallback handling:
  - If camera permission is denied, transitions to Studio 3D Backdrop Mode (ambient gradient background) without error popups.
  - If dish has no 3D model, renders high-resolution dish photo.
- [ ] Specific error screens displayed for `VenueNotFoundScreen` and `TableNotFoundScreen`.
- [ ] Tests verify category switching, dish index cycling, fallback states, and theme accent application.

