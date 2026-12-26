-- What is made from now on is shut until it is opened by name (0028_gates.sql), and the small helper
-- functions look for their names in no other place than ours.
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public revoke execute on functions from anon, authenticated;
alter default privileges revoke execute on functions from public;
do $$ declare f record; begin
	for f in select p.oid::regprocedure as sign from pg_proc p
		where p.pronamespace = 'public'::regnamespace and p.prokind = 'f' and not exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%') loop
		execute format('alter function %s set search_path = public', f.sign);
	end loop;
end $$;
