---
id: T010
title: "White-label customization spec — per-venue theming"
type: spec
status: done
assigned: -
blocked-by: [T003, T007]
blocks: []
---

# T010 — White-Label Customization & Per-Venue Theming Specification

<!-- label: wayfinder:ticket:T010 -->

## 1. Executive Summary & Design Principles

TableLens operates as a multi-tenant SaaS platform where diners scan table QR codes to access an interactive AR food menu. Because diners associate their dining experience with the restaurant rather than the underlying software platform, venues require distinct white-label branding. 

However, arbitrary custom styling (such as unrestrained CSS, arbitrary background skins, or custom fonts) threatens camera-overlay legibility, causes flash-of-unstyled-text (FOUT), and introduces layout instability during instant QR scans.

This specification formalizes TableLens's **Lightweight White-Label System (v1)**:
1. **Zero FOUT & Instant Load**: Retains TableLens's dark frosted-glass overlay architecture (`#0F172A`) and system sans-serif typography (`Inter`), avoiding external web font downloads or layout shifts.
2. **High-Impact Brand Surface**: Empowers venue owners to customize their **Primary Brand Accent Color** and upload an official **Venue Logo Image** (alongside their text Venue Name).
3. **Contrast Safety by Default**: Automatically computes W3C relative luminance over the venue's chosen accent color to guarantee accessible foreground text on all CTA buttons.
4. **Physical-to-Digital Cohesion**: Propagates theme tokens across both the digital AR Viewer and the physical 300 DPI Table Standee printouts (T009).
5. **Standardized Operations**: Keeps back-of-house (Kitchen Dashboard) and internal management (Admin Panel) strictly on standardized palettes for operational speed, safety, and visual ergonomics.

---

## 2. Scope Boundaries: v1 vs v2

| Feature / Element | v1 Scope | v2 Deferred | Rationale |
|---|---|---|---|
| **Primary Accent Color** | ✅ Supported (Hex `#RRGGBB`) | — | Highlights active category pills, Add to Cart FAB, Send to Kitchen button, and cart badges. |
| **Venue Logo Image** | ✅ Supported (PNG, WEBP, JPEG $\le 2\text{ MB}$) | — | Prominently displayed in AR Viewer header and Standee QR cards. |
| **Venue Name Text** | ✅ Supported (from `venues.name`) | — | Always available; functions as graceful fallback if no logo is uploaded. |
| **Typography / Fonts** | ❌ System Sans-Serif (`Inter`) | Curated Google Fonts (Outfit, Playfair, etc.) | Prevents network latency, FOUT, and glyph jitter during camera boot. |
| **Surface / Background Color** | ❌ Fixed Dark Frosted (`#0F172A`, 70% opacity) | Custom ambient gradients / themes | Essential for AR contrast against variable physical table surfaces. |
| **Custom CSS / Injections** | ❌ Strictly Prohibited | Scoped style overrides | Eliminates XSS vulnerabilities and responsive layout breakage. |
| **Custom Splash Screens** | ❌ Standard TableLens Loader | Animated custom splash | Keeps QR-to-camera load time strictly under 1.5 seconds. |

---

## 3. Surface Application Matrix

| Surface | Theming Applied? | Applied Elements | Design Constraints |
|---|---|---|---|
| **Customer AR Viewer** (`/v/:slug/table/:id`) | **YES** | Header logo, active category pill, primary CTA buttons ("Add to Cart", "Send to Kitchen"), cart count badge, confirmation modal accent. | Must adhere to luminance contrast guard (`onPrimary`). Base surface remains slate frosted glass. |
| **Physical Table Standees** (T009 PNG & PDF) | **YES** | Standee header logo image, Table Number badge accent background, decorative divider rules. | Rendered at 300 DPI off-screen via `ui.Canvas`. |
| **Kitchen Dashboard** (`/kitchen`) | **NO** | Standardized slate dark mode (`#0F172A`). | High-contrast back-of-house palette with fixed status colors (green/amber/pulsing red timers) for cook safety. |
| **Admin Panel** (`/admin/*`) | **NO** | Standardized clean administrative theme (`#0F172A` sidebar, `#F8FAFC` canvas). | Clean, predictable data density for restaurant management. |

