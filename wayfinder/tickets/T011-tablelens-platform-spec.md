---
id: T011
title: "TableLens end-to-end platform specification"
type: spec
status: ready-for-agent
assigned: -
blocked-by: [T001, T002, T003, T004, T005, T006, T007, T008, T009, T010]
blocks: []
---

# T011 — TableLens End-to-End Platform Specification

<!-- label: wayfinder:ticket:T011 -->

## Problem Statement

When dining at restaurants and cafés, customers frequently experience friction when ordering: physical paper menus lack visual fidelity, dish photos (if present at all) fail to communicate realistic portion sizes and presentation, and diners struggle to catch waitstaff attention during busy rush hours. This causes indecision, slower table turnover, ordering mistakes, and customer hesitation.

Conversely, restaurant and café owners face rising print costs whenever menu items or prices change, difficulty communicating daily sold-out items, and operational bottlenecks when orders taken on paper must be manually routed to the kitchen. While traditional digital ordering platforms exist, they require diners to download native mobile apps, create accounts, or navigate clunky web PDF viewers that deliver a flat, unengaging experience disconnected from the physical dining atmosphere.

Kitchen staff face chaotic rushes where paper tickets get misplaced, special dietary instructions get overlooked, and elapsed order wait times cannot be tracked at a glance, resulting in delayed service and cold food.

## Solution

TableLens is a multi-tenant SaaS platform that bridges the physical table and the digital kitchen through frictionless, QR-triggered Augmented Reality (AR) menus.

Without installing any app or creating an account, a customer sits at their physical table, scans a table QR code with their mobile device camera, and instantly opens the TableLens AR Viewer in their mobile web browser. Pointing their camera at the table, the customer views 3D digital dish models rendered directly over their live camera feed, swipeable across categories with realistic proportions and lighting. Diners can add dishes with itemized special instructions to an in-session cart and tap "Send to Kitchen".

Upon order submission, the order bypasses waitstaff bottlenecks and arrives on the Kitchen Dashboard in under a third of a second via real-time database messaging. The kitchen tablet sounds an audible chime, presents the order in strict first-in-first-out order with dynamic color-coded wait timers, highlights dietary notes, and allows cooks to tap-strike plated items and bump completed tickets with multi-tablet synchronization.

Venue owners manage their entire operation through a responsive web Admin Panel: configuring menus, uploading 3D GLB/USDZ models and photos, generating print-ready 300 DPI table standees and batch A4 PDFs, auditing sales history, and customizing their white-label brand accent color and logo without risking contrast or camera readability.

## User Stories

### Customer / Diner Stories

1. As a diner, I want to scan a physical QR code on my table with my phone's default camera app, so that I can immediately open the restaurant's digital menu without downloading an app or registering an account.
2. As a diner, I want the web menu to open directly to my specific table's ordering session, so that my food arrives at the exact table where I am seated.
3. As a diner, I want the AR Viewer to request camera permission smoothly, so that I can overlay 3D dishes on my physical table surface.
4. As a diner, I want a graceful 3D studio backdrop fallback if I decline camera permission, so that I can still inspect 3D models and photos without broken UI or dead ends.
5. As a diner, I want to swipe horizontally across dishes within a menu category, so that I can quickly browse available items with smooth visual transitions.
6. As a diner, I want to see a 3D model of the selected dish floating over my table surface with subtle auto-rotation, so that I can appreciate the dish presentation from all angles.
7. As a diner, I want to rotate and scale the 3D model using drag and pinch touch gestures, so that I can inspect ingredients, portion volume, and garnishes in detail.
8. As an iOS Safari diner, I want to launch Apple AR Quick Look for dishes that supply a USDZ asset, so that I can experience high-fidelity native iOS table plane tracking.
9. As a diner browsing on a device without 3D model support, I want to see a high-resolution food photo fallback, so that I can still visualize the dish before ordering.
10. As a diner, I want to switch menu categories by tapping category pill buttons in a top scrollable bar, so that I can quickly jump from Starters to Mains or Desserts.
11. As a diner, I want to read the dish name, description, and currency-formatted price on a frosted glass bottom card, so that I have all key details while viewing the dish model.
12. As a diner, I want to see clear "Sold Out" badges and disabled add buttons on unavailable items, so that I am never disappointed by ordering an item the kitchen cannot prepare.
13. As a diner, I want to add dishes to my cart with a single tap of an "Add to Cart" button, so that I can compile my party's meal.
14. As a diner, I want to adjust item quantities using inline increment/decrement steppers in the cart sheet, so that I can order multiple servings of a dish.
15. As a diner, I want to add optional special requests (e.g. "no cilantro", "dressing on the side") to individual cart items, so that the kitchen prepares my meal according to my dietary needs.
16. As a diner, I want to see a persistent floating cart button with an animated item count badge, so that I always know how many items are currently in my cart.
17. As a diner, I want to open an itemized cart review sheet with total price breakdown, so that I can verify all items and costs before committing the order.
18. As a diner, I want to submit my order by tapping "Send to Kitchen", so that my selections are transmitted instantly to the kitchen line.
19. As a diner, I want to see a celebration confirmation dialog with my table number and estimated preparation time after ordering, so that I have reassurance my order was received.
20. As a diner, I want my submitted order token persisted in my mobile browser's local storage, so that if I rescan the QR code or refresh the browser, I can see my active order status rather than an empty cart.
21. As a diner, I want to see the venue's custom brand color and logo in the AR Viewer header, so that the digital menu feels cohesive with the restaurant's physical dining atmosphere.
22. As a diner with low-light or poor network conditions, I want to see clear error banners with immediate retry actions if order submission fails, so that I never lose my assembled cart items.

