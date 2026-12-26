-- The helpers of this test are for every role (0029_quiet_defaults.sql shuts new functions).
alter default privileges grant execute on functions to public;
-- The orders of Cihan Serdarı (0023).
revoke all on public.fort_season, public.forts, public.fort_men, public.fort_goals, public.fort_akins, public.fort_fame, public.fort_seasons, public.fort_season_men, public.alliance_hearths, public.fort_fermans, public.fort_spared from anon, authenticated;
insert into auth.users select ('00000000-0000-0000-0000-0000000005' || lpad(n::text, 2, '0'))::uuid from generate_series(1, 5) n;
do $$ declare n int; begin
	for n in 1..5 loop
		perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000005' || lpad(n::text, 2, '0'), false);
		perform public.join_world('Ferman ' || n);
	end loop;
end $$;
insert into public.alliances (tag, name) values ('FRA', 'Fermanlar'), ('FRB', 'Rakipler');
insert into public.alliance_members (alliance_id, user_id, rank)
	select (select id from public.alliances where tag = case when n < 3 then 'FRA' else 'FRB' end), ('00000000-0000-0000-0000-00000000050' || n)::uuid, case n when 1 then 'lider' when 3 then 'lider' else 'uye' end from generate_series(1, 4) n;
create function pg_temp.id(n int) returns uuid language sql as $$ select ('00000000-0000-0000-0000-00000000050' || n)::uuid $$;
create function pg_temp.me(n int) returns void language sql as $$ select set_config('request.jwt.claim.sub', pg_temp.id(n)::text, false) $$;
create function pg_temp.fails(q text, why text) returns void language plpgsql as $$ begin
	begin execute q; exception when others then
		if sqlerrm not like '%' || why || '%' then raise exception '% failed with "%", not "%"', q, sqlerrm, why; end if;
		return;
	end;
	raise exception '% was let through', q;
end $$;
create temp table a as select (select id from public.alliances where tag = 'FRA') fra, (select id from public.alliances where tag = 'FRB') frb;
grant select on a to authenticated;
update public.fort_season set week0 = public._game_week(), number = 1;
delete from public.fort_seasons;
update public.forts set lord = null;
-- Out of the Sultan's protection, all but the fourth.
create or replace function public._shielded(p_user uuid) returns boolean language sql stable security definer set search_path = public as $$ select p_user = '00000000-0000-0000-0000-000000000504' $$;
set role authenticated;
do $$ begin
	perform pg_temp.me(1);
	if public.ferman_state()->>'serdar' <> '' or public.ferman_people('') <> '[]' then raise exception 'nobody rules: %', public.ferman_state(); end if;
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'mimar', pg_temp.id(1)), 'yalnız Cihan Serdarı');
end $$;
reset role;
select public._fort_take('taht', (select fra from a));
set role authenticated;
do $$ declare s jsonb; begin
	perform pg_temp.me(2);
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'mimar', pg_temp.id(2)), 'yalnız Cihan Serdarı');
	perform pg_temp.me(1);
	perform public.ferman_give('mimar', pg_temp.id(2));
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'mimar', pg_temp.id(1)), 'yeni verildi');
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'aga', pg_temp.id(2)), 'zaten bir rütbe');
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'harac', pg_temp.id(2)), 'Kendi ittifakından');
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'harac', pg_temp.id(4)), 'newcomer protected');
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'yok', pg_temp.id(3)), '');
	perform public.ferman_give('harac', pg_temp.id(3));
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'yol', pg_temp.id(3)), 'zaten cezalı');
	perform public.ferman_give('emin', pg_temp.id(5));           -- one without an alliance
	s := public.ferman_state();
	if s->>'serdar' <> 'Ferman 1' or (select count(*) from jsonb_object_keys(s->'given')) <> 3 or s->'given'->'harac'->>'tag' <> 'FRB' or s->'given'->'emin'->>'of' <> ''
		or (s->'given'->'mimar'->>'until')::bigint - (s->'given'->'mimar'->>'at')::bigint <> 7 * 86400 or (s->'given'->'harac'->>'until')::bigint - (s->'given'->'harac'->>'at')::bigint <> 2 * 86400 then
		raise exception 'the state: %', s;
	end if;
	s := public.ferman_people('');
	if jsonb_array_length(s) < 4 or not (s->0->>'ours')::boolean or s->0->>'name' <> 'Ferman 1' then raise exception 'the people: %', s; end if;
	s := public.ferman_people('ferman 5');
	if jsonb_array_length(s) <> 1 or s->0->>'tag' <> '' then raise exception 'by name: %', s; end if;
	if jsonb_array_length(public.ferman_people('%')) <> 0 then raise exception 'a sign is only a sign'; end if;
	perform public.ferman_take('harac');
	if (public.ferman_state()->'given'->'harac'->>'until')::numeric > extract(epoch from now()) then raise exception 'forgiven'; end if;
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'usta', pg_temp.id(3)), 'dokunulmaz');
	begin perform 1 from public.fort_fermans; raise exception 'the table is open'; exception when insufficient_privilege then null; end;
end $$;
reset role;
-- The Taht changes hands: all void, and the new Serdar may give at once.
select public._fort_take('taht', (select frb from a));
set role authenticated;
do $$ begin
	perform pg_temp.fails(format('select public.ferman_give(%L, %L)', 'aga', pg_temp.id(1)), 'yalnız Cihan Serdarı');
	perform pg_temp.me(3);
	if public.ferman_state()->'given' <> '{}' or public.ferman_state()->>'serdar' <> 'Ferman 3' then raise exception 'not void: %', public.ferman_state(); end if;
	perform public.ferman_give('mimar', pg_temp.id(3));
	perform public.ferman_give('yol', pg_temp.id(1));
end $$;
reset role;
