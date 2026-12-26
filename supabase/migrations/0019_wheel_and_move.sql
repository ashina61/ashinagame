-- The wheel of the sea and the göç.
-- Players begin only on islands marked as homes (tools/make_world_seed.py); the waters of the great
-- hisars take sancaks, never a new player. An island is filled up to half so that friends find room
-- beside each other, then the next one is begun, in another part of the sea.
alter table public.world_spots add column if not exists home boolean not null default true;
-- A town that moves keeps its new place from the moment it sets out.
alter table public.cities add column if not exists moves int not null default 0;
alter table public.cities add column if not exists moved_at timestamptz;
alter table public.cities add column if not exists to_island text;
alter table public.cities add column if not exists to_spot text;
alter table public.cities add column if not exists to_at timestamptz;
create unique index if not exists cities_going_to on public.cities (to_island, to_spot) where to_island is not null;

create or replace function public._spot_free(p_island text, p_spot text) returns boolean
language sql stable security definer set search_path = public as $$
	select exists (select 1 from world_spots w where w.island_id = p_island and w.spot = p_spot)
		and not exists (select 1 from cities c where (c.island_id = p_island and c.spot = p_spot) or (c.to_island = p_island and c.to_spot = p_spot));
$$;
revoke all on function public._spot_free(text, text) from public, anon, authenticated;

create or replace function public.join_world(player_name text)
returns table (island_id text, spot text)
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	home record;
begin
	if uid is null then raise exception 'not signed in'; end if;
	select c.island_id, c.spot into home from cities c where c.user_id = uid and c.is_capital;
	if found then
		return query select home.island_id, home.spot;
		return;
	end if;
	insert into profiles (id, name) values (uid, player_name)
		on conflict (id) do update set name = excluded.name;
	select w.island_id, w.spot into home
	from world_spots w
	cross join lateral (select count(*) as n from cities x where x.island_id = w.island_id) people
	where w.home and _spot_free(w.island_id, w.spot)
	order by people.n >= 8, people.n desc, w.rank, w.spot
	limit 1
	for update of w skip locked;
	if not found then raise exception 'world full'; end if;
	insert into cities (island_id, spot, user_id, city_id, name, is_capital)
		values (home.island_id, home.spot, uid, 'city_1', 'Payitaht', true);
	return query select home.island_id, home.spot;
end $$;

create or replace function public.claim_spot(p_island text, p_spot text, p_city_id text, p_name text)
returns boolean
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
begin
	if uid is null then raise exception 'not signed in'; end if;
	if (select count(*) from cities where user_id = uid) >= 20 or not _spot_free(p_island, p_spot) then return false; end if;
	insert into cities (island_id, spot, user_id, city_id, name)
		values (p_island, p_spot, uid, p_city_id, p_name)
		on conflict do nothing;
	return found;
end $$;

-- Towns whose voyage is over stand at their new place; one with an enemy at its gates waits for him.
create or replace function public._land_moves(p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
	update cities t set island_id = to_island, spot = to_spot, to_island = null, to_spot = null, to_at = null
	where user_id = p_user and to_at <= now()
		and coalesce(held_until, '-infinity') < now() and coalesce(port_until, '-infinity') < now()
		and not exists (select 1 from pvp_attacks a where a.defender = p_user and a.island_id = t.island_id and a.spot = t.spot and a.status = 'yolda');
end $$;
revoke all on function public._land_moves(uuid) from public, anon, authenticated;

-- Sets a town on its way to live beside its alliance: true when the place is kept for it. One move
-- at a time, two weeks apart after the first, for members only, half a day to a day of voyage.
create or replace function public.move_city(p_city_id text, p_island text, p_spot text, p_seconds int) returns boolean
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
begin
	if uid is null then raise exception 'not signed in'; end if;
	perform _land_moves(uid);
	if not exists (select 1 from alliance_members where user_id = uid) then raise exception 'not in an alliance'; end if;
	if exists (select 1 from cities where user_id = uid and to_island is not null) then raise exception 'already moving'; end if;
	if (select max(moved_at) from cities where user_id = uid) > now() - interval '14 days' then raise exception 'too soon'; end if;
	if exists (select 1 from cities c join pvp_attacks a on a.island_id = c.island_id and a.spot = c.spot and a.status = 'yolda' where c.user_id = uid and c.city_id = p_city_id)
		or exists (select 1 from cities where user_id = uid and city_id = p_city_id and greatest(coalesce(held_until, '-infinity'), coalesce(port_until, '-infinity')) > now()) then
		raise exception 'under attack';
	end if;
	if not _spot_free(p_island, p_spot) then return false; end if;
	begin
		update cities set to_island = p_island, to_spot = p_spot, to_at = now() + make_interval(secs => greatest(43200, least(86400, p_seconds))), moved_at = now(), moves = moves + 1
			where user_id = uid and city_id = p_city_id;
	exception when unique_violation then return false;
	end;
	return found;
end $$;
revoke all on function public.move_city(text, text, text, int) from public, anon;
grant execute on function public.move_city(text, text, text, int) to authenticated;

-- The voyage is called off: the place is given back, and the right to move with it.
create or replace function public.stay_city(p_city_id text) returns void
language sql security definer set search_path = public as $$
	update cities set to_island = null, to_spot = null, to_at = null, moves = greatest(0, moves - 1), moved_at = null
		where user_id = auth.uid() and city_id = p_city_id and to_at > now();
$$;
revoke all on function public.stay_city(text) from public, anon;
grant execute on function public.stay_city(text) to authenticated;

-- As in 0012, and the voyages that are over come to land first.
alter function public.keep_cities(text, jsonb) rename to _keep_cities;
revoke all on function public._keep_cities(text, jsonb) from public, anon, authenticated;
create or replace function public.keep_cities(p_capital text, p_cities jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	perform _land_moves(auth.uid());
	perform _keep_cities(p_capital, p_cities);
end $$;
revoke execute on function public.keep_cities(text, jsonb) from public, anon;
grant execute on function public.keep_cities(text, jsonb) to authenticated;
