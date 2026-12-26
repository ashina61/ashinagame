-- The helpers of this test are for every role (0029_quiet_defaults.sql shuts new functions).
alter default privileges grant execute on functions to public;
-- The strongholds of the sea (0021).
revoke all on public.fort_season, public.forts, public.fort_men, public.fort_goals, public.fort_akins, public.alliance_hearths from anon, authenticated;
insert into auth.users select ('00000000-0000-0000-0000-0000000003' || lpad(n::text, 2, '0'))::uuid from generate_series(1, 4) n;
do $$ declare n int; begin
	for n in 1..4 loop
		perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000003' || lpad(n::text, 2, '0'), false);
		perform public.join_world('Hisarcı ' || n);
	end loop;
end $$;
insert into public.alliances (tag, name) values ('HSR', 'Hisarcılar'), ('AKN', 'Akıncılar');
insert into public.alliance_members (alliance_id, user_id, rank)
	select (select id from public.alliances where tag = case when n < 3 then 'HSR' else 'AKN' end), ('00000000-0000-0000-0000-00000000030' || n)::uuid, case n when 1 then 'lider' when 3 then 'lider' else 'uye' end from generate_series(1, 4) n;
create function pg_temp.me(n int) returns void language sql as $$ select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000030' || n, false) $$;
create function pg_temp.no(sql text, why text) returns void language plpgsql as $$ begin
	begin execute sql; exception when raise_exception then
		if sqlerrm <> why then raise exception 'expected "%", got "%"', why, sqlerrm; end if;
		return;
	end;
	raise exception 'allowed, but should say "%": %', why, sql;
end $$;
create temp table a as select (select id from public.alliances where tag = 'HSR') hsr, (select id from public.alliances where tag = 'AKN') akn;
grant select on a to authenticated;
update public.fort_season set week0 = public._game_week();
do $$ begin
	if public._fort_week() <> 1 or public._fort_open('hisar') then raise exception 'the first week is for peace'; end if;
end $$;
set role authenticated;
do $$ begin
	perform pg_temp.me(1);
	if (select count(*) from jsonb_object_keys(public.fort_state()->'forts')) <> 25 then raise exception 'not all of them are told'; end if;
	perform pg_temp.no('select public.fort_raid(''karakol_1'', 100)', 'not the war hour');
	perform pg_temp.no('select public.fort_raid(''taht'', 100)', 'needs a hisar');
end $$;
reset role;
update public.fort_season set drill_from = now() - interval '1 minute', drill_until = now() + interval '1 hour';
set role authenticated;
do $$ begin
	perform pg_temp.no('select public.fort_raid(''karakol_1'', 900)', 'not allowed');
	perform public.fort_raid('karakol_1', 200);
	perform pg_temp.no('select public.fort_raid(''karakol_1'', 10)', 'already raided');
	if (public.fort_state()->'forts'->'karakol_1'->>'str')::numeric <> 0.5 then raise exception 'its walls: %', public.fort_state()->'forts'->'karakol_1'; end if;
	perform pg_temp.me(2);
	perform public.fort_raid('karakol_1', 100);
	-- The other side strikes last, but broke less.
	perform pg_temp.me(3);
	perform public.fort_raid('karakol_1', 150);
	if public.fort_state()->'forts'->'karakol_1'->>'by' <> (select hsr::text from a) then raise exception 'it fell to the wrong ones: %', public.fort_state()->'forts'->'karakol_1'; end if;
	perform pg_temp.me(4);
	perform pg_temp.no('select public.fort_raid(''karakol_1'', 50)', 'fort is safe');
	-- Men in it.
	perform pg_temp.me(2);
	perform pg_temp.no('select public.fort_guard(''karakol_1'', ''city_1'', ''{"azap": -5}'')', 'not allowed');
	perform public.fort_guard('karakol_1', 'city_1', '{"azap": 100}');
	perform public.fort_guard('karakol_1', 'city_1', '{"azap": 50, "yeniceri": 10}');
	perform pg_temp.me(1);
	if (public.fort_state()->'forts'->'karakol_1'->>'mates')::int <> 160 then raise exception 'the men of the others: %', public.fort_state()->'forts'->'karakol_1'; end if;
	perform pg_temp.me(3);
	perform public.fort_guard('karakol_1', 'city_1', '{"azap": 7}');
	if public.fort_state()->'home' <> '["karakol_1"]' or public.fort_recall('karakol_1') <> '{"city_1": {"azap": 7}}' then raise exception 'strangers stay in it'; end if;
	-- The goal.
	perform pg_temp.me(2);
	perform pg_temp.no('select public.fort_goal(''hisar_3'')', 'not allowed');
	perform pg_temp.me(1);
	perform public.fort_goal('hisar_3');
	if public.fort_state()->'goals'->>'hisar' <> 'hisar_3' then raise exception 'no goal'; end if;
	perform pg_temp.no('select public.fort_goal(''karakol_1'')', 'fort is ours');
