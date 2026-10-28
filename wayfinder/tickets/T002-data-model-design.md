---
id: T002
title: "Data model design — Supabase schema"
type: grilling
status: done
assigned: -
blocked-by: []
blocks: [T006, T007, T009]
---

## Question

What is the complete Supabase (Postgres) schema for TableLens v1?

---

## ✅ Decisions

### Schema

#### `venues`
```sql
CREATE TABLE public.venues (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug          TEXT NOT NULL UNIQUE,
  name          TEXT NOT NULL,
  owner_user_id UUID NOT NULL REFERENCES auth.users(id),
  currency      TEXT NOT NULL DEFAULT 'INR',
  theme         JSONB DEFAULT NULL,        -- placeholder, unused in v1
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at    TIMESTAMPTZ DEFAULT NULL  -- soft delete; hard delete via SQL only (operator)
);
CREATE INDEX idx_venues_owner ON public.venues(owner_user_id);
```

#### `profiles`
```sql
CREATE TABLE public.profiles (
  id         UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  venue_id   UUID REFERENCES public.venues(id) ON DELETE SET NULL, -- nullable until onboarding
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Auto-created by DB trigger on auth.users INSERT:
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  INSERT INTO public.profiles (id) VALUES (NEW.id);
  RETURN NEW;
END;
$$;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
```
> `venue_id` is NULL at signup; set during the onboarding flow (separate ticket).

#### `categories`
```sql
CREATE TABLE public.categories (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id   UUID NOT NULL REFERENCES public.venues(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_categories_venue ON public.categories(venue_id);
```

#### `dishes`
```sql
CREATE TABLE public.dishes (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id  UUID NOT NULL REFERENCES public.categories(id) ON DELETE CASCADE,
  venue_id     UUID NOT NULL REFERENCES public.venues(id) ON DELETE CASCADE, -- denormalized for RLS
  name         TEXT NOT NULL,
  description  TEXT,
  price        INTEGER NOT NULL,  -- smallest currency unit (e.g. paise); divide by 100 for display
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  model_path   TEXT,              -- storage path in dish-models bucket: {venue_id}/{dish_id}.glb
  photo_path   TEXT,              -- storage path in dish-photos bucket: {venue_id}/{dish_id}.jpg
  sort_order   INTEGER NOT NULL DEFAULT 0,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_dishes_category ON public.dishes(category_id);
CREATE INDEX idx_dishes_venue    ON public.dishes(venue_id);
```
> `venue_id` must match `categories.venue_id` — enforced by application layer on INSERT/UPDATE.
> `model_path` / `photo_path` store the storage path only; reconstruct full URL at read time via `supabase.storage.from('dish-models').getPublicUrl(path)`.

#### `tables`
```sql
CREATE TABLE public.tables (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id     UUID NOT NULL REFERENCES public.venues(id) ON DELETE CASCADE,
  table_number INTEGER NOT NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (venue_id, table_number)
);
CREATE INDEX idx_tables_venue ON public.tables(venue_id);
```
> No `label` column in v1. Kitchen Dashboard shows "Table {table_number}".

#### `orders`
```sql
CREATE TABLE public.orders (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id     UUID NOT NULL REFERENCES public.venues(id) ON DELETE CASCADE, -- denormalized for RLS
  table_id     UUID NOT NULL REFERENCES public.tables(id) ON DELETE RESTRICT,
  status       TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'done')),
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  completed_at TIMESTAMPTZ DEFAULT NULL
);
CREATE INDEX idx_orders_venue_status ON public.orders(venue_id, status);
```

#### `line_items`
```sql
CREATE TABLE public.line_items (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id            UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  dish_id             UUID REFERENCES public.dishes(id) ON DELETE SET NULL, -- nullable if dish deleted
  dish_name_snapshot  TEXT NOT NULL,    -- frozen at submit time
  dish_price_snapshot INTEGER NOT NULL, -- frozen at submit time (smallest unit)
  quantity            INTEGER NOT NULL DEFAULT 1,
  special_request     TEXT DEFAULT NULL,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_line_items_order ON public.line_items(order_id);
```

---

### Storage Buckets

| Bucket | Visibility | Path pattern |
|---|---|---|
| `dish-models` | Public | `{venue_id}/{dish_id}.glb` |
| `dish-photos` | Public | `{venue_id}/{dish_id}.jpg` |

