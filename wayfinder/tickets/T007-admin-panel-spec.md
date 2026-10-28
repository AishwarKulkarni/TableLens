---
id: T007
title: "Admin Panel spec — menu management, tables, QR generation"
type: grilling
status: done
assigned: -
blocked-by: [T002, T003]
blocks: [T010]
---

# T007: Admin Panel Spec — Menu Management, Tables, & QR Generation

<!-- label: wayfinder:ticket:T007 -->

## Executive Summary

The **TableLens Admin Panel** is the operational command center used by restaurant and café owners. Built in Flutter Web, it provides complete management of the venue's menu (categories, dishes, 3D GLB/USDZ models, and photos), dining tables, QR code generation, order auditing, and venue settings.

This specification details the complete user interface, screen layouts, responsive behaviors, validation rules, database interactions, and asset lifecycles required to build the Admin Panel.

---

## 📐 Information Architecture & Shell Layout

The Admin Panel operates under `/admin/*` on a single-page application router (`go_router`) with persistent navigation.

### Desktop Layout (Viewport Width ≥ 768px)

```
+----------------------------------------------------------------------------------------------------+
| TABLELENS ADMIN PANEL                                                           [View Live Menu ↗] |
+---------------------+------------------------------------------------------------------------------+
| [Logo] TableLens    | TOP BAR: [Trattoria Bella]                   [👨‍🍳 Kitchen View]  [👤 Owner ▾] |
+---------------------+------------------------------------------------------------------------------+
| 📊 Dashboard        | BREADCRUMBS: Admin > Menu Management                                         |
| 🍽️ Menu Management  |                                                                              |
| 🪑 Tables & QR      | MAIN CONTENT AREA                                                            |
| 📜 Order History    | (Responsive canvas, max-width 1280px centered)                               |
| ⚙️ Venue Settings   |                                                                              |
|                     |                                                                              |
| ------------------- |                                                                              |
| 👨‍🍳 Kitchen Display |                                                                              |
| 🚪 Sign Out         |                                                                              |
+---------------------+------------------------------------------------------------------------------+
```

### Mobile Layout (Viewport Width < 768px)

```
+--------------------------------------------------------------------+
| [≡] TableLens: Trattoria Bella                  [👨‍🍳] [👤 ▾]        |
+--------------------------------------------------------------------+
| (Off-canvas drawer opens on [≡] tap containing navigation items)   |
| MAIN CONTENT AREA (Single-column card stack)                       |
+--------------------------------------------------------------------+
```

- **Sidebar (Desktop)**: Fixed 240px width, dark background (`#111827`), white text. Active route highlighted with primary accent pill.
- **Top Application Bar**: Fixed 64px height. Features:
  - Active Venue Name (e.g. *"Trattoria Bella"*).
  - External preview link: `"View Live Menu ↗"` (opens `/v/:slug/table/1` in a new browser tab).
  - Quick action shortcut: `"Kitchen View"` (opens `/kitchen`).
  - Owner profile dropdown with email display and `"Sign Out"` action.
- **Mobile Navigation**: Collapses sidebar into an off-canvas drawer triggered by hamburger icon.

---

## 🔐 1. Authentication & Route Security

### Login Screen (`/login`)

```
+--------------------------------------------------------------------+
|                                                                    |
|                       +----------------------+                     |
|                       |  [TableLens Logo]    |                     |
|                       |  Sign in to Venue    |                     |
|                       |                      |                     |
|                       |  Email Address       |                     |
|                       |  [owner@bistro.com ] |                     |
|                       |                      |                     |
|                       |  Password            |                     |
|                       |  [•••••••••••••••••] |                     |
|                       |                      |                     |
|                       |  [  Sign In Button ] |                     |
|                       |                      |                     |
|                       |  Forgot password?    |                     |
|                       |  Contact support     |                     |
|                       +----------------------+                     |
|                                                                    |
+--------------------------------------------------------------------+
```

