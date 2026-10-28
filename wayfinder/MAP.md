# TableLens — Wayfinder Map

<!-- label: wayfinder:map -->

## Destination

A production-ready, multi-tenant SaaS Flutter app called **TableLens**: a QR-triggered AR food menu platform for restaurants and cafés. Customers scan a table QR code, open a Flutter Web page, point their camera at the table, and swipe through 3D dish models overlaid on the camera feed — then send their order directly to the kitchen. Restaurant owners manage their menu, tables, and QR codes via a Flutter Web admin panel. The destination is a **fully-specified, buildable technical spec** clear enough for an agent or developer to implement end-to-end.

## Notes

- **Domain**: See `GLOSSARY.md` at root for all canonical terms (Venue, Dish, Table, AR Viewer, etc.)
- **Stack**: Flutter Web + Android (one Dart codebase), Supabase (free tier: Auth + Postgres + Storage + Realtime)
- **AR approach**: Camera overlay with 3D GLB models floating over live camera feed (Flutter Web via `model-viewer` HTML element or equivalent; Android via ARCore)
- **Skills to consult each session**: `grilling`, `domain-modeling`
- **Local markdown tracker**: Tickets live in `wayfinder/tickets/`. Status in YAML front-matter. Blocking edges listed explicitly.

## Decisions so far

### AR Rendering (T001 — done)

| Platform | Package | AR Mode |
|---|---|---|
| Flutter Web (Android Chrome) | `model_viewer_plus ^1.12+` | Scene Viewer (ARCore) / WebXR |
| Flutter Web (iOS Safari) | `model_viewer_plus ^1.12+` + USDZ sidecar | AR Quick Look |
| Flutter Android (native) | `flutter_sceneview ^4.60+` | ARCore + Filament |

- Do NOT use `ar_flutter_plugin` or `arcore_flutter_plugin` — both abandoned ~2022, incompatible with Dart 3 + AGP 8.
- Fallback hierarchy: **AR overlay → 3D on background → Dish photo**.
- GLB budget: ≤ 50k triangles, ≤ 3 MB Draco-compressed, textures ≤ 1024 px, one GLB active at a time.
- Supabase GLB serving: `client.storage.from('dish-models').getPublicUrl(path)` via global CDN; upload with `cacheControl: '31536000'`.

### 3D Model / Asset Strategy (T001 session — decided)

- **TableLens does NOT handle 3D model creation or compression.** Venue owners are responsible for sourcing, creating, and optimizing their own GLB/USDZ files before upload.
- Admin Panel provides: GLB upload button + USDZ upload button per Dish. No auto-compression, no photogrammetry in v1.
- GLB budget guidelines will be documented for venue owners (≤ 3 MB, ≤ 50k triangles) but TableLens will not enforce them programmatically in v1.
- Photogrammetry (auto-3D from photos) is explicitly **out of scope for v1** — deferred to v2 (consider Luma AI API).

### iOS AR (T001 session — decided)

- iOS Safari AR is **supported in v1** via AR Quick Look.
- Admin Panel provides both a GLB upload and a USDZ upload per Dish.
- `model_viewer_plus` will use `src` (GLB) for Web 3D rendering and `ios-src` (USDZ) for iOS AR Quick Look.
- If no USDZ is uploaded, iOS users fall back to 3D-on-background (GLB via `<model-viewer>` browser rendering).

### Android distribution (T001 session — decided)

- Ship a **native Flutter Android app** from day one alongside Flutter Web.
- Android native uses `flutter_sceneview ^4.60+` (ARCore + Filament) for the AR Viewer.
- Flutter Web serves all other platforms (iOS, desktop, Android Chrome fallback).

### Data Model / Supabase Schema (T002 — done)

