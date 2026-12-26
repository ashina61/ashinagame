-- The helpers of this test are for every role (0029_quiet_defaults.sql shuts new functions).
alter default privileges grant execute on functions to public;
-- Wider than in the game (0028_gates.sql): the test looks into every table, and the row rules must hold by themselves.
grant all on all tables in schema public to authenticated, anon;
-- Run with: psql -v ON_ERROR_STOP=1 -f tests/sql/alliance_test.sql
-- (after supabase_stub.sql, both migrations and seed_world.sql).
-- Four players: a founds an alliance, b joins it, c applies, d is an outsider.
insert into auth.users values
	('00000000-0000-0000-0000-0000000000a1'), ('00000000-0000-0000-0000-0000000000b1'),
	('00000000-0000-0000-0000-0000000000c1'), ('00000000-0000-0000-0000-0000000000d1');

set role authenticated;
create or replace function pg_temp.as_user(who text) returns void language sql as
	$$ select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000' || who, false) $$;
-- Expects the statement to fail with the given message.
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

select pg_temp.as_user('a1'); select public.join_world('Ayaz');
select pg_temp.as_user('b1'); select public.join_world('Bulut');
select pg_temp.as_user('c1'); select public.join_world('Cemre');
select pg_temp.as_user('d1'); select public.join_world('Deniz');

-- Founding.
select pg_temp.as_user('a1');
create temp table ids as select public.alliance_create('hlal', 'Hilal Yoldaşları', 'Ticaret ve barış', true) as a;
grant all on ids to authenticated;
select pg_temp.fails($$select public.alliance_create('XX', 'İkinci', '', true)$$, 'already in an alliance');
do $$ begin
	if (select tag from public.alliances) <> 'HLAL' then raise exception 'tag not upper-cased'; end if;
	if public.my_alliance_rank() <> 'lider' then raise exception 'founder is not leader'; end if;
end $$;

-- Others cannot write the tables directly.
select pg_temp.as_user('d1');
select pg_temp.fails($$insert into public.alliance_members (user_id, alliance_id, rank) values ('00000000-0000-0000-0000-0000000000d1', (select a from ids), 'lider')$$,
	'new row violates row-level security policy for table "alliance_members"');
select pg_temp.fails($$select public.alliance_create('HLAL', 'Başka Ad', '', true)$$,
	'duplicate key value violates unique constraint "alliances_tag_key"');

-- Open door: b joins directly; members cannot manage.
select pg_temp.as_user('b1');
select public.alliance_join((select a from ids));
select pg_temp.fails($$select public.alliance_update(null, 'Saldırın!', null)$$, 'not allowed');
select pg_temp.fails($$select public.alliance_kick('00000000-0000-0000-0000-0000000000a1')$$, 'not allowed');
select public.alliance_post('Selamün aleyküm');
select pg_temp.fails($$select public.alliance_post('Hızlı')$$, 'too fast');

-- The sancak and the officers' rights are the leader's.
select pg_temp.fails($$select public.alliance_set_banner(3, 'kartal')$$, 'not allowed');
select pg_temp.as_user('a1');
select public.alliance_set_banner(3, 'kartal');
do $$ begin
	if not exists (select 1 from public.alliances where flag = 3 and emblem = 'kartal') then raise exception 'sancak not painted'; end if;
end $$;
do $$ begin
	begin
		perform public.alliance_set_banner(99, 'kartal');
	exception when check_violation then return;
	end;
	raise exception 'an unknown colour was taken';
end $$;
select public.alliance_set_rank('00000000-0000-0000-0000-0000000000b1', 'vekil');
select public.alliance_set_rights(array['decide', 'banner']);
select pg_temp.as_user('b1');
select pg_temp.fails($$select public.alliance_update('x', null, null)$$, 'not allowed');
select pg_temp.fails($$select public.alliance_set_rights(array['kick'])$$, 'not allowed');
select public.alliance_set_banner(4, 'lale');
select pg_temp.as_user('a1');
select public.alliance_set_rights(array['decide', 'kick', 'announce']);
select public.alliance_set_rank('00000000-0000-0000-0000-0000000000b1', 'uye');