- **URL**: `https://tablelens.app/login` (with optional `?redirect=/admin`).
- **Auth Provider**: Supabase Auth via email and password (`supabase.auth.signInWithPassword`).
- **Session Persistence**: JWT access tokens and refresh tokens cached automatically in browser `localStorage`.
- **Password Recovery in v1**: Automated self-service email recovery is deferred to v2. Login card displays: *"Forgot password? Contact support@tablelens.app"*.
- **Route Guards**:
  - Unauthenticated access to `/admin/*` or `/kitchen` redirects to `/login?redirect=${current_path}`.
  - Authenticated users with `profiles.venue_id == null` redirect to `/onboarding`.
  - Authenticated users attempting to visit `/login` redirect to `/admin`.

---

## 📊 2. Dashboard Overview (`/admin`)

The operational homepage immediately after sign-in.

```
+----------------------------------------------------------------------------------------------------+
| Admin > Dashboard Overview                                                                         |
+----------------------------------------------------------------------------------------------------+
| [ 📦 Today's Orders ]       | [ 💰 Today's Revenue ]       | [ 🪑 Active Tables ]                  |
| 42 orders                   | ₹ 18,450.00                  | 12 tables configured                  |
| +15% vs yesterday           | Average ticket ₹ 439.00      | 100% QR active                        |
+----------------------------------------------------------------------------------------------------+
| QUICK ACTIONS:  [ + New Dish ]   [ + Add Table ]   [ 👨‍🍳 Launch Kitchen Display ]                   |
+----------------------------------------------------------------------------------------------------+
| RECENT ORDERS                                                                   [View All History] |
| -------------------------------------------------------------------------------------------------- |
| Order ID    Table       Time             Items                           Total      Status         |
| #A9F2       Table 4     3 mins ago       2x Margherita, 1x Tiramisu     ₹ 850      [ Pending ]    |
| #8D1B       Table 1     12 mins ago      1x Penne Arrabiata             ₹ 320      [ Pending ]    |
| #3C0A       Table 8     25 mins ago      2x Espresso, 1x Cannoli        ₹ 410      [ Done ]       |
| #2F99       Table 2     44 mins ago      1x Quattro Formaggi            ₹ 520      [ Done ]       |
| #11E4       Table 6     58 mins ago      3x Caesar Salad, 2x Soda       ₹ 680      [ Done ]       |
+----------------------------------------------------------------------------------------------------+
```

### Metrics & Calculations
1. **Today's Orders**: Count of orders where `venue_id = current_user_venue_id()` and `submitted_at >= CURRENT_DATE 00:00:00`.
2. **Today's Revenue**: Sum of `line_items.dish_price_snapshot * line_items.quantity` for today's orders. Divided by 100 and displayed in venue currency (`INR` in v1).
3. **Active Tables**: Count of rows in `tables` for current venue.
4. **Recent Orders**: SQL query fetching the top 5 records from `orders` joined with `line_items`, ordered by `submitted_at DESC`.

---

## 🍽️ 3. Menu Management (`/admin/menu`)

Complete control over categories, dish listings, pricing, and 3D/photo asset associations.

```
+----------------------------------------------------------------------------------------------------+
| Admin > Menu Management                                      [ + Add Category ]  [ + New Dish ]    |
+----------------------------------------------------------------------------------------------------+
| CATEGORIES:  [:: Starters (6)]  [:: Mains (12)]*  [:: Desserts (4)]  [:: Beverages (8)]            |
+----------------------------------------------------------------------------------------------------+
| Showing 12 dishes in "Mains"                                               [Drag to Reorder Active] |
|                                                                                                    |
| [::] [Thumb] Margherita Pizza                     ₹ 450.00   Available: [ ON ]   [ 3D GLB ] [Edit] |
|      Classic Neapolitan pizza with San Marzano tomatoes, fresh mozzarella, basil.                  |
|                                                                                                    |
| [::] [Thumb] Truffle Mushroom Risotto             ₹ 620.00   Available: [ ON ]   [ 3D GLB ] [Edit] |
|      Creamy Arborio rice with wild porcini, white truffle oil, and aged parmesan.                  |
|                                                                                                    |
| [::] [Thumb] Grilled Salmon Steak                 ₹ 780.00   Available: [OFF ]   [ Photo ]  [Edit] |
|      Wild caught salmon with asparagus and lemon-butter sauce.              (Sold Out)             |
+----------------------------------------------------------------------------------------------------+
```

