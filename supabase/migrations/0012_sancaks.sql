-- The shared map follows the player's own list of cities: a sancak he left gives its
-- spot back, one founded without a connection takes its spot if it is still free, and
-- the capital is where he moved it. The game sends the list on every connection and save.
create or replace function public.keep_cities(p_capital text, p_cities jsonb) returns void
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
	-- A player without a home joins the world first.
	if not exists (select 1 from cities where user_id = uid) then return; end if;
	-- A town in enemy hands, or with an army on its way to it, cannot be dropped from under them.
	delete from cities t where t.user_id = uid
		and not p_cities @> jsonb_build_array(jsonb_build_object('city_id', t.city_id))
		and coalesce(t.held_until, '-infinity') < now() and coalesce(t.port_until, '-infinity') < now()
		and not exists (select 1 from pvp_attacks a where a.defender = uid and a.island_id = t.island_id and a.spot = t.spot and a.status = 'yolda');
	for c in select * from jsonb_array_elements(p_cities) loop
		if (select count(*) from cities where user_id = uid) >= 20 then exit; end if;
		insert into cities (island_id, spot, user_id, city_id, name)
			select w.island_id, w.spot, uid, c->>'city_id', left(coalesce(nullif(c->>'name', ''), 'Sancak'), 40)
			from world_spots w where w.island_id = c->>'island' and w.spot = c->>'spot'
			on conflict do nothing;
	end loop;
	if exists (select 1 from cities where user_id = uid and city_id = p_capital) then
		update cities set is_capital = (city_id = p_capital) where user_id = uid and is_capital <> (city_id = p_capital);
	end if;
end $$;
revoke execute on function public.keep_cities(text, jsonb) from public, anon;
grant execute on function public.keep_cities(text, jsonb) to authenticated;
