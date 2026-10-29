-- TableLens v1: Development Seed Data
-- File: supabase/seed.sql
-- Provides: Demo Venue ("Demo Kitchen", slug: demo-kitchen),
-- 1 demo owner account, 3 tables, 2 categories, 4 dishes, and 1 sample pending order.

-- ---------------------------------------------------------------------------
-- 1. Demo Owner Account in auth.users
-- ---------------------------------------------------------------------------
-- Email: owner@demokitchen.com
-- Password: password123
INSERT INTO auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  confirmation_token,
  recovery_token,
  email_change_token_new,
  email_change,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at
)
VALUES (
  '00000000-0000-0000-0000-000000000000',
  'a0000000-0000-0000-0000-000000000001',
  'authenticated',
  'authenticated',
  'owner@demokitchen.com',
  crypt('password123', gen_salt('bf')),
  NOW(),
  '',
  '',
  '',
  '',
  '{"provider":"email","providers":["email"]}',
  '{"full_name":"Demo Owner"}',
  NOW(),
  NOW()
)
ON CONFLICT (id) DO UPDATE SET
  email = EXCLUDED.email,
  encrypted_password = EXCLUDED.encrypted_password,
  confirmation_token = '',
  recovery_token = '',
  email_change_token_new = '',
  email_change = '';

INSERT INTO auth.identities (
  id,
  user_id,
  identity_data,
  provider,
  provider_id,
  last_sign_in_at,
  created_at,
  updated_at
)
VALUES (
  'a0000000-0000-0000-0000-000000000001',
  'a0000000-0000-0000-0000-000000000001',
  '{"sub":"a0000000-0000-0000-0000-000000000001","email":"owner@demokitchen.com"}'::jsonb,
  'email',
  'owner@demokitchen.com',
  NOW(),
  NOW(),
  NOW()
)
ON CONFLICT (provider, provider_id) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 2. Demo Venue
-- ---------------------------------------------------------------------------
INSERT INTO public.venues (
  id,
  slug,
  name,
  owner_user_id,
  currency,
  created_at
)
VALUES (
  'b0000000-0000-0000-0000-000000000001',
  'demo-kitchen',
  'Demo Kitchen',
  'a0000000-0000-0000-0000-000000000001',
  'INR',
  NOW()
)
ON CONFLICT (id) DO UPDATE SET
  slug = EXCLUDED.slug,
  name = EXCLUDED.name,
  owner_user_id = EXCLUDED.owner_user_id;

-- Ensure profile exists and is linked to Demo Kitchen venue
INSERT INTO public.profiles (id, venue_id, created_at)
VALUES (
  'a0000000-0000-0000-0000-000000000001',
  'b0000000-0000-0000-0000-000000000001',
  NOW()
)
ON CONFLICT (id) DO UPDATE SET
  venue_id = EXCLUDED.venue_id;

-- ---------------------------------------------------------------------------
-- 3. Demo Tables
-- ---------------------------------------------------------------------------
INSERT INTO public.tables (id, venue_id, table_number, created_at)
VALUES
  ('c0000000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001', 1, NOW()),
  ('c0000000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000001', 2, NOW()),
  ('c0000000-0000-0000-0000-000000000003', 'b0000000-0000-0000-0000-000000000001', 3, NOW())
