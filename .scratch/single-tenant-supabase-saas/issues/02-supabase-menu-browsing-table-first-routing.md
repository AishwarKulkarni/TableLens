# 02: Pure Supabase Menu Browsing with Table-First URL Resolution

**What to build:** Enable dining guests to scan a table QR code (such as `?table=5` or `/table/5`) and immediately view the live Indian restaurant profile and menu fetched directly from Supabase, without any local mock data. Guests can filter by categories and search dishes in real-time. If the connection fails, the user sees an informative error banner with a retry action instead of silent mock fallbacks. All mock menu fixtures and mock repositories are completely removed from the production codebase.

**Blocked by:** 01: Supabase Infrastructure, Indian Restaurant Seed Schema & Client Config

**Status:** done

- [x] Implement `SupabaseMenuRemoteDataSource` using live PostgREST queries for restaurant profiles, categories, and menu items
- [x] Implement production `SupabaseMenuRepository` adhering to `MenuRepository` contract
- [x] Initialize Supabase and execute background `signInAnonymously()` in `main.dart`
- [x] Update `TenantUrlResolver` to resolve table-first query parameters (`?table=N`) to default tenant `saffron-spice`
- [x] Implement clear UI error state with a retry button on `MenuPage` when Supabase network requests fail
- [x] Delete `lib/data/fixtures/kitchen14_fixture.dart`, `lib/data/fixtures/sakura_bistro_fixture.dart`, and `lib/data/datasources/mock_menu_remote_data_source.dart`
- [x] Replace `MockMenuRepository` references across the app with `SupabaseMenuRepository`
- [x] Verify menu loading, category switching, search, and table resolution with unit and widget tests using test fakes
