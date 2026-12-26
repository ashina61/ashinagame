-- The helpers of this test are for every role (0029_quiet_defaults.sql shuts new functions).
alter default privileges grant execute on functions to public;
-- Wider than in the game (0028_gates.sql): the test looks into every table, and the row rules must hold by themselves.
grant all on all tables in schema public to authenticated, anon;
-- Run with: psql -v ON_ERROR_STOP=1 -f tests/sql/social_test.sql
-- (after supabase_stub.sql, every migration and seed_world.sql).
-- Everything is locked at first; then each feature is opened and its rules checked.
insert into auth.users values
	('00000000-0000-0000-0000-0000000000a2'), ('00000000-0000-0000-0000-0000000000b2'),
	('00000000-0000-0000-0000-0000000000c2');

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
select pg_temp.as_user('a2'); select public.join_world('Arslan');
select pg_temp.as_user('b2'); select public.join_world('Bora');
select pg_temp.as_user('c2'); select public.join_world('Ceylan');

-- 1. Everything starts locked, and players cannot open it themselves.
select pg_temp.as_user('a2');
do $$ begin
	if (select count(*) from public.features where enabled) <> 0 then raise exception 'a feature starts open'; end if;
	if (public.features_state()->>'mail')::boolean then raise exception 'state says mail is open'; end if;
end $$;
update public.features set enabled = true;
do $$ begin
	if (select count(*) from public.features where enabled) <> 0 then raise exception 'a player opened a feature'; end if;
end $$;
select pg_temp.fails($$select public.mail_send('Bora', 'Selam', 'Merhaba')$$, 'feature locked');
select pg_temp.fails($$select public.chat_post('genel', 'Selam')$$, 'feature locked');
select pg_temp.fails($$select public.report_score('{"buildings": 10}')$$, 'feature locked');
select pg_temp.fails($$select * from public.rankings('total', 0, 10)$$, 'feature locked');
select pg_temp.fails($$select public.market_post('x', 'kereste', 10, 'mermer', 10)$$, 'feature locked');
select pg_temp.fails($$select * from public.island_donate('x', 'kereste', 10)$$, 'feature locked');
select pg_temp.fails($$select public.push_register('token-123456', 'android', null)$$, 'feature locked');
select pg_temp.fails($$select public.pvp_attack('x', 'x', 'x', 'yagma', '{"azap": 1}', 60)$$, 'feature locked');

reset role;
update public.features set enabled = true;
set role authenticated;

-- 2. Mail: only sender and recipient read it; blocking silences a sender.
select pg_temp.as_user('a2');
select public.mail_send('bora', 'Ticaret', 'Kereste lazım mı?');
select pg_temp.fails($$select public.mail_send('Arslan', 'x', 'y')$$, 'not yourself');
select pg_temp.fails($$select public.mail_send('Kimse', 'x', 'y')$$, 'no such player');
select pg_temp.as_user('c2');
do $$ begin
	if (select count(*) from public.mail) <> 0 then raise exception 'a third player reads mail'; end if;
end $$;
select pg_temp.as_user('b2');
do $$ begin
	if public.mail_unread() <> 1 then raise exception 'mail not delivered'; end if;
end $$;
select public.mail_read((select id from public.mail limit 1));
select public.block_player('Arslan', true);
do $$ begin
	if public.mail_unread() <> 0 then raise exception 'read mail still unread'; end if;
end $$;
select pg_temp.as_user('a2');
select public.mail_send('Bora', 'Yine ben', 'Cevap ver');
select pg_temp.as_user('b2');
do $$ begin
	if (select count(*) from public.mail where subject = 'Yine ben') <> 0 then raise exception 'blocked mail delivered'; end if;
end $$;
select public.mail_delete((select id from public.mail where subject = 'Ticaret'));
do $$ begin
	if (select count(*) from public.mail) <> 0 then raise exception 'deleted mail shown'; end if;
end $$;
select public.report_player('Arslan', 'Rahatsız ediyor', 'mektup');

-- 3. Chat: island channels only for islanders; blocked lines hidden; rate limit.
select pg_temp.as_user('a2');
select public.chat_post('genel', 'Selamün aleyküm');
select pg_temp.fails($$select public.chat_post('genel', 'Hızlı')$$, 'too fast');
select pg_temp.fails($$select public.chat_post('ada:yok_boyle_ada', 'Merhaba')$$, 'not on this island');
reset role;
update public.chat_messages set at = at - interval '10 seconds';
set role authenticated;
select pg_temp.as_user('a2');
select public.chat_post('ada:' || (select island_id from public.cities where user_id = auth.uid()), 'Komşular!');
select pg_temp.as_user('c2');
do $$ begin
	if (select count(*) from public.chat_messages where channel = 'genel') <> 1 then raise exception 'general chat not shown'; end if;
