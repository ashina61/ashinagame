-- The helpers of this test are for every role (0029_quiet_defaults.sql shuts new functions).
alter default privileges grant execute on functions to public;
-- Wider than in the game (0028_gates.sql): the test looks into every table, and the row rules must hold by themselves.
grant all on all tables in schema public to authenticated, anon;
-- Complaints, the desk of the Muhtesip and what his word does.
insert into auth.users values ('00000000-0000-0000-0000-0000000000a7'), ('00000000-0000-0000-0000-0000000000b7'), ('00000000-0000-0000-0000-0000000000c7'), ('00000000-0000-0000-0000-0000000000d7');
create or replace function pg_temp.as_user(who text) returns void language sql as
	$$ select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000' || who, false) $$;
create or replace function pg_temp.fails(stmt text, msg text) returns void language plpgsql as $$
begin
	begin execute stmt;
	exception when others then
		if sqlerrm <> msg then raise exception 'expected "%" from %, got "%"', msg, stmt, sqlerrm; end if;
		return;
	end;
	raise exception 'expected "%" from %', msg, stmt;
end $$;
create or replace function pg_temp.must(ok boolean, what text) returns void language plpgsql as
	$$ begin if ok is not true then raise exception 'wrong: %', what; end if; end $$;
update public.features set enabled = true;

set role authenticated;
select pg_temp.as_user('a7'); select public.join_world('Kadri');
select pg_temp.as_user('b7'); select public.join_world('Kaba');
select pg_temp.as_user('c7'); select public.join_world('Ceylan');
select pg_temp.as_user('d7'); select public.join_world('Dilaver');
select pg_temp.fails($$select public.make_muhtesip('Dilaver')$$, 'permission denied for function make_muhtesip');
select pg_temp.fails($$select public.keeper_box()$$, 'not allowed');
select pg_temp.fails($$select public.keeper_judge('00000000-0000-0000-0000-0000000000b7', 'yasak', null, 'x')$$, 'not allowed');
select pg_temp.fails($$insert into public.moderators values ('00000000-0000-0000-0000-0000000000d7', 'muhtesip')$$, 'new row violates row-level security policy for table "moderators"');
reset role; select public.make_muhtesip('Kadri'); set role authenticated;

-- Kaba writes; two complain, one of them twice. The words are copied by the server.
select pg_temp.as_user('b7'); select public.chat_post('genel', 'çirkin bir söz'); select public.mail_send('Ceylan', 'Mektup', 'sana çirkin bir mektup');
select pg_temp.fails($$select public.report_player('Kaba', 'x', '')$$, 'not yourself');
select pg_temp.as_user('c7'); select public.report_player('Kaba', 'Küfür ya da hakaret', 'uydurma'); select public.report_player('Kaba', 'Taciz', 'uydurma');
select pg_temp.as_user('d7'); select public.report_player('Kaba', 'Küfür ya da hakaret', '');
select pg_temp.must(public.my_standing()->>'rank' = '', 'nobody is a keeper by himself');
select pg_temp.as_user('a7');
select pg_temp.must(jsonb_array_length(public.keeper_box()) = 1 and (public.keeper_box()->0->>'count')::int = 2, 'one case of two complaints');
select pg_temp.must(public.keeper_box()->0->'words' @> '[{"text": "çirkin bir söz"}]', 'the words are with it');
-- Dilaver could not read the letter to Ceylan, so it does not come with his complaint.
select pg_temp.must(not public.keeper_box()->0->'words' @> '[{"text": "sana çirkin bir mektup"}]', 'letters of others stay closed');
select pg_temp.must((public.my_standing()->>'waiting')::int = 1, 'the desk calls');