### Venue Owner / Administrator Stories

23. As a venue owner, I want to register an account with my email and password, so that I have secure, authenticated access to manage my restaurant's presence on TableLens.
24. As a new venue owner, I want a streamlined onboarding step where I enter my restaurant name and claim an immutable URL slug, so that my public table menu routes are instantly provisioned.
25. As a venue owner, I want to be redirected automatically to onboarding if my profile is missing an assigned venue, so that I cannot access an unconfigured dashboard.
26. As a venue owner, I want to view high-level KPI cards on my admin dashboard (Today's Orders, Today's Revenue, Active Tables), so that I can monitor daily business health at a glance.
27. As a venue owner, I want a responsive admin interface with a persistent desktop sidebar and a mobile off-canvas drawer, so that I can manage my venue from a desktop PC or my smartphone.
28. As a venue owner, I want to organize my menu into ordered categories, so that customers experience a logical dining progression.
29. As a venue owner, I want to reorder categories via drag handles with automated gap numbering (10, 20, 30...), so that category order updates without full database rewriting.
30. As a venue owner, I want the system to strictly block deleting categories that still contain dishes, so that I cannot accidentally purge active menu items.
31. As a venue owner, I want to add dishes with name, description, and price entered in standard currency units, so that menu data entry is fast and familiar.
32. As a venue owner, I want to upload a 3D GLB model and an optional iOS USDZ model for any dish, so that customers can view interactive AR models on web and mobile devices.
33. As a venue owner, I want to upload a high-resolution dish photo, so that diners have a rich visual fallback when 3D models are absent or unsupported.
34. As a venue owner, I want a soft visual warning if an uploaded 3D model exceeds 3 MB, so that I am encouraged to optimize assets for fast mobile network loading.
35. As a venue owner, I want to toggle a dish's availability switch on or off with instant effect, so that sold-out dishes are immediately marked unavailable in customer AR Viewers.
36. As a venue owner, I want to add dining tables with auto-incrementing table numbers, so that table setup matches my floor plan effortlessly.
37. As a venue owner, I want the system to prohibit deleting tables that have historical orders attached, so that past accounting and audit records remain intact.
38. As a venue owner, I want to preview and download a 300 DPI high-resolution standalone table standee PNG for any individual table, so that I can print acrylic table tents locally.
39. As a venue owner, I want to export all table QR standees into a print-ready A4 PDF with 2x2 grid layout and cutting guides, so that I can mass-produce table standees on a standard office printer.
40. As a venue owner, I want to choose a Primary Brand Accent Color from curated dining presets or enter a custom hex code, so that my customer-facing menu matches my restaurant's branding.
41. As a venue owner, I want the system to automatically compute W3C contrast guardrails over my chosen accent color, so that customer action buttons always have readable text regardless of color choice.
42. As a venue owner, I want to upload a brand logo image that appears in the AR Viewer header and printed table standees, so that my brand identity is prominent across physical and digital touchpoints.
43. As a venue owner, I want to review paginated historical orders with frozen snapshot dish names and prices, so that menu price changes never distort past financial records.
44. As a venue owner, I want to export order history data to a CSV file, so that I can analyze performance in external spreadsheet or accounting software.
45. As a venue owner, I want one-click header shortcuts to view the live customer menu and launch the Kitchen Dashboard, so that I can audit operations instantly without retyping URLs.

