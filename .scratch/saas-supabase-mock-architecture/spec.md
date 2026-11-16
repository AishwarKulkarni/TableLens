# Multi-Tenant SaaS Architecture with Supabase Pluggability and Mock Data

Status: ready-for-agent

## Problem Statement

The TableLens prototype currently has hardcoded single-restaurant data (`kitchen-14`) embedded directly inside mock repositories and widget tree initializers. Restaurant entrepreneurs and operators need a multi-tenant SaaS dining platform that can be deployed to dozens of distinct dining clients with zero codebase duplication. 

Currently, there is no abstraction separating raw data access from domain repositories, no mechanism to switch dynamically between restaurants via QR code links, no target database schema for Supabase, and no interactive progression for orders and service requests. The user wants the prototype to become fully functional with mock data today, while structuring the architecture so that connecting it to a multi-tenant Supabase backend later requires only minimal configuration changes.

## Solution

Transform TableLens into a multi-tenant SaaS dining application with:
1. **Dynamic URL-Driven Tenant Resolution**: The application resolves the active `Tenant` and `Table Session` dynamically from URL query parameters or route paths (e.g., `?tenant=sakura-bistro&table=4`), falling back gracefully to a default demo tenant (`kitchen-14`).
2. **Pluggable DataSource Abstraction**: Domain Repositories delegate data operations to an abstract DataSource layer backed by typed Data Transfer Objects (DTOs). A single configuration toggle determines whether repositories consume in-memory mock data sources or remote Supabase data sources.
3. **Dual Mock Tenant Fixtures**: Provision two distinct mock tenants (`kitchen-14` for Middle Eastern dining in Kuwait Dinars, and `sakura-bistro` for Japanese dining in US Dollars) to immediately demonstrate and verify client switching in mock mode without any backend.
4. **Supabase-Ready Relational Schema & Silent Auth**: A shared-schema PostgreSQL design partitioned by `tenant_id` and protected by Row Level Security (RLS) using silent anonymous authentication (`signInAnonymously()`), ensuring table privacy without login friction.
5. **Reactive Order Progression & Interactive Service Requests**: Mock orders simulate kitchen progression states (Dispatched ➔ In Preparation ➔ Served) via Dart streams that directly mirror Supabase Realtime channels. A dedicated interactive service request modal allows guests to call waitstaff for specific assistance or request the bill.

## User Stories

1. As a dining guest scanning a table QR code, I want the web application to automatically identify both the restaurant (Tenant) and my physical table number, so that I land directly on the correct branded menu without manual setup.
2. As a dining guest browsing without URL parameters on localhost or direct link, I want the app to gracefully default to a complete demo restaurant, so that I never see an error or blank screen.
3. As a dining guest, I want to see the restaurant's branding, hero cover image, verified badge, and local currency formatting (e.g., KD with 3 decimals or USD with 2 decimals), so that the experience matches the physical venue.
4. As a dining guest, I want to filter culinary offerings by Menu Category tabs, so that I can quickly navigate dishes matching my dining intention.
5. As a dining guest, I want to search dishes by name and description in real-time, so that I can find specific items instantly.
6. As a dining guest, I want to view dish details including dietary tags (vegan, vegetarian, halal, gluten-free), rating, and descriptions, so that I can make informed food choices.
7. As a dining guest, I want to customize a dish with Special Instructions before adding it to my Cart, so that the kitchen prepares it according to my dietary preferences.
8. As a dining guest, I want to view my active Cart with quantity steppers and price breakdowns, so that I can review my selections before ordering.
9. As a dining guest, I want to submit my Cart as a Table Order, so that the kitchen receives our round of items immediately.
10. As a dining guest, I want placing an order to automatically clear my active Cart and increment the session round count, so that my table can order subsequent rounds of drinks or desserts later.
11. As a dining guest, I want to see real-time Order Status updates (Dispatched ➔ In Preparation ➔ Served) in the Order Summary modal, so that I know when our food is being cooked and served.
12. As a dining guest, I want to view Table Order History for our table session showing all prior rounds placed during our visit, so that everyone at the table knows what has already been ordered.
13. As a dining guest, I want to tap the Waiter icon in the bottom navigation to open an interactive service modal, so that I can call staff for specific needs like water refills or table cleaning.
14. As a dining guest, I want to request the physical check or bill through the service request modal, so that our server knows we are ready to pay without waving across the room.
15. As a dining guest, I want my active Table Session and placed orders to persist across page reloads in mobile browsers, so that accidental refreshes do not erase my active order tracking.
16. As a SaaS platform operator, I want to demonstrate multi-tenant client onboarding to a prospective restaurant client by simply changing the `tenant` URL parameter to `sakura-bistro`, so that they can see how their own branding, currency, and menu look instantly.
17. As a SaaS developer, I want all domain repositories to interact with abstract DataSources and typed DTOs, so that migrating from mock fixtures to live Supabase tables requires zero changes to UI widgets or state management cubits.
18. As a SaaS developer, I want a single configuration switch (`useMockData`) to toggle between mock data sources and Supabase data sources, so that staging and production environments can be toggled effortlessly.
19. As a SaaS database administrator, I want an exportable PostgreSQL schema with Row Level Security (RLS) policies scoped by `tenant_id`, so that multiple restaurant clients securely share a single Supabase database instance without data leakage.
20. As a SaaS security engineer, I want guest devices to establish a silent anonymous session with Supabase, so that guest orders are protected by Postgres RLS without requiring guests to fill out registration forms or enter credentials.

