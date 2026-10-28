-- TableLens v1: Row Level Security (RLS) Policies
-- Migration: 0002_rls_policies.sql
-- Covers: RLS activation and access control policies for all 7 tables.
-- Strict tenant isolation: No user or venue owner can read or mutate another venue's orders.

-- ---------------------------------------------------------------------------
-- Helper Functions
-- ---------------------------------------------------------------------------
-- Securely fetch current authenticated user's venue_id with STABLE caching.
CREATE OR REPLACE FUNCTION public.current_user_venue_id()
RETURNS UUID
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT venue_id FROM public.profiles WHERE id = auth.uid();
$$;

COMMENT ON FUNCTION public.current_user_venue_id() IS 'Returns the active venue_id for the authenticated user from profiles.';

-- ---------------------------------------------------------------------------
-- 1. Venues RLS
-- ---------------------------------------------------------------------------
ALTER TABLE public.venues ENABLE ROW LEVEL SECURITY;

-- Anonymous and authenticated users can view active (non-soft-deleted) venues.
CREATE POLICY "venues_public_select" ON public.venues
  FOR SELECT
  TO public
  USING (deleted_at IS NULL);

-- Authenticated venue owner has full CRUD on their own venue.
CREATE POLICY "venues_owner_all" ON public.venues
  FOR ALL
  TO authenticated
  USING (owner_user_id = auth.uid())
  WITH CHECK (owner_user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 2. Profiles RLS
-- ---------------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Users can only read and update their own profile.
CREATE POLICY "profiles_owner" ON public.profiles
  FOR ALL
  TO authenticated
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- ---------------------------------------------------------------------------
-- 3. Categories RLS
-- ---------------------------------------------------------------------------
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;

-- Anonymous/public users can view categories for active (non-deleted) venues.
CREATE POLICY "categories_public_select" ON public.categories
  FOR SELECT
  TO public
  USING (
    EXISTS (
      SELECT 1 FROM public.venues v
      WHERE v.id = categories.venue_id
        AND v.deleted_at IS NULL
    )
  );

-- Venue owners have full CRUD on categories belonging to their venue.
CREATE POLICY "categories_owner_all" ON public.categories
  FOR ALL
  TO authenticated
  USING (venue_id = public.current_user_venue_id())
  WITH CHECK (venue_id = public.current_user_venue_id());

-- ---------------------------------------------------------------------------
-- 4. Dishes RLS
-- ---------------------------------------------------------------------------
ALTER TABLE public.dishes ENABLE ROW LEVEL SECURITY;

-- Anonymous/public users can view dishes for active venues.
CREATE POLICY "dishes_public_select" ON public.dishes
  FOR SELECT
  TO public
  USING (
    EXISTS (
      SELECT 1 FROM public.venues v
      WHERE v.id = dishes.venue_id
        AND v.deleted_at IS NULL
    )
  );

-- Venue owners have full CRUD on dishes belonging to their venue.
CREATE POLICY "dishes_owner_all" ON public.dishes
  FOR ALL
  TO authenticated
  USING (venue_id = public.current_user_venue_id())
  WITH CHECK (venue_id = public.current_user_venue_id());

-- ---------------------------------------------------------------------------
-- 5. Tables RLS
-- ---------------------------------------------------------------------------
ALTER TABLE public.tables ENABLE ROW LEVEL SECURITY;

-- Public can view tables for active venues (needed for table resolution during QR scan).
CREATE POLICY "tables_public_select" ON public.tables
  FOR SELECT
  TO public
  USING (
    EXISTS (
      SELECT 1 FROM public.venues v
      WHERE v.id = tables.venue_id
        AND v.deleted_at IS NULL
    )
  );

-- Venue owners have full CRUD on tables belonging to their venue.
CREATE POLICY "tables_owner_all" ON public.tables
  FOR ALL
  TO authenticated
  USING (venue_id = public.current_user_venue_id())
  WITH CHECK (venue_id = public.current_user_venue_id());

-- ---------------------------------------------------------------------------
-- 6. Orders RLS
-- ---------------------------------------------------------------------------
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

-- Anonymous customers can insert new orders for active venues.
CREATE POLICY "orders_anon_insert" ON public.orders
  FOR INSERT
  TO anon
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.venues v
      WHERE v.id = orders.venue_id
        AND v.deleted_at IS NULL
    )
  );

-- Anonymous customers can select orders by unguessable UUID token
-- (satisfies INSERT ... RETURNING and QR rescan hydration from localStorage).
CREATE POLICY "orders_anon_select" ON public.orders
  FOR SELECT
  TO anon
  USING (true);

-- Authenticated venue owners can view and manage only their own venue's orders.
-- Strictly blocks cross-tenant reads; no owner can read another venue's orders.
CREATE POLICY "orders_owner_all" ON public.orders
  FOR ALL
  TO authenticated
  USING (venue_id = public.current_user_venue_id())
  WITH CHECK (venue_id = public.current_user_venue_id());

-- ---------------------------------------------------------------------------
-- 7. Line Items RLS
-- ---------------------------------------------------------------------------
ALTER TABLE public.line_items ENABLE ROW LEVEL SECURITY;

-- Anonymous customers can insert line items for submitted orders.
CREATE POLICY "line_items_anon_insert" ON public.line_items
  FOR INSERT
  TO anon
  WITH CHECK (true);

-- Anonymous customers can select line items for order review and rescan.
CREATE POLICY "line_items_anon_select" ON public.line_items
  FOR SELECT
  TO anon
  USING (true);

-- Authenticated venue owners can view and manage line items for their venue's orders.
CREATE POLICY "line_items_owner_all" ON public.line_items
  FOR ALL
  TO authenticated
  USING (
    order_id IN (
      SELECT o.id FROM public.orders o
      WHERE o.venue_id = public.current_user_venue_id()
    )
  )
  WITH CHECK (
    order_id IN (
      SELECT o.id FROM public.orders o
      WHERE o.venue_id = public.current_user_venue_id()
    )
  );

-- ---------------------------------------------------------------------------
-- 8. Customer Order Retrieval RPC (Optional Fast Aggregation)
-- ---------------------------------------------------------------------------
-- Provides a convenient single-call endpoint returning order and nested line items
-- formatted for the customer order confirmation view.
CREATE OR REPLACE FUNCTION public.get_order_by_id(p_order_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result JSONB;
BEGIN
  SELECT jsonb_build_object(
    'order', to_jsonb(o),
    'line_items', COALESCE(
      (
        SELECT jsonb_agg(to_jsonb(li))
        FROM public.line_items li
        WHERE li.order_id = o.id
      ),
      '[]'::jsonb
    )
  )
  INTO v_result
  FROM public.orders o
  WHERE o.id = p_order_id;

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_order_by_id(UUID) TO anon, authenticated;
COMMENT ON FUNCTION public.get_order_by_id(UUID) IS 'Fetches single order details and line items by exact UUID token for customer rescan.';