### Category Operations
- **Category Tabs**: Horizontal scrollable list ordered by `categories.sort_order`.
- **Drag-to-Reorder**: Categories feature drag handles (`::`). Dragging reorders tabs and triggers an optimistic debounced database update spacing `sort_order` by 10 (`10, 20, 30...`).
- **Add Category**: Modal prompt requesting Category Name (1–40 chars). Sets `sort_order = MAX(sort_order) + 10`.
- **Category Deletion Guard**:
  - Because `dishes.category_id` uses `ON DELETE CASCADE`, the Admin Panel **strictly blocks deleting non-empty categories**.
  - If `dishes_count > 0`: The delete icon is disabled with tooltip: *"Move or delete all dishes in this category first"*.
  - If `dishes_count == 0`: Delete button prompts: *"Delete empty category '{Name}'?"* and removes the record.

### Dish Operations
- **Drag-to-Reorder**: Dishes within the active category can be reordered via drag handles, batch updating `dishes.sort_order` in steps of 10.
- **Availability Toggle (`is_available`)**:
  - Instant toggle switch directly on the dish row.
  - **Admin View**: When `false`, dish card opacity drops to 60% with a prominent *"Sold Out"* badge.
  - **Customer AR Viewer**: The dish remains visible in the category carousel with a translucent *"Sold Out"* overlay badge; the *"Add to Cart"* button is disabled with text *"Item Unavailable"*. This prevents customer confusion when items are temporarily out of stock.

---

## 📝 4. Add / Edit Dish Slide-Over Drawer

Clicking `+ New Dish` or `Edit` opens a 480px wide sliding drawer from the right.

```
+--------------------------------------------------------------------+
| [X] Edit Dish: Margherita Pizza                                    |
+--------------------------------------------------------------------+
| Dish Name *                                                        |
| [ Margherita Pizza                                               ] |
| (16/60 characters)                                                 |
|                                                                    |
| Category *                                                         |
| [ Mains                                                          ▾]|
|                                                                    |
| Price (INR) *                                                      |
| [ ₹ 450.00                                                       ] |
| (Stored as 45000 paise in database)                                |
|                                                                    |
| Description                                                        |
| [ Classic Neapolitan pizza with San Marzano tomatoes, fresh      ] |
| [ mozzarella, and aromatic basil leaves.                         ] |
| (92/250 characters)                                                |
|                                                                    |
| Availability                                                       |
| [ ON ] Item is currently available for ordering                    |
|                                                                    |
| Dish Photo (Fallback & Thumbnail)                                  |
| +----------------------------------------------------------------+ |
| | [ Photo Preview: margherita.jpg ]             [ Replace Photo ]| |
| | Max 5 MB (JPG, PNG, WEBP)                     [ Remove Photo  ]| |
| +----------------------------------------------------------------+ |
|                                                                    |
| 3D Model (GLB for WebXR & Android)                                 |
| +----------------------------------------------------------------+ |
| | [ 🧊 3D Model: margherita.glb (2.4 MB) ]        [ Replace GLB ]| |
| | ✓ Ready for AR Viewer                         [ Remove Model  ]| |
| | Note: File size under 3 MB budget.                             | |
| +----------------------------------------------------------------+ |
|                                                                    |
| iOS AR Quick Look Model (USDZ) - Optional                          |
| +----------------------------------------------------------------+ |
| | [ + Upload .usdz file (Max 10 MB)                            ] | |
| | Used for native iOS Safari AR Quick Look overlay.              | |
| +----------------------------------------------------------------+ |
|                                                                    |
| [ Cancel ]                                         [ Save Dish ]   |
+--------------------------------------------------------------------+
```

### Form Fields & Validation Rules