## Implementation Decisions

### 1. Unified Table Session Model & Multi-Tenant Routing
- The table session state is extended to encapsulate both `tenantId` (the multi-tenant SaaS organization slug) and `tableNumber`.
- The entrypoint resolution pipeline extracts `tenant` from query parameters (`?tenant=...`) and path segments (`/:tenant`), falling back to `'kitchen-14'` when absent.
- The session is persisted to device local storage, ensuring that upon subsequent browser page visits, the active tenant and table context are immediately recovered.

### 2. Layered Architecture & DataSource Decoupling
- Domain Repositories (`MenuRepository`, `OrderRepository`) are decoupled from direct data fixtures.
- Repositories depend on abstract DataSources:
  - `MenuRemoteDataSource`: fetches restaurant profiles, categories, and menu items by `tenantId`.
  - `OrderRemoteDataSource`: dispatches orders, streams order updates, and submits service requests by `tenantId` and `tableNumber`.
- Concrete implementations are split into:
  - `MockMenuRemoteDataSource` & `MockOrderRemoteDataSource`: consume multi-tenant in-memory fixtures with simulated network latency and reactive timer-driven order progression streams.
  - `SupabaseMenuRemoteDataSource` & `SupabaseOrderRemoteDataSource`: communicate with Supabase Postgres tables and Realtime channels.
- A centralized configuration module defines `useMockData` (default `true`), Supabase project URL and anon key placeholders, and default tenant settings.

### 3. Data Transfer Objects (DTOs)
- Typed DTOs bridge the boundary between external persistence (Postgres snake_case columns / JSON) and clean immutable domain entities:
  - `TenantDto` / `RestaurantProfileDto`: maps `id`, `name`, `slug`, `location`, `logo_url`, `hero_image_url`, `currency_code`, `currency_decimals`, `is_verified`.
  - `CategoryDto`: maps `id`, `tenant_id`, `name`, `sort_order`.
  - `MenuItemDto`: maps `id`, `tenant_id`, `category_id`, `name`, `description`, `price`, `image_url`, `dietary_tags`, `rating`, `is_available`.
  - `OrderDto` & `OrderItemDto`: maps order headers and normalized line items including item foreign key, name, unit price, quantity, and special instructions.
  - `ServiceRequestDto`: maps `id`, `tenant_id`, `table_number`, `type`, `status`, `created_at`.
- DTOs implement bidirectional serialization (`fromJson`, `toJson`, `toDomain`, `fromDomain`).

### 4. Dual Mock Tenant Fixtures
- Maintain the original `kitchen-14` fixture (Kuwait Diner, KWD currency, artisanal burgers, pastas, desserts).
- Add a second complete fixture `sakura-bistro` (Japanese Bistro, USD currency, ramen, sushi rolls, bento boxes, matcha desserts).
- Mock data sources look up tenant data dynamically by `tenantId`, allowing instant switching via URL.

### 5. Reactive Order State Machine & Stream Progression
- Placed orders in the mock data source emit state updates through a broadcasting `Stream<List<TableOrder>>`.
- When an order is placed in status `dispatched`:
  - After a simulated interval (e.g. 6 seconds), its status transitions to `inPreparation`.
  - After a further interval (e.g. 10 seconds), its status transitions to `served`.
- `OrderCubit` listens to this stream, ensuring UI badges and summary modals update reactively without page reloads.

### 6. Interactive Service Request UI (Atomic Design)
- Add a new organism: `ServiceRequestModalOrganism`.
- Presents structured guest action pills: "Call Waiter" (with options: Water Refill, Extra Cutlery, General Assistance) and "Request Bill".
- Dispatches actions through `OrderCubit`, displays a confirmation banner, and updates the local session service request state.
- Integrated into the bottom navigation bar and order summary modal.