end $$;
select pg_temp.as_user('b2');
do $$ begin
	if (select count(*) from public.chat_messages) <> 0 then raise exception 'blocked player seen in chat'; end if;
end $$;

-- 4. Rankings: honest growth counts, a sudden jump does not.
select pg_temp.as_user('a2');
select public.report_score('{"buildings": 300, "research": 50, "army": 20, "cities": 1}');
select pg_temp.fails($$select public.report_score('{"buildings": 900000}')$$, 'score jump');
select pg_temp.as_user('b2');
select public.report_score('{"buildings": 100, "cities": 1}');
do $$ begin
	if (select name from public.rankings('total', 0, 10) where place = 1) <> 'Arslan' then raise exception 'wrong leader'; end if;
	if not (select is_me from public.rankings('total', 0, 10) where place = 2) then raise exception 'own row not marked'; end if;
	if (select value from public.rankings('cities', 0, 10) where name = 'Bora') <> 1 then raise exception 'cities ranking'; end if;
end $$;
select pg_temp.fails($$select * from public.rankings('drop table', 0, 10)$$, 'no such ranking');
do $$ begin
	update public.player_scores set total = 999999999;
	if (select max(total) from public.player_scores) > 1000 then raise exception 'scores writable'; end if;
end $$;

-- 5. Market: post, take, deliveries claimed once; seller cannot take own offer.
select pg_temp.as_user('a2');
create temp table offer as select public.market_post((select island_id from public.cities where user_id = auth.uid()), 'kereste', 500, 'mermer', 250) as id;
grant all on offer to authenticated;
select pg_temp.fails($$select public.market_take((select id from offer))$$, 'not yourself');
do $$ begin
	if (select count(*) from public.market_list() where mine and give_res = 'kereste') <> 1 then raise exception 'own offer not listed'; end if;
end $$;
select pg_temp.fails($$select public.market_post((select island_id from public.cities where user_id = auth.uid()), 'kereste', 10, 'mermer', 900)$$, 'bad price');
select pg_temp.as_user('b2');
select public.market_take((select id from offer));
select pg_temp.fails($$select public.market_take((select id from offer))$$, 'no such offer');
do $$ begin
	if (select count(*) from public.deliveries_claim() where res = 'kereste' and amount = 500) <> 1 then raise exception 'buyer delivery'; end if;
	if (select count(*) from public.deliveries_claim()) <> 0 then raise exception 'claimed twice'; end if;
end $$;
select pg_temp.as_user('a2');
do $$ begin
	if (select count(*) from public.deliveries_claim() where res = 'mermer' and amount = 250) <> 1 then raise exception 'seller delivery'; end if;
end $$;

-- 6. Island sites: donations from islanders raise the shared level.
select pg_temp.as_user('a2');
do $$ declare isl text := (select island_id from public.cities where user_id = auth.uid()); begin
	perform public.island_donate(isl, 'kereste', 400);
	if (select level from public.island_donate(isl, 'kereste', 300)) <> 2 then raise exception 'site did not grow'; end if;
	if (select wood from public.island_sites where island_id = isl and kind = 'kereste') <> 100 then raise exception 'leftover wood'; end if;
end $$;
select pg_temp.fails($$select * from public.island_donate('yok_boyle_ada', 'kereste', 10)$$, 'not on this island');

-- 7. Pacts: officers only; a pact protects from attacks.
select pg_temp.as_user('a2');
create temp table al as select public.alliance_create('ARS', 'Arslanlar', '', true) as a;
grant all on al to authenticated;
select pg_temp.as_user('b2');
insert into al select public.alliance_create('BOR', 'Boralar', '', true);
select pg_temp.fails($$select public.pact_propose((select min(a) from al), 'kardeslik')$$,
	'new row for relation "alliance_pacts" violates check constraint "alliance_pacts_kind_check"');
select public.pact_propose((select min(a) from al), 'saldirmazlik');
select pg_temp.as_user('c2');
select pg_temp.fails($$select public.pact_answer((select id from public.alliance_pacts), true)$$, 'not in an alliance');
select pg_temp.as_user('a2');
select public.pact_answer((select id from public.alliance_pacts), true);

