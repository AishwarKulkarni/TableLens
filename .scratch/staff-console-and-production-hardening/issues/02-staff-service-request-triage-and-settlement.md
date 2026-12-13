# 02: Staff Service Request Triage & Table Settlement

**What to build:** Waitstaff on the staff console see incoming `Service Request` alerts (`Call Waiter` with reason and `Request Bill`) in real time, can acknowledge or complete requests with a single action (surfacing live notifications on the guest's `Table Session`), and can settle all active orders for a table as `Paid/Settled` directly from a bill request to close out the dining party.

**Blocked by:** 01: Staff Authentication & Kitchen Order Queue

**Status:** ready-for-agent

- [ ] Staff RLS policies permit authenticated staff for the `Tenant` to view and transition `Service Request` statuses (`pending` ➔ `acknowledged` ➔ `completed`)
- [ ] Staff console displays an active `Service Request` feed ordered by recency with clear distinction between `Call Waiter` (including guest reason) and `Request Bill` alerts
- [ ] Waitstaff can tap **Acknowledge** or **Complete** on any alert, immediately updating the guest's active request list and triggering a live status notification on the guest's device
- [ ] Waitstaff can trigger **Settle Table** from a `Request Bill` alert to mark all active `Table Order` rounds for that `Table Session` as `Paid/Settled` and complete the bill request atomically
- [ ] Real-time request triage, table settlement, and error/retry states are verified with unit and widget tests