| Field | Type | Validation Rules | Database Target |
|---|---|---|---|
| **Dish Name** | Text input | Required, 1–60 characters. | `dishes.name` |
| **Category** | Dropdown | Required, foreign key UUID to `categories.id`. | `dishes.category_id` |
| **Price** | Decimal input | Required, positive decimal up to `99,999.00`. Auto-converts to integer paise: `round(val * 100)`. | `dishes.price` |
| **Description** | Textarea | Optional, max 250 characters. | `dishes.description` |
| **Availability** | Switch | Boolean, default `true`. | `dishes.is_available` |
| **Photo Upload** | File Dropzone | Optional, max 5 MB, MIME types: `image/jpeg`, `image/png`, `image/webp`. Uploads to `dish-photos`. | `dishes.photo_path` |
| **GLB Model** | File Dropzone | Optional, max 10 MB. MIME types: `model/gltf-binary`, `application/octet-stream`. Soft-warning banner if file > 3 MB. Uploads to `dish-models`. | `dishes.model_path` |
| **USDZ Model** | File Dropzone | Optional, max 10 MB. MIME type: `model/vnd.usdz+zip`. Uploads to `dish-models`. | `dishes.usdz_path` |

### Asset Storage Lifecycle
- **Deterministic Storage Paths**:
  - Photos: `dish-photos/{venue_id}/{dish_id}.jpg`
  - GLB Models: `dish-models/{venue_id}/{dish_id}.glb`
  - USDZ Models: `dish-models/{venue_id}/{dish_id}.usdz`
- **Immediate Upload on File Select**: Files upload directly to Supabase Storage upon selection, showing an inline percentage progress bar.
- **Replacements**: Overwrites the deterministic path with updated asset bytes.
- **Explicit Removal**: Tapping *"Remove Model"* or *"Remove Photo"* deletes the object from the Supabase bucket via `storage.from(bucket).remove([path])` and resets the DB column to `NULL`.

---

## 🪑 5. Table Management & QR Code Generation (`/admin/tables`)

Manage physical dining tables and produce printable QR standees.

```
+----------------------------------------------------------------------------------------------------+
| Admin > Table Management                         [ + Add Table ]   [ 📥 Download All QRs (PDF) ]   |
+----------------------------------------------------------------------------------------------------+
| +----------------------+  +----------------------+  +----------------------+  +------------------+ |
| | TABLE 1              |  | TABLE 2              |  | TABLE 3              |  | TABLE 4          | |
| | URL: .../table/1     |  | URL: .../table/2     |  | URL: .../table/3     |  | URL: .../table/4 | |
| | Orders: 14 today     |  | Orders: 8 today      |  | Orders: 0 (New)      |  | Orders: 19 today | |
| |                      |  |                      |  |                      |  |                  | |
| | [ 📥 Download PNG ]  |  | [ 📥 Download PNG ]  |  | [ 📥 Download PNG ]  |  | [ 📥 Download ]  | |
| | [ 🗑️ Delete (Off) ]  |  | [ 🗑️ Delete (Off) ]  |  | [ 🗑️ Delete (Active)]|  | [ 🗑️ Delete ]   | |
| +----------------------+  +----------------------+  +----------------------+  +------------------+ |
+----------------------------------------------------------------------------------------------------+
```

### Table Numbering & Creation
- **Auto-Increment**: Clicking `+ Add Table` pre-populates the next sequential integer (`MAX(table_number) + 1`).
- **Custom Override**: Owner can manually type any positive integer not already allocated.
- **Uniqueness**: Enforced by composite unique constraint `uq_tables_venue_table_number (venue_id, table_number)`.

### Table Deletion Safety (`ON DELETE RESTRICT`)
- Postgres schema enforces `ON DELETE RESTRICT` on `orders.table_id`.
- **UI Safety Guard**:
  - Tables with **≥ 1 historical order**: Delete icon is disabled with tooltip: *"Cannot delete a table with order history"*.
  - Tables with **0 historical orders**: Delete icon is enabled. Clicking prompts: *"Are you sure you want to delete Table {N}?"*.

