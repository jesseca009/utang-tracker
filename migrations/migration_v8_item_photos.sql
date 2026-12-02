-- Utang Tracker — v8: product photos
-- Run this in the Supabase SQL editor after review. Do not run it twice
-- without checking: the bucket insert is safe to repeat, and the column
-- add is guarded, but read it first.
--
-- Each item can store one photo. The file lives in a private Storage
-- bucket named item-photos, at <owner_id>/<item_id>.jpg. The products
-- row keeps that path in photo_path. The app compresses the picture
-- before upload (about 600px, JPEG).
--
-- Owners can read and write only their own folder. The policies are
-- scoped with (select auth.uid()) so the user id is evaluated once.

alter table public.products
  add column if not exists photo_path text;

comment on column public.products.photo_path is
  'Path in the private item-photos bucket: <owner_id>/<item_id>.jpg';

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('item-photos', 'item-photos', false, 2097152, array['image/jpeg'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Owner reads own item photos" on storage.objects;
drop policy if exists "Owner uploads own item photos" on storage.objects;
drop policy if exists "Owner updates own item photos" on storage.objects;
drop policy if exists "Owner deletes own item photos" on storage.objects;

create policy "Owner reads own item photos"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'item-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "Owner uploads own item photos"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'item-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "Owner updates own item photos"
  on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'item-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'item-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

create policy "Owner deletes own item photos"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'item-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
