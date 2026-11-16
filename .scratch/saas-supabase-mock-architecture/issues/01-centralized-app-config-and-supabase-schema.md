# 01: Centralized App Configuration & Supabase Multi-Tenant Schema

**What to build:** A centralized configuration system that controls whether TableLens runs against mock data fixtures or a live Supabase project, alongside a production-ready, exportable Supabase PostgreSQL schema with Row Level Security (RLS) policies scoped by tenant and guest session.

**Blocked by:** None (can start immediately)

**Status:** done

- [x] `AppConfig` provides a single compile-time/runtime `useMockData` toggle (defaulting to `true`), Supabase credentials placeholders (`supabaseUrl`, `supabaseAnonKey`), and a default fallback tenant identifier (`kitchen-14`).
- [x] An exportable `docs/supabase/schema.sql` file defines all relational tables (`tenants`, `categories`, `menu_items`, `orders`, `order_items`, `service_requests`) with foreign keys, indexes, and constraints.
- [x] Row Level Security (RLS) policies in `schema.sql` allow public read access for active tenant menus and restrict guest order reads/writes to matching anonymous `auth.uid()`.
- [x] Unit tests verify that `AppConfig` correctly reads defaults and environment settings.