- **7 tables**: `venues`, `profiles`, `categories`, `dishes`, `tables`, `orders`, `line_items`. Full DDL in [T002](tickets/T002-data-model-design.md).
- **PKs**: UUID (`gen_random_uuid()`) everywhere.
- **Price**: `INTEGER` (smallest currency unit — paise/cents); divide by 100 for display.
- **`venue_id` denormalized** on `dishes` and `orders` for simple, fast RLS.
- **Snapshots**: `dish_name_snapshot` + `dish_price_snapshot` on `line_items` — frozen at submit time.
- **`public.profiles`** (`id`, `venue_id` nullable, `created_at`) — auto-created by DB trigger on `auth.users` INSERT.
- **Auth**: email + password for Venue Owners (v1); phone OTP deferred to v2.
- **Storage**: two public buckets — `dish-models` (`{venue_id}/{dish_id}.glb`) and `dish-photos` (`{venue_id}/{dish_id}.jpg`). Store path in DB; reconstruct URL at read time.
- **RLS**: public SELECT on `venues/categories/dishes/tables`; anonymous INSERT on `orders/line_items`; orders publicly readable by UUID (UUID = access token).
- **Venue soft delete**: `venues.deleted_at`; hard cascade delete by operator via Supabase SQL only.
- **Customer order persistence**: `localStorage` keyed by `{venue_id}_{table_number}`; static display on rescan (no Realtime on customer side).
- **`sort_order`**: integer with gaps (10, 20, 30…).
- **`theme` JSONB**: placeholder column, always NULL in v1.
- **`tables.label`**: dropped in v1.

### SaaS Routing & Hosting (T003 — done)

- **URL format**: Canonical path routing for v1: `https://tablelens.app/v/{venue-slug}/table/{table-number}`. Avoids paid wildcard DNS/SSL tiers ($20/mo on Vercel/Netlify), runs locally out of the box.
- **Hybrid router**: `go_router` inspects `Uri.base.host`; if a subdomain is present (e.g. `pizza-palace.tablelens.app/table/1`), it internally normalizes to `/v/pizza-palace/table/1`. Single internal route tree.
- **Flutter path strategy**: `usePathUrlStrategy()` from `flutter_web_plugins/url_strategy.dart` (no `/#/` hash fragments).
- **Hosting**: Cloudflare Pages free tier (unlimited bandwidth, 500 builds/mo, custom domain).
- **SPA Rewrites**: `web/_redirects` file (`/* /index.html 200`).
- **Android App Links**: Static `web/.well-known/assetlinks.json` deployed to root domain; table QR scans trigger native Android companion app if installed, or fall back to Chrome WebXR.
- **Single hosted build**: Top-level routes `/admin`, `/login`, `/onboarding`, `/kitchen`, `/v/:slug/table/:tableNumber`.
- **Route guards**: `/admin/*` and `/kitchen` require Supabase auth. Users with `profiles.venue_id == null` are redirected to `/onboarding`. Customer table routes are public.
- **QR encoding**: `https://{BASE_URL}/v/{venue-slug}/table/{table-number}` without query parameters for minimal QR matrix density and fast scanning. `--dart-define=BASE_URL=tablelens.app`.
- **Resolution pipeline**: 2-step lookup (venue slug lookup → table lookup). Specific error screens for `VenueNotFoundScreen` and `TableNotFoundScreen`. Concurrently hydrate previous order from `localStorage` (`{venue_id}_{table_number}`).

### Supabase Realtime & Kitchen Dashboard Architecture (T004 — done)

- **Subscription pattern**: Granular Channel API (`supabase.channel('kitchen-orders-${venueId}').onPostgresChanges(...)`) over `.stream()`.
  - `.stream()` lacks relational join support and does not cleanly eject updated rows matching new statuses.
  - Channel API provides explicit event hooks: audio alert chime on `INSERT`, animated card dismissal on `UPDATE` (`status = 'done'`).
