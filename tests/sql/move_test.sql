-- Wider than in the game (0028_gates.sql): the test looks into every table, and the row rules must hold by themselves.
grant all on all tables in schema public to authenticated, anon;
-- The wheel of the sea and the göç (0019).
insert into auth.users select ('00000000-0000-0000-0000-0000000001' || lpad(n::text, 2, '0'))::uuid from generate_series(1, 20) n;
do $$
declare n int; r record; firsts text[] := '{}';
begin
	if exists (select 1 from world_spots where island_id in ('taht', 'a_50_44')) then raise exception 'a stronghold has town places'; end if;
	for n in 1..20 loop
		perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000001' || lpad(n::text, 2, '0'), false);
		select * into r from public.join_world('Oyuncu ' || n);
		if not (select bool_and(home) from world_spots w where w.island_id = r.island_id) then raise exception 'began in the waters of a hisar'; end if;
		if not r.island_id = any(firsts) then firsts := firsts || r.island_id; end if;
	end loop;
	if array_length(firsts, 1) not between 2 and 4 then raise exception '20 players should fill two to four islands: %', firsts; end if;
	if (select max(c) from (select count(*) c from cities group by island_id) x) > 8 then raise exception 'no room left for friends'; end if;
end $$;
set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000101', false);
create temp table goal as select island_id, spot from public.world_spots where home and rank = 60 order by spot limit 1;
do $$ begin
	begin
		perform public.move_city('city_1', (select island_id from goal), (select spot from goal), 50000);
		raise exception 'moved without an alliance';
	exception when raise_exception then if sqlerrm <> 'not in an alliance' then raise; end if; end;
end $$;
reset role;
insert into public.alliances (tag, name) values ('GOC', 'Göçerler');
insert into public.alliance_members (alliance_id, user_id, rank) select id, u, 'uye' from public.alliances, unnest(array['00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000102']::uuid[]) u;
set role authenticated;
do $$ begin
	if not public.move_city('city_1', (select island_id from goal), (select spot from goal), 1) then raise exception 'the move was refused'; end if;
	if (select to_at from public.cities where user_id = auth.uid()) < now() + interval '11 hours' then raise exception 'the voyage is too short'; end if;
	perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000102', false);
	if public.move_city('city_1', (select island_id from goal), (select spot from goal), 50000) then raise exception 'two towns on one place'; end if;
	if public.claim_spot((select island_id from goal), (select spot from goal), 'city_2', 'Kapkaç') then raise exception 'a kept place was claimed'; end if;
	perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000101', false);
	perform public.stay_city('city_1');
	if not public.move_city('city_1', (select island_id from goal), (select spot from goal), 50000) then raise exception 'called off, but no second start'; end if;
end $$;
reset role;
update public.cities set to_at = now() - interval '1 minute' where to_at is not null;
set role authenticated;
select public.keep_cities('city_1', '[{"city_id": "city_1", "name": "Göçen", "island": "x", "spot": "x"}]');
do $$ begin
	if (select island_id from public.cities where user_id = auth.uid()) <> (select island_id from goal) then raise exception 'the town did not land'; end if;
	begin
		perform public.move_city('city_1', 'zeytinli', 'spot_01', 50000);
		raise exception 'moved twice in two weeks';
	exception when raise_exception then if sqlerrm <> 'too soon' then raise; end if; end;
end $$;
reset role;
