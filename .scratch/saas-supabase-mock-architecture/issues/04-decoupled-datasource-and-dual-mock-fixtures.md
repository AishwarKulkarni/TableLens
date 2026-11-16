# 04: Decoupled DataSource Layer & Dual Mock Tenant Fixtures

**What to build:** An abstract RemoteDataSource layer implemented by both mock fixtures and Supabase stubs, along with dual distinct mock tenants (`kitchen-14` and `sakura-bistro`) enabling instant multi-client switching via URL.

**Blocked by:** 02: Typed Data Transfer Objects (DTOs) with Relational Serialization, 03: Dynamic URL Tenant Resolution & Persistent Dining Session

**Status:** done

- [x] Abstract contracts `MenuRemoteDataSource` and `OrderRemoteDataSource` define data access operations parameterized by `tenantId`.
- [x] Domain repositories (`MenuRepository`, `OrderRepository`) delegate to the injected `RemoteDataSource` implementations.
- [x] Dual mock tenant fixtures exist: `kitchen-14` (Kuwait Diner, KD currency) and `sakura-bistro` (Japanese Bistro, USD currency, sushi/ramen dishes).
- [x] Navigating to `?tenant=sakura-bistro` dynamically updates the entire menu page, branding logo, hero image, categories, menu items, and currency formatting throughout the application. Ensure MenuCubit / TableLensApp loads menu according to the active tenant in `TableSessionCubit`.
- [x] Unit and widget tests verify that injecting different tenant IDs or mock data source resolves their respective branding, categories, and currency formatting.