Supabase Storage upload: `cacheControl: '31536000'` (1 year).
URL reconstruction: `supabase.storage.from('dish-models').getPublicUrl(model_path)`.

---

### RLS Policies

#### `venues`
```sql
ALTER TABLE public.venues ENABLE ROW LEVEL SECURITY;

-- Anyone can read active venues (for subdomain routing)
CREATE POLICY "venues_public_select" ON public.venues
  FOR SELECT USING (deleted_at IS NULL);

-- Owner can manage their venue
CREATE POLICY "venues_owner_all" ON public.venues
  FOR ALL USING (owner_user_id = auth.uid());
```

#### `profiles`
```sql
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "profiles_owner" ON public.profiles
  FOR ALL USING (id = auth.uid());
```

#### `categories`, `dishes`, `tables`
```sql
-- Public SELECT (menus are public-facing)
CREATE POLICY "{table}_public_select" ON public.{table}
  FOR SELECT USING (true);

-- Owner CRUD (via profiles.venue_id)
CREATE POLICY "{table}_owner_all" ON public.{table}
  FOR ALL USING (
    venue_id = (SELECT venue_id FROM public.profiles WHERE id = auth.uid())
  );
```

#### `orders`
```sql
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

-- Anonymous can INSERT (customer submits order)
CREATE POLICY "orders_anon_insert" ON public.orders
  FOR INSERT WITH CHECK (true);

-- Anyone can SELECT by UUID (UUID is the access token; unguessable)
CREATE POLICY "orders_public_select" ON public.orders
  FOR SELECT USING (true);

-- Owner can manage all orders for their venue
CREATE POLICY "orders_owner_all" ON public.orders
  FOR ALL USING (
    venue_id = (SELECT venue_id FROM public.profiles WHERE id = auth.uid())
  );
```

#### `line_items`
```sql
ALTER TABLE public.line_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "line_items_anon_insert" ON public.line_items
  FOR INSERT WITH CHECK (true);

CREATE POLICY "line_items_public_select" ON public.line_items
  FOR SELECT USING (true);

CREATE POLICY "line_items_owner_all" ON public.line_items
  FOR ALL USING (
    order_id IN (
      SELECT id FROM public.orders
      WHERE venue_id = (SELECT venue_id FROM public.profiles WHERE id = auth.uid())
    )
  );
```

---

### Venue Soft Delete

- `venues.deleted_at` set to `NOW()` = soft delete. App filters `WHERE deleted_at IS NULL`.
- Hard cascade delete: operator only, via Supabase SQL editor with service-role credentials.
  ```sql
  DELETE FROM public.venues WHERE id = '<venue_id>';
  -- Cascades: categories → dishes, tables → orders → line_items
  ```
- No `deleted_at` on child tables — children are effectively inaccessible once venue is soft-deleted.

---

### Client-side Order Persistence

After a customer submits an order:
1. INSERT returns `order_id` (UUID).
2. App stores `order_id` in `localStorage` keyed by `{venue_id}_{table_number}`.
3. On QR rescan (same device/browser): app reads localStorage, fetches order by `id`, shows static "Order received" screen with line items.
4. No Supabase Realtime on the customer side — order data displayed from memory / re-fetch by UUID.

---

### Auth

- Venue Owners: **email + password** via Supabase Auth (v1).
- Phone OTP deferred to v2.
- `profiles` row auto-created by DB trigger on `auth.users` INSERT.
- `profiles.venue_id` is NULL at signup; set during onboarding (see onboarding ticket).

---

### Key Conventions

| Convention | Decision |
|---|---|
| Primary keys | UUID (`gen_random_uuid()`) everywhere |
| Price storage | INTEGER — smallest currency unit (paise / cents) |
| Asset storage | Path only in DB; reconstruct URL at read time |
| `sort_order` | Integer with gaps (10, 20, 30…) |
| Theme | JSONB placeholder, always NULL in v1 |
| Venue auth | `owner_user_id` on `venues` + `venue_id` on `profiles` |

---

## 🚩 Flagged for new ticket

- **Venue onboarding flow**: How/when the `venues` row is created after signup and `profiles.venue_id` is set. (T010 or similar)
