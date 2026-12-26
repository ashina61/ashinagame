-- The helpers of this test are for every role (0029_quiet_defaults.sql shuts new functions).
alter default privileges grant execute on functions to public;
-- The season of the strongholds (0022).
revoke all on public.fort_season, public.forts, public.fort_men, public.fort_goals, public.fort_akins, public.fort_fame, public.fort_seasons, public.fort_season_men, public.alliance_hearths from anon, authenticated;
insert into auth.users select ('00000000-0000-0000-0000-0000000004' || lpad(n::text, 2, '0'))::uuid from generate_series(1, 4) n;
do $$ declare n int; begin
	for n in 1..4 loop
		perform set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000004' || lpad(n::text, 2, '0'), false);
		perform public.join_world('Serdar ' || n);
	end loop;
end $$;
insert into public.alliances (tag, name) values ('SRD', 'Serdarlar'), ('ALP', 'Alplar');
insert into public.alliance_members (alliance_id, user_id, rank)
	select (select id from public.alliances where tag = case when n < 3 then 'SRD' else 'ALP' end), ('00000000-0000-0000-0000-00000000040' || n)::uuid, case n when 1 then 'lider' when 3 then 'lider' else 'uye' end from generate_series(1, 4) n;
create function pg_temp.me(n int) returns void language sql as $$ select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000040' || n, false) $$;
create temp table a as select (select id from public.alliances where tag = 'SRD') srd, (select id from public.alliances where tag = 'ALP') alp;
grant select on a to authenticated;
update public.fort_season set week0 = public._game_week(), number = 1;
-- Taking writes glory; so does every night.
select public._fort_take('karakol_1', (select alp from a)), public._fort_take('hisar_1', (select srd from a)), public._fort_take('hisar_2', (select alp from a));
update public.forts set settled = settled - 2 where lord is not null;
insert into public.fort_men values ('hisar_1', '00000000-0000-0000-0000-000000000402', 'city_1', '{"azap": 40}');
set role authenticated;
do $$ declare s jsonb; begin
	perform pg_temp.me(1);
	s := public.fort_season_state();
	if (s->>'no')::int <> 1 or s->'past' <> '[]' or (s->'fame'->>(select alp::text from a))::int <> 25 + 2 * 5 or (s->'fame'->>(select srd::text from a))::int <> 20 + 2 * 4 then
		raise exception 'the glory: %', s;
	end if;
end $$;
reset role;
-- The Taht goes to those with less glory, and the twelve weeks run out.
select public._fort_take('taht', (select srd from a));
update public.fort_fame set fame = 500 where alliance_id = (select alp from a);
update public.fort_season set week0 = week0 - 12;
update public.forts set week = week - 1;
create temp table purse as select coalesce((select (stock->>'akce')::bigint from public.alliance_hearths where alliance_id = (select srd from a)), 0) n;
set role authenticated;
do $$ declare s jsonb; one jsonb; begin
	perform pg_temp.me(2);
	s := public.fort_season_state(); one := s->'past'->0;
	if (s->>'no')::int <> 2 or s->'fame' <> '{}' or jsonb_array_length(s->'past') <> 1 then raise exception 'a new season: %', s; end if;
	if one->'top'->0->>'tag' <> 'SRD' or one->'top'->1->>'tag' <> 'ALP' or one->>'lord' <> 'Serdar 1' or not (one->>'taht')::boolean or (one->>'place')::int <> 1 or (one->>'led')::boolean then
		raise exception 'who holds the Taht has won: %', one;
	end if;
	if (select count(*) from jsonb_each(public.fort_state()->'forts') x(k, v) where v->>'by' <> '' or (v->>'str')::numeric <> 1) > 0 then raise exception 'not all free'; end if;
	if public.fort_state()->'home' <> '["hisar_1"]' then raise exception 'the guards go home: %', public.fort_state()->'home'; end if;
	if not public.wallet_state()->'ornaments' ? 'serdar' then raise exception 'the ornament'; end if;
	perform pg_temp.me(1);
	if not (public.fort_season_state()->'past'->0->>'led')::boolean then raise exception 'the leader led'; end if;
	perform pg_temp.me(4);
	if (public.fort_season_state()->'past'->0->>'place')::int <> 2 or public.wallet_state()->'ornaments' ? 'serdar' then raise exception 'the second'; end if;
end $$;
reset role;
do $$ begin
	if (select (stock->>'akce')::bigint from public.alliance_hearths where alliance_id = (select srd from a)) <> (select n from purse) + 120000 then raise exception 'the prize, and no keep that Monday'; end if;
	if public._fort_week() <> 1 then raise exception 'the first week again'; end if;
end $$;
-- Two empty seasons in a row are just counted.
update public.fort_season set week0 = week0 - 24;
set role authenticated;
do $$ declare s jsonb; begin
	s := public.fort_season_state();
	if (s->>'no')::int <> 4 or jsonb_array_length(s->'past') <> 1 then raise exception 'empty seasons: %', s; end if;
	begin perform 1 from public.fort_fame; raise exception 'the table is open'; exception when insufficient_privilege then null; end;
end $$;
reset role;