ON CONFLICT (venue_id, table_number) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 4. Demo Categories (Starters & Mains)
-- ---------------------------------------------------------------------------
INSERT INTO public.categories (id, venue_id, name, sort_order, created_at)
VALUES
  (
    'd0000000-0000-0000-0000-000000000001',
    'b0000000-0000-0000-0000-000000000001',
    'Starters',
    10,
    NOW()
  ),
  (
    'd0000000-0000-0000-0000-000000000002',
    'b0000000-0000-0000-0000-000000000001',
    'Mains',
    20,
    NOW()
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  sort_order = EXCLUDED.sort_order;

-- ---------------------------------------------------------------------------
-- 5. Demo Dishes (4 items, prices in paise: ₹280, ₹340, ₹480, ₹650)
-- ---------------------------------------------------------------------------
INSERT INTO public.dishes (
  id,
  category_id,
  venue_id,
  name,
  description,
  price,
  is_available,
  model_path,
  usdz_path,
  photo_path,
  sort_order,
  created_at
)
VALUES
  (
    'e0000000-0000-0000-0000-000000000001',
    'd0000000-0000-0000-0000-000000000001',
    'b0000000-0000-0000-0000-000000000001',
    'Truffle Mushroom Bruschetta',
    'Crisp rustic sourdough toasted with garlic butter, topped with sautéed wild mushrooms, thyme, and white truffle oil drizzle.',
    28000, -- ₹280.00
    TRUE,
    NULL,
    NULL,
    NULL,
    10,
    NOW()
  ),
  (
    'e0000000-0000-0000-0000-000000000002',
    'd0000000-0000-0000-0000-000000000001',
    'b0000000-0000-0000-0000-000000000001',
    'Crispy Calamari Rings',
    'Tender Monterey squid rings tossed in seasoned flour, lightly fried crisp, served with charred lemon and smoked paprika aioli.',
    34000, -- ₹340.00
    TRUE,
    NULL,
    NULL,
    NULL,
    20,
    NOW()
  ),
  (
    'e0000000-0000-0000-0000-000000000003',
    'd0000000-0000-0000-0000-000000000002',
    'b0000000-0000-0000-0000-000000000001',
    'Wood-Fired Margherita Pizza',
    'Fermented sourdough crust, San Marzano tomato sauce, fresh buffalo mozzarella, fragrant sweet basil, and extra virgin olive oil.',
    48000, -- ₹480.00
    TRUE,
    NULL,
    NULL,
    NULL,
    10,
    NOW()
  ),
  (
    'e0000000-0000-0000-0000-000000000004',
    'd0000000-0000-0000-0000-000000000002',
    'b0000000-0000-0000-0000-000000000001',
    'Pan-Seared Salmon Fillet',
    'Wild Alaskan salmon fillet with crispy skin, served atop lemon-parmesan risotto, grilled asparagus spears, and dill butter.',
    65000, -- ₹650.00
    TRUE,
    NULL,
    NULL,
    NULL,
    20,
    NOW()
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  price = EXCLUDED.price,
  is_available = EXCLUDED.is_available,
  sort_order = EXCLUDED.sort_order;

-- ---------------------------------------------------------------------------
-- 6. Sample Pending Order & Line Items (for Kitchen Dashboard preview)
-- ---------------------------------------------------------------------------
INSERT INTO public.orders (
  id,
  venue_id,
  table_id,
  table_number,
  status,
  submitted_at,
  completed_at
)
VALUES (
  'f0000000-0000-0000-0000-000000000001',
  'b0000000-0000-0000-0000-000000000001',
  'c0000000-0000-0000-0000-000000000001',
  1,
  'pending',
  NOW() - INTERVAL '3 minutes',
  NULL
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.line_items (
  id,
  order_id,
  dish_id,
  dish_name_snapshot,
  dish_price_snapshot,
  quantity,
  special_request,
  created_at
)
VALUES
  (
    'f1000000-0000-0000-0000-000000000001',
    'f0000000-0000-0000-0000-000000000001',
    'e0000000-0000-0000-0000-000000000001',
    'Truffle Mushroom Bruschetta',
    28000,
    1,
    'Extra crispy sourdough bread please',
    NOW() - INTERVAL '3 minutes'
  ),
  (
    'f1000000-0000-0000-0000-000000000002',
    'f0000000-0000-0000-0000-000000000001',
    'e0000000-0000-0000-0000-000000000003',
    'Wood-Fired Margherita Pizza',
    48000,
    2,
    NULL,
    NOW() - INTERVAL '3 minutes'
  )
ON CONFLICT (id) DO NOTHING;

