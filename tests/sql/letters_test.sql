-- The helpers of this test are for every role (0029_quiet_defaults.sql shuts new functions).
alter default privileges grant execute on functions to public;
-- Wider than in the game (0028_gates.sql): the test looks into every table, and the row rules must hold by themselves.
grant all on all tables in schema public to authenticated, anon;
-- Run with: psql -v ON_ERROR_STOP=1 -f tests/sql/letters_test.sql
-- (after supabase_stub.sql, every migration and seed_world.sql).
-- Letters as private talks, and island sites beyond level 8.
insert into auth.users values
	('00000000-0000-0000-0000-0000000000a7'), ('00000000-0000-0000-0000-0000000000b7'),
	('00000000-0000-0000-0000-0000000000c7');

create or replace function pg_temp.as_user(who text) returns void language sql as
	$$ select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000' || who, false) $$;
create or replace function pg_temp.fails(stmt text, msg text) returns void language plpgsql as $$
begin
	begin
		execute stmt;
	exception when others then
		if sqlerrm <> msg then raise exception 'expected "%" from %, got "%"', msg, stmt, sqlerrm; end if;
		return;
	end;
	raise exception 'expected "%" from %', msg, stmt;
end $$;

set role authenticated;
select pg_temp.as_user('a7'); select public.join_world('Arslan');
select pg_temp.as_user('b7'); select public.join_world('Bora');
select pg_temp.as_user('c7'); select public.join_world('Ceylan');

select pg_temp.fails($$select * from public.mail_talk(0)$$, 'feature locked');
reset role;
update public.features set enabled = true where id in ('mail', 'island');
set role authenticated;

select pg_temp.as_user('a7');
select public.mail_send('Bora', 'Mektup', 'Kereste lazım mı?');
select pg_temp.as_user('b7');
do $$ declare r record; begin
	if public.mail_unread() <> 1 then raise exception 'letter not delivered'; end if;
	select * into r from public.mail_talk(0);
	if r.who <> 'Arslan' or r.me or r.body <> 'Kereste lazım mı?' or abs(r.at - extract(epoch from now())) > 60 then raise exception 'wrong talk: %', r; end if;
	if public.mail_unread() <> 0 then raise exception 'a fetched letter is still unread'; end if;
	if (select count(*) from public.mail_talk(r.id)) <> 0 then raise exception 'old letters come again'; end if;
end $$;
select public.mail_send('Arslan', 'Mektup', 'Lazım, sağ ol.');
select pg_temp.as_user('a7');
do $$ begin
	if (select string_agg(who || ':' || me || ':' || body, '|' order by id) from public.mail_talk(0)) <> 'Bora:true:Kereste lazım mı?|Bora:false:Lazım, sağ ol.' then
		raise exception 'both sides are not shown'; end if;
end $$;
select pg_temp.as_user('c7');
do $$ begin
	if (select count(*) from public.mail_talk(0)) <> 0 then raise exception 'a stranger reads the talk'; end if;
end $$;

-- Sites: sixteen levels each, and one large gift may carry several of them.
do $$ begin
	if (select count(*) from public.site_levels) <> 32 then raise exception 'not sixteen levels each'; end if;
	if exists (select 1 from public.site_levels a join public.site_levels b on b.kind = a.kind and b.level = a.level + 1
		where b.donation <= a.donation or b.workers <= a.workers) then raise exception 'a level is cheaper than the one before'; end if;
end $$;
select pg_temp.as_user('a7');
do $$ declare isle text := (select island_id from public.cities where user_id = auth.uid() limit 1); r record; begin
	select * into r from public.island_donate(isle, 'kereste', 1000000);
	if r.level <= 12 then raise exception 'the gift did not carry far: %', r; end if;
end $$;
reset role;
select 'letters ok';
