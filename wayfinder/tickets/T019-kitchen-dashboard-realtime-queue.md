---
id: T019
title: "Real-time kitchen dashboard — FIFO queue, timers & audio alerts"
type: task
status: ready-for-agent
assigned: -
blocked-by: [T018]
blocks: [T020]
---

# T019: Real-Time Kitchen Dashboard — FIFO Queue, Timers & Audio Alerts

<!-- label: wayfinder:ticket:T019 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
The back-of-house Kitchen Dashboard (`/kitchen`) featuring real-time order notifications and chronological queuing. Subscribes to PostgreSQL CDC via Supabase Realtime Channel API filtered by `venue_id`. Unlocks Web Audio API via a "Start Shift" modal to play a synthesized pleasant two-tone chime (880 Hz $\to$ 1175 Hz) on order arrival. Renders order cards in strict First-In-First-Out sequence with dynamic color-shifting wait timers (<10m green, 10–20m amber, >20m pulsing red), and highlights special customer requests in amber warning callouts.

**Blocked by:** [T018](T018-cart-and-order-submission.md)

**Status:** ready-for-agent

## Acceptance Criteria

- [ ] Route `/kitchen` guarded by Supabase Auth (redirects unauthenticated users to `/login`).
- [ ] High-contrast back-of-house dark theme (`#0F172A` slate background, `#1E293B` card surfaces).
- [ ] Initial boot presents "Start Shift" modal to unlock browser autoplay audio policies.
- [ ] Audio synthesizer generates clean two-tone chime (880 Hz $\to$ 1175 Hz) via Web Audio API (zero external sound asset downloads).
- [ ] Persistent Sound Toggle (`🔊 Sound On` / `🔇 Muted`) cached in browser state.
- [ ] Initial pending orders hydrated via REST, newly arrived orders received via Realtime Channel API.
- [ ] Order cards displayed in strict First-In-First-Out (FIFO) chronological sequence (oldest order at position #1).
- [ ] Real-time elapsed wait timer on each card with 3-tier color shifts:
  - Green (< 10 minutes)
  - Amber (10–20 minutes)
  - Pulsing Red (> 20 minutes)
- [ ] Amber warning callout box with icon (`⚠️`) rendered for any line items containing a `special_request`.
- [ ] Screen Wake Lock API (`navigator.wakeLock`) keeps kitchen tablet display awake indefinitely.
- [ ] Fullscreen toggle button (`⛶`) to hide browser chrome.
- [ ] Connection indicator badge (`● LIVE` green vs `⚠️ RECONNECTING` amber with 15s REST polling fallback).
- [ ] Tests verify FIFO sorting, wait timer color threshold math, audio trigger invocation, and empty queue state.

