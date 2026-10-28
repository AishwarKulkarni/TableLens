---
id: T020
title: "Kitchen order operations — strikethrough, bumps, 5s undo & history recall"
type: task
status: ready-for-agent
assigned: -
blocked-by: [T019]
blocks: []
---

# T020: Kitchen Order Operations — Strikethrough, Bumps, 5s Undo & History Recall

<!-- label: wayfinder:ticket:T020 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
Interactive operational controls for kitchen line cooks on `/kitchen`. Supports tapping individual dish rows to strikethrough plated items in local component memory, bumping completed tickets via a prominent full-width "Mark Done" button with an optimistic 200ms exit animation, displaying an immediate 5-second floating "Undo" snackbar, synchronizing bumps across all connected kitchen tablets via Realtime `UPDATE` events, and providing a slide-over History drawer with a "Recall to Active" button to recover mistakenly bumped orders.

**Blocked by:** [T019](T019-kitchen-dashboard-realtime-queue.md)

**Status:** ready-for-agent

## Acceptance Criteria

- [ ] Line cooks can tap individual dish rows to toggle visual strikethrough styling in local memory to track plated items.
- [ ] Large "Mark Done" button (≥56px touch target) triggers:
  - 200ms optimistic slide/fade exit animation removing card from the live queue.
  - Updates DB record: `status = 'done'`, `completed_at = NOW()`.
- [ ] 5-second floating "Undo" snackbar appears upon bump; tapping "Undo" immediately cancels the transition and restores the card in position.
- [ ] Multi-tablet synchronization: when an order is updated to `done` on one tablet, all other connected tablets receive the event via Realtime and dismiss the card.
- [ ] Slide-over History Drawer (440px wide) accessible from header showing today's completed orders sorted newest first.
- [ ] Each card in History Drawer contains a "Recall to Active" button that sets `status = 'pending'`, re-injecting the order back into the active queue across all tablets.
- [ ] Tests verify strikethrough toggle, optimistic bump removal, undo reversal logic, and recall drawer operations.