-- The leader closes the door; c must apply.
select pg_temp.as_user('a1');
select public.alliance_update('Ticaret, barış ve ilim', 'Cuma günü toplanıyoruz', false);
select pg_temp.as_user('c1');
select pg_temp.fails($$select public.alliance_join((select a from ids))$$, 'alliance closed');
select public.alliance_apply((select a from ids), 'Beni de alın');
do $$ begin
	if (select count(*) from public.alliance_messages) <> 0 then raise exception 'outsider reads the chat'; end if;
	if (select count(*) from public.alliance_applications) <> 1 then raise exception 'applicant cannot see own application'; end if;
end $$;

-- Plain members see no applications and cannot decide.
select pg_temp.as_user('b1');
do $$ begin
	if (select count(*) from public.alliance_applications) <> 0 then raise exception 'member sees applications'; end if;
end $$;
select pg_temp.fails($$select public.alliance_decide('00000000-0000-0000-0000-0000000000c1', true)$$, 'not allowed');

-- The leader makes b an officer; b accepts c.
select pg_temp.as_user('a1');
select public.alliance_set_rank('00000000-0000-0000-0000-0000000000b1', 'vekil');
select pg_temp.as_user('b1');
do $$ begin
	if (select count(*) from public.alliance_applications) <> 1 then raise exception 'officer cannot see applications'; end if;
end $$;
select public.alliance_decide('00000000-0000-0000-0000-0000000000c1', true);
-- An officer cannot remove the leader or set ranks.
select pg_temp.fails($$select public.alliance_kick('00000000-0000-0000-0000-0000000000a1')$$, 'not allowed');
select pg_temp.fails($$select public.alliance_set_rank('00000000-0000-0000-0000-0000000000c1', 'vekil')$$, 'not allowed');

-- Members read the chat; the outsider does not.
select pg_temp.as_user('c1');
do $$ begin
	if (select count(*) from public.alliance_messages where kind = 'chat') <> 1 then raise exception 'member cannot read chat'; end if;
	if (select announcement from public.alliances) <> 'Cuma günü toplanıyoruz' then raise exception 'announcement lost'; end if;
end $$;
select pg_temp.as_user('d1');
do $$ begin
	if (select count(*) from public.alliance_messages) <> 0 then raise exception 'outsider reads the chat'; end if;
	if (select members from public.alliance_list('hilal')) <> 3 then raise exception 'list count wrong'; end if;
	if (select count(*) from public.alliance_members_of((select a from ids))) <> 3 then raise exception 'members list wrong'; end if;
end $$;

-- The leader cannot leave while others remain; hands over instead.
select pg_temp.as_user('a1');
select pg_temp.fails($$select public.alliance_leave()$$, 'hand over first');
select public.alliance_transfer('00000000-0000-0000-0000-0000000000c1');
do $$ begin
	if public.my_alliance_rank() <> 'vekil' then raise exception 'old leader should be officer'; end if;
	if (select count(*) from public.alliance_members where rank = 'lider') <> 1 then raise exception 'two leaders'; end if;
end $$;

-- The new leader removes an officer; a leaves.
select pg_temp.as_user('c1');
select public.alliance_kick('00000000-0000-0000-0000-0000000000b1');

-- Invitations: officers call, the called decides; every member's capital is known.
select pg_temp.as_user('d1');
select pg_temp.fails($$select public.alliance_invite('Ayaz')$$, 'not in an alliance');
select pg_temp.fails($$select public.alliance_answer_invite((select a from ids), true)$$, 'no such invitation');
select pg_temp.as_user('c1');
select public.alliance_invite('deniz');
select pg_temp.fails($$select public.alliance_invite('Deniz')$$, 'already invited');
select pg_temp.fails($$select public.alliance_invite('Kimse Yok')$$, 'no such player');
select pg_temp.fails($$select public.alliance_invite('Cemre')$$, 'not yourself');
select pg_temp.fails($$select public.alliance_invite('Ayaz')$$, 'member already');
do $$ begin
	if jsonb_array_length(public.alliance_invites_state()->'sent') <> 1 then raise exception 'the sent invitation is not listed'; end if;
