---
id: T012
title: "Core shell, routing architecture & gateway seam"
type: task
status: done
assigned: agent
blocked-by: []
blocks: [T013, T017]
---

# T012: Core Shell, Routing Architecture & Gateway Seam

<!-- label: wayfinder:ticket:T012 -->

**Parent:** [T011](T011-tablelens-platform-spec.md)

**What to build:**
The core application router, shell navigation, and high-level domain gateway seam (`TableLensGateway` / repository interfaces). Configures `go_router` with path URL strategy (zero hash fragments) supporting canonical paths (`/v/:slug/table/:id`), subdomain normalization, and top-level shells for `/login`, `/onboarding`, `/kitchen`, and `/admin/*`. Implements an in-memory fake gateway so the entire platform UI and flow can be exercised in tests without network dependencies.

**Blocked by:** None (can start immediately)

**Status:** done

## Acceptance Criteria

- [x] Path URL strategy enabled via `usePathUrlStrategy()` so routes have no `/#/` fragments.
- [x] Top-level routes registered in `go_router`:
  - `/v/:venueSlug/table/:tableNumber` (Customer AR Viewer shell)
  - `/login` (Auth shell)
  - `/onboarding` (Venue onboarding shell)
  - `/kitchen` (Kitchen dashboard shell)
  - `/admin`, `/admin/menu`, `/admin/tables`, `/admin/orders`, `/admin/settings` (Admin shell with persistent navigation)
- [x] Subdomain normalization logic: if hostname has a subdomain (e.g. `bistro.tablelens.app/table/1`), route normalizes to `/v/bistro/table/1`.
- [x] Route guards defined: `/admin/*` and `/kitchen` redirect unauthenticated visitors to `/login`; authenticated users with `profiles.venue_id == null` redirect to `/onboarding`.
- [x] High-level domain gateway interface defined (`MenuRepository`, `OrderRepository`, `AuthVenueService`, `StorageService`).
- [x] Lightweight in-memory fake implementation of the gateway provided for headless unit and widget testing.
- [x] Widget smoke test verifies all registered routes render their target scaffold shells without unhandled routing exceptions.

