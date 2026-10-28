---
id: T006
title: "Full Supabase schema spec — SQL migrations + RLS"
type: task
status: open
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