### QR Generation Specifications
1. **Canonical QR Payload**: Encodes the pure URL `https://tablelens.app/v/{venue-slug}/table/{table-number}` without extra query parameters to minimize QR matrix density for faster camera autofocus.
2. **Single Download (300 DPI PNG)**:
   - Generated client-side using Flutter `qr_flutter` + Canvas painting.
   - 1200 x 1800 px PNG at 300 DPI suitable for professional table tents.
   - Includes: Venue Name, bold Table Number, QR matrix, and instructions *"Scan to View 3D Menu & Order"*.
3. **Batch Export ("Download All QRs" - A4 PDF)**:
   - Generated client-side using `pdf` and `printing` Flutter packages.
   - Multi-page A4 document with 4 table standees per page arranged in a 2x2 grid (~105mm x 148mm A6 postcard format).
   - Card outline includes light dashed cut lines (`---`) for scissors/guillotine trimming.

```
+-------------------------------------------------------------+
| A4 BATCH QR PRINT SHEET (4 STANDEES PER PAGE)               |
+------------------------------+------------------------------+
| - - - - - - - - - - - - - -  | - - - - - - - - - - - - - -  |
|       TRATTORIA BELLA        |       TRATTORIA BELLA        |
|                              |                              |
|           TABLE 1            |           TABLE 2            |
|                              |                              |
|          +---------+         |          +---------+         |
|          | QR CODE |         |          | QR CODE |         |
|          +---------+         |          +---------+         |
|                              |                              |
|   1. Scan with camera        |   1. Scan with camera        |
|   2. View 3D Menu on table   |   2. View 3D Menu on table   |
|   3. Order directly          |   3. Order directly          |
| - - - - - - - - - - - - - -  | - - - - - - - - - - - - - -  |
+------------------------------+------------------------------+
|       TRATTORIA BELLA        |       TRATTORIA BELLA        |
|           TABLE 3            |           TABLE 4            |
|             ...              |             ...              |
+------------------------------+------------------------------+
```

---

## 📜 6. Order History & Audit (`/admin/orders`)

A retrospective ledger of all historical orders with financial snapshot auditing.

```
+----------------------------------------------------------------------------------------------------+
| Admin > Order History                                                                              |
+----------------------------------------------------------------------------------------------------+
| FILTERS: Date Range: [ Today ▾ ]   Table: [ All Tables ▾ ]   Status: [ All ▾ ]  [ 📥 Export CSV ]  |
+----------------------------------------------------------------------------------------------------+
| Order ID   Table   Submitted           Line Items Summary               Total      Status          |
| -------------------------------------------------------------------------------------------------- |
| ▼ #A9F2    T-4     Oct 28, 14:32:10    3 items                          ₹ 850.00   [ DONE ]        |
|   ├── 2x Margherita Pizza             @ ₹ 350.00 ea  = ₹ 700.00   (Note: "Extra crispy crust")     |
|   └── 1x Tiramisu                     @ ₹ 150.00 ea  = ₹ 150.00                                    |
|                                                                                                    |
| ▶ #8D1B    T-1     Oct 28, 14:15:02    1 item                           ₹ 320.00   [ DONE ]        |
| ▶ #3C0A    T-8     Oct 28, 13:48:22    3 items                          ₹ 410.00   [ DONE ]        |
+----------------------------------------------------------------------------------------------------+
| Page 1 of 14   [ < Previous ]  [ 1 ]  [ 2 ]  [ 3 ] ... [ 14 ]  [ Next > ]                          |
+----------------------------------------------------------------------------------------------------+
```

### Data Fetching & Capacity Rules
- **REST Pagination**: 20 orders per page sorted by `submitted_at DESC`.
- **Zero WebSocket Overhead**: History runs via standard REST queries (`supabase.from('orders').select('*, line_items(*)')`), preserving the Supabase free-tier 200 concurrent WebSocket limit exclusively for kitchen tablets.
- **Snapshot Display**: Line item names and prices are rendered exclusively from `line_items.dish_name_snapshot` and `line_items.dish_price_snapshot`, reflecting the exact price at order time even if the dish was later modified or deleted.

### CSV Export Schema
Clicking `Export to CSV` generates a client-side `.csv` file containing all orders matching the current filter:

