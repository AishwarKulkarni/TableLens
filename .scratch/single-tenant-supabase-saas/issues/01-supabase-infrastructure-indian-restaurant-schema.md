# 01: Supabase Infrastructure, Indian Restaurant Seed Schema & Client Config

**What to build:** Establish the foundational Supabase database configuration and client dependency for the live SaaS platform. This provides a self-contained SQL setup script containing the relational tables (`tenants`, `categories`, `menu_items`, `orders`, `order_items`, `service_requests`), performance indexes, RLS policies for anonymous table ordering, and complete seed data for the single Indian restaurant tenant "Saffron & Spice" in Bengaluru with INR (₹) currency. Adds `supabase_flutter` to the Flutter app and configures `AppConfig` to manage connection parameters.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] Add `supabase_flutter` dependency to `pubspec.yaml`
- [x] Create `supabase/schema.sql` defining relational tables with foreign keys and cascading delete constraints
- [x] Configure PostgreSQL RLS policies allowing public reads for menus and table-scoped access for orders using anonymous authentication
- [x] Enable Supabase Realtime publication on `orders` and `service_requests` tables
- [x] Seed single tenant record for "Saffron & Spice - Indian Kitchen & Tandoor" (`saffron-spice`) with INR (₹) currency and Bengaluru location
- [x] Seed 7 Indian menu categories (Chef's Special, Starters & Chaat, Tandoor & Kebabs, Curries & Main Course, Biryani & Rice, Artisanal Breads, Desserts & Beverages)
- [x] Seed authentic Indian dishes with dietary tags (Veg, Non-Veg, Vegan), ratings, descriptions, prices, and high-resolution Unsplash food imagery
- [x] Update `AppConfig` to expose `supabaseUrl`, `supabaseAnonKey`, and default tenant ID (`saffron-spice`) without mock fallback flags