end $$;
reset role;
-- A hisar, its strait and its chest.
do $$ begin perform public._fort_take('hisar_3', (select hsr from a)); end $$;
set role authenticated;
do $$ declare akn text := (select akn::text from a); begin
	perform pg_temp.me(2);
	perform pg_temp.no(format('select public.fort_orders(''hisar_3'', 8, ''["%s"]'', ''[]'')', akn), 'not allowed');
	perform pg_temp.me(1);
	perform pg_temp.no('select public.fort_orders(''hisar_3'', 11, ''[]'', ''[]'')', 'not allowed');
	perform public.fort_orders('hisar_3', 8, '[]', jsonb_build_array(akn));
	perform pg_temp.no('select public.fort_pay(''hisar_3'', ''{"akce": 5}'')', 'not allowed');
	perform pg_temp.me(3);
	perform pg_temp.no('select public.fort_pay(''hisar_3'', ''{"tugra": 5}'')', 'not allowed');
	perform public.fort_pay('hisar_3', '{"kereste": 80, "akce": 30}');
	perform public.fort_pay('hisar_3', '{"kereste": 20}');
	if public.fort_state()->'forts'->'hisar_3'->'chest' <> '{}' or public.fort_state()->'forts'->'hisar_3'->>'toll' <> '8' then raise exception 'strangers look into the chest'; end if;
	perform pg_temp.no('select public.fort_raid(''hisar_3'', 10)', 'fort is safe');
	perform pg_temp.me(1);
	if public.fort_state()->'forts'->'hisar_3'->'chest' <> '{"akce": 30, "kereste": 100}' then raise exception 'the chest: %', public.fort_state()->'forts'->'hisar_3'; end if;
	perform public.hearth_give('akce', 30000);
end $$;
do $$ begin
	begin perform count(*) from public.forts; raise exception 'the forts can be read past the functions';
	exception when insufficient_privilege then null; end;
end $$;
reset role;
-- A night and a week go by: 6.000 for the karakol and 22.500 for the hisar.
update public.forts set settled = settled - 1, week = week - 1;
set role authenticated;
do $$ declare s jsonb; begin
	perform pg_temp.me(1);
	s := public.fort_state()->'forts';
	if (public.hearth_state()->'stock'->>'akce')::int <> 30000 + 30 - 6000 - 22500 or (public.hearth_state()->'stock'->>'kereste')::int <> 100 then raise exception 'the purse: %', public.hearth_state()->'stock'; end if;
	if s->'hisar_3'->'chest' <> '{}' or (s->'hisar_3'->>'str')::numeric <> 0.57 then raise exception 'the night: %', s->'hisar_3'; end if;
end $$;
reset role;
update public.forts set settled = settled - 1, week = week - 1;
set role authenticated;
do $$ declare s jsonb; begin
	s := public.fort_state()->'forts';
	if (s->'karakol_1'->>'worn')::int <> 1 or (s->'hisar_3'->>'worn')::int <> 1 then raise exception 'an unpaid keep: %', s->'karakol_1'; end if;
	if (public.hearth_state()->'stock'->>'akce')::int <> 1530 then raise exception 'half a keep was paid'; end if;
end $$;
reset role;
-- It falls: the men are sent home, the chest stays.
do $$ begin perform public._fort_take('karakol_1', (select akn from a)); end $$;
set role authenticated;
do $$ begin
	perform pg_temp.me(2);
	if public.fort_state()->'home' <> '["karakol_1"]' or public.fort_state()->'forts'->'karakol_1'->'men' <> '{}' then raise exception 'the men are lost'; end if;
	if public.fort_recall('karakol_1')->'city_1'->>'yeniceri' <> '10' or public.fort_state()->'home' <> '[]' then raise exception 'the men do not come home'; end if;
end $$;
reset role;
