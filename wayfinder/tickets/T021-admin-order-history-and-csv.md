---
id: T021
title: "Admin order history & CSV reporting"
type: task
status: ready-for-agent
assigned: -
blocked-by: [T013, T018]
blocks: []
---

# T021: Admin Order History & CSV Reporting

<!-- label: wayfinder:ticket:T021 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
Order auditing and historical reporting within the Admin Panel (`/admin/orders`). Provides a paginated table view (20 orders per page) queried via standard REST to preserve real-time quotas. Supports filtering by date range and table number, expandable rows displaying frozen snapshot dish names and prices, and a client-side "Export to CSV" button.

**Blocked by:** [T013](T013-auth-and-venue-onboarding.md), [T018](T018-cart-and-order-submission.md)

**Status:** ready-for-agent

## Acceptance Criteria

- [ ] Route `/admin/orders` displaying a paginated table of completed and pending orders.
- [ ] Table columns: Order ID, Table Number, Submitted Timestamp, Item Count, Total Price (formatted in currency from paise), and Status badge.
- [ ] Row expansion reveals itemized line items showing `dish_name_snapshot`, quantity, `dish_price_snapshot`, and special request notes.
- [ ] Filter controls: Date picker / filter presets (Today, Yesterday, Last 7 Days) and Table Number dropdown.
- [ ] Pagination controls: Previous / Next page with current page indicator (20 orders per page).
- [ ] "Export to CSV" button generates client-side CSV file containing all filtered order rows and triggers immediate browser download.
- [ ] Zero Realtime WebSocket overhead: queries executed purely over stateless REST.
- [ ] Tests verify pagination query parameters, snapshot rendering integrity, date filtering, and CSV serialization.

