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
