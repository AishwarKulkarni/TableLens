# 01: Staff Authentication & Kitchen Order Queue

**What to build:** Restaurant kitchen and floor staff can sign into a dedicated staff route using Supabase staff credentials (isolated from guest anonymous sessions), view all active `Table Order` rounds for their `Tenant` grouped by `Table Session` in real time, and advance any order's `Order Status` (`Dispatched` ➔ `In Preparation` ➔ `Served` ➔ `Paid/Settled`). Guest devices at that table receive live status updates immediately, and settled orders drop off the active guest view.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Staff role mapping and RLS policies restrict `Table Order` status updates to authenticated staff users belonging to the active `Tenant`, while keeping guest anonymous sessions unable to mutate `Order Status`
- [ ] Navigating to the staff route presents a clean staff sign-in screen when unauthenticated and persists the staff session across page reloads
- [ ] Authenticated staff see a live-updating board of active `Table Order` rounds showing table number, round number, `Order Item` quantities, `Special Instruction` notes, and elapsed time
- [ ] Tapping the stage-advance action transitions an order from `Dispatched` ➔ `In Preparation` ➔ `Served` ➔ `Paid/Settled` and updates connected guest `Table Session` views in real time
- [ ] Staff sign-out cleanly clears staff credentials without affecting guest anonymous ordering flows
- [ ] Staff authentication, order queue streaming, status transition guards, and UI interactions are covered by unit and widget tests
