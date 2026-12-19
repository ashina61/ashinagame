-- Payitaht online: accounts, cloud saves and shared islands.
-- Run once in the Supabase SQL editor (or `supabase db push`), then run seed_world.sql.
-- Every table has row level security: a player can read the shared map but only
-- change their own rows, and only through the checks below.

create table if not exists public.profiles (
	id uuid primary key references auth.users (id) on delete cascade,
	name text not null unique check (char_length(name) between 3 and 24),
	created_at timestamptz not null default now()
);

-- Free city spots of the shared world (generated from data/world.json; AI towns excluded).
create table if not exists public.world_spots (
	island_id text not null,
	spot text not null,
	-- Order of the island in world.json: new players fill the first islands first.
	rank int not null default 0,
	primary key (island_id, spot)
);

-- Cities standing on the shared islands. One row per city.
create table if not exists public.cities (
	island_id text not null,
	spot text not null,
	user_id uuid not null references public.profiles (id) on delete cascade,
	city_id text not null,
	name text not null check (char_length(name) between 1 and 40),
	level int not null default 1 check (level between 1 and 999),
	is_capital boolean not null default false,
	updated_at timestamptz not null default now(),
	primary key (island_id, spot),
	unique (user_id, city_id),
	foreign key (island_id, spot) references public.world_spots (island_id, spot)
);
create index if not exists cities_island on public.cities (island_id);

-- The whole empire as the game saves it (GameState.to_dict()).
create table if not exists public.saves (
	user_id uuid primary key references auth.users (id) on delete cascade,
	version int not null,
	data jsonb not null,
	saved_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.world_spots enable row level security;
alter table public.cities enable row level security;
alter table public.saves enable row level security;

drop policy if exists "profiles readable" on public.profiles;
create policy "profiles readable" on public.profiles for select using (true);
drop policy if exists "world readable" on public.world_spots;
create policy "world readable" on public.world_spots for select using (true);
drop policy if exists "cities readable" on public.cities;
create policy "cities readable" on public.cities for select using (true);
drop policy if exists "own save" on public.saves;
create policy "own save" on public.saves for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
-- Cities and profiles change only through the functions below (no insert/update policies).

-- Gives a new player a name and a home spot: the island with the most players that
-- still has room, so new players meet each other instead of spreading out.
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
	left join cities c on c.island_id = w.island_id and c.spot = w.spot
	where c.user_id is null
	order by (select count(*) from cities x where x.island_id = w.island_id) desc, w.rank, w.spot
	limit 1
	for update of w skip locked;
	if not found then raise exception 'world full'; end if;
	insert into cities (island_id, spot, user_id, city_id, name, is_capital)
		values (home.island_id, home.spot, uid, 'city_1', 'Payitaht', true);
	return query select home.island_id, home.spot;
end $$;

-- Claims an empty spot for a new colony. Fails if someone else stands there.
create or replace function public.claim_spot(p_island text, p_spot text, p_city_id text, p_name text)
returns boolean
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
begin
	if uid is null then raise exception 'not signed in'; end if;
	if (select count(*) from cities where user_id = uid) >= 20 then return false; end if;
	insert into cities (island_id, spot, user_id, city_id, name)
		values (p_island, p_spot, uid, p_city_id, p_name)
		on conflict do nothing;
	return found;
end $$;

-- Updates the name and size of the caller's own cities as the map shows them.
create or replace function public.report_cities(p_cities jsonb)
returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	c jsonb;
begin
	if uid is null then raise exception 'not signed in'; end if;
	for c in select * from jsonb_array_elements(p_cities) loop
		update cities set
			name = left(coalesce(c->>'name', name), 40),
			level = least(greatest(coalesce((c->>'level')::int, level), 1), 999),
			updated_at = now()
		where user_id = uid and city_id = c->>'city_id';
	end loop;
end $$;

-- Rejects saves from the future and saves that go back in time, a cheap guard
-- against clock tricks until the economy runs on the server.
create or replace function public.check_save() returns trigger
language plpgsql as $$
begin
	if (new.data->>'saved_at')::double precision > extract(epoch from now()) + 120 then
		raise exception 'save from the future';
	end if;
	if tg_op = 'UPDATE' and (new.data->>'saved_at')::double precision + 120 < (old.data->>'saved_at')::double precision then
		raise exception 'older save';
	end if;
	new.saved_at := now();
	return new;
end $$;
drop trigger if exists saves_check on public.saves;
create trigger saves_check before insert or update on public.saves for each row execute function public.check_save();

grant execute on function public.join_world(text) to authenticated;
grant execute on function public.claim_spot(text, text, text, text) to authenticated;
grant execute on function public.report_cities(jsonb) to authenticated;
