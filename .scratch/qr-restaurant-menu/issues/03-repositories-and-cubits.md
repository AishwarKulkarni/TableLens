# Issue 03: Data Repositories & Application Cubits
Status: resolved

## Description
Implement the data layer and Cubits:
- `MenuRepository` (fetch categories & items, search & filter).
- `CartRepository` with `shared_preferences` web storage persistence.
- `OrderRepository` with simulated async dispatch & status lifecycle.
- Application cubits: `TableSessionCubit`, `MenuCubit`, `CartCubit`, `OrderCubit`.

## Acceptance Criteria
- Full test coverage or verified state transitions for adding, updating, clearing cart, and dispatching orders.
- Persistence across reloads verified.