### Kitchen Staff / Line Cook Stories

46. As a cook, I want to open the Kitchen Dashboard at a dedicated route using authenticated credentials, so that only authorized kitchen staff can view active dining orders.
47. As a cook, I want a prominent "Start Shift" modal on initial load that unlocks browser audio policies, so that incoming orders always sound an audible chime throughout service.
48. As a cook, I want to see incoming pending orders organized in strict First-In-First-Out (FIFO) chronological sequence, so that our kitchen always prioritizes the longest-waiting tables.
49. As a cook, I want newly placed orders to appear on the screen in sub-second real time without refreshing the page, so that our team starts preparation immediately.
50. As a cook, I want a synthesized two-tone chime to sound whenever a new order arrives, so that our kitchen is alerted even when eyes are focused on the grill or prep station.
51. As a cook, I want each order card to display an elapsed wait timer that shifts color dynamically (Green under 10m, Amber 10–20m, Pulsing Red over 20m), so that our line spots delayed orders instantly.
52. As a cook, I want special customer requests highlighted in high-visibility warning callouts, so that critical dietary restrictions and allergen notes are never missed.
53. As a cook, I want to tap individual dish rows to strike through plated items in memory, so that our line keeps track of multi-item orders during busy plating runs.
54. As a cook, I want a large full-width "Mark Done" button on each card, so that I can easily bump completed orders even with greasy or gloved hands.
55. As a cook, I want bumped orders to dismiss with a smooth exit animation and update all other connected kitchen tablets immediately, so that multiple cooks never duplicate prep work.
56. As a cook, I want an immediate 5-second "Undo" snackbar after bumping an order, so that accidental taps can be reversed without interrupting service.
57. As a cook, I want a slide-over History drawer showing today's completed orders with a "Recall to Active" button, so that any erroneously bumped order can be returned to the live queue.
58. As a cook, I want the Kitchen Dashboard to engage the Screen Wake Lock API, so that kitchen tablets stay awake indefinitely throughout dinner service without going to sleep.
59. As a cook, I want a one-click fullscreen button to hide browser toolbars, so that the maximum screen area is dedicated to order cards.
60. As a cook, I want a dark slate high-contrast interface, so that glare under stainless steel heat lamps does not cause eye fatigue or obscure ticket details.
61. As a cook, I want a live connection status indicator with automatic background polling fallback, so that our kitchen continues receiving orders even during temporary internet flakiness.

## Implementation Decisions

### Architectural Topology & Single Deployment

The platform is structured as a unified multi-tenant Flutter codebase deployed to Cloudflare Pages for Web, accompanied by an Android native runner for companion ARCore usage.

- **Routing Structure**: Built on a single internal route tree using path URL strategy (zero hash fragments):
  - Public customer route: `/v/:venueSlug/table/:tableNumber`
  - Authentication routes: `/login`, `/onboarding`
  - Back-of-house operations: `/kitchen`
  - Venue administration: `/admin`, `/admin/menu`, `/admin/tables`, `/admin/orders`, `/admin/settings`
- **Hybrid Subdomain Normalization**: When a request arrives at a custom subdomain (e.g. `bistro.tablelens.app/table/4`), the application router inspects the incoming hostname and transparently normalizes the path to `/v/bistro/table/4`.
- **Static Assets & App Links**: The root deployment hosts single-page rewrite rules (`/* /index.html 200`) and the Android Digital Asset Links manifest (`/.well-known/assetlinks.json`) enabling Android devices scanning physical QR codes to trigger the native app if installed, or smoothly fall back to Chrome WebXR.

