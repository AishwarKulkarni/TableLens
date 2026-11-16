# 02: Typed Data Transfer Objects (DTOs) with Relational Serialization

**What to build:** Strongly-typed Data Transfer Objects (DTOs) bridging Supabase Postgres column definitions and immutable Flutter domain entities, providing bidirectional serialization and schema conversion.

**Blocked by:** 01: Centralized App Configuration & Supabase Multi-Tenant Schema

**Status:** done

- [x] `TenantDto` / `RestaurantProfileDto` maps between Postgres `tenants` rows and `RestaurantProfile` domain entities.
- [x] `CategoryDto` maps between Postgres `categories` rows and `MenuCategory` domain entities.
- [x] `MenuItemDto` maps between Postgres `menu_items` rows (including dietary array tags) and `MenuItem` domain entities.
- [x] `OrderDto` and `OrderItemDto` map normalized header and line-item rows to `TableOrder` and `CartItem` domain entities.
- [x] `ServiceRequestDto` maps between Postgres `service_requests` rows and `ServiceRequest` domain entities.
- [x] Comprehensive unit tests verify bidirectional JSON serialization (`fromJson`, `toJson`, `toDomain`, `fromDomain`) across all DTOs without loss.
