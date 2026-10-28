---
id: T018
title: "Cart bottom sheet, special instructions & snapshot order submission"
type: task
status: ready-for-agent
assigned: -
blocked-by: [T017]
blocks: [T019, T021]
---

# T018: Cart Bottom Sheet, Special Instructions & Snapshot Order Submission

<!-- label: wayfinder:ticket:T018 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
The in-session customer shopping cart and order submission pipeline within the AR Viewer. Provides a persistent floating Cart FAB with an animated counter, a slide-up cart review sheet with quantity steppers `[-] [Qty] [+]`, per-item special request text input, order submission dispatch via REST freezing `dish_name_snapshot` and `dish_price_snapshot`, order token caching to browser `localStorage` (`{venue_id}_{table_number}`), celebration confirmation modal, and rescan hydration.

**Blocked by:** [T017](T017-customer-ar-viewer.md)

**Status:** ready-for-agent

## Acceptance Criteria

- [ ] "Add to Cart" button on active dish card increments in-memory cart line items.
- [ ] Floating Cart FAB at bottom-right displays animated badge with current item count.
- [ ] Tapping FAB slides up itemized cart review bottom sheet.
- [ ] Inline quantity steppers `[-] [Qty] [+]` update quantities or remove items when decremented to 0.
- [ ] Per-item special request text field (e.g. "extra spicy", "no onions") saved to line item state.
- [ ] Subtotal and total calculated from integer paise and displayed in currency format.
- [ ] "Send to Kitchen" button dispatches order via `OrderRepository`:
  - Inserts `orders` with `status = 'pending'`, `table_id`, `venue_id`, and `table_number`.
  - Inserts `line_items` freezing `dish_name_snapshot` and `dish_price_snapshot`.
- [ ] Caches returned order UUID to `localStorage` under `{venue_id}_{table_number}`.
- [ ] Displays celebration modal showing Table Number and estimated preparation time.
- [ ] Re-scanning table QR code detects existing cached order in `localStorage` and presents current order summary instead of empty cart.
- [ ] Network error during submission preserves cart in memory and offers an immediate retry banner.
- [ ] Tests verify cart calculations, special request handling, snapshot freezing logic, and local storage token caching.

