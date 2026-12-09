# 03: Collaborative Table-Scoped Ordering & Realtime Progress

**What to build:** Allow guests at a dining table to assemble a cart, add special preparation instructions, and place an order that persists directly to Supabase (`orders` and `order_items`). Multiple dining companions scanning the same table QR code (e.g. Table 4) share the live order view and can dispatch subsequent rounds of dishes. As the kitchen progresses orders (`dispatched` ➔ `in_preparation` ➔ `served`), all devices at the table receive real-time updates via Supabase Realtime websockets. Orders filter out settled (`status = 'paid'`) orders from past dining parties.

**Blocked by:** 02: Pure Supabase Menu Browsing with Table-First URL Resolution

**Status:** done

- [x] Implement `SupabaseOrderRemoteDataSource` with live PostgREST operations to place orders and fetch table order history
- [x] Implement `watchOrders` stream subscription using Supabase Realtime Postgres Changes channel
- [x] Scope order queries and subscriptions to `(tenant_id, table_number)` filtering out settled orders (`status != 'paid'`) within the active dining window
- [x] Implement production `SupabaseOrderRepository` adhering to `OrderRepository` contract
- [x] Connect `OrderCubit` to listen to the Realtime order stream and update the Order Summary modal reactively
- [x] Delete `lib/data/datasources/mock_order_remote_data_source.dart` and remove `MockOrderRepository`
- [x] Verify cart submission, round incrementation, and real-time status progression with unit and widget tests
