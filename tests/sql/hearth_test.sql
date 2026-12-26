-- The helpers of this test are for every role (0029_quiet_defaults.sql shuts new functions).
alter default privileges grant execute on functions to public;
-- The home of an alliance and its purse (0020).
revoke all on public.alliance_hearths, public.alliance_purse_log, public.alliance_shares from anon, authenticated;
insert into auth.users select ('00000000-0000-0000-0000-0000000002' || lpad(n::text, 2, '0'))::uuid from generate_series(1, 6) n;
do $$ declare n int; begin
	for n in 1..6 loop
		perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000002' || lpad(n::text, 2, '0'), false);
		perform public.join_world('Yurttaş ' || n);
	end loop;
end $$;
create temp table yer as select island_id, array_agg(spot order by spot) spots from public.world_spots where home and rank = 70 group by island_id limit 1;
grant select on yer to authenticated;
update public.cities c set island_id = (select island_id from yer), spot = (select spots[right(c.user_id::text, 1)::int] from yer) where user_id::text like '00000000-0000-0000-0000-00000000020_' and right(user_id::text, 1)::int <= 3;
insert into public.alliances (tag, name) values ('YRT', 'Yurtlular'), ('ELA', 'Eller');
insert into public.alliance_members (alliance_id, user_id, rank)
	select (select id from public.alliances where tag = 'YRT'), ('00000000-0000-0000-0000-00000000020' || n)::uuid, case n when 1 then 'lider' else 'uye' end from generate_series(1, 3) n;
insert into public.alliance_members (alliance_id, user_id, rank) values ((select id from public.alliances where tag = 'ELA'), '00000000-0000-0000-0000-000000000204', 'lider');
create function pg_temp.me(n int) returns void language sql as $$ select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000020' || n, false) $$;
create function pg_temp.no(sql text, why text) returns void language plpgsql as $$ begin
	begin execute sql; exception when raise_exception then
		if sqlerrm <> why then raise exception 'expected "%", got "%"', why, sqlerrm; end if;
		return;
	end;
	raise exception 'allowed, but should say "%": %', why, sql;
end $$;
set role authenticated;
do $$ declare island text := (select island_id from yer); n int; begin
	perform pg_temp.me(2);
	perform pg_temp.no(format('select public.hearth_declare(%L)', island), 'not allowed');
	perform pg_temp.me(4);
	perform pg_temp.no(format('select public.hearth_declare(%L)', island), 'too few members there');
	perform pg_temp.me(1);
	perform public.hearth_declare(island);
	if public.hearth_state()->>'island' <> island or not (public.hearth_state()->>'whole')::boolean then raise exception 'the yurt is not whole: %', public.hearth_state(); end if;
	if public.hearth_all()->island->>'tag' <> 'YRT' then raise exception 'the map does not know the yurt'; end if;
	-- Its free places are its own.
	perform pg_temp.me(4);
	if public.claim_spot(island, (select spots[8] from yer), 'city_2', 'Yaban') then raise exception 'a stranger settled in the yurt'; end if;
	perform pg_temp.me(2);
	if not public.claim_spot(island, (select spots[8] from yer), 'city_2', 'Bizden') then raise exception 'a member was turned away'; end if;
	-- The purse.
	perform pg_temp.no('select public.hearth_give(''akce'', -5)', 'not allowed');
	perform public.hearth_give('akce', 40000);
	perform public.hearth_give('kereste', 20000);
	perform pg_temp.no('select public.hearth_begin(''kosk'')', 'not allowed');
	perform pg_temp.me(1);
	perform pg_temp.no('select public.hearth_begin(''kosk'')', 'purse too light');
	if (public.hearth_state()->'stock'->>'akce')::int <> 40000 then raise exception 'half a bill was paid'; end if;
	perform public.hearth_give('cini', 9000);
	perform public.hearth_begin('kosk');
	perform pg_temp.no('select public.hearth_begin(''kosk'')', 'already building');
	if public.hearth_state()->'stock' <> '{"akce": 25000, "cini": 1000, "kereste": 0}' then raise exception 'wrong change: %', public.hearth_state()->'stock'; end if;
	perform public.hearth_give('kahve', 6000);
	perform public.hearth_prepare('hekim');
	perform pg_temp.no('select public.hearth_prepare(''hekim'')', 'already prepared');
	perform pg_temp.no('select public.hearth_aid()', 'purse too light');
	perform public.hearth_give('kereste', 9000);
	perform public.hearth_give('mermer', 9000);
	perform public.hearth_aid();
	perform pg_temp.no('select public.hearth_aid()', 'already aided');
end $$;
do $$ begin
	begin perform count(*) from public.alliance_hearths; raise exception 'the purse can be read past the functions';
	exception when insufficient_privilege then null; end;
end $$;
reset role;
-- Time goes by: the house stands, and the week is shared out among who did his part.
update public.alliance_hearths set until = now() - interval '1 minute', week = week - 1, week_in = 40000;
insert into public.alliance_task_work (alliance_id, week, key, user_id, amount)
	select (select id from public.alliances where tag = 'YRT'), public._game_week() - 1, 'hazine', ('00000000-0000-0000-0000-00000000020' || n)::uuid, case n when 3 then 10 else 3000 end from generate_series(1, 3) n;
set role authenticated;
do $$ declare s jsonb; begin
	perform pg_temp.me(3);
	s := public.hearth_state();
	if (s->'works'->>'kosk')::int <> 1 or s->'now' <> '{}' then raise exception 'the house is not finished: %', s; end if;
	if (s->>'share')::int <> 0 then raise exception 'the idle are paid'; end if;
	perform pg_temp.me(2);
	if public.hearth_take() <> 4000 or public.hearth_take() <> 0 then raise exception 'the share is wrong'; end if;
	if (public.hearth_state()->'stock'->>'akce')::int <> 5000 then raise exception 'the purse after the week: %', public.hearth_state()->'stock'; end if;
end $$;
reset role;