-- A helper warns and silences, he does not ban, and touches no keeper.
select public.keeper_appoint('Dilaver', true);
select pg_temp.fails($$select public.keeper_appoint('Kadri', false)$$, 'not yourself');
select pg_temp.as_user('d7');
select pg_temp.fails($$select public.keeper_appoint('Ceylan', true)$$, 'not allowed');
select pg_temp.fails($$select public.keeper_judge('00000000-0000-0000-0000-0000000000b7', 'yasak', 24, 'x')$$, 'not allowed');
select pg_temp.fails($$select public.keeper_judge('00000000-0000-0000-0000-0000000000a7', 'uyari', null, 'x')$$, 'not allowed');
select pg_temp.fails($$select public.keeper_judge('00000000-0000-0000-0000-0000000000b7', 'sus', 700, 'x')$$, 'bad verdict');
select pg_temp.fails($$select public.keeper_judge('00000000-0000-0000-0000-0000000000b7', 'sus', 24, ' ')$$, 'no reason');
select public.keeper_judge('00000000-0000-0000-0000-0000000000b7', 'sus', 24, 'Küfür ya da hakaret');
select pg_temp.must(jsonb_array_length(public.keeper_box()) = 0, 'the case is closed');

-- Silenced: no word anywhere, but he plays on. He hears it once.
select pg_temp.as_user('b7');
select pg_temp.fails($$select public.mail_send('Ceylan', 'x', 'y')$$, 'silenced');
select pg_temp.fails($$select public.square_open((select island_id from public.cities where user_id = auth.uid()), 'genel', 'Konu', 'y')$$, 'silenced');
insert into public.saves (user_id, version, data) values (auth.uid(), 1, jsonb_build_object('saved_at', extract(epoch from now())));
do $$ declare s jsonb := public.my_standing(); begin
	perform pg_temp.must(s->'news'->0->>'kind' = 'sus' and s->>'silenced' is not null and not (s->>'banned')::boolean, 'he is told');
	perform pg_temp.must(jsonb_array_length(public.my_standing()->'news') = 0, 'only once');
end $$;
-- The complainer hears that it was looked at, not what came of it.
select pg_temp.as_user('c7');
select pg_temp.must(public.my_standing()->'answers' = '[{"name": "Kaba", "fault": true}]', 'the complainer is answered');

-- A ban closes the save and everything else; lifting it opens them again.
select pg_temp.as_user('a7');
select public.keeper_judge('00000000-0000-0000-0000-0000000000b7', 'yasak', null, 'Taciz');
select pg_temp.as_user('b7');
select pg_temp.must((public.my_standing()->>'banned')::boolean and public.my_standing()->>'reason' = 'Taciz', 'banned');
select pg_temp.fails($$select public.chat_post('genel', 'yine ben')$$, 'banned');
select pg_temp.fails($$update public.saves set version = 2 where user_id = auth.uid()$$, 'banned');
select pg_temp.as_user('a7');
select pg_temp.must(jsonb_array_length(public.keeper_penalties()) = 2, 'both in force');
select public.keeper_lift((x->>'id')::bigint) from jsonb_array_elements(public.keeper_penalties()) x;
select pg_temp.as_user('b7');
select pg_temp.must(not (public.my_standing()->>'banned')::boolean, 'free again');
update public.saves set version = 2 where user_id = auth.uid();
select public.mail_send('Dilaver', 'x', 'artık uslandım');

-- A complaint about a helper lies before the Muhtesip alone; false alarms are answered too.
select pg_temp.as_user('b7'); select public.report_player('Dilaver', 'Taciz', '');
select pg_temp.as_user('d7'); select pg_temp.must(jsonb_array_length(public.keeper_box()) = 0, 'he does not see his own case');
select pg_temp.as_user('a7'); select pg_temp.must(jsonb_array_length(public.keeper_box()) = 1, 'the Muhtesip does');
select public.keeper_judge('00000000-0000-0000-0000-0000000000d7', 'temiz', null, '');
select public.keeper_appoint('Dilaver', false);
select pg_temp.must(jsonb_array_length(public.keeper_men()) = 1, 'the helper is dismissed');
select pg_temp.must(jsonb_array_length(public.keeper_book()) = 8, 'all of it is in the book: ' || jsonb_array_length(public.keeper_book()));
-- A foul name is changed for him.
select public.keeper_judge('00000000-0000-0000-0000-0000000000b7', 'ad', null, 'Uygunsuz ad');
select pg_temp.as_user('b7');
select pg_temp.must((select name from public.profiles where id = auth.uid()) like 'Bey %' and public.my_standing()->'news'->0->>'kind' = 'ad', 'a new name');
do $$ begin
	if (select count(*) from public.penalties) + (select count(*) from public.moderation_book) + (select count(*) from public.player_reports) <> 0 then raise exception 'a player reads the books'; end if;
end $$;
reset role;
