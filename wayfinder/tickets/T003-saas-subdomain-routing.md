---
id: T003
title: "SaaS routing and hosting architecture"
type: grilling
status: done
assigned: -
blocked-by: []
blocks: [T007, T009, T010]
---

## Question

How does TableLens route each customer to the correct Venue and Table, host the Flutter Web application, structure internal routes, and handle deep linking from QR codes?

---

## ✅ Decisions

### 1. URL Architecture & Routing Strategy

- **Canonical URL Format (v1)**: Path-based routing is the primary, canonical URL format for TableLens v1:
  ```
  https://tablelens.app/v/{venue-slug}/table/{table-number}
  ```
  - **Rationale**: Wildcard subdomains (`*.tablelens.app`) require paid plans on Vercel/Netlify ($20/mo) or complex reverse proxy workers, and do not resolve locally during development without hosts-file modifications. Path routing works universally across all free static hosting platforms and on `localhost:<port>`.
- **Hybrid Subdomain Extraction**: The Flutter router inspects `Uri.base.host`. If a venue subdomain is detected (e.g. `pizza-palace.tablelens.app/table/3`), the router internally normalizes it to `/v/pizza-palace/table/3`. The rest of the app codebase, state management, and widgets only ever need to implement and test a single unified route definition.
- **Path URL Strategy**: Flutter Web uses `usePathUrlStrategy()` from `flutter_web_plugins/url_strategy.dart` to eliminate the default hash fragment (`/#/`), ensuring standard HTML5 browser history and clean links.

### 2. Hosting & Deployment (Cloudflare Pages)

- **Hosting Platform**: **Cloudflare Pages** (free tier).
  - Unlimited bandwidth on free tier.
  - 500 builds per month with instant Git preview deployments.
  - Free custom domain integration with Cloudflare DNS.
  - Fast edge CDN caching for static Flutter web bundles (`main.dart.js`, `.wasm`, canvas assets).
- **SPA Rewrite Rule**: To support deep linking and browser page refreshes without 404 errors, a `web/_redirects` file is included in the build output:
  ```
  /* /index.html 200
  ```
- **Android App Links**: Static `.well-known/assetlinks.json` is deployed on Cloudflare Pages so scanning a table QR code on Android automatically opens the native Flutter Android companion app (ARCore/Filament) if installed, while seamlessly falling back to Chrome WebXR if not.

### 3. Route Map & Access Control

TableLens is deployed as a **single hosted Flutter Web build** serving customer AR viewers, venue owners, and kitchen staff.

- **Routing Engine**: `go_router` (declarative, Wasm-compatible via `Uri.base`, built-in parameter parsing and redirect guards).
- **Route Hierarchy**:
  | Route | Access | Purpose |
  |---|---|---|
  | `/` | Public | Redirects to `/admin` |
  | `/login` | Public | Supabase Auth login screen (captures `?redirect={target}`) |
  | `/onboarding` | Authenticated | Venue creation & slug selection (interception route for new users with `profiles.venue_id = NULL`) |
  | `/admin` | Authenticated (Owner) | Admin Dashboard overview |
  | `/admin/menu` | Authenticated (Owner) | Menu management (Categories & Dishes, GLB & photo uploads) |
  | `/admin/tables` | Authenticated (Owner) | Table management & printable QR code generation |
  | `/admin/orders` | Authenticated (Owner) | Past order history and analytics |
  | `/kitchen` | Authenticated (Owner) | Live kitchen order board; auto-filtered by `profiles.venue_id` via Supabase Realtime |
  | `/v/:slug/table/:tableNumber` | Public | Customer AR Viewer and ordering interface |
  | `/*` | Public | 404 Route Not Found screen |

- **Guard & Redirect Rules**:
  1. **Unauthenticated access** to `/admin/*` or `/kitchen` redirects to `/login?redirect={target}`.
  2. **Authenticated user with `profiles.venue_id == null`** redirects to `/onboarding`.
  3. **Customer table routes** (`/v/:slug/table/:tableNumber`) bypass all auth checks.
  4. **Kitchen access model (v1)**: Kitchen staff device runs an authenticated session using the Venue Owner's Supabase credentials. The screen automatically reads `profiles.venue_id` to establish the filtered Realtime channel. Dedicated kitchen staff PINs/roles are deferred to v2.

### 4. QR Code Encoding & Environment Configuration

- **QR Code Payload**: Printable table QR codes encode clean URLs without tracking query parameters to minimize QR code matrix density and maximize camera scanning speed in dim restaurant lighting:
  ```
  https://{BASE_URL}/v/{venue-slug}/table/{table-number}
  ```
- **Environment Parameterization**: `BASE_URL` is parameterized via `--dart-define=BASE_URL=tablelens.app`.
  - In production release builds: Defaults to `tablelens.app`.
  - In local development: Falls back to `Uri.base.origin` if not explicitly specified.
  - Ensures preview/staging admin panels do not accidentally bake staging URLs into printable QR codes.

### 5. Resolution Pipeline & Hydration

When a customer opens `/v/:slug/table/:tableNumber`:

```mermaid
sequenceDiagram
    autonumber
    actor Customer as Customer Browser
    participant Router as go_router
    participant Bootstrap as RouteBootstrapController
    participant Supabase as Supabase DB
    participant LocalStorage as Browser localStorage
    participant AR as AR Viewer Screen

    Customer->>Router: GET /v/:slug/table/:n
    Router->>Bootstrap: Mount with slug & tableNumber
    Bootstrap->>Supabase: SELECT * FROM venues WHERE slug = :slug AND deleted_at IS NULL
    alt Venue Not Found
        Bootstrap-->>Customer: Render VenueNotFoundScreen
    else Venue Found
        Bootstrap->>Supabase: SELECT * FROM tables WHERE venue_id = :venueId AND table_number = :n
        alt Table Not Found
            Bootstrap-->>Customer: Render TableNotFoundScreen
        else Table Valid
            par Load Menu
                Bootstrap->>Supabase: Fetch Categories & Dishes for venue
            and Check Active Order
                Bootstrap->>LocalStorage: Check key '{venueId}_{tableNumber}'
            end
            Bootstrap-->>AR: Mount AR Viewer (Menu + Active Order State)
        end
    end
```

- **Error States**:
  - **`VenueNotFoundScreen`**: "Restaurant Not Found. The link you scanned may be outdated or mistyped." Provides a button to TableLens home.
  - **`TableNotFoundScreen`**: "{Venue Name} — Table #{n} is not configured. Please check with your server." Provides a refresh option.
- **Session Hydration**: If `localStorage` holds a recent order ID for `{venue_id}_{table_number}`, the viewer displays the submitted order summary with the option to browse the menu and add further items.