- **Relational data resolution**:
  - `table_number`: Preload & cache `tables` (`table_id -> table_number`) in memory on dashboard initialization (10–50 tables per venue).
  - `line_items`: Initial pending orders hydrated via REST (`select('*, line_items(*)')`). Newly arriving orders fetch line items on demand via REST on `INSERT` event.
  - Recommended schema tweak for T006: Denormalize `table_number` directly onto `orders` at submission time to eliminate the table lookup completely.
- **Free tier capacity**:
  - 200 concurrent WebSocket connections (Free Tier). Because customer AR viewers do not use Realtime, only kitchen tablets (1–5 per venue) connect. Provides 40x–200x headroom.
  - 100 msg/sec & 2,000,000 msgs/month included. A 60 order/hour rush consumes ~0.02 msg/sec (< 1% of monthly quota).
- **Latency**: Sub-second end-to-end latency (**~150–350 ms** from customer tap to kitchen card appearance; WAL to WebSocket is ~20–80 ms).
- **Database configuration**:
  - `ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;`
  - `ALTER TABLE public.orders REPLICA IDENTITY FULL;`
  - RLS policy `orders_owner_all` automatically isolates realtime events by venue at the gateway level.
- **Resilience & fallback**:
  - Auto-reconnect with exponential backoff built into `supabase_flutter: ^2.8+`.
  - UI connection status indicator (`SUBSCRIBED` vs `CLOSED`/`TIMED_OUT`).
  - 60-second silent background reconciliation polling + 15-second polling fallback during prolonged disconnects.
  - Manual pull-to-refresh for kitchen staff.
- **Browser audio constraint**: Browser autoplay security blocks sound until first user gesture; Kitchen Dashboard requires a "Start Shift" / "Enter Kitchen" tap button to unlock Web Audio API before orders begin sounding chimes.

### AR Viewer UX & Interaction Design (T005 — done)

- **Prototype delivered**: Interactive 3-variant prototype at `prototypes/t005_ar_viewer/index.html` (zero-dependency HTML/JS/CSS).
- **Primary layout**: **Variant A ("Floating Lens")** selected as primary. Full-bleed camera feed, 3D model anchored lower-center (48% y-offset, 1.0–1.5 rpm auto-rotation, drag-to-orbit, pinch-to-scale), top category chip pill bar, and floating frosted glass bottom card.
- **Swipe gestures**: Horizontal viewport swipe (threshold 40px drag or >300 dp/s fling) cycles dishes within category; 180ms ease-out tilt/slide transition.
- **Category switching**: Tapping category chip highlights pill, scrolls into view, and resets dish index to 0.
- **Cart & Order Flow**: Floating Cart FAB at bottom-right with animated item counter. Slides up cart bottom sheet with itemized line items, inline quantity steppers `[-] [Qty] [+]`, and per-item special request input.
- **Order Submission**: Freezes line item snapshots (`dish_name_snapshot`, `dish_price_snapshot`), dispatches via Supabase REST, caches order token to `localStorage` (`{venue_id}_{table_number}`), displays celebration confirmation modal with Table number and 15–20 min wait estimate.
- **Error States & Fallbacks**:
  - Camera permission denied: Graceful fallback to **Studio 3D Backdrop Mode** (ambient dining lighting on dark gradient) with no broken UI.
  - Empty category: Suggests active categories with dishes.
  - Submit network error: Preserves cart in memory and offers immediate retry banner.

### Full Supabase Schema & Migrations (T006 — done)

