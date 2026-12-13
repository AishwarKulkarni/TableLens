# TableLens

Digital QR-code-driven dining menu, collaborative table ordering, and real-time staff console built with Flutter and Supabase.

## Features

- **Guest Table Menu**: Browse categories, search dishes, inspect structured dish modifiers (spice levels, portion sizes, add-ons), add special instructions, and dispatch collaborative table order rounds.
- **Live Order & Service Tracking**: Guests see real-time order progression (`Dispatched` -> `In Preparation` -> `Served` -> `Settled`) and can send `Call Waiter` or `Request Bill` alerts.
- **Staff Console (`/staff`)**: Authenticated staff portal with a live FIFO kitchen order queue, service request triage & atomic table settlement, and a built-in **Table QR Generator** (pure-Dart ISO/IEC 18004 QR engine with printable/downloadable SVG/HTML sheets).
- **Path-Based Deep Linking**: Clean URLs for `/table/<N>`, `/<tenant>/table/<N>`, `/staff`, and `/<tenant>/staff` backed by SPA rewrite rules for Vercel, Firebase Hosting, Netlify, and Cloudflare Pages.

## Supabase Setup

1. Enable **Anonymous Sign-Ins** in Supabase **Authentication -> Providers**.
2. In the Supabase SQL Editor, run `supabase/reset.sql` (if resetting an existing database) followed by `supabase/schema.sql`.
3. Create staff user accounts in **Authentication -> Users** and link them in `public.staff_users`.

See [docs/deployment/production-web-hosting.md](docs/deployment/production-web-hosting.md) for the exact SQL snippet and full walkthrough.

## Local Development & Verification

```bash
flutter pub get
flutter analyze
flutter test -r expanded
```

Run locally against Supabase:

```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

## Production Web Build & Hosting

Build the production web bundle with required `--dart-define` environment variables:

```bash
flutter build web --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

SPA rewrite configs are preconfigured at the repository root and `web/`:
- `vercel.json` (Vercel)
- `firebase.json` (Firebase Hosting)
- `web/_redirects` (Netlify / Cloudflare Pages, copied into `build/web/_redirects`)

After deploying, verify direct browser navigation and reload on `/table/5` and `/staff`.
