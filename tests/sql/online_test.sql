-- Run with: psql -v ON_ERROR_STOP=1 -f tests/sql/online_test.sql (after stub, migration, seed).
-- Supabase grants every public table to these roles; row level security does the guarding.
grant all on all tables in schema public to authenticated, anon;
insert into auth.users values ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b'), ('00000000-0000-0000-0000-00000000000c');

set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000a', false);
create temp table a_home as select * from public.join_world('Ahmet');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000b', false);
create temp table b_home as select * from public.join_world('Bora');
do $$ begin
	if (select island_id from a_home) <> (select island_id from b_home) then raise exception 'players should meet on one island'; end if;
	if (select spot from a_home) = (select spot from b_home) then raise exception 'two players on one spot'; end if;
end $$;
-- Joining twice returns the same home.
do $$ begin
	if (select spot from public.join_world('Bora')) <> (select spot from b_home) then raise exception 'join is not idempotent'; end if;
end $$;
-- Others cannot write cities directly.
do $$ begin
	begin
		insert into public.cities (island_id, spot, user_id, city_id, name) values ('ada_01', 'spot_09', '00000000-0000-0000-0000-00000000000b', 'x', 'x');
		raise exception 'direct insert allowed';
	exception when insufficient_privilege then null;
	end;
end $$;
-- Colony: a spot can be claimed once.
do $$ begin
	if not public.claim_spot('ada_03', 'spot_01', 'city_2', 'Sancak') then raise exception 'claim failed'; end if;
	perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000a', false);
	if public.claim_spot('ada_03', 'spot_01', 'city_2', 'Benim') then raise exception 'double claim'; end if;
end $$;
-- Reporting only touches own cities.
select public.report_cities('[{"city_id": "city_1", "name": "Ahmetkent", "level": 7}, {"city_id": "city_2", "name": "Hack", "level": 999}]');
do $$ begin
	if (select name from public.cities where user_id = '00000000-0000-0000-0000-00000000000a' and city_id = 'city_1') <> 'Ahmetkent' then raise exception 'rename failed'; end if;
	if exists (select 1 from public.cities where name = 'Hack') then raise exception 'renamed another player''s city'; end if;
end $$;
-- Saves: own row only, no saves from the future.
insert into public.saves (user_id, version, data) values ('00000000-0000-0000-0000-00000000000a', 7, jsonb_build_object('saved_at', extract(epoch from now())));
do $$ begin
	begin
		insert into public.saves (user_id, version, data) values ('00000000-0000-0000-0000-00000000000b', 7, '{"saved_at": 1}');
		raise exception 'wrote another player''s save';
	exception when insufficient_privilege then null;
	end;
	begin
		update public.saves set data = jsonb_build_object('saved_at', extract(epoch from now()) + 99999);
		raise exception 'future save accepted';
	exception when raise_exception then
		if sqlerrm <> 'save from the future' then raise; end if;
	end;
end $$;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000b', false);
do $$ begin
	if (select count(*) from public.saves) <> 0 then raise exception 'saw another player''s save'; end if;
	if (select count(*) from public.cities) <> 3 then raise exception 'map should show every city'; end if;
end $$;
-- A sancak changes only for its owner, and only to a known one.
select public.set_banner(3, 'lale');
do $$ begin
	if (select count(*) from public.profiles where flag = 3 and emblem = 'lale') <> 1 then raise exception 'banner not set for one player'; end if;
	begin
		perform public.set_banner(12, 'lale');
		raise exception 'unknown colour accepted';
	exception when check_violation then null;
	end;
end $$;
reset role;
select 'ONLINE SQL OK';

-- The map follows the player's own list: 0012.
reset role;
do $$ declare n int; begin
	set local role authenticated;
	perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000b', false);
	-- Founded offline, and made the capital at once; the old sancak is left.
	perform public.keep_cities('city_9', '[{"city_id": "city_1", "island": "x", "spot": "x", "name": "Bora"}, {"city_id": "city_9", "island": "ada_04", "spot": "spot_01", "name": "Yeni"}]');
	select count(*) into n from public.cities where user_id = '00000000-0000-0000-0000-00000000000b';
	if n <> 2 then raise exception 'list not kept: %', n; end if;
	if (select city_id from public.cities where user_id = '00000000-0000-0000-0000-00000000000b' and is_capital) <> 'city_9' then raise exception 'capital not moved'; end if;
	if (select island_id from public.join_world('Bora')) <> 'ada_04' then raise exception 'home is not the capital'; end if;
	if exists (select 1 from public.cities where island_id = 'ada_03' and spot = 'spot_01') then raise exception 'left sancak still stands'; end if;
	-- Another player's town is never taken nor touched.
	perform public.keep_cities('city_9', jsonb_build_array(jsonb_build_object('city_id', 'city_9'), (select jsonb_build_object('city_id', 'city_8', 'island', island_id, 'spot', spot) from public.cities where user_id = '00000000-0000-0000-0000-00000000000a')));
	if (select count(*) from public.cities where user_id = '00000000-0000-0000-0000-00000000000a') <> 1 then raise exception 'touched another player'; end if;
	if exists (select 1 from public.cities where city_id = 'city_8') then raise exception 'took a full spot'; end if;
	begin
		perform public.keep_cities('city_9', '[]');
		raise exception 'empty list taken';
	exception when raise_exception then
		if sqlerrm <> 'bad list' then raise; end if;
	end;
end $$;
