-- TableLens v1: Venue White-Label Theming & Assets
-- Migration: 0004_theme_and_assets.sql
-- Covers: Creation of venue-assets storage bucket, folder-level RLS policies,
-- and validation constraints for venues.theme JSON schema.

-- ---------------------------------------------------------------------------
-- 1. Create venue-assets Storage Bucket
-- ---------------------------------------------------------------------------
-- Dedicated public bucket for venue brand logos and assets (max 2 MB per file).
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
  (
    'venue-assets',
    'venue-assets',
    TRUE,
    2097152, -- 2 MB limit (logos are PNG, JPEG, WEBP <= 2 MB)
    ARRAY['image/png', 'image/jpeg', 'image/webp']
  )
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- ---------------------------------------------------------------------------
-- 2. Storage Policies on storage.objects for venue-assets
-- ---------------------------------------------------------------------------

-- Public Read: Anyone can view/download venue logos via public CDN URLs
CREATE POLICY "venue_assets_public_read" ON storage.objects
  FOR SELECT
  TO public
  USING (bucket_id = 'venue-assets');

-- Authenticated Venue Owners can upload (INSERT) files only into their own venue folder: {venue_id}/*
CREATE POLICY "venue_assets_owner_insert" ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'venue-assets' AND
    (storage.foldername(name))[1] = public.current_user_venue_id()::text
  );

-- Authenticated Venue Owners can update files in their own venue folder
CREATE POLICY "venue_assets_owner_update" ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'venue-assets' AND
    (storage.foldername(name))[1] = public.current_user_venue_id()::text
  )
  WITH CHECK (
    bucket_id = 'venue-assets' AND
    (storage.foldername(name))[1] = public.current_user_venue_id()::text
  );

-- Authenticated Venue Owners can delete files in their own venue folder
CREATE POLICY "venue_assets_owner_delete" ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'venue-assets' AND
    (storage.foldername(name))[1] = public.current_user_venue_id()::text
  );

-- ---------------------------------------------------------------------------
-- 3. Database Validation Constraint on venues.theme
-- ---------------------------------------------------------------------------
-- Enforces that if theme is provided and primary_color is specified,
-- it must conform strictly to a 6-digit hexadecimal format: ^#[0-9A-Fa-f]{6}$
ALTER TABLE public.venues
  ADD CONSTRAINT chk_venues_theme_primary_color
  CHECK (
    theme IS NULL OR 
    theme->>'primary_color' IS NULL OR 
    (theme->>'primary_color') ~ '^#[0-9A-Fa-f]{6}$'
  );

COMMENT ON COLUMN public.venues.theme IS 'White-label branding config JSON: {"primary_color": "#HEX", "logo_path": "venues/{id}/logo.png"}. NULL denotes system default.';