### Multi-Tenant Data Model & Row-Level Security

The database layer consists of 7 relational tables with row-level security (RLS) guaranteeing strict tenant isolation:

- **Tenancy Boundary**: Every venue is represented by a record in `venues` with an immutable, URL-safe slug (`chk_venue_slug_format`). Authenticated venue owners have their Supabase Auth identifier tied to `profiles.id`, referencing `venues.id`.
- **Denormalized Tenancy for Performance**: `dishes` and `orders` denormalize `venue_id` directly to allow O(1) RLS evaluation without cross-table subqueries.
- **Order Snapshots & Audit Immutability**: `line_items` stores frozen text and integer snapshots (`dish_name_snapshot`, `dish_price_snapshot`) captured at order submission time. Menu price or name modifications never alter historical order records.
- **Currency Representation**: All monetary values are strictly represented as integers in the smallest currency unit (paise/cents), formatted with decimal division exclusively in the presentation layer.
- **Public & Anonymous Capabilities**: Public anon access is granted to read active venue, category, dish, and table records, and to insert orders and line items. Read access to submitted orders is scoped to direct UUID lookups via a secure database function, eliminating table-scan risks for public visitors.
- **Relational Deletion Integrity**: Tables enforce `ON DELETE RESTRICT` against orders, preventing deletion of tables with historical transactions. Venue deactivation uses soft-deletion via `deleted_at`.

### Customer AR Viewer & Fallback Architecture

- **Rendering Hierarchy**: The customer viewer implements a three-tier graceful degradation pipeline:
  1. Primary: 3D GLB model overlaid on live camera feed via `model_viewer_plus` (Web) or `flutter_sceneview` (Android).
  2. Secondary: If camera access is denied or unavailable, the viewer transitions seamlessly to Studio 3D Backdrop Mode (ambient studio illumination over a dark gradient surface) without disrupting cart or browsing workflows.
  3. Tertiary: If no 3D model is provisioned for the dish, the viewer renders the dish's high-resolution photography.
- **iOS Safari Support**: Dishes support an optional companion USDZ asset served to iOS devices for native Apple AR Quick Look.
- **Model Geometry & Performance Budgets**: Assets are served from public global CDN storage with long-term cache headers. Upload guidelines recommend Draco-compressed models under 3 MB and under 50,000 triangles.
- **Transient Session State**: The customer cart exists purely in client memory during browsing. Upon submission, the order record is written via REST, and the returned order UUID token is saved to `localStorage` under `{venue_id}_{table_number}` for rescan hydration.

### Realtime Kitchen Architecture & Audio Engine

- **Channel-Based CDC Subscription**: Kitchen displays subscribe to PostgreSQL change data capture using the Supabase Realtime Channel API filtered by `venue_id`.
- **Payload Hydration & Memory Cache**: In-flight tables are cached in tablet memory at dashboard boot. Initial pending orders hydrate via REST, while incoming real-time `INSERT` events fetch associated line items on demand.
- **Zero Realtime Quota Waste on Diners**: Customer AR Viewers do NOT open Realtime WebSockets; customer interactions use standard stateless HTTPS REST. Realtime WebSocket connections are strictly reserved for active kitchen displays, keeping concurrent socket usage well within free-tier limits.
- **Synthesized Web Audio**: Audio alerts use synthesized two-tone audio generated via the browser Web Audio API (880 Hz to 1175 Hz), eliminating external sound file network latency. Browser autoplay restrictions are cleared via an interactive "Start Shift" modal.
- **Ergonomics & Resilience**: Kitchen tablets engage the Screen Wake Lock API to prevent screen timeout, feature a high-contrast dark palette (`#0F172A`) to combat glare, implement 15-second polling fallback during connection drops, and provide an instant 5-second undo snackbar upon order bump.

### Physical QR Code Generation & Standee Pipeline

