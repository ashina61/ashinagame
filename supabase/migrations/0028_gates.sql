-- Who may touch what, said out loud. Supabase projects differ in what they open by themselves: the
-- older ones hand every new table and function to the players' roles, the newer ones none at all. So
-- everything is shut here first, and then only what the game really asks for is opened. A later
-- migration has to open its own functions in the same way. Row level security still guards every row.

-- --- The player's name ---------------------------------------------------------------------------

-- The game allows two letters (GameState.NAME_MIN).
alter table public.profiles drop constraint if exists profiles_name_check;
alter table public.profiles add constraint profiles_name_check check (char_length(name) between 2 and 24);
alter table public.profiles add column if not exists named_at timestamptz;

-- The name the player chose on his phone: 'ok', 'taken' (another one looks the same), 'bad' (cannot be
-- read, or was taken from a player by the Muhtesip) or 'wait' (one new name in ten minutes).
create or replace function public.set_player_name(p_name text) returns text
language plpgsql security definer set search_path = public as $$
declare
	me profiles;
	new_name text := trim(coalesce(p_name, ''));
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	select * into me from profiles where id = auth.uid() for update;
	if not found then raise exception 'no such player'; end if;
	if me.name = new_name then return 'ok'; end if;
	if char_length(new_name) not between 2 and 24 or not _good_name(new_name)
		or exists (select 1 from moderation_book where act like 'ad%' and _name_key(target) = _name_key(new_name)) then
		return 'bad';
	end if;
	if _banned(me.id) then raise exception 'banned'; end if;
	if me.named_at > now() - interval '10 minutes' then return 'wait'; end if;
	update profiles set name = new_name, named_at = now() where id = me.id;
	return 'ok';
exception when unique_violation then return 'taken';
end $$;

-- --- Towns: the capital and five sancaks, as in the game (settle.gd) --------------------------------

create or replace function public._most_towns() returns int language sql immutable as $$ select 6 $$;

create or replace function public.claim_spot(p_island text, p_spot text, p_city_id text, p_name text)
returns boolean
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
begin
	if uid is null then raise exception 'not signed in'; end if;
	if (select count(*) from cities where user_id = uid) >= _most_towns() then return false; end if;
	if not _spot_free(p_island, p_spot) then return false; end if;
	insert into cities (island_id, spot, user_id, city_id, name)
		values (p_island, p_spot, uid, p_city_id, p_name)
		on conflict do nothing;
	return found;
end $$;

-- As in 0012; the towns that already stand stay, a new one is let in only below the limit.
create or replace function public._keep_cities(p_capital text, p_cities jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	c jsonb;
begin
	if uid is null then raise exception 'not signed in'; end if;
	if jsonb_typeof(p_cities) <> 'array' or jsonb_array_length(p_cities) not between 1 and 20
		or not p_cities @> jsonb_build_array(jsonb_build_object('city_id', p_capital)) then
		raise exception 'bad list';
	end if;
	if not exists (select 1 from cities where user_id = uid) then return; end if;
	delete from cities t where t.user_id = uid
		and not p_cities @> jsonb_build_array(jsonb_build_object('city_id', t.city_id))
		and coalesce(t.held_until, '-infinity') < now() and coalesce(t.port_until, '-infinity') < now()
		and not exists (select 1 from pvp_attacks a where a.defender = uid and a.island_id = t.island_id and a.spot = t.spot and a.status = 'yolda');
	for c in select * from jsonb_array_elements(p_cities) loop
		if (select count(*) from cities where user_id = uid) >= _most_towns() then exit; end if;
		insert into cities (island_id, spot, user_id, city_id, name)
			select w.island_id, w.spot, uid, c->>'city_id', left(coalesce(nullif(c->>'name', ''), 'Sancak'), 40)
			from world_spots w where w.island_id = c->>'island' and w.spot = c->>'spot' and _spot_free(w.island_id, w.spot)
			on conflict do nothing;
	end loop;
	if exists (select 1 from cities where user_id = uid and city_id = p_capital) then
		update cities set is_capital = (city_id = p_capital) where user_id = uid and is_capital <> (city_id = p_capital);
	end if;
end $$;

-- --- The gates -------------------------------------------------------------------------------------

revoke all on all tables in schema public from public, anon, authenticated;
revoke all on all sequences in schema public from public, anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;

-- What the game reads straight from the tables (scripts/net), and what their row rules look into.
grant select on public.profiles, public.cities, public.alliances, public.alliance_members, public.alliance_applications,
	public.alliance_messages, public.mail, public.chat_messages, public.blocks, public.square_topics, public.square_posts,
	public.pvp_attacks, public.wallet_log to authenticated;
grant select, insert, update on public.saves to authenticated;
grant execute on function public.my_alliance(), public.my_alliance_rank() to authenticated;

-- What it asks before the player has signed in.
grant execute on function public.features_state(), public.alliance_list(text), public.alliance_members_of(bigint) to anon;

-- And everything a signed-in player can do. Whatever is not named here is for the server alone.
do $$ declare f text; n int; begin
	foreach f in array array[
		'alliance_answer_invite', 'alliance_apply', 'alliance_create', 'alliance_decide', 'alliance_disband', 'alliance_invite',
		'alliance_invites_state', 'alliance_join', 'alliance_kick', 'alliance_leave', 'alliance_limits', 'alliance_list',
		'alliance_members_of', 'alliance_pledge', 'alliance_post', 'alliance_set_banner', 'alliance_set_office', 'alliance_set_rank',
		'alliance_set_rights', 'alliance_task_add', 'alliance_task_claim', 'alliance_tasks_state', 'alliance_transfer',
		'alliance_uninvite', 'alliance_update', 'alliance_withdraw', 'block_player', 'chat_post', 'claim_spot', 'delete_account',
		'deliveries_claim', 'features_state', 'ferman_give', 'ferman_people', 'ferman_state', 'ferman_take', 'fort_goal', 'fort_guard',
		'fort_orders', 'fort_pay', 'fort_raid', 'fort_recall', 'fort_season_state', 'fort_state', 'hearth_aid', 'hearth_all',
		'hearth_begin', 'hearth_declare', 'hearth_give', 'hearth_prepare', 'hearth_state', 'hearth_take', 'island_alliances',
		'island_donate', 'join_world', 'keep_cities', 'keeper_appoint', 'keeper_book', 'keeper_box', 'keeper_judge', 'keeper_lift',
		'keeper_men', 'keeper_penalties', 'mail_delete', 'mail_read', 'mail_send', 'mail_talk', 'mail_unread', 'market_cancel',
		'market_list', 'market_post', 'market_take', 'move_city', 'my_standing', 'own_armas', 'pact_answer', 'pact_cancel',
		'pact_propose', 'push_register', 'push_unregister', 'pvp_attack', 'pvp_recall', 'pvp_resolve', 'pvp_withdraw', 'rankings',
		'report_cities', 'report_player', 'report_score', 'set_banner', 'set_own_arma', 'set_player_name', 'square_drop',
		'square_open', 'square_say', 'stay_city', 'wallet_buy', 'wallet_claim_chest', 'wallet_claim_feast', 'wallet_claim_level',
		'wallet_speedup', 'wallet_state'] loop
		select count(*) into n from pg_proc where pronamespace = 'public'::regnamespace and proname = f;
		if n = 0 then raise exception 'no function %', f; end if;
		execute format('grant execute on routine public.%I to authenticated', f);
	end loop;
end $$;