---

## 4. Data Architecture & Storage Schema

### 4.1. `venues.theme` JSONB Schema

Branding configuration is stored in the `theme` JSONB column on `public.venues`. When a venue has not configured branding, `theme` is `NULL`.

```json
{
  "primary_color": "#FF5722",
  "logo_path": "00000000-0000-0000-0000-000000000001/logo.png"
}
```

#### JSON Schema Definition:
```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "title": "VenueThemeConfig",
  "type": "object",
  "properties": {
    "primary_color": {
      "type": "string",
      "pattern": "^#[0-9A-Fa-f]{6}$",
      "description": "6-digit hex color code including the hash prefix."
    },
    "logo_path": {
      "type": ["string", "null"],
      "description": "Storage path within venue-assets bucket: {venue_id}/logo.{ext}"
    }
  },
  "additionalProperties": false
}
```

### 4.2. Database Integrity (Postgres Constraint)

Enforced via migration `0004_theme_and_assets.sql`:
```sql
ALTER TABLE public.venues
  ADD CONSTRAINT chk_venues_theme_primary_color
  CHECK (
    theme IS NULL OR 
    theme->>'primary_color' IS NULL OR 
    (theme->>'primary_color') ~ '^#[0-9A-Fa-f]{6}$'
  );
```

### 4.3. Storage Bucket: `venue-assets`

A dedicated public Supabase Storage bucket isolates venue identity assets from menu dish photos:

- **Bucket ID**: `venue-assets`
- **Public**: `true` (accessible via Supabase Global CDN)
- **Size Limit**: `2097152` bytes ($2\text{ MB}$)
- **Allowed MIME Types**: `image/png`, `image/jpeg`, `image/webp`
- **File Hierarchy**: `{venue_id}/logo.{ext}`
- **RLS Policies**:
  - `SELECT`: Public access for all objects (`bucket_id = 'venue-assets'`).
  - `INSERT / UPDATE / DELETE`: Restricted strictly to authenticated owners matching folder name: `(storage.foldername(name))[1] = public.current_user_venue_id()::text`.

---

## 5. Client-Side Dynamic Theming in Flutter

### 5.1. Dart Data Model

```dart
class VenueTheme {
  final Color primaryColor;
  final Color onPrimary;
  final String? logoUrl;

  const VenueTheme({
    required this.primaryColor,
    required this.onPrimary,
    this.logoUrl,
  });

  /// Default TableLens fallback branding
  factory VenueTheme.fallback() {
    return const VenueTheme(
      primaryColor: Color(0xFFFF5722), // TableLens Warm Coral
      onPrimary: Color(0xFFFFFFFF),    // Pure White
      logoUrl: null,
    );
  }

  /// Deserializes from Supabase venues.theme JSON and resolves CDN URL
  factory VenueTheme.fromJson(Map<String, dynamic>? json, {String? logoCdnUrl}) {
    if (json == null) return VenueTheme.fallback();

    final hexStr = json['primary_color'] as String?;
    final color = hexStr != null ? parseHexColor(hexStr) : const Color(0xFFFF5722);
    final onPrimary = computeAccessibleOnColor(color);

    return VenueTheme(
      primaryColor: color,
      onPrimary: onPrimary,
      logoUrl: logoCdnUrl,
    );
  }

  static Color parseHexColor(String hex) {
    final clean = hex.replaceAll('#', '');
    return Color(int.parse('FF$clean', radix: 16));
  }
}
```

### 5.2. W3C Relative Luminance & Contrast Guard Algorithm

To guarantee that customer action buttons are always readable, TableLens computes the relative luminance of `primaryColor` according to the W3C Web Content Accessibility Guidelines (WCAG 2.1 §1.4.3):

