# Production Web Hosting & Deployment Guide

This guide covers deploying **TableLens** (guest QR table menu + staff console) to production using Supabase and static SPA web hosting.

---

## 1. Supabase Project Setup

### 1.1 Enable Anonymous Sign-Ins (Required for Guest RLS)
In the Supabase Dashboard:
1. Navigate to **Authentication -> Providers -> Anonymous Sign-Ins**.
2. Enable **Allow anonymous sign-ins**.

Guest devices silently obtain an anonymous Supabase session on demand so they can read orders/service requests and call server-validated `SECURITY DEFINER` RPCs (`place_table_order`) without being granted staff privileges.

### 1.2 Apply Database Schema & Seed Data
In the Supabase **SQL Editor**, run the scripts in order:
1. *(Optional clean reset)* Run `supabase/reset.sql` if re-initializing an existing environment.
2. Run `supabase/schema.sql` to create all tables (`tenants`, `categories`, `menu_items`, `menu_item_modifier_groups`, `menu_item_modifier_options`, `orders`, `order_items`, `service_requests`, `staff_users`), hardened Row Level Security (RLS) policies, triggers, transactional RPCs (`place_table_order`, `advance_order_status`, `triage_service_request`, `settle_table_session`), and seed data for `saffron-spice`.

### 1.3 Provision Staff Console Accounts
Staff routes (`/staff` or `/<tenant>/staff`) require a non-anonymous email/password Supabase Auth user mapped to an active row in `public.staff_users`:

1. Create a user in **Authentication -> Users -> Add user** (email + password, auto-confirm enabled).
2. Copy the created user's UUID and insert a row into `public.staff_users` via the SQL Editor:

```sql
INSERT INTO public.staff_users (user_id, tenant_id, role, display_name, is_active)
SELECT
  '<AUTH_USER_UUID>'::uuid,
  t.id,
  'manager', -- 'kitchen' | 'waitstaff' | 'manager' | 'staff'
  'Front Desk Manager',
  true
FROM public.tenants t
WHERE t.slug = 'saffron-spice'
ON CONFLICT (user_id, tenant_id) DO UPDATE
  SET role = EXCLUDED.role,
      display_name = EXCLUDED.display_name,
      is_active = true;
```

---

## 2. Environment Variables (`--dart-define`)

TableLens reads Supabase configuration at compile time via `--dart-define`:

| Variable | Description |
| :--- | :--- |
| `SUPABASE_URL` | Project URL from Supabase **Project Settings -> API** |
| `SUPABASE_ANON_KEY` | Project `anon` / `publishable` key (safe for client bundle with RLS enabled) |

*(An alias `SUPABASE_PUBLISHABLE_KEY` is also accepted by `AppConfig` if `SUPABASE_ANON_KEY` is not set.)*

---

## 3. Production Release Web Build

Run the static analyzer, tests, and production web build:

```bash
flutter analyze
flutter test -r expanded
flutter build web --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Verify the compiled output in `build/web/` includes `index.html`, `flutter_bootstrap.js`, and `_redirects`.

---

## 4. SPA Hosting & Deep-Link Rewrite Configuration

TableLens uses Flutter's path URL strategy (`usePathUrlStrategy()`), so direct visits and browser reloads on routes such as `/table/5`, `/saffron-spice/table/12`, `/staff`, and `/saffron-spice/staff` must fall back to `/index.html`.

Repository-included hosting configurations:

| Hosting Provider | Config File | Behavior |
| :--- | :--- | :--- |
| **Vercel** | `vercel.json` | Serves existing files first (`filesystem`), rewrites all other paths to `/index.html`, output directory `build/web`. |
| **Firebase Hosting** | `firebase.json` | Serves `build/web` and rewrites `**` to `/index.html`. |
| **Netlify / Cloudflare Pages** | `web/_redirects` | Copied into `build/web/_redirects` during `flutter build web`; serves `/* /index.html 200`. |

### Deploy Examples
- **Vercel**: `vercel --prod` (after running `flutter build web --release ...`, or configure Vercel build command with `SUPABASE_URL` / `SUPABASE_ANON_KEY` environment variables).
- **Firebase Hosting**: `firebase deploy --only hosting`
- **Cloudflare Pages / Netlify**: Point publish directory to `build/web` and set build command to `flutter build web --release --dart-define=SUPABASE_URL=$SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY`.

---

## 5. Post-Deploy Verification Checklist

1. **Root Menu**: Open `https://your-domain/` -> loads the default tenant (`saffron-spice`) menu without console errors.
2. **Guest Table Deep Link**: Open `https://your-domain/table/5` directly in a fresh tab and refresh (`F5`) -> returns HTTP `200` (not `404`), binds `Table 5`, and loads the menu.
3. **Staff Console Deep Link**: Open `https://your-domain/staff` directly and refresh -> loads the Staff Console sign-in gate (`StaffSignInOrganism`), signs in with the provisioned `staff_users` account, and retains the session across reload.
4. **QR Sheet Print & Download**: Open the **Table QR Codes** tab in `/staff`, enter `https://your-domain` and tables `1..10`, verify generated cards link to `https://your-domain/table/1` .. `/table/10`, and test **Print QR Sheet** / **Download QR Sheet**.
