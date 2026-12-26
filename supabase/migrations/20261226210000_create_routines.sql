-- Routines, their exercises, and the days they are planned for.
--
-- Conventions for every table:
--   * Rows belong to one user. Composite foreign keys keep children with the same owner.
--   * Ids can be created on the phone, so data can be saved offline.
--   * Rows are soft deleted (deleted_at) so deletions reach every device.
--   * updated_at is set by the server and is used to pull changes.

create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

revoke execute on function public.set_updated_at() from public, anon, authenticated;

create table public.routines (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 60),
  position smallint not null default 0 check (position >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (id, user_id)
);

create table public.routine_exercises (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  routine_id uuid not null,
  -- Id from the exercise catalog bundled with the app.
  exercise_id text not null check (char_length(exercise_id) between 1 and 120),
  position smallint not null default 0 check (position >= 0),
  target_sets smallint not null check (target_sets between 1 and 20),
  target_reps smallint not null check (target_reps between 1 and 100),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  foreign key (routine_id, user_id) references public.routines (id, user_id) on delete cascade
);

create table public.planned_workouts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  routine_id uuid not null,
  planned_on date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  foreign key (routine_id, user_id) references public.routines (id, user_id) on delete cascade
);

create index routines_sync_idx on public.routines (user_id, updated_at);
create index routine_exercises_sync_idx on public.routine_exercises (user_id, updated_at);
create index routine_exercises_routine_idx on public.routine_exercises (routine_id, user_id);
create index planned_workouts_sync_idx on public.planned_workouts (user_id, updated_at);
create index planned_workouts_routine_idx on public.planned_workouts (routine_id, user_id);
create unique index planned_workouts_one_per_day_idx
  on public.planned_workouts (user_id, planned_on) where deleted_at is null;

create trigger set_updated_at before update on public.routines
  for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.routine_exercises
  for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.planned_workouts
  for each row execute function public.set_updated_at();

alter table public.routines enable row level security;
alter table public.routine_exercises enable row level security;
alter table public.planned_workouts enable row level security;

create policy "Owner access" on public.routines for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Owner access" on public.routine_exercises for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Owner access" on public.planned_workouts for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- No delete grant: the app soft deletes.
revoke all on public.routines, public.routine_exercises, public.planned_workouts
  from anon, authenticated;
grant select, insert, update
  on public.routines, public.routine_exercises, public.planned_workouts to authenticated;
