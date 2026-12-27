-- What each user chose in the app. One row for each group of settings, such as
-- the reminders, with its values as JSON.

create table public.settings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 60),
  value text not null check (char_length(value) <= 4000 and value is json object),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index settings_sync_idx on public.settings (user_id, updated_at);
create unique index settings_one_per_name_idx
  on public.settings (user_id, name) where deleted_at is null;

create trigger set_updated_at before update on public.settings
  for each row execute function public.set_updated_at();

alter table public.settings enable row level security;

create policy "Owner access" on public.settings for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- No delete grant: the app soft deletes.
revoke all on public.settings from anon, authenticated;
grant select, insert, update on public.settings to authenticated;
