-- =====================================================================
-- MeowCare – Storage for cat photos
-- How to run: Supabase Dashboard → SQL Editor → New query → paste → Run
-- Run it ONCE.
-- =====================================================================

-- 1. The bucket (a "folder" in Supabase Storage)
--    public = true  → anyone with the link can VIEW a photo (needed to show it in the app)
--    5 MB limit, images only
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'cat-photos',
  'cat-photos',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic']
);

-- 2. Rules: each user can only manage files inside their OWN folder.
--    Files are saved as:  cat-photos/<user id>/<cat id>
--    storage.foldername(name)[1] is the first folder in the path = the user id.

create policy "cat photos: read own folder"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'cat-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "cat photos: upload to own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'cat-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "cat photos: replace in own folder"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'cat-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'cat-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "cat photos: delete from own folder"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'cat-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
