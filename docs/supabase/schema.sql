-- ==============================================================================
-- TableLens Multi-Tenant SaaS Schema for Supabase
-- Supports multi-restaurant dynamic tenants, menus, orders, and service requests
-- with PostgreSQL Row Level Security (RLS)
-- ==============================================================================

-- 1. Enable UUID Extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 2. Tenants Table
CREATE TABLE IF NOT EXISTS tenants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  location TEXT,
  logo_url TEXT,
  hero_image_url TEXT,
  currency_code TEXT NOT NULL DEFAULT 'USD',
  currency_decimals INT NOT NULL DEFAULT 2,
  is_verified BOOLEAN NOT NULL DEFAULT true,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. Menu Categories Table
CREATE TABLE IF NOT EXISTS categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 4. Menu Items Table
CREATE TABLE IF NOT EXISTS menu_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  category_id UUID REFERENCES categories(id) ON DELETE SET NULL,
  name TEXT NOT NULL,
  description TEXT,
  price NUMERIC(10, 3) NOT NULL,
  image_url TEXT,
  dietary_tags TEXT[] NOT NULL DEFAULT '{}',
  rating NUMERIC(2, 1) NOT NULL DEFAULT 5.0,
  is_available BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 5. Table Orders Table
CREATE TABLE IF NOT EXISTS orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  table_number TEXT NOT NULL,
  guest_uid UUID DEFAULT auth.uid(),
  status TEXT NOT NULL DEFAULT 'dispatched', -- dispatched, inPreparation, served, cancelled
  total_amount NUMERIC(10, 3) NOT NULL,
  round_number INT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 6. Order Items (Normalized Line Items) Table
CREATE TABLE IF NOT EXISTS order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  menu_item_id UUID REFERENCES menu_items(id) ON DELETE SET NULL,
  item_name TEXT NOT NULL,
  unit_price NUMERIC(10, 3) NOT NULL,
  quantity INT NOT NULL DEFAULT 1,
  special_instructions TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 7. Service Requests Table
CREATE TABLE IF NOT EXISTS service_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  table_number TEXT NOT NULL,
  guest_uid UUID DEFAULT auth.uid(),
  type TEXT NOT NULL, -- callWaiter, requestCheck
  status TEXT NOT NULL DEFAULT 'pending', -- pending, acknowledged, completed
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ==============================================================================
-- Indexes for High Performance Querying
-- ==============================================================================
CREATE INDEX IF NOT EXISTS idx_tenants_slug ON tenants(slug);
CREATE INDEX IF NOT EXISTS idx_categories_tenant ON categories(tenant_id);
CREATE INDEX IF NOT EXISTS idx_menu_items_tenant ON menu_items(tenant_id);
CREATE INDEX IF NOT EXISTS idx_menu_items_category ON menu_items(category_id);
CREATE INDEX IF NOT EXISTS idx_orders_tenant_table ON orders(tenant_id, table_number);
CREATE INDEX IF NOT EXISTS idx_order_items_order ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_service_requests_tenant_table ON service_requests(tenant_id, table_number);

-- ==============================================================================
-- Row Level Security (RLS) Policies
-- ==============================================================================
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE menu_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE service_requests ENABLE ROW LEVEL SECURITY;

-- Tenants: Public read of active tenants
CREATE POLICY "Public tenants are viewable by anyone" ON tenants
  FOR SELECT USING (is_active = true);

-- Categories: Public read
CREATE POLICY "Categories are viewable by anyone" ON categories
  FOR SELECT USING (true);

-- Menu Items: Public read of available dishes
CREATE POLICY "Menu items are viewable by anyone" ON menu_items
  FOR SELECT USING (is_available = true);

-- Orders: Guests can insert and view their table's orders
CREATE POLICY "Guests can create orders" ON orders
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Guests can view their table orders" ON orders
  FOR SELECT USING (guest_uid = auth.uid() OR auth.uid() IS NULL);

-- Order Items: Viewable if parent order belongs to guest
CREATE POLICY "Guests can insert order items" ON order_items
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM orders WHERE orders.id = order_items.order_id)
  );

CREATE POLICY "Guests can view order items" ON order_items
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM orders
      WHERE orders.id = order_items.order_id
        AND (orders.guest_uid = auth.uid() OR auth.uid() IS NULL)
    )
  );

-- Service Requests: Guests can create and view their requests
CREATE POLICY "Guests can create service requests" ON service_requests
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Guests can view their service requests" ON service_requests
  FOR SELECT USING (guest_uid = auth.uid() OR auth.uid() IS NULL);
