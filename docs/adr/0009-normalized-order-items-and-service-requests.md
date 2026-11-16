# Normalized Order Items and Service Request Storage for Supabase

We decided to model orders in the Supabase Postgres schema using a normalized relational pattern (`orders` and `order_items` linked by foreign key) rather than a JSONB array, alongside a dedicated `service_requests` table. This allows individual dish progress tracking on Kitchen Display Systems (KDS), accurate sales aggregation across tenants, and real-time granular subscriptions via Supabase Realtime without JSON path mutations.
