# 03: Dynamic URL Tenant Resolution & Persistent Dining Session

**What to build:** URL parsing and persistent session handling that extracts both the SaaS client (tenant) and physical table number from QR code links, restoring active sessions across browser reloads so dining guests never lose context.

**Blocked by:** 01: Centralized App Configuration & Supabase Multi-Tenant Schema

**Status:** done

- [x] URL resolution parses `tenant` and `table` from query parameters (`?tenant=sakura-bistro&table=4`) and route path segments (`/:tenant`), falling back to `kitchen-14` when absent.
- [x] `TableSession` entity and `TableSessionCubit` state encapsulate both `tenantId` and `tableNumber`.
- [x] Active dining session (`tenantId`, `tableNumber`) is cached in `SharedPreferences` and recovered seamlessly upon browser page refreshes.
- [x] Unit tests verify query parameter parsing, path parsing, fallback behavior, and session persistence.
