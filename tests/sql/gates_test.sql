-- What a player's role may touch (0028_gates.sql), and the name a player chooses.
do $$ declare t text; begin
	select string_agg(c.relname || ':' || r || ':' || p, ' ' order by c.relname, r, p) into t
	from pg_class c, unnest(array['anon', 'authenticated']) r, unnest(array['select', 'insert', 'update', 'delete', 'truncate', 'references', 'trigger']) p
	where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v', 'p') and has_table_privilege(r, c.oid, p);
	if t is distinct from 'alliance_applications:authenticated:select alliance_members:authenticated:select alliance_messages:authenticated:select '
		|| 'alliances:authenticated:select blocks:authenticated:select chat_messages:authenticated:select cities:authenticated:select '
		|| 'mail:authenticated:select profiles:authenticated:select pvp_attacks:authenticated:select saves:authenticated:insert '
		|| 'saves:authenticated:select saves:authenticated:update square_posts:authenticated:select square_topics:authenticated:select '
		|| 'wallet_log:authenticated:select' then raise exception 'tables: %', t; end if;
	select string_agg(relname, ' ') into t from pg_class where relnamespace = 'public'::regnamespace and relkind = 'r' and not relrowsecurity;
	if t is not null then raise exception 'no row security: %', t; end if;
	select string_agg(proname, ' ' order by proname) into t from pg_proc where pronamespace = 'public'::regnamespace and has_function_privilege('anon', oid, 'execute');
	if t <> 'alliance_list alliance_members_of features_state' then raise exception 'open to all: %', t; end if;
	select string_agg(proname, ' ' order by proname) into t from pg_proc where pronamespace = 'public'::regnamespace and has_function_privilege('authenticated', oid, 'execute')
		and (proname like '\_%' or proname in ('grant_purchase', 'grant_feast_chest', 'make_muhtesip', 'check_save'));
	if t is not null then raise exception 'inner functions open: %', t; end if;
	create function public.later() returns int language sql as 'select 1';
	create table public.later_table (n int);
	if has_function_privilege('anon', 'public.later()', 'execute') or has_table_privilege('authenticated', 'public.later_table', 'select') then raise exception 'new things are open by themselves'; end if;
	drop function public.later();
	drop table public.later_table;
	select string_agg(oid::regclass::text, ' ') into t from pg_class where relnamespace = 'public'::regnamespace and relkind = 'S'
		and (has_sequence_privilege('authenticated', oid, 'usage') or has_sequence_privilege('anon', oid, 'usage'));
	if t is not null then raise exception 'sequences: %', t; end if;
end $$;

insert into auth.users (id) values ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b');
set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000a', false);
select public.join_world('Paşa AAAA');
do $$ begin
	if public.set_player_name('Kara Murat') <> 'ok' then raise exception 'not renamed'; end if;
	if not exists (select 1 from public.profiles where name = 'Kara Murat') then raise exception 'the name is not kept'; end if;
	if public.set_player_name('Kara Murat') <> 'ok' then raise exception 'the same name again'; end if;
	if public.set_player_name('Başka Ad') <> 'wait' then raise exception 'two names in a minute'; end if;
end $$;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000b', false);
select public.join_world('Paşa BBBB');
do $$ begin
	if public.set_player_name('KARA MURAT') <> 'taken' then raise exception 'the name of another'; end if;
	if public.set_player_name('x') <> 'bad' or public.set_player_name(null) <> 'bad' or public.set_player_name(U&'\200B\200B\200B') <> 'bad' then raise exception 'bad name let in'; end if;
	if (select name from public.profiles where id = auth.uid()) <> 'Paşa BBBB' then raise exception 'name lost'; end if;
end $$;
reset role;
insert into public.moderation_book (keeper, act, target) values ('Kurucu', 'ad', 'Çirkin Ad');
set role authenticated;
do $$ begin
	if public.set_player_name('çirkin ad') <> 'bad' then raise exception 'a name the Muhtesip took is back'; end if;
	if public.set_player_name('Al') <> 'ok' then raise exception 'two letters'; end if;
end $$;
-- Six towns at most.
do $$ declare i int; begin
	for i in 1..5 loop
		if not public.claim_spot('ada_03', (select spot from (values (1, 'spot_01'), (2, 'spot_02'), (3, 'spot_04'), (4, 'spot_05'), (5, 'spot_07')) x (n, spot) where n = i), 'city_' || (i + 1), 'Sancak ' || i) then raise exception 'claim %', i; end if;
	end loop;
	if public.claim_spot('ada_03', 'spot_08', 'city_7', 'Yedinci') then raise exception 'a seventh town'; end if;
	perform public.keep_cities('city_1', (select jsonb_agg(jsonb_build_object('city_id', city_id, 'island', island_id, 'spot', spot, 'name', name)) from public.cities where user_id = auth.uid())
		|| '[{"city_id": "city_7", "island": "ada_03", "spot": "spot_08", "name": "Yedinci"}]');
	if (select count(*) from public.cities where user_id = auth.uid()) <> 6 then raise exception 'a seventh town in the list'; end if;
end $$;
-- Every table the game reads by itself opens, with the rules of its rows (scripts/net).
do $$ declare t text; begin
	foreach t in array array['profiles', 'cities', 'alliances', 'alliance_members', 'alliance_applications', 'alliance_messages', 'mail',
		'chat_messages', 'square_topics', 'square_posts', 'pvp_attacks', 'wallet_log', 'saves'] loop
		execute format('select 1 from public.%I limit 1', t);
	end loop;
	perform public.wallet_state(), public.features_state(), public.my_standing(), public.fort_state();
end $$;
insert into public.saves (user_id, version, data) values (auth.uid(), 7, jsonb_build_object('saved_at', extract(epoch from now())))
	on conflict (user_id) do update set version = excluded.version, data = excluded.data;
reset role;
select 'GATES SQL OK';
