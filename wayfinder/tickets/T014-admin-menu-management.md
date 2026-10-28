---
id: T014
title: "Menu management — categories & dish CRUD with media uploads"
type: task
status: done
assigned: agent
blocked-by: [T013]
blocks: [T017]
---

# T014: Menu Management — Categories & Dish CRUD with Media Uploads

<!-- label: wayfinder:ticket:T014 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
Complete menu management inside the Admin Panel (`/admin/menu`). Allows venue owners to manage categories (create, rename, delete with safety checks, drag-reorder with gap numbering `10, 20, 30...`) and dishes (create, edit, delete, toggle availability, input prices in standard decimal currency stored as integer paise, and upload dish photos, 3D GLB models, and optional iOS USDZ files).

**Blocked by:** [T013](T013-auth-and-venue-onboarding.md)

**Status:** done

## Acceptance Criteria

- [x] Category tab bar with create dialog and inline rename.
- [x] Drag-to-reorder categories updates `sort_order` with gaps of 10 (`10, 20, 30...`).
- [x] Category deletion guard: UI blocks deleting categories with dishes (shows informative tooltip: *"Move or delete all dishes in this category first"*).
- [x] Dish list within active category displaying thumbnail, name, description, currency-formatted price, model status badges (`GLB`, `USDZ`), and availability switch.
- [x] Availability switch updates `dishes.is_available` in real-time.
- [x] Slide-over Add/Edit Dish drawer (480px width) containing:
  - Dish Name (≤60 chars)
  - Description (≤250 chars)
  - Price (entered in decimals, converted to/from integer paise)
  - Category selector
  - Photo file picker (≤5 MB, uploads to `dish-photos` bucket)
  - GLB 3D model file picker (≤10 MB, uploads to `dish-models` bucket with soft warning if >3 MB)
  - USDZ model file picker (≤10 MB, uploads to `dish-models` bucket)
- [x] Storage upload adapter saves assets deterministically at `{venue_id}/{dish_id}.{ext}`.
- [x] Tests verify category reordering gap math, deletion prevention on non-empty categories, price paise conversion, and dish creation.