- **Minimal QR Payload**: QR codes encode canonical URLs (`https://{BASE_URL}/v/{venue-slug}/table/{table-number}`) without extraneous query parameters, producing dense-free, low-version matrix patterns (Version 4, $33 \times 33$ modules).
- **Error Correction**: Level M (15% restoration) is applied to standard standees for optimal balance between smudge resistance and camera scan speed.
- **Off-Screen Standee Graphics Pipeline**: Standee graphics are rendered off-screen at 300 DPI ($1200 \times 1800$ pixels, $4" \times 6"$ A6 proportions) utilizing Flutter's off-screen picture recording and canvas pipeline, serializing directly to PNG bytes for local client-side download.
- **Batch Print Export**: Batch exports assemble all venue table cards into a 2x2 grid on standard A4 PDF pages with dashed cut lines for direct printing.

### White-Label Theming & Contrast Guardrails

- **Scope & Configuration**: Theming allows customization of the Primary Brand Accent Color and Venue Logo image. Typography remains standardized on high-legibility system sans-serif (`Inter`) to eliminate font download latency and layout shifts during camera activation.
- **Automatic W3C Luminance Contrast Guard**: Whenever a custom accent color is processed, the system computes its relative luminance ($L = 0.2126 R + 0.7152 G + 0.0722 B$ in linear sRGB space). If $L > 0.4$, foreground text and iconography automatically render in dark charcoal (`#111827`); otherwise, they render in crisp white (`#FFFFFF`), guaranteeing accessible contrast on all customer action buttons.
- **Back-of-House Standardization**: Custom branding applies exclusively to customer-facing touchpoints (AR Viewer and Table Standees). Kitchen Displays and Admin Panels remain strictly locked to standardized palettes for operational safety and cook ergonomics.

### Venue Onboarding Flow Lifecycle

- **Signup Phase**: Venue owner signs up with email and password via Supabase Auth.
- **Profile Initialization**: A database trigger automatically creates a row in `profiles` with `venue_id = NULL`.
- **Route Guard Redirection**: The global router intercepts authenticated sessions where `profiles.venue_id == null` and redirects immediately to `/onboarding`.
- **Atomic Venue Provisioning**: On the onboarding screen, the owner enters their Venue Name and chooses a unique Venue Slug. A secure transaction creates the `venues` record with default theme tokens, links `profiles.venue_id` to the newly created venue, and redirects to `/admin` where default categories and sample tables are provisioned.

## Testing Decisions

### What Makes a Good Test

Tests must verify visible external behavior and invariant contracts across user journeys rather than checking internal widget hierarchies, private state fields, or framework implementation details. Tests should exercise modules through their public interfaces at the highest clean seam available, giving maximum refactoring leverage without breaking tests when implementation details change.

### Sketched Testing Seams

The platform features three well-defined seams designed for comprehensive verification:

```
┌────────────────────────────────────────────────────────────────────────┐
│                        TABLELENS TESTING SEAMS                         │
├────────────────────────────────────────────────────────────────────────┤
│ 1. HIGHEST SEAM: App Domain Gateway Seam                               │
│    (MenuRepository, OrderRepository, AuthVenueService, StorageService) │
│    • Exercises full customer AR browsing, cart, and order submission    │
│    • Exercises kitchen FIFO queue, wait timers, audio trigger, bumps    │
│    • Exercises admin menu CRUD, table limits, and white-label theming   │
│    • In-memory fake adapter allows headless execution without network   │
├────────────────────────────────────────────────────────────────────────┤
│ 2. SCHEMA & ACCESS SEAM: Postgres RLS & Constraints Boundary           │
│    (SQL Migrations, Triggers, Table Constraints, Storage RLS)          │
│    • Validates regex checks (slugs, hex colors) and ON DELETE RESTRICT  │
│    • Validates multi-tenant isolation and anonymous write policies     │
├────────────────────────────────────────────────────────────────────────┤
│ 3. HARDWARE & PLATFORM SEAM: External Device Adapters                  │
│    (WebXR/ARCore ViewState, Web Audio API, Universal File Downloader)   │
│    • Decouples tests from physical camera feeds and browser audio gates │
│    • Validates standee PNG/PDF byte generation without file popups      │
└────────────────────────────────────────────────────────────────────────┘
```