- **Ready-to-run SQL migrations delivered**:
  - `supabase/migrations/0001_initial_schema.sql`: Full DDL for 7 tables (`venues`, `profiles`, `categories`, `dishes`, `tables`, `orders`, `line_items`), secondary indexes, UUID defaults, `chk_venue_slug_format` regex constraint, `auth.users` profile auto-creation trigger, and Realtime publication configuration (`ALTER PUBLICATION supabase_realtime ADD TABLE public.orders; ALTER TABLE public.orders REPLICA IDENTITY FULL;`).
  - `supabase/migrations/0002_rls_policies.sql`: Row-Level Security on all tables. Public can SELECT only active (`deleted_at IS NULL`) venues/categories/dishes/tables; anon can INSERT orders/line_items; authenticated venue owners have full CRUD on their venue's rows via `current_user_venue_id()`. Zero cross-tenant order leakage. Includes secure `get_order_by_id(UUID)` RPC for customer rescan lookups without table-scan vulnerability.
  - `supabase/migrations/0003_storage.sql`: Configures public storage buckets `dish-models` (10 MB limit, GLB/USDZ MIME types) and `dish-photos` (5 MB limit, image MIME types). Enforces folder-level RLS (`{venue_id}/*`) so owners can only modify assets for their own venue.
  - `supabase/config.toml`: Local Supabase CLI development configuration.
  - `supabase/seed.sql`: Local development seed data with demo venue ("Demo Kitchen", `demo-kitchen`), demo owner account (`owner@demokitchen.com` / `password123`), 3 tables, 2 categories ("Starters", "Mains"), 4 dishes with prices in paise, and sample pending order for Table 1.
  - `test/schema_validation_test.js`: 48-assertion test suite verifying migration integrity and constraints.

### Admin Panel UX & Operations (T007 — done)

- **Detailed Technical Specification**: Complete spec and ASCII mockups documented in [T007](tickets/T007-admin-panel-spec.md).
- **Navigation & Responsive Shell**:
  - Desktop (≥768px): Fixed 240px sidebar with links to Dashboard, Menu, Tables & QR, Order History, Settings; top bar with Venue Name, external preview button `View Live Menu` (`/v/:slug/table/1`), and `Kitchen View` shortcut (`/kitchen`).
  - Mobile (<768px): Collapses sidebar into an off-canvas drawer.
- **Authentication**: Email + password login card (`/login`) via Supabase Auth with persistent session storage; self-service automated password reset deferred to v2 with a support contact fallback.
- **Dashboard Overview**: Three KPI cards (Today's Orders, Today's Revenue in paise-to-currency, Active Tables), quick action buttons (`+ New Dish`, `+ Add Table`, `Launch Kitchen Display`), and recent 5 orders table.
- **Menu Management**:
  - Horizontal category tab bar with drag reordering, spaced by 10 (`10, 20, 30...`).
  - Category deletion safety: UI strictly blocks deleting non-empty categories (tooltip: *"Move or delete all dishes in this category first"*) to prevent cascading wipes.
  - Dishes list with drag handles and availability switch. When `is_available = false`, the dish remains visible in AR Viewer with a translucent *"Sold Out"* badge and disabled order button.
  - Add/Edit Dish slide-over drawer (480px width): Dish Name (≤60 chars), Description (≤250 chars), Price (entered in decimals, stored as integer paise), Photo (≤5 MB, `dish-photos`), GLB Model (≤10 MB, soft warning if >3 MB, `dish-models`), and optional USDZ (≤10 MB, `dish-models`).
  - Deterministic storage paths: `{venue_id}/{dish_id}.{ext}`. Overwrites on update, sets DB column to `NULL` and removes object on explicit deletion.
- **Table Management & QR Generation**:
  - Auto-increments next table to `MAX(table_number) + 1` with manual override.
  - Enforces DB `ON DELETE RESTRICT`: table deletion disabled if table has ≥1 historical order; allowed only if 0 orders exist.
  - Single QR download: 300 DPI high-res printable PNG.
  - Batch QR export: Client-side print-ready A4 PDF via `pdf` and `printing` packages, 2x2 grid (4 A6 cards per page) with dashed cut guides.
- **Order History**:
  - Paginated REST query (20 orders per page, ordered by `submitted_at DESC`) with date and table filters, zero Realtime WebSocket overhead to preserve free-tier socket quota.
  - Expandable rows displaying frozen snapshot dish names and prices.
  - Client-side "Export to CSV" button.
