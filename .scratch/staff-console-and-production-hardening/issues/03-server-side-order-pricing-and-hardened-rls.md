# 03: Server-Side Order Pricing & Hardened RLS

**What to build:** Dispatching a `Table Order` computes authoritative `Order Item` unit prices and `total_amount` on the backend from active `Menu Item` records rather than trusting client-submitted totals, while Row Level Security restricts `Service Request` cancellations to `pending` requests created for that table and prevents guests from altering `Order Status` or settled records.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] A backend database RPC or transactional insert validates that the `Tenant` and all ordered `Menu Item` records are active/available and computes `unit_price` and `total_amount` authoritatively on the server
- [ ] Order dispatch rejects unavailable dishes or invalid quantities with an informative error surfaced cleanly in the guest `Cart` UI without clearing the `Cart`
- [ ] RLS policies ensure guests can only cancel `Service Request` records whose current status is `pending` and cannot modify `Order Status` or `total_amount` on existing `Table Order` rows
- [ ] Unit tests verify server-derived totals, error propagation on failed order dispatch, and preservation of the guest `Cart` on failure
