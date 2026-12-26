-- Minimal stand-in for Supabase's auth schema so the migration can be tested on plain Postgres.
create schema if not exists auth;
create table if not exists auth.users (id uuid primary key);
create or replace function auth.uid() returns uuid language sql stable as
	$$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
do $$ begin
	if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated; end if;
	if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon; end if;
end $$;
grant usage on schema public to authenticated, anon;
-- As in Supabase, signed-in requests may call auth.uid() (row level policies use it).
grant usage on schema auth to authenticated, anon;
grant execute on function auth.uid() to authenticated, anon;
-- As the older Supabase projects do: every new table and function is open to the players' roles.
-- The newer ones open nothing. supabase/migrations/0028_gates.sql makes both the same.
alter default privileges in schema public grant all on tables to anon, authenticated;
alter default privileges in schema public grant all on sequences to anon, authenticated;
alter default privileges in schema public grant execute on functions to anon, authenticated;
