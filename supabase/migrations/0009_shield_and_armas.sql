-- More armas and colours to choose from.
alter table public.profiles drop constraint if exists profiles_flag_check;
alter table public.profiles add constraint profiles_flag_check check (flag between 0 and 11);
alter table public.profiles drop constraint if exists profiles_emblem_check;
alter table public.profiles add constraint profiles_emblem_check check (emblem in (
	'hilal', 'yildiz', 'lale', 'nar', 'selvi', 'gemi', 'kule', 'pala', 'kalkan', 'kartal',
	'capa', 'gunes', 'yay', 'tug', 'karanfil', 'anahtar', 'kandil', 'migfer', 'top', 'teber', 'kilic', 'zeytin', 'ruzgar', 'kopru', 'kavuk', 'kitap', 'kurt', 'aslan'));

-- The Sultan's protection, as in the client (GameState.shielded): one city, a Divan
-- below 5, and never yet an attack on another player.
create or replace function public._shielded(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
	select (select count(*) = 1 and max(level) < 5 from cities where user_id = p_user)
		and not exists (select 1 from pvp_attacks where attacker = p_user);
$$;
revoke all on function public._shielded(uuid) from public, anon, authenticated;

-- As in 0004, with the protection above in place of the first three days.
create or replace function public.pvp_attack(p_from text, p_island text, p_spot text, p_kind text, p_army jsonb, p_seconds int)
returns bigint
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('pvp');
	target cities;
	new_id bigint;
begin
	if not exists (select 1 from cities where user_id = uid and island_id = p_from) then raise exception 'not your island'; end if;
	select * into target from cities where island_id = p_island and spot = p_spot;
	if not found then raise exception 'no such city'; end if;
	if target.user_id = uid then raise exception 'not yourself'; end if;
	if _shielded(target.user_id) then
		raise exception 'newcomer protected';
	end if;
	if my_alliance() is not null and my_alliance() = (select alliance_id from alliance_members where user_id = target.user_id) then
		raise exception 'same alliance';
	end if;
	if exists (select 1 from alliance_pacts p where p.status = 'yururlukte' and p.kind in ('dostluk', 'saldirmazlik')
		and ((p.a = my_alliance() and p.b = (select alliance_id from alliance_members where user_id = target.user_id))
		  or (p.b = my_alliance() and p.a = (select alliance_id from alliance_members where user_id = target.user_id)))) then
		raise exception 'pact protects';
	end if;
	if jsonb_typeof(p_army) <> 'object' or p_army = '{}'::jsonb then raise exception 'empty army'; end if;
	if (select count(*) from pvp_attacks where attacker = uid and status = 'yolda') >= 10 then raise exception 'too many attacks'; end if;
	insert into pvp_attacks (attacker, defender, from_island, island_id, spot, kind, army, arrive_at)
		values (uid, target.user_id, p_from, p_island, p_spot, p_kind, p_army,
			now() + make_interval(secs => least(greatest(p_seconds, 60), 86400)))
		returning id into new_id;
	return new_id;
end $$;

-- A picture of his own on the sancak, for holders of the Hünkâr Beratı. Others see it
-- only after a keeper of the game set status = 'onayli' in this table.
insert into public.features (id, note) values ('own_arma', 'Berat sahibinin kendi sancak resmi') on conflict (id) do nothing;
create table if not exists public.own_armas (
	user_id uuid primary key references public.profiles (id) on delete cascade,
	picture text not null check (length(picture) between 100 and 80000 and picture ~ '^iVBORw0KGgo[A-Za-z0-9+/=]+$'),
	status text not null default 'bekliyor' check (status in ('bekliyor', 'onayli', 'red')),
	sent_at timestamptz not null default now()
);
alter table public.own_armas enable row level security;
drop policy if exists own_armas_mine on public.own_armas;
create policy own_armas_mine on public.own_armas for select to authenticated using (user_id = auth.uid());

-- An empty picture takes it down. A new one waits for approval again.
create or replace function public.set_own_arma(p_picture text) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('own_arma');
begin
	if coalesce(p_picture, '') = '' then
		delete from own_armas where user_id = uid;
		return;
	end if;
	if not exists (select 1 from wallets where user_id = uid and berat_until > now()) then raise exception 'berat needed'; end if;
	insert into own_armas (user_id, picture) values (uid, p_picture)
	on conflict (user_id) do update set picture = excluded.picture, sent_at = now(),
		status = case when own_armas.picture = excluded.picture then own_armas.status else 'bekliyor' end;
end $$;

create or replace function public.own_armas(p_names text[]) returns table (name text, picture text)
language sql stable security definer set search_path = public as $$
	select p.name, a.picture from own_armas a
	join profiles p on p.id = a.user_id join wallets w on w.user_id = a.user_id
	where p.name = any (p_names[1:60]) and a.status = 'onayli' and w.berat_until > now()
		and exists (select 1 from features f where f.id = 'own_arma' and f.enabled);
$$;
revoke all on function public.set_own_arma(text) from public, anon;
revoke all on function public.own_armas(text[]) from public, anon;
grant execute on function public.set_own_arma(text) to authenticated;
grant execute on function public.own_armas(text[]) to authenticated;
