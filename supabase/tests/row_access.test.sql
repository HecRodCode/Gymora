-- Each user can only reach their own rows, and signed-out clients reach nothing.
begin;
create extension if not exists pgtap with schema extensions;
select plan(43);

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000a', 'a@example.com'),
  ('00000000-0000-0000-0000-00000000000b', 'b@example.com');

create temporary table app_tables (name text) on commit drop;
insert into app_tables values
  ('routines'), ('routine_exercises'), ('planned_workouts'),
  ('workout_sessions'), ('workout_sets'), ('body_weights'), ('progress_photos'),
  ('settings');
grant select on app_tables to anon, authenticated;

select is(
  (select array_agg(tablename::text order by tablename) from pg_tables where schemaname = 'public'),
  (select array_agg(name order by name) from app_tables),
  'every public table is covered by this test'
);
select ok(
  (select relrowsecurity from pg_class where oid = ('public.' || name)::regclass),
  name || ' has RLS enabled'
) from app_tables;

-- User A creates one row in each table, without sending user_id.
set local role authenticated;
set local request.jwt.claims to '{"sub": "00000000-0000-0000-0000-00000000000a", "role": "authenticated"}';

insert into public.routines (id, name)
  values ('10000000-0000-0000-0000-000000000001', 'Pierna');
insert into public.routine_exercises (routine_id, exercise_id, target_sets, target_reps)
  values ('10000000-0000-0000-0000-000000000001', 'Barbell_Squat', 4, 8);
insert into public.planned_workouts (routine_id, planned_on)
  values ('10000000-0000-0000-0000-000000000001', '2026-12-28');
insert into public.workout_sessions (id, routine_id, performed_on, started_at)
  values ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001',
          '2026-12-28', '2026-12-28 18:00-05');
insert into public.workout_sets (session_id, exercise_id, set_number, reps, weight_kg)
  values ('20000000-0000-0000-0000-000000000001', 'Barbell_Squat', 1, 8, 62.5);
insert into public.body_weights (measured_on, weight_kg) values ('2026-12-28', 74.3);
insert into public.progress_photos (pose, taken_on, taken_at)
  values ('front', '2026-12-28', '2026-12-28 07:00-05');
insert into public.settings (name, value) values ('theme', '{"mode":"dark"}');
insert into storage.objects (bucket_id, name)
  values ('progress-photos', '00000000-0000-0000-0000-00000000000a/photo.jpg');

select results_eq(format('select count(*) from public.%I', name), 'values (1::bigint)',
  'owner reads their ' || name) from app_tables;
select throws_ok('delete from public.routines', '42501', null, 'hard deletes are not allowed');
select throws_ok(
  $$insert into public.body_weights (measured_on, weight_kg) values ('2026-12-28', 75)$$,
  '23505', null, 'only one body weight per day');
select throws_ok(
  $$insert into public.settings (name, value) values ('theme', '{}')$$,
  '23505', null, 'only one row for each group of settings');
select isnt_empty($$select 1 from storage.objects where bucket_id = 'progress-photos'$$,
  'owner reads their pictures');
select throws_ok(
  $$insert into storage.objects (bucket_id, name)
    values ('progress-photos', '00000000-0000-0000-0000-00000000000b/photo.jpg')$$,
  '42501', null, 'a user cannot add pictures for someone else');

-- User B cannot see, change, or attach rows to user A's data.
set local request.jwt.claims to '{"sub": "00000000-0000-0000-0000-00000000000b", "role": "authenticated"}';

select is_empty(format('select 1 from public.%I', name),
  'another user cannot read ' || name) from app_tables;
select is_empty($$select 1 from storage.objects where bucket_id = 'progress-photos'$$,
  'another user cannot read pictures');
select is_empty($$update public.routines set name = 'x' returning 1$$,
  'another user cannot update routines');
select throws_ok(
  $$insert into public.routines (user_id, name) values ('00000000-0000-0000-0000-00000000000a', 'x')$$,
  '42501', null, 'a user cannot create rows for someone else');
select throws_ok(
  $$insert into public.workout_sets (session_id, exercise_id, set_number, reps, weight_kg)
    values ('20000000-0000-0000-0000-000000000001', 'Barbell_Squat', 2, 8, 60)$$,
  '23503', null, 'a user cannot attach sets to someone else''s workout');

-- Signed-out clients have no access at all.
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select throws_ok('select 1 from public.routines', '42501', null, 'anon cannot read routines');
select throws_ok('select 1 from public.workout_sets', '42501', null, 'anon cannot read workout_sets');
select throws_ok('select 1 from public.body_weights', '42501', null, 'anon cannot read body_weights');
select throws_ok('select 1 from public.progress_photos', '42501', null,
  'anon cannot read progress_photos');
select throws_ok('select 1 from public.settings', '42501', null, 'anon cannot read settings');
select is_empty($$select 1 from storage.objects where bucket_id = 'progress-photos'$$,
  'anon cannot read pictures');
select throws_ok(
  $$insert into public.routines (name) values ('x')$$, '42501', null, 'anon cannot write routines');

reset role;
select is((select public from storage.buckets where id = 'progress-photos'), false,
  'the bucket of the pictures is private');
select isnt(
  (select updated_at from public.routines limit 1), null, 'updated_at is always set');

select * from finish();
rollback;
