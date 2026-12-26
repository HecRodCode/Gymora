-- Body weight, measured once or twice a week.

create table public.body_weights (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  measured_on date not null,
  weight_kg numeric(5, 2) not null check (weight_kg between 20 and 400),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index body_weights_sync_idx on public.body_weights (user_id, updated_at);
create unique index body_weights_one_per_day_idx
  on public.body_weights (user_id, measured_on) where deleted_at is null;

create trigger set_updated_at before update on public.body_weights
  for each row execute function public.set_updated_at();

alter table public.body_weights enable row level security;

create policy "Owner access" on public.body_weights for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

revoke all on public.body_weights from anon, authenticated;
grant select, insert, update on public.body_weights to authenticated;
