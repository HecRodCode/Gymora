-- Completed workouts and every set lifted in them.

create table public.workout_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  routine_id uuid,
  -- Calendar day on the phone, so a late workout stays on the right day.
  performed_on date not null,
  started_at timestamptz not null,
  finished_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (id, user_id),
  foreign key (routine_id, user_id) references public.routines (id, user_id)
    on delete set null (routine_id),
  check (finished_at >= started_at)
);

create table public.workout_sets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  session_id uuid not null,
  exercise_id text not null check (char_length(exercise_id) between 1 and 120),
  set_number smallint not null check (set_number between 1 and 50),
  reps smallint not null check (reps between 0 and 500),
  weight_kg numeric(6, 2) not null check (weight_kg between 0 and 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  foreign key (session_id, user_id) references public.workout_sessions (id, user_id)
    on delete cascade
);

create index workout_sessions_sync_idx on public.workout_sessions (user_id, updated_at);
create index workout_sessions_day_idx on public.workout_sessions (user_id, performed_on desc);
create index workout_sessions_routine_idx on public.workout_sessions (routine_id, user_id);
create index workout_sets_sync_idx on public.workout_sets (user_id, updated_at);
create index workout_sets_exercise_idx on public.workout_sets (user_id, exercise_id, created_at desc);
create index workout_sets_session_idx on public.workout_sets (session_id, user_id);
create unique index workout_sets_number_idx
  on public.workout_sets (session_id, exercise_id, set_number) where deleted_at is null;

create trigger set_updated_at before update on public.workout_sessions
  for each row execute function public.set_updated_at();
create trigger set_updated_at before update on public.workout_sets
  for each row execute function public.set_updated_at();

alter table public.workout_sessions enable row level security;
alter table public.workout_sets enable row level security;

create policy "Owner access" on public.workout_sessions for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Owner access" on public.workout_sets for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

revoke all on public.workout_sessions, public.workout_sets from anon, authenticated;
grant select, insert, update on public.workout_sessions, public.workout_sets to authenticated;