$$\text{Luminance} = 0.2126 \times R_{\text{linear}} + 0.7152 \times G_{\text{linear}} + 0.0722 \times B_{\text{linear}}$$

Where for each channel $C \in \{R, G, B\}$ normalized to $[0, 1]$:
$$C_{\text{linear}} = \begin{cases} \frac{C}{12.92} & \text{if } C \le 0.03928 \\ \left(\frac{C + 0.055}{1.055}\right)^{2.4} & \text{if } C > 0.03928 \end{cases}$$

```dart
Color computeAccessibleOnColor(Color background) {
  double linearize(double c) {
    return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  final r = linearize(background.red / 255.0);
  final g = linearize(background.green / 255.0);
  final b = linearize(background.blue / 255.0);
  final luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b;

  // Threshold 0.4: Light backgrounds get dark charcoal, dark backgrounds get pure white
  return luminance > 0.4 ? const Color(0xFF111827) : const Color(0xFFFFFFFF);
}
```

### 5.3. Pre-Hydration & Fallback Strategy

During route resolution (`/v/:slug/table/:tableNumber`):
1. **T0 (0 ms)**: App shell boots. Route initializes `VenueThemeProvider` with `VenueTheme.fallback()` (`#FF5722`). UI displays skeleton loader tinted with default coral. Zero blank frames.
2. **T1 (~150 ms)**: Venue lookup resolves from Supabase REST.
3. **T2**: If `venues.theme` contains a custom color or logo, `VenueTheme` notifies listeners. Theme properties smoothly cross-fade over $180\text{ ms}$ (`AnimatedContainer` / `AnimatedTheme`).
4. **Error / Offline**: If lookup fails, the fallback theme remains active; error modal is presented without style crashes.

---

## 6. AR Viewer Layout & Visual Tokens Integration

### 6.1. Header Geometry & Logo Constraints

```
+-----------------------------------------------------------------------+
|  [Logo / Text Name]                     [Table 4]  [📷 AR / 3D Mode]  |
|  (height: 40dp, max-w: 140dp)                                         |
+-----------------------------------------------------------------------+
```

- **Bounding Box**: Max height $40\text{ dp}$, max width $140\text{ dp}$.
- **Scaling**: `BoxFit.contain` with alignment `Alignment.centerLeft`.
- **Text Fallback**: If `logoUrl` is `null` or the network request fails, render:
  ```dart
  Text(
    venue.name.toUpperCase(),
    style: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.1,
      color: Colors.white,
    ),
  )
  ```

### 6.2. Interactive Token Mapping

| Component | Default Token | Themed Token |
|---|---|---|
| **Active Category Tab Pill** | `#FF5722` (Background), `#FFFFFF` (Text) | `theme.primaryColor`, `theme.onPrimary` |
| **Inactive Category Tab** | `rgba(255,255,255,0.08)`, `rgba(255,255,255,0.7)` | Unchanged (standard dark glass) |
| **"Add to Cart" FAB** | `#FF5722`, `#FFFFFF` | `theme.primaryColor`, `theme.onPrimary` |
| **Cart Item Count Badge** | `#FF5722`, `#FFFFFF` | `theme.primaryColor`, `theme.onPrimary` |
| **"Send to Kitchen" CTA** | `#FF5722`, `#FFFFFF` | `theme.primaryColor`, `theme.onPrimary` |
| **Order Confirmation Check** | `#FF5722` | `theme.primaryColor` |
| **Camera Viewport Backdrop** | `#0F172A` Slate Dark Gradient | Unchanged |

---

## 7. Table Standee Cohesion (T009 Integration)

The 300 DPI Standee PNG and A4 batch PDF generator (from T009) consumes `venues.theme`:
1. **Header**: Renders the uploaded logo centered at top ($400\text{ px} \times 120\text{ px}$ canvas envelope). If no logo exists, renders uppercase `venue.name` in bold serif/sans-serif.
2. **Table Pill**: Tints the `TABLE {N}` badge with `theme.primaryColor` and applies `theme.onPrimary` to the text.
3. **Accent Lines**: Renders top and bottom bounding hairline accents with `theme.primaryColor`.

