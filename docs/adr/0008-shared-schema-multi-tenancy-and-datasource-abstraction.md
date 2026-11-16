# Shared-Schema Multi-Tenancy and DataSource Abstraction for Supabase SaaS

We decided to support SaaS multi-tenancy via dynamic URL resolution (`tenant` parameter/slug) on a shared-schema Supabase Postgres database with Row-Level Security (RLS) filtering by `tenant_id`. To enable seamless transition from mock fixtures to live Supabase without modifying domain logic or UI, repositories delegate to an abstract DataSource contract backed by typed DTOs and reactive streams.
