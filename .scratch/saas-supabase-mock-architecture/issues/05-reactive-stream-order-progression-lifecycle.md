# 05: Reactive Stream-Based Order Progression Lifecycle

**What to build:** An interactive, stream-based order placement and tracking lifecycle where submitting a cart dispatches an order, clears the cart, increments table rounds, and automatically streams status progression (Dispatched ➔ In Preparation ➔ Served) to mirror Supabase Realtime.

**Blocked by:** 04: Decoupled DataSource Layer & Dual Mock Tenant Fixtures

**Status:** ready-for-agent

- [ ] Submitting the cart assembles a normalized `TableOrder` with `roundNumber` and items, dispatches via `OrderRepository`, and clears the guest cart.
- [ ] `MockOrderRemoteDataSource` maintains a broadcasting `Stream<List<TableOrder>>` scoped to tenant and table number.
- [ ] Submitting an order initiates simulated asynchronous status transitions (Dispatched ➔ In Preparation after 5s ➔ Served after 10s).
- [ ] `OrderCubit` listens to the real-time stream and updates state reactively.
- [ ] `OrderSummaryModalOrganism` reflects live status updates, showing past rounds and current round status.
- [ ] Unit and widget tests verify order submission, cart clearing, stream emission, and status badge progression.