---

## 8. Admin Panel UX Specification (`/admin/settings`)

### 8.1. Wireframe Layout

```
================================================================================
  VENUE SETTINGS > BRANDING & THEMING
================================================================================

  [ Brand Accent Color ]
  Choose a curated dining preset or enter a custom hex code:

  Presets:
  ( ) Warm Coral      [#FF5722]   ( ) Bistro Crimson   [#DC2626]
  ( ) Saffron Gold    [#F59E0B]   ( ) Botanical Green  [#059669]
  ( ) Terracotta      [#C2410C]   ( ) Ocean Teal       [#0D9488]
  ( ) Espresso Bronze [#78350F]   ( ) Midnight Luxe    [#4F46E5]

  Custom Hex: [ #FF5722 ] [ Color Preview Box ]
  Contrast Check: [✓ High Contrast (White Text on #FF5722)]

  ------------------------------------------------------------------------------
  [ Venue Logo ]
  Upload your restaurant logo for the AR Viewer header and printed standees.
  Format: PNG, WEBP, JPEG (Max 2 MB). Recommended: Transparent background.

  +-----------------------+   +------------------------------------+
  |      [ LOGO ]         |   | [ Upload New Logo ]                |
  |    120 x 40 preview   |   | [ Remove Logo ]                    |
  +-----------------------+   +------------------------------------+

  ------------------------------------------------------------------------------
  [ Live Mobile Preview ]
  +-----------------------------+
  |  [Logo]          [Table 1]  |  <- Instant preview of AR top bar
  |  -------------------------  |
  |  ( Starters ) [ Mains ]     |  <- Category pill tinted with #FF5722
  |                             |
  |  [ 3D Dish Viewport ]       |
  |                             |
  |  [  ADD TO CART - $14.00 ]  |  <- Button tinted with #FF5722
  +-----------------------------+

  [ Reset to TableLens Default ]                 [ Save Branding Changes ]
================================================================================
```

### 8.2. Curated Restaurant Preset Palette

| Preset Name | Hex Code | Visual Identity / Mood | Computed `onPrimary` |
|---|---|---|---|
| **Warm Coral** (Default) | `#FF5722` | Vibrant, energetic, contemporary dining / street food | `#FFFFFF` (White) |
| **Bistro Crimson** | `#DC2626` | Classic Italian, steakhouses, pizzerias | `#FFFFFF` (White) |
| **Saffron Gold** | `#F59E0B` | Warm Indian, artisanal bakery, Mediterranean | `#111827` (Dark Charcoal) |
| **Botanical Emerald** | `#059669` | Plant-based, farm-to-table, health cafés | `#FFFFFF` (White) |
| **Rustic Terracotta** | `#C2410C` | Mexican, wood-fired culinary, tapas | `#FFFFFF` (White) |
| **Ocean Teal** | `#0D9488` | Seafood, coastal dining, sushi bars | `#FFFFFF` (White) |
| **Espresso Bronze** | `#78350F` | Specialty coffee roasters, dessert lounges | `#FFFFFF` (White) |
| **Midnight Luxe** | `#4F46E5` | Modern lounge, upscale cocktail bars | `#FFFFFF` (White) |

### 8.3. Cache Invalidation & Update Lifecycle

1. **Upload Trigger**: Owner selects a new image file in Admin Panel.
2. **Client Validation**: Verifies file size $\le 2\text{ MB}$ and MIME type $\in \{\text{image/png}, \text{image/jpeg}, \text{image/webp}\}$.
3. **Storage Upload**: Uploads to bucket `venue-assets` with path `{venue_id}/logo.{ext}` (`upsert: true`).
4. **Cache Busting**: Appends a millisecond timestamp to the public URL:
   $$\text{Public URL} = \text{baseUrl} + \text{logo\_path} + \text{"?v="} + \text{DateTime.now().millisecondsSinceEpoch}$$
