-- TableLens v1: Initial Database Schema
-- Migration: 0001_initial_schema.sql
-- Covers: venues, profiles, categories, dishes, tables, orders, line_items,
-- triggers for auth profile creation, and Supabase Realtime setup.

-- ---------------------------------------------------------------------------
-- 0. Extensions
-- ---------------------------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA extensions;

-- ---------------------------------------------------------------------------
-- 1. Venues
-- ---------------------------------------------------------------------------
-- Represents a restaurant, café, or food establishment subscribing to TableLens.
-- Soft-deleted venues have deleted_at set; hard delete is operator-only via SQL.
CREATE TABLE public.venues (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug          TEXT NOT NULL UNIQUE,
  name          TEXT NOT NULL,
  owner_user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  currency      TEXT NOT NULL DEFAULT 'INR',
  theme         JSONB DEFAULT NULL, -- Placeholder for v2 theming, always NULL in v1
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at    TIMESTAMPTZ DEFAULT NULL,
  CONSTRAINT chk_venue_slug_format CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$')
);

CREATE INDEX idx_venues_owner ON public.venues(owner_user_id);
CREATE INDEX idx_venues_slug ON public.venues(slug);
CREATE INDEX idx_venues_deleted ON public.venues(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE public.venues IS 'Restaurants and food venues using TableLens SaaS.';
COMMENT ON COLUMN public.venues.slug IS 'URL-safe immutable slug for routing and subdomain resolution.';
COMMENT ON COLUMN public.venues.currency IS 'ISO 4217 currency code (default: INR).';
COMMENT ON COLUMN public.venues.deleted_at IS 'Soft-delete timestamp. NULL indicates active venue.';

-- ---------------------------------------------------------------------------
-- 2. Profiles
-- ---------------------------------------------------------------------------
-- 1:1 extension of auth.users. Automatically populated on user signup.
-- venue_id is NULL initially and set during onboarding.
CREATE TABLE public.profiles (
  id         UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  venue_id   UUID REFERENCES public.venues(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_profiles_venue ON public.profiles(venue_id);

COMMENT ON TABLE public.profiles IS 'User profile linking Supabase Auth users to their managed Venue.';

-- Auto-provision profile on auth.users INSERT
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id)
  VALUES (NEW.id)
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- ---------------------------------------------------------------------------
-- 3. Categories
-- ---------------------------------------------------------------------------
-- Named groups of dishes within a venue menu (e.g. Starters, Mains, Desserts).
CREATE TABLE public.categories (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id   UUID NOT NULL REFERENCES public.venues(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_categories_venue ON public.categories(venue_id);
CREATE INDEX idx_categories_venue_sort ON public.categories(venue_id, sort_order ASC);

COMMENT ON TABLE public.categories IS 'Menu categories for grouping dishes within a venue.';

-- ---------------------------------------------------------------------------
-- 4. Dishes
-- ---------------------------------------------------------------------------
-- Menu items. Prices are in the smallest currency unit (e.g., paise/cents).
-- venue_id is denormalized for direct RLS enforcement without joins.
CREATE TABLE public.dishes (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id  UUID NOT NULL REFERENCES public.categories(id) ON DELETE CASCADE,
  venue_id     UUID NOT NULL REFERENCES public.venues(id) ON DELETE CASCADE,
  name         TEXT NOT NULL,
  description  TEXT,
  price        INTEGER NOT NULL CHECK (price >= 0),
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  model_path   TEXT, -- Storage path in dish-models bucket: {venue_id}/{dish_id}.glb
  usdz_path    TEXT, -- Storage path in dish-models bucket: {venue_id}/{dish_id}.usdz (for iOS AR Quick Look)
  photo_path   TEXT, -- Storage path in dish-photos bucket: {venue_id}/{dish_id}.jpg
  sort_order   INTEGER NOT NULL DEFAULT 0,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_dishes_category ON public.dishes(category_id);
CREATE INDEX idx_dishes_venue ON public.dishes(venue_id);
CREATE INDEX idx_dishes_category_sort ON public.dishes(category_id, sort_order ASC);
CREATE INDEX idx_dishes_venue_available ON public.dishes(venue_id, is_available);

COMMENT ON TABLE public.dishes IS 'Dishes on a venue menu with optional 3D models (GLB/USDZ) and photos.';
COMMENT ON COLUMN public.dishes.price IS 'Price in smallest currency unit (paise/cents). Divide by 100 for display.';

-- ---------------------------------------------------------------------------
-- 5. Tables
-- ---------------------------------------------------------------------------
-- Physical dining tables at a venue. Table numbers are unique per venue.
CREATE TABLE public.tables (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id     UUID NOT NULL REFERENCES public.venues(id) ON DELETE CASCADE,
  table_number INTEGER NOT NULL CHECK (table_number > 0),
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_tables_venue_table_number UNIQUE (venue_id, table_number)
);

CREATE INDEX idx_tables_venue ON public.tables(venue_id);

COMMENT ON TABLE public.tables IS 'Physical tables mapped to QR codes within a venue.';

-- ---------------------------------------------------------------------------
-- 6. Orders
-- ---------------------------------------------------------------------------
-- Customer submitted orders from a specific table.
-- table_number is denormalized directly from tables to allow zero-lookup instant
-- rendering in Kitchen Dashboard and Realtime events (per T004 & T006 decisions).
CREATE TABLE public.orders (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  venue_id     UUID NOT NULL REFERENCES public.venues(id) ON DELETE CASCADE,
  table_id     UUID NOT NULL REFERENCES public.tables(id) ON DELETE RESTRICT,
  table_number INTEGER NOT NULL CHECK (table_number > 0),
  status       TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'done')),
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  completed_at TIMESTAMPTZ DEFAULT NULL
);

CREATE INDEX idx_orders_venue_status ON public.orders(venue_id, status);
CREATE INDEX idx_orders_venue_submitted ON public.orders(venue_id, submitted_at DESC);
CREATE INDEX idx_orders_table ON public.orders(table_id);

COMMENT ON TABLE public.orders IS 'Customer orders submitted from table QR code sessions.';
COMMENT ON COLUMN public.orders.table_number IS 'Denormalized table number for instant kitchen display without join.';

-- Enable Supabase Realtime for kitchen order stream (per T004 decision)
ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;
ALTER TABLE public.orders REPLICA IDENTITY FULL;

-- ---------------------------------------------------------------------------
-- 7. Line Items
-- ---------------------------------------------------------------------------
-- Individual dish rows in an order with frozen snapshots of name and price at submit time.
CREATE TABLE public.line_items (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id            UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  dish_id             UUID REFERENCES public.dishes(id) ON DELETE SET NULL,
  dish_name_snapshot  TEXT NOT NULL,
  dish_price_snapshot INTEGER NOT NULL CHECK (dish_price_snapshot >= 0),
  quantity            INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
  special_request     TEXT DEFAULT NULL,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_line_items_order ON public.line_items(order_id);
CREATE INDEX idx_line_items_dish ON public.line_items(dish_id);

COMMENT ON TABLE public.line_items IS 'Itemized dishes within an order, containing frozen price and name snapshots.';

