# 04: Live Realtime Service Requests & Bill Settlements

**What to build:** Allow dining guests to dispatch digital service requests (Call Waiter for water refills, extra cutlery, general assistance, or request the bill) directly to Supabase's `service_requests` table. The app displays immediate confirmation banners on the table UI and listens for waitstaff acknowledgment in real-time, with graceful feedback if network requests fail.

**Blocked by:** 03: Collaborative Table-Scoped Ordering & Realtime Progress

**Status:** done

- [x] Implement `sendServiceRequest` in `SupabaseOrderRemoteDataSource` inserting typed service requests into Supabase
- [x] Implement real-time listener for service request status updates via Supabase Realtime channel
- [x] Connect `ServiceRequestModalOrganism` and `OrderCubit` to dispatch requests and surface live status toasts/banners
- [x] Support requesting the bill/check as a specialized service request signaling table readiness for checkout
- [x] Verify service request creation, cancellation, and error states with unit and widget tests