```csv
order_id,table_number,submitted_at,status,total_amount,item_count,items_detail
"a9f234...",4,"2026-10-28 14:32:10","done",850.00,3,"2x Margherita Pizza (₹700.00); 1x Tiramisu (₹150.00)"
```

---

## ⚙️ 7. Venue Settings (`/admin/settings`)

A streamlined settings panel focused on core identifiers.

```
+----------------------------------------------------------------------------------------------------+
| Admin > Venue Settings                                                                             |
+----------------------------------------------------------------------------------------------------+
| GENERAL INFORMATION                                                                                |
|                                                                                                    |
| Venue Name *                                                                                       |
| [ Trattoria Bella                                                ]  [ Save Changes ]               |
|                                                                                                    |
| Venue Slug (Immutable URL Identifier)                                                              |
| [ trattoria-bella                                                ]  [ 📋 Copy Live URL ]           |
| Live Menu Base: https://tablelens.app/v/trattoria-bella                                            |
|                                                                                                    |
| Default Currency                                                                                   |
| [ INR (Indian Rupee)                                             ]  (Read-only in v1)              |
|                                                                                                    |
| ACCOUNT DETAILS                                                                                    |
|                                                                                                    |
| Owner Account Email                                                                                |
| [ owner@trattoriabella.com                                       ]  (Managed via Supabase Auth)    |
|                                                                                                    |
| (Note: Per-venue custom theme color pickers and logo uploads are scheduled for TableLens v2)      |
+----------------------------------------------------------------------------------------------------+
```

- **Venue Name**: Editable text field. Updating triggers `UPDATE venues SET name = :name WHERE id = :venue_id`.
- **Venue Slug**: Read-only display of the immutable slug. Includes a one-click button copying `https://tablelens.app/v/{slug}` to the clipboard.
- **Currency**: Displays `INR` (read-only for v1).
- **Theming & Logo**: Custom colors and logos are explicitly deferred to v2 per `MAP.md` decisions (`venues.theme` is a placeholder column currently set to `NULL`).

---

## 🛠️ Flutter Web Implementation Architecture

### Recommended Dependencies
```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_web_plugins:
    sdk: flutter
  supabase_flutter: ^2.8.0
  go_router: ^14.0.0
  qr_flutter: ^4.1.0
  pdf: ^3.10.8
  printing: ^5.11.0
  file_picker: ^8.0.0
```

### State Management & Data Flow
- **Repositories**:
  - `MenuRepository`: Handles category CRUD, dish CRUD, drag-reorder batch RPCs, and asset uploads to `dish-photos` and `dish-models`.
  - `TableRepository`: Handles table provisioning, deletion checks, and QR canvas rendering.
  - `OrderAuditRepository`: Handles paginated REST fetching and CSV export generation.
- **Realtime Isolation**: Admin panel queries remain REST-based, while the dedicated Kitchen Dashboard (`/kitchen`) subscribes to Postgres Changes over WebSockets.

---

## 🏁 Verification & Acceptance Criteria

1. **Auth & Guards**:
   - `/admin` redirects unauthenticated users to `/login`.
   - Successful login persists session across browser reloads.
2. **Category Cascade Protection**:
   - Deleting a category containing dishes is disabled and displays an explanatory tooltip.
   - Deleting an empty category succeeds cleanly.
3. **Dish Asset Pipeline**:
   - GLB model uploads validate under 10 MB and display a soft warning if > 3 MB.
   - Photos upload to `dish-photos/{venue_id}/{dish_id}.jpg`.
   - Marking a dish unavailable renders the *"Sold Out"* badge on both Admin and AR Viewer without removing the dish from the carousel.
4. **Table Deletion Protection**:
   - Attempting to delete a table with recorded orders is blocked by the UI with a descriptive warning.
   - Deleting a freshly created table with 0 orders succeeds.
5. **QR Code Output**:
   - Single table download outputs a 300 DPI PNG encoding the exact canonical route.
   - Batch export downloads an A4 PDF with 4 cards per page and cut guides.
6. **Order History**:
   - Orders display historical snapshots (`dish_name_snapshot`, `dish_price_snapshot`) regardless of current dish state.
   - CSV export downloads a valid spreadsheet.