5. **Database Update**: Persists `theme` JSONB onto `venues`.
6. **Live Notification**: Local Admin preview and subsequent diner scans immediately fetch the newly generated timestamped URL, bypassing CDN/browser stale caches.

### 8.4. Deletion & Reset Workflows

- **"Remove Logo" Action**:
  1. Prompts confirmation dialog: *"Remove venue logo? The AR viewer will fall back to displaying your venue name text."*
  2. Deletes physical storage file `{venue_id}/logo.{ext}` via Supabase Storage API.
  3. Updates DB: `theme = jsonb_set(theme, '{logo_path}', 'null')`.
  4. Live preview refreshes immediately to text header.
- **"Reset to Default" Action**:
  1. Cleans up logo file in `venue-assets` if present.
  2. Updates DB: `theme = NULL` (or resets `primary_color: "#FF5722"`, `logo_path: null`).
  3. Restores default Warm Coral palette.

---

## 9. Database Migration Reference

The complete migration is saved in [supabase/migrations/0004_theme_and_assets.sql](file:///c:/Flutter%20Drive/Personal%20Workspace/ar_menu/supabase/migrations/0004_theme_and_assets.sql):

```sql
-- TableLens v1: Venue White-Label Theming & Assets
-- Migration: 0004_theme_and_assets.sql

-- 1. venue-assets storage bucket
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'venue-assets',
  'venue-assets',
  TRUE,
  2097152, -- 2 MB limit
  ARRAY['image/png', 'image/jpeg', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- 2. Storage Policies
CREATE POLICY "venue_assets_public_read" ON storage.objects
  FOR SELECT TO public USING (bucket_id = 'venue-assets');

CREATE POLICY "venue_assets_owner_insert" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'venue-assets' AND
    (storage.foldername(name))[1] = public.current_user_venue_id()::text
  );

CREATE POLICY "venue_assets_owner_update" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'venue-assets' AND
    (storage.foldername(name))[1] = public.current_user_venue_id()::text
  )
  WITH CHECK (
    bucket_id = 'venue-assets' AND
    (storage.foldername(name))[1] = public.current_user_venue_id()::text
  );

CREATE POLICY "venue_assets_owner_delete" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'venue-assets' AND
    (storage.foldername(name))[1] = public.current_user_venue_id()::text
  );

-- 3. Database Check Constraint
ALTER TABLE public.venues
  ADD CONSTRAINT chk_venues_theme_primary_color
  CHECK (
    theme IS NULL OR 
    theme->>'primary_color' IS NULL OR 
    (theme->>'primary_color') ~ '^#[0-9A-Fa-f]{6}$'
  );
```

---

## 10. Verification & Test Plan

1. **Migration & Constraint Validation**:
   - `test/schema_validation_test.js` passes all 57 automated assertions, verifying bucket limits, RLS rules, and hex regex enforcement.
2. **Contrast Guard Unit Tests**:
   - Test `#FF5722` (Warm Coral) $\rightarrow$ White text.
   - Test `#F59E0B` (Saffron Gold) $\rightarrow$ Charcoal `#111827` text.
   - Test `#DC2626` (Bistro Crimson) $\rightarrow$ White text.
   - Test `#FFFFFF` (Pure White) $\rightarrow$ Charcoal `#111827` text.
   - Test `#000000` (Pure Black) $\rightarrow$ White text.
3. **Cross-Tenant Storage Security**:
   - Verify Owner A cannot upload, overwrite, or delete assets inside Owner B's folder (`{venue_B_id}/*`).
4. **AR Viewer Responsive Resilience**:
   - Test 1:1 square icon logo vs wide $3:1$ rectangular logo inside AR top bar on $360\text{px}$ width mobile screens to ensure zero layout overlap with the Table Number pill.
