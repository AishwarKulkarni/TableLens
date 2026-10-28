---
id: T006
title: "Full Supabase schema spec — SQL migrations + RLS"
type: task
status: done
assigned: -
blocked-by: [T002]
blocks: []
---

## Question

Produce the complete, ready-to-run SQL for the TableLens v1 database, based on the data model decisions made in T002.

This ticket produces:

1. **Migration SQL file** (`supabase/migrations/0001_initial_schema.sql`): `CREATE TABLE` statements for all tables with correct types, constraints, and foreign keys.

2. **RLS policies SQL** (`supabase/migrations/0002_rls_policies.sql`): Row Level Security policies for each table. Rules:
   - Anonymous users: SELECT on `venues`, `categories`, `dishes` (filtered by venue), INSERT on `orders` and `line_items`
   - Authenticated Venue Owners: full CRUD on their own venue's data (venue_id = their profile's venue_id)
   - No user can read another venue's orders

3. **Storage bucket config**: Bucket name, public/private setting, file size limit, allowed MIME types (`.glb`, `image/*`).

4. **Seed data** (`supabase/seed.sql`): One demo Venue ("Demo Kitchen", slug: `demo-kitchen`) with 2 Categories and 4 Dishes (no GLB, just placeholder data) for local development.

Output: actual SQL files committed to the repo under `supabase/`.

---

## ✅ Implementation Summary

All SQL migrations, policies, storage configurations, and seed scripts were implemented and verified:

1. **Initial Schema** (`supabase/migrations/0001_initial_schema.sql`):
   - Created tables: `venues`, `profiles`, `categories`, `dishes`, `tables`, `orders`, `line_items`.
   - Constraints & checks: UUID primary keys (`gen_random_uuid()`), lowercase kebab-case slug regex validation on `venues(slug)`, unique composite `(venue_id, table_number)` on `tables`, non-negative price constraints in paise, and positive quantity constraints.
   - Denormalization: `venue_id` denormalized onto `dishes` and `orders` for zero-join RLS; `table_number` denormalized onto `orders` for instantaneous kitchen rendering without table lookup joins.
   - Auto-profile trigger: `handle_new_user()` function and `on_auth_user_created` trigger on `auth.users` automatically inserting rows into `public.profiles`.
   - Supabase Realtime: `ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;` and `ALTER TABLE public.orders REPLICA IDENTITY FULL;`.

2. **Row Level Security (RLS)** (`supabase/migrations/0002_rls_policies.sql`):
   - RLS enabled across all 7 tables.
   - Helper function `public.current_user_venue_id()` with `STABLE` caching and `SECURITY DEFINER` for fast, recursive-safe RLS checks.
   - Anonymous / public users: Can only `SELECT` active (non-soft-deleted) `venues`, `categories`, `dishes`, and `tables`. Can `INSERT` into `orders` and `line_items`.
   - Authenticated Venue Owners: Full CRUD on their own venue's rows (`venue_id = current_user_venue_id()`).
   - Tenant Isolation: Strictly no cross-tenant read or write access on `orders` or `line_items`.
   - Secure customer rescan RPC: `public.get_order_by_id(UUID)` with `SECURITY DEFINER` returning order summary and itemized line items exclusively when the exact unguessable UUID is known, preventing table scanning.

3. **Storage Buckets & Policies** (`supabase/migrations/0003_storage.sql` and `supabase/config.toml`):
   - `dish-models`: Public bucket, 10 MB limit, mime types: `model/gltf-binary`, `model/vnd.usdz+zip`, `application/octet-stream`.
   - `dish-photos`: Public bucket, 5 MB limit, mime types: `image/jpeg`, `image/png`, `image/webp`.
   - Storage RLS: Public read via CDN URLs; authenticated venue owners can only INSERT/UPDATE/DELETE objects in their own folder `{venue_id}/*` verified via `storage.foldername(name)[1]`.

4. **Local Development Seed Data** (`supabase/seed.sql`):
   - Demo owner account: `owner@demokitchen.com` / `password123`.
   - Demo venue: "Demo Kitchen" (`demo-kitchen`).
   - 3 tables (1, 2, 3).
   - 2 categories ("Starters", "Mains").
   - 4 dishes with realistic prices (in paise) and descriptions.
   - Sample pending order for Table 1 with itemized line items.

5. **Automated Verification** (`test/schema_validation_test.js`):
   - 48 automated test assertions verifying file existence, syntax/parens balance, table schema, columns, constraints, triggers, realtime setup, RLS policies, storage policies, and seed data.
