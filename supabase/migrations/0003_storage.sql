-- TableLens v1: Supabase Storage Buckets & Policies
-- Migration: 0003_storage.sql
-- Covers: Creation of dish-models and dish-photos buckets,
-- public read access, and authenticated venue owner upload/update/delete restrictions.

-- ---------------------------------------------------------------------------
-- 1. Create Storage Buckets
-- ---------------------------------------------------------------------------
-- dish-models: Public bucket for 3D GLB and USDZ models (max 10 MB per file)
-- dish-photos: Public bucket for dish photos/thumbnails (max 5 MB per file)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
  (
    'dish-models',
    'dish-models',
    TRUE,
    10485760, -- 10 MB limit (budget is <= 3 MB Draco GLB, with margin for USDZ)
    ARRAY['model/gltf-binary', 'model/vnd.usdz+zip', 'application/octet-stream']
  ),
  (
    'dish-photos',
    'dish-photos',
    TRUE,
    5242880,  -- 5 MB limit
    ARRAY['image/jpeg', 'image/png', 'image/webp']
  )
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- ---------------------------------------------------------------------------
-- 2. Storage Policies on storage.objects
-- ---------------------------------------------------------------------------

-- Public Read: Anyone can view/download models and photos via public CDN URLs
CREATE POLICY "dish_models_public_read" ON storage.objects
  FOR SELECT
  TO public
  USING (bucket_id = 'dish-models');

CREATE POLICY "dish_photos_public_read" ON storage.objects
  FOR SELECT
  TO public
  USING (bucket_id = 'dish-photos');

-- Authenticated Venue Owners can upload (INSERT) files only into their own venue folder: {venue_id}/*
CREATE POLICY "dish_models_owner_insert" ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'dish-models' AND
    (storage.foldername(name))[1] = (SELECT venue_id::text FROM public.profiles WHERE id = auth.uid())
  );

CREATE POLICY "dish_photos_owner_insert" ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'dish-photos' AND
    (storage.foldername(name))[1] = (SELECT venue_id::text FROM public.profiles WHERE id = auth.uid())
  );

-- Authenticated Venue Owners can update files in their own venue folder
CREATE POLICY "dish_models_owner_update" ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'dish-models' AND
    (storage.foldername(name))[1] = (SELECT venue_id::text FROM public.profiles WHERE id = auth.uid())
  )
  WITH CHECK (
    bucket_id = 'dish-models' AND
    (storage.foldername(name))[1] = (SELECT venue_id::text FROM public.profiles WHERE id = auth.uid())
  );

CREATE POLICY "dish_photos_owner_update" ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'dish-photos' AND
    (storage.foldername(name))[1] = (SELECT venue_id::text FROM public.profiles WHERE id = auth.uid())
  )
  WITH CHECK (
    bucket_id = 'dish-photos' AND
    (storage.foldername(name))[1] = (SELECT venue_id::text FROM public.profiles WHERE id = auth.uid())
  );

-- Authenticated Venue Owners can delete files in their own venue folder
CREATE POLICY "dish_models_owner_delete" ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'dish-models' AND
    (storage.foldername(name))[1] = (SELECT venue_id::text FROM public.profiles WHERE id = auth.uid())
  );

CREATE POLICY "dish_photos_owner_delete" ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'dish-photos' AND
    (storage.foldername(name))[1] = (SELECT venue_id::text FROM public.profiles WHERE id = auth.uid())
  );