- **Venue Settings**:
  - Editable Venue Name, read-only immutable Venue Slug with "Copy Live URL" button, read-only Currency (`INR`), and read-only Owner Email.
  - Custom colors and logo uploads explicitly deferred to v2.

### Kitchen Dashboard UX & Real-Time Operations (T008 — done)

- **Detailed Technical Specification**: Complete spec and ASCII layouts documented in [T008](tickets/T008-kitchen-dashboard-spec.md).
- **Route & Authentication**:
  - Hosted at top-level route `/kitchen`, guarded by Supabase Auth.
  - Authenticates using Venue Owner credentials; JWT session cached in `localStorage` across reboots and shifts. Unauthenticated visits redirect to `/login?redirect=/kitchen`.
  - Top bar includes quick-navigation link back to `/admin`.
- **Queue Layout & Chronological Sorting**:
  - Strict **First-In-First-Out (FIFO)** ordering: oldest pending order sits at top-left (position #1) to prioritize longest-waiting diners.
  - Responsive multi-column auto-fitting grid (1 column on phones, 2 columns on 10"–11" tablets, 3–4 columns on desktop/1080p+ screens) with smooth vertical scrolling.
  - Multiple orders placed from the same table are rendered as discrete ticket cards with independent timestamps and bump buttons.
- **Card Anatomy & Urgency Alerting**:
  - Prominent Table Number badge (`TABLE 4`).
  - Real-time elapsed wait timer (`MM:SS`) with 3-tier dynamic color shifts: **Green** (< 10m), **Amber** (10–20m), **Pulsing Red** (> 20m).
  - High-visibility quantity pills (`[ 2x ]`) and dish names from frozen `dish_name_snapshot`.
  - Amber warning callout box with icon (`⚠️`) for `special_request` notes.
  - Interactive tap-to-strikethrough per dish row (in-memory local component state) for line cooks to track plated items.
- **Bump Interaction & Multi-Device Concurrency**:
  - Large full-width `[ MARK DONE ✓ ]` button (min 56px height) triggers 200ms optimistic exit animation and updates DB (`status = 'done'`, `completed_at = NOW()`).
  - 5-second floating "Undo" snackbar to immediately reverse accidental bumps.
  - Multi-tablet synchronization: Supabase Realtime `UPDATE` dismisses the card on all connected kitchen tablets with a brief confirmation banner.
- **Audio Alerts & Web Audio API**:
  - Synthesized two-tone pleasant kitchen chime (880 Hz → 1175 Hz) via Web Audio API (zero external asset downloads or network latency).
  - "Start Shift" modal unlocks browser autoplay security on initial load.
  - Persistent top-bar Sound toggle (`🔊 Sound On` / `🔇 Muted`) cached to `localStorage`.
- **Kitchen Environment Ergonomics**:
  - Dark-mode-first high-contrast palette (`#0F172A` Slate background, `#1E293B` card surface) preventing eye fatigue and glare under kitchen heat lamps.
  - Screen Wake Lock API integration (`navigator.wakeLock`) keeps tablet awake indefinitely during active service.
  - One-click Fullscreen toggle (`⛶`) to hide browser URL bars and system chrome.
- **Resilience & Offline Handling**:
  - Live connection status badge in header (`● LIVE` emerald green vs `⚠️ RECONNECTING (POLLING MODE)` pulsating amber).
  - 15-second REST polling fallback if WebSocket is severed, 60-second silent background reconciliation, and manual header refresh button.
  - Empty state when 0 orders are pending: *"All orders served! 🎉"* with live digital clock and active connection indicator.
- **History & Recall Drawer**:
  - Slide-over drawer (440px wide) displaying today's completed orders (sorted latest completed first).
  - "Recall to Active" button updates `status = 'pending'`, automatically re-injecting the ticket into the live grid across all tablets via Realtime.

### QR Code Generation & Table URL Architecture (T009 — done)

- **Detailed Technical Specification**: Complete spec and standee geometry documented in [T009](tickets/T009-qr-code-generation.md).
- **Canonical QR Payload**:
  - Encodes pure URL `https://{BASE_URL}/v/{venue-slug}/table/{table-number}` without extra query parameters to minimize matrix density and maximize low-light camera autofocus.
  - Parameterized via `--dart-define=BASE_URL=tablelens.app` with `Uri.base.origin` fallback in development.
  - Strict slug format validation matching DB constraint `chk_venue_slug_format` (`^[a-z0-9]+(?:-[a-z0-9]+)*$`).
- **QR Version & Error Correction**:
  - **Level M (15% restoration)** for standard standalone table standees, ensuring resilience against water condensation, fingerprints, and minor smudges without causing dense matrix inflation. Fits in **Version 4 ($33 \times 33$ modules)**.
  - **Level Q (25% restoration)** reserved for center-logo / brand badge variants.
  - 4-module quiet zone on all four sides per ISO/IEC 18004.
- **Print-Ready 300 DPI Standee PNG Export**:
  - Single download button per table in Admin Panel produces a $1200 \times 1800\text{ px}$ PNG ($4" \times 6"$ / A6 table tent proportions).
  - Card anatomy: Top `TABLELENS` brand badge, uppercase Venue Name, `TABLE {N}` pill, $680 \times 680\text{ px}$ QR frame, 3-step customer CTA guide, and monospace canonical URL footer.
  - Rendered off-screen via `ui.PictureRecorder` + `ui.Canvas` -> `ui.Image` -> `toByteData(ImageByteFormat.png)`.
  - Web download trigger uses Wasm-compliant `package:web` (`HTMLAnchorElement` + `URL.createObjectURL(Blob)`).
- **Batch Export ("Download All QRs")**:
  - Primary V1 export format is print-ready **A4 PDF** ($2 \times 2$ grid, 4 A6 cards per page) with dashed trimming lines (`---`) for direct printing on standard restaurant printers via `pdf` and `printing` packages.

### White-Label Customization & Per-Venue Theming (T010 — done)

- **Detailed Technical Specification**: Complete spec documented in [T010](tickets/T010-white-label-theming.md).
- **Scope & Boundaries**:
  - v1 Light White-Label: **Primary Brand Accent Color** (`primary_color` hex) + **Venue Logo Image** (`logo_path` in `venue-assets` bucket) + Venue Name text.
  - Deferrals to v2: Custom Google Fonts (retains system `Inter` sans-serif to prevent FOUT and QR layout shift) and arbitrary background colors (retains `#0F172A` frosted dark glass for camera-overlay AR contrast).
- **Surface Matrix**:
  - Applies to customer-facing AR Viewer (`/v/:slug/table/:id`) and physical 300 DPI Standee QR cards (T009).
  - Kitchen Dashboard (`/kitchen`) and Admin Panel (`/admin/*`) strictly remain on standardized system themes for back-of-house ergonomics and operational safety.
- **W3C Relative Luminance Guard**:
  - Automatically computes relative luminance over `primary_color`. If luminance > 0.4, button text and icons render as charcoal `#111827`; otherwise pure white `#FFFFFF`, guaranteeing accessible contrast on all customer CTA buttons.
- **Storage & Schema Migration (`0004_theme_and_assets.sql`)**:
  - Public Supabase bucket `venue-assets` with 2 MB limit, `image/*` MIME constraint, and folder-level RLS (`{venue_id}/*`).
  - `venues.theme` JSONB column stores `{"primary_color": "#HEX", "logo_path": "path"}`.
  - Enforced by Postgres check constraint `chk_venues_theme_primary_color` (`^#[0-9A-Fa-f]{6}$`).
- **Flutter Dynamic Theming & Fallback**:
  - Route shell boots with default TableLens Warm Coral (`#FF5722`), transitioning smoothly once venue data hydrates.
  - AR Viewer header renders logo constrained within `height: 40dp, max-width: 140dp` with `BoxFit.contain` and automatic text fallback.
- **Admin Panel Settings UX (`/admin/settings`)**:
  - 8 curated dining presets (Warm Coral, Bistro Crimson, Saffron Gold, Botanical Emerald, Rustic Terracotta, Ocean Teal, Espresso Bronze, Midnight Luxe) + custom `#RRGGBB` hex picker.
  - Live side-by-side mobile viewport mockup card updating in real time before saving.
  - Instant cache invalidation via `?v={timestamp}` query parameters on logo replacement, plus explicit "Remove Logo" and "Reset to Default" workflows.

### End-to-End TableLens Platform Specification (T011 — done)

- **Comprehensive Master Technical Specification**: Complete end-to-end specification synthesized in [T011](tickets/T011-tablelens-platform-spec.md).
- **Core Synthesized Architecture**:
  - Unifies multi-tenant Flutter Web + Android companion architecture, Supabase backend (Postgres, RLS, Realtime, Storage), and Cloudflare Pages SPA hosting.
  - Formulates 61 exhaustive user stories across Diners, Venue Owners, and Kitchen Line Cooks.
  - Formalizes the Venue Onboarding Flow: signup via Supabase Auth creates `profiles` record with `venue_id = NULL` -> route guard redirects to `/onboarding` -> atomic provisioning of `venues` row with validated slug and link to `profiles.venue_id` -> redirect to `/admin`.
  - Formalizes three-tiered testing seams: App Domain Gateway Seam (`MenuRepository`, `OrderRepository`, `AuthVenueService`, `StorageService`), Postgres RLS & Constraints Boundary, and Hardware/Platform Adapters Seam.

## Tracer-Bullet Implementation Tickets (T012–T021)

All tickets published to `wayfinder/tickets/` with status `ready-for-agent`:

1. **[T012 — Core Shell, Routing Architecture & Gateway Seam](tickets/T012-core-shell-routing-gateway.md)** `[DONE]`
2. **[T013 — Venue Owner Authentication & Onboarding Flow](tickets/T013-auth-and-venue-onboarding.md)** `[DONE]`
3. **[T014 — Menu Management: Categories & Dish CRUD with Media](tickets/T014-admin-menu-management.md)** `[FRONTIER]` (Blocked by: None)
4. **[T015 — Table Management & Standee Export Integration](tickets/T015-admin-table-management-qr-export.md)** `[FRONTIER]` (Blocked by: None)
5. **[T016 — White-Label Theming & Admin Settings](tickets/T016-white-label-theming-admin-settings.md)** `[FRONTIER]` (Blocked by: None)
6. **[T017 — Customer AR Viewer: Model Viewer, Fallback & Swipe Navigation](tickets/T017-customer-ar-viewer.md)** (Blocked by: T012, T014, T016)
7. **[T018 — Cart Bottom Sheet, Special Instructions & Snapshot Order Submission](tickets/T018-cart-and-order-submission.md)** (Blocked by: T017)
8. **[T019 — Real-Time Kitchen Dashboard: FIFO Queue, Timers & Audio Alerts](tickets/T019-kitchen-dashboard-realtime-queue.md)** (Blocked by: T018)
9. **[T020 — Kitchen Order Operations: Strikethrough, Bumps, 5s Undo & History Recall](tickets/T020-kitchen-order-operations.md)** (Blocked by: T019)
10. **[T021 — Admin Order History & CSV Reporting](tickets/T021-admin-order-history-and-csv.md)** (Blocked by: T013, T018)

## Not yet specified

- CI/CD pipeline design
- Android app distribution (Play Store, direct APK, or PWA install only)

## Out of scope

- Payment gateway (explicitly excluded — customers pay at the counter after eating)
- Dish variants / sizes (deferred to v2)
- App Store / Play Store submission (v1 is browser-primary; Android is companion only)
- Customer accounts / loyalty system