### 7. Supabase Database Schema & RLS Definition
- Output an exportable SQL script establishing:
  - Tables: `tenants`, `categories`, `menu_items`, `orders`, `order_items`, `service_requests`.
  - Foreign keys with cascading constraints.
  - Indexes on `(tenant_id)` and `(tenant_id, table_number)`.
  - Row Level Security (RLS) policies allowing public read of active tenant menus and guest-scoped inserts/reads of orders matching `auth.uid()`.

```sql
-- Core Multi-Tenant Schema Shape
CREATE TABLE tenants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  location TEXT,
  logo_url TEXT,
  hero_image_url TEXT,
  currency_code TEXT NOT NULL DEFAULT 'USD',
  currency_decimals INT NOT NULL DEFAULT 2,
  is_verified BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID REFERENCES tenants(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  sort_order INT DEFAULT 0
);

CREATE TABLE menu_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID REFERENCES tenants(id) ON DELETE CASCADE,
  category_id UUID REFERENCES categories(id) ON DELETE SET NULL,
  name TEXT NOT NULL,
  description TEXT,
  price NUMERIC(10, 3) NOT NULL,
  image_url TEXT,
  dietary_tags TEXT[] DEFAULT '{}',
  rating NUMERIC(2, 1) DEFAULT 5.0,
  is_available BOOLEAN DEFAULT true
);

CREATE TABLE orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID REFERENCES tenants(id) ON DELETE CASCADE,
  table_number TEXT NOT NULL,
  guest_uid UUID DEFAULT auth.uid(),
  status TEXT NOT NULL DEFAULT 'dispatched',
  total_amount NUMERIC(10, 3) NOT NULL,
  round_number INT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  menu_item_id UUID REFERENCES menu_items(id) ON DELETE SET NULL,
  item_name TEXT NOT NULL,
  unit_price NUMERIC(10, 3) NOT NULL,
  quantity INT NOT NULL DEFAULT 1,
  special_instructions TEXT
);

CREATE TABLE service_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id UUID REFERENCES tenants(id) ON DELETE CASCADE,
  table_number TEXT NOT NULL,
  guest_uid UUID DEFAULT auth.uid(),
  type TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ DEFAULT now()
);
```

## Testing Decisions

### Seam Strategy
- **Highest Seam (Application Integration / Widget Test)**: Test `TableLensApp` with injected repository configurations to verify end-to-end multi-tenant rendering (e.g. validating that changing tenant renders Sakura Bistro vs Kitchen 14), cart accumulation, and order submission flows.
- **Repository / Cubit Seam (Behavioral Unit Tests)**:
  - `TableSessionCubit`: verify URL parsing of `tenant` and `table`, local storage recovery, and fallback to `kitchen-14`.
  - `MenuCubit`: verify fetching tenant-scoped categories and items.
  - `OrderCubit`: verify order dispatch, stream subscription, status updates, and service request dispatch.
- **DTO Serialization Seam**: verify bidirectional JSON mapping between Postgres column schemas and domain entities.

### Test Quality Criteria
- Tests must assert observable external behavior (rendered texts, emitted states, and repository returns), never private implementation variables.
- Prior art: existing tests in `test/application/cart_cubit_test.dart`, `test/application/table_session_cubit_test.dart`, and `test/widget_test.dart`.

## Out of Scope

- Live payment gateway processing (Stripe, Apple Pay, KNET) — physical bill request and digital order dispatch are in scope; payment processing will be a separate integration.
- Kitchen Display System (KDS) staff management portal — this spec focuses on the guest-facing ordering client and the Supabase SaaS data architecture.
- Administrative restaurant back-office dashboard for adding/editing dishes — tenant data is seeded via SQL/fixtures for now.
- Native mobile push notifications (uses in-app reactive banners and stream updates).

## Further Notes

- Strict adherence to Atomic Design (Atoms, Molecules, Organisms, Templates, Pages) must be maintained across all UI changes.
- Code comments must follow project guidelines: self-documenting code with comments reserved solely for complex domain rules.
- References ADRs: 0001 (URL-Driven Session), 0002 (Bloc/Cubit), 0003 (Atomic Design), 0004 (Cart Persistence), 0008 (Shared-Schema Multi-Tenancy & DataSource Abstraction), 0009 (Normalized Order Items), 0010 (Silent Anonymous Auth).
