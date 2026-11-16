# 06: Interactive Service Request Modal (Waiter & Bill)

**What to build:** An interactive modal organism adhering strictly to Atomic Design that allows dining guests to summon waitstaff for specific needs (water refill, extra cutlery, table cleaning, assistance) or request the physical bill, with visual feedback and session tracking.

**Blocked by:** 04: Decoupled DataSource Layer & Dual Mock Tenant Fixtures

**Status:** ready-for-agent

- [ ] `ServiceRequestModalOrganism` component provides clean option tiles for "Call Waiter" (quick reasons) and "Request Bill".
- [ ] Tapping the Waiter icon in the bottom navigation bar or the bill button in the Order Summary modal opens `ServiceRequestModalOrganism`.
- [ ] Submitting a request triggers `OrderCubit.callWaiter` or `OrderCubit.requestCheck` with the active table and tenant ID.
- [ ] In-app notification toast/snackbar confirms receipt of the request to the guest.
- [ ] Component and integration tests verify modal display, submission interaction, and feedback rendering.