end $$;
-- Posts: one holder each, with the work of the post whatever the officers' rights are.
select public.alliance_set_rights(array[]::text[]);
select pg_temp.as_user('a1');
select pg_temp.fails($$select public.alliance_uninvite('Deniz')$$, 'not allowed');
select pg_temp.fails($$select public.alliance_set_office('00000000-0000-0000-0000-0000000000c1', 'reis')$$, 'not allowed');
select pg_temp.as_user('c1');
select public.alliance_set_office('00000000-0000-0000-0000-0000000000a1', 'kethuda');
select pg_temp.as_user('a1');
select pg_temp.fails($$select public.alliance_update(null, 'Merhaba', null)$$, 'not allowed');
select public.alliance_uninvite('Deniz');
select pg_temp.as_user('c1');
select public.alliance_set_rank('00000000-0000-0000-0000-0000000000a1', 'uye');
do $$ begin
	if exists (select 1 from public.alliance_members where office <> '') then raise exception 'a plain member keeps his post'; end if;
end $$;
select public.alliance_set_rights(array['decide', 'kick', 'announce']);
select public.alliance_invite('Deniz');
select pg_temp.as_user('d1');
do $$ begin
	if public.alliance_invites_state()->'got'->0->>'by' <> 'Cemre' then raise exception 'the invitation did not arrive: %', public.alliance_invites_state(); end if;
end $$;
select public.alliance_answer_invite((select a from ids), true);
do $$ begin
	if public.my_alliance() <> (select a from ids) then raise exception 'the invited is not in'; end if;
	if jsonb_array_length(public.alliance_invites_state()->'got') <> 0 then raise exception 'the invitation stays'; end if;
	if exists (select 1 from public.alliance_members_of((select a from ids)) where island_id is null or spot is null or city is null) then raise exception 'a member without a home'; end if;
	if not exists (select 1 from public.alliance_members_of((select a from ids)) m, lateral public.island_alliances(m.island_id) i
		where m.name = 'Deniz' and i.player = 'Deniz' and i.tag = (select tag from public.alliances where id = (select a from ids))) then raise exception 'the island does not tell the alliance'; end if;
end $$;
select public.alliance_leave();

select pg_temp.as_user('a1');
select public.alliance_leave();
-- Alone, the leader can close the alliance by leaving.
select pg_temp.as_user('c1');
select public.alliance_leave();
do $$ begin
	if (select count(*) from public.alliances) <> 0 then raise exception 'empty alliance left behind'; end if;
end $$;

-- Deleting the account: the alliance finds a new leader, nothing of the player stays.
select pg_temp.as_user('a1');
select public.alliance_create('AYZ', 'Ayaz Ocağı');
select pg_temp.as_user('b1');
select public.alliance_join((select id from public.alliances where tag = 'AYZ'));
select pg_temp.as_user('a1');
select public.delete_account();
do $$ begin
	begin
		perform public.delete_account();
	exception when others then null;
	end;
end $$;
reset role;
do $$ begin
	if exists (select 1 from auth.users where id::text like '%0000a1') or exists (select 1 from public.profiles where name = 'Ayaz') then raise exception 'account left behind'; end if;
	if exists (select 1 from public.cities c where not exists (select 1 from public.profiles p where p.id = c.user_id)) then raise exception 'cities left behind'; end if;
	if (select count(*) from public.alliance_members m join public.alliances a on a.id = m.alliance_id where a.tag = 'AYZ' and m.rank = 'lider') <> 1 then raise exception 'the alliance has no leader'; end if;
end $$;
set role authenticated;
select pg_temp.as_user('b1');
select public.delete_account();
reset role;
do $$ begin
	if exists (select 1 from public.alliances where tag = 'AYZ') then raise exception 'empty alliance left behind'; end if;
end $$;
select 'ALLIANCE SQL OK';
