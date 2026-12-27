-- Photos of the body, taken every month. The picture of each row is in the
-- private bucket, at `<user id>/<photo id>.jpg`.

create table public.progress_photos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  pose text not null check (pose in ('front', 'side', 'back')),
  taken_on date not null,
  taken_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index progress_photos_sync_idx on public.progress_photos (user_id, updated_at);

create trigger set_updated_at before update on public.progress_photos
  for each row execute function public.set_updated_at();

alter table public.progress_photos enable row level security;

create policy "Owner access" on public.progress_photos for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- No delete grant: the app soft deletes.
revoke all on public.progress_photos from anon, authenticated;
grant select, insert, update on public.progress_photos to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('progress-photos', 'progress-photos', false, 10485760, array['image/jpeg']);

-- Each user only reaches the folder with their id. Pictures never change, so
-- there is no policy to update them.
create policy "Owner reads progress photos" on storage.objects for select to authenticated
  using (
    bucket_id = 'progress-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "Owner adds progress photos" on storage.objects for insert to authenticated
  with check (
    bucket_id = 'progress-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "Owner deletes progress photos" on storage.objects for delete to authenticated
  using (
    bucket_id = 'progress-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
