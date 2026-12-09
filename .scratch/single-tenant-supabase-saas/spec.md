# Single-Tenant Indian Restaurant SaaS on Supabase with Collaborative Ordering

Status: done

## Overview

TableLens is transitioning from a multi-demo mock prototype to a production-grade single-tenant SaaS dining platform running 100% on live Supabase with zero local fallback data. The launch restaurant is **"Saffron & Spice - Indian Kitchen & Tandoor"** (`saffron-spice`) located in Indiranagar, Bengaluru, India, priced in Indian Rupees (INR / ₹).

## Key Architecture & Domain Decisions

1. **Multi-Tenant Schema Foundation with Single Active Tenant**:
   - The PostgreSQL schema preserves `tenant_id` columns and Row Level Security (RLS) policies for clean SaaS scaling, but the database and application are provisioned with a single primary Indian restaurant tenant.
   - All secondary mock fixtures (`sakura-bistro`, `kitchen-14`) and multi-demo switcher logic are completely removed.

2. **Zero Fallback / Pure Live Backend**:
   - All mock fixtures, mock data sources, and `USE_MOCK_DATA` fallback switches in `lib/` are permanently deleted.
   - Production repositories connect directly to Supabase PostgREST and Realtime websockets. If Supabase is unreachable, the UI renders clear error and retry states rather than falling back to local mocks.

3. **Collaborative Table-Scoped Ordering**:
   - Silent anonymous authentication (`signInAnonymously()`) is executed in the background on app startup, granting each device a secure session identity without login prompts.
   - Table orders are scoped to `(tenant_id, table_number)` for active dining parties (filtering out settled `status = 'paid'` orders within a 4–6 hour dining window).
   - Multiple guests scanning the same physical table QR code (`?table=4`) share the live order view and can dispatch subsequent rounds.

4. **Realtime Websocket Synchronization**:
   - Changes to order status (`dispatched` ➔ `in_preparation` ➔ `served`) and service requests stream directly to guest devices in real-time via Supabase Realtime channels.

5. **Table-First URL Resolution**:
   - QR codes and browser URLs allow scanning with simply `?table=N` or `/table/N`, resolving automatically to the default `saffron-spice` tenant.