1. **The Primary High Seam (App Domain Gateway Seam)**:
   - The primary seam across the entire Flutter application is the **TableLens Gateway Seam** representing the boundary between UI/business workflows and backend services (`MenuRepository`, `OrderRepository`, `AuthVenueService`, and `StorageService`).
   - Testing at this seam allows full widget and integration tests to exercise complete user journeys (e.g. scanning a QR code -> resolving table -> cycling 3D dishes -> adding items with special instructions -> submitting order -> receiving real-time event on kitchen dashboard -> bumping card -> checking audit history) using a lightweight in-memory fake backend.
2. **The Database & Security Seam (Postgres RLS & Constraints Boundary)**:
   - The boundary of database constraints and security policies, executed directly against SQL migrations.
   - Verifies schema integrity: regex format validation on slugs (`chk_venue_slug_format`) and theme hex colors (`chk_venues_theme_primary_color`), non-negative prices, snapshot preservation, foreign key cascade behaviors, and multi-tenant RLS isolation rules preventing data leaks across venues.
3. **Hardware & Platform Adapters Seam (Device Boundary)**:
   - The boundary isolating browser and hardware APIs: camera hardware, WebXR/ARCore runtimes, Web Audio playback gates, and browser file download anchors.
   - Unit tests exercise URL formatting, QR matrix generation, relative luminance contrast calculation, and PNG/PDF byte rendering against pure byte-level adapters without requiring real web browser popups or physical cameras.

### Prior Art in the Codebase

- `test/schema_validation_test.js`: Validates all database table structures, foreign key relationships, check constraints, RLS policies, and storage rules.
- `test/table_url_service_test.dart`: Validates canonical URL construction, slug regex compliance, table number parsing, and query parameter stripping.
- `test/qr_matrix_service_test.dart`: Validates QR matrix sizing, version calculation, and error correction levels.
- `test/qr_standee_config_test.dart`: Validates theme token resolution, fallback palettes, and W3C relative luminance contrast guard calculations.
- `test/qr_export_service_test.dart`: Validates PNG canvas byte serialization and A4 batch PDF generation through mockable file download adapters.

## Out of Scope

The following features and behaviors are explicitly excluded from this specification and deferred to future product milestones:

1. **Integrated Payment Gateways**: TableLens operates as an ordering and visual menu platform; customers settle payment at the counter or physical table via traditional restaurant POS/cash systems after dining.
2. **Dish Modifiers, Variants, and Size Options**: Dishes represent individual line items; complex variant matrices (e.g. small/medium/large or multiple topping choices) are deferred to v2.
3. **Automated 3D Photogrammetry / Model Creation**: Venue owners are responsible for sourcing and uploading their own pre-optimized GLB and USDZ files; automated 3D reconstruction from 2D photos is excluded from v1.
4. **Arbitrary Custom Styling and Web Fonts**: Customer UI surfaces maintain fixed dark frosted glass backgrounds and standard system typography (`Inter`) to eliminate FOUT, layout shifts, and camera contrast degradation.
5. **Customer Accounts, Authentication, and Loyalty Systems**: Diners interact entirely anonymously without account creation, phone numbers, or passwords.
6. **Multi-User Role-Based Access Control within a Venue**: In v1, exactly one Venue Owner account manages the venue and accesses the Kitchen Dashboard and Admin Panel.
7. **SMS and Push Notifications**: Diners track order confirmation directly in-session; automated SMS/WhatsApp alerts are out of scope.
8. **App Store & Play Store Submissions**: The v1 customer experience is web-first; native Android builds operate as direct developer/companion runners.

## Further Notes

- **Supabase Free Tier Headroom**: By restricting Realtime WebSockets to kitchen displays (1–5 tablets per venue) and routing all customer AR menu views and order submissions through stateless REST, TableLens operates comfortably within Supabase free-tier limits (200 concurrent WebSockets, 2M messages/month) across dozens of active dining establishments.
- **Deterministic Storage Convention**: Dish assets are stored deterministically at `{venue_id}/{dish_id}.glb`, `{venue_id}/{dish_id}.jpg`, and `{venue_id}/{dish_id}.usdz`. Replacing an asset overwrites the existing file path, and deleting a dish removes the corresponding storage objects.
- **Local Storage Order Rescan Invalidation**: Customer order tokens cached in `localStorage` under `{venue_id}_{table_number}` expire naturally after 6 hours or upon manual cart clearing, ensuring subsequent dining parties at the same table start with a fresh slate.