-- 8. PvP: newcomers protected, pacts respected, only the defender settles.
reset role;
do $$ begin
	if not public._shielded('00000000-0000-0000-0000-0000000000b2') then raise exception 'a young state is not protected'; end if;
end $$;
set role authenticated;
select pg_temp.as_user('a2');
select pg_temp.fails(format($$select public.pvp_attack(%L, %L, %L, 'yagma', '{"azap": 10}', 60)$$,
	(select island_id from public.cities where user_id = auth.uid()),
	(select island_id from public.cities c where c.user_id = '00000000-0000-0000-0000-0000000000c2'),
	(select spot from public.cities c where c.user_id = '00000000-0000-0000-0000-0000000000c2')), 'newcomer protected');
reset role;
update public.cities set level = 7;
reset role;
do $$ begin
	if not public._shielded('00000000-0000-0000-0000-0000000000b2') then raise exception 'protected below Divan 8'; end if;
end $$;
update public.cities set level = 8;
set role authenticated;
select pg_temp.as_user('a2');
select pg_temp.fails(format($$select public.pvp_attack(%L, %L, %L, 'yagma', '{"azap": 10}', 60)$$,
	(select island_id from public.cities where user_id = auth.uid()),
	(select island_id from public.cities c where c.user_id = '00000000-0000-0000-0000-0000000000b2'),
	(select spot from public.cities c where c.user_id = '00000000-0000-0000-0000-0000000000b2')), 'pact protects');
create temp table fight as select public.pvp_attack(
	(select island_id from public.cities where user_id = auth.uid()),
	(select island_id from public.cities c where c.user_id = '00000000-0000-0000-0000-0000000000c2'),
	(select spot from public.cities c where c.user_id = '00000000-0000-0000-0000-0000000000c2'),
	'yagma', '{"azap": 10}', 60) as id;
grant all on fight to authenticated;
select pg_temp.fails($$select public.pvp_resolve((select id from fight), '{"won": true}')$$, 'no such battle');
select pg_temp.as_user('c2');
select pg_temp.fails($$select public.pvp_resolve((select id from fight), '{"won": false}')$$, 'no such battle');
reset role;
update public.pvp_attacks set arrive_at = now() - interval '1 second';
set role authenticated;
select public.pvp_resolve((select id from fight), '{"won": false}');
select pg_temp.as_user('b2');
do $$ begin
	if (select count(*) from public.pvp_attacks) <> 0 then raise exception 'outsider sees a battle'; end if;
end $$;

-- 9. Push devices belong to their owner.
select public.push_register('token-bora-telefon', 'android', array['saldiri']);
select pg_temp.as_user('a2');
do $$ begin
	if (select count(*) from public.push_devices) <> 0 then raise exception 'devices readable'; end if;
end $$;

-- 10. Internal helpers stay private.
select pg_temp.fails($$select public._need_feature('mail')$$, 'permission denied for function _need_feature');

-- 11. A won occupation puts the attacker's sancak on the city until he withdraws.
reset role;
update public.pvp_attacks set status = 'yolda', kind = 'isgal' where id = (select id from fight);
set role authenticated;
select pg_temp.as_user('c2');
select public.pvp_resolve((select id from fight), '{"won": true}');
do $$ begin
	if (select count(*) from public.cities c join public.pvp_attacks a on a.island_id = c.island_id and a.spot = c.spot
		where c.held_by = a.attacker and c.held_until > now()) <> 1 then raise exception 'occupied city has no holder'; end if;
end $$;
select pg_temp.fails($$select public.pvp_withdraw((select island_id from public.pvp_attacks), (select spot from public.pvp_attacks))$$, 'not held by you');
select pg_temp.as_user('a2');
select public.pvp_withdraw((select island_id from public.pvp_attacks), (select spot from public.pvp_attacks));
do $$ begin
	if exists (select 1 from public.cities where held_by is not null) then raise exception 'withdrawn city still held'; end if;
end $$;

-- 12. A won blockade shuts the port and leaves the city itself free.
reset role;
update public.pvp_attacks set status = 'yolda', kind = 'abluka' where id = (select id from fight);
set role authenticated;
select pg_temp.as_user('c2');
select public.pvp_resolve((select id from fight), '{"won": true}');
do $$ begin
	if (select count(*) from public.cities c join public.pvp_attacks a on a.island_id = c.island_id and a.spot = c.spot
		where c.port_by = a.attacker and c.port_until > now() and c.held_by is null) <> 1 then raise exception 'port not shut'; end if;
end $$;
select pg_temp.as_user('a2');
select public.pvp_withdraw((select island_id from public.pvp_attacks), (select spot from public.pvp_attacks));
do $$ begin
	if exists (select 1 from public.cities where port_by is not null) then raise exception 'port still shut'; end if;
end $$;

-- 13. His own picture on the sancak: berat holders only, shown to others after approval.
reset role;
update public.features set enabled = false where id = 'own_arma';
insert into public.wallets (user_id) select id from public.profiles on conflict do nothing;
update public.wallets set berat_until = now() - interval '1 day';
set role authenticated;
select pg_temp.as_user('a2');
select pg_temp.fails($$select public.set_own_arma('iVBORw0KGgo' || repeat('A', 200))$$, 'feature locked');
reset role;
update public.features set enabled = true where id = 'own_arma';
set role authenticated;
select pg_temp.as_user('a2');
select pg_temp.fails($$select public.set_own_arma('iVBORw0KGgo' || repeat('A', 200))$$, 'berat needed');
reset role;
update public.wallets set berat_until = now() + interval '1 day' where user_id = auth.uid();
set role authenticated;
select pg_temp.as_user('a2');
select public.set_own_arma('iVBORw0KGgo' || repeat('A', 200));
do $$ begin
	if (select count(*) from public.own_armas(array(select name from public.profiles))) <> 0 then raise exception 'picture shown before approval'; end if;
end $$;
reset role;
update public.own_armas set status = 'onayli';
set role authenticated;
select pg_temp.as_user('b2');
do $$ begin
	if (select count(*) from public.own_armas(array(select name from public.profiles))) <> 1 then raise exception 'approved picture not shown'; end if;
	if (select count(*) from public.own_armas) <> 0 then raise exception 'the table is open to others'; end if;
end $$;
select pg_temp.as_user('a2');
select public.set_own_arma('iVBORw0KGgo' || repeat('B', 200));
do $$ begin
	if (select status from public.own_armas) <> 'bekliyor' then raise exception 'a new picture skips approval'; end if;
end $$;
select public.set_own_arma('');
do $$ begin
	if exists (select 1 from public.own_armas) then raise exception 'picture not taken down'; end if;
end $$;
select public.set_banner(11, 'kurt');


-- The island's square: only islanders read and write; blocked lines hidden; own topics only.
select pg_temp.as_user('a2');
create temp table sq as select (select island_id from public.cities where user_id = auth.uid() limit 1) as isl, 0::bigint as id;
grant all on sq to public;
update sq set id = public.square_open(isl, 'ticaret', 'Kereste lazım', 'Fazlası olan var mı?');
select pg_temp.fails($$select public.square_say((select id from sq), 'Acele')$$, 'too fast');
select pg_temp.fails($$select public.square_open('yok_ada', 'genel', 'Selam', 'Merhaba')$$, 'not on this island');
do $$ begin
	if (select count(*) from public.square_posts) <> 1 then raise exception 'own topic not read'; end if;
end $$;
reset role;
delete from public.cities where user_id = '00000000-0000-0000-0000-0000000000c2' and island_id = (select isl from sq);
delete from public.blocks;
set role authenticated;
select pg_temp.as_user('c2');
do $$ begin
	if exists (select 1 from public.square_topics) or exists (select 1 from public.square_posts) then raise exception 'a stranger reads the square'; end if;
end $$;
select pg_temp.fails($$select public.square_say((select id from sq), 'Ben de geldim')$$, 'no such topic');
select pg_temp.as_user('b2');
select pg_temp.fails($$select public.square_drop((select id from sq))$$, 'not allowed');
do $$ begin
	if exists (select 1 from public.cities where user_id = auth.uid() and island_id = (select isl from sq)) then
		perform public.square_say((select id from sq), 'Bende var');
		if not exists (select 1 from public.square_topics where answers = 1 and last_by = 'Bora') then raise exception 'answer not counted'; end if;
		perform public.block_player('Arslan', true);
		if exists (select 1 from public.square_topics) then raise exception 'blocked topic shown'; end if;
		raise notice 'square: neighbours checked';
	end if;
end $$;
select pg_temp.as_user('a2');
select public.square_drop((select id from sq));
do $$ begin
	if exists (select 1 from public.square_topics) then raise exception 'topic not taken down'; end if;
end $$;

select 'social ok';
