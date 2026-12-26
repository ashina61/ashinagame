-- The strongholds of the sea: sixteen karakols, eight Büyük Hisars and the Taht. Who holds them, how
-- whole they are, who stands in them, their tolls and their keep. The numbers are those of
-- data/hisar.json; the game shows them, the server decides.
create table if not exists public.fort_season (
	one boolean primary key default true check (one),
	week0 int not null default public._game_week(),
	drill_from timestamptz,          -- for trials: war for every stronghold between these
	drill_until timestamptz
);
insert into public.fort_season default values on conflict do nothing;
create or replace function public._fort_day() returns int
language sql stable set search_path = public as $$ select floor((extract(epoch from now()) + 3 * 3600) / 86400)::int $$;
create table if not exists public.forts (
	id text primary key,
	kind text not null check (kind in ('karakol', 'hisar', 'taht')),
	lord bigint references public.alliances (id) on delete set null,
	since timestamptz,
	str numeric not null default 1,
	safe timestamptz,
	worn int not null default 0,
	hits jsonb not null default '{}',      -- {alliance: points} of this evening
	last jsonb not null default '{}',
	toll int not null default 5,
	friends jsonb not null default '[]',
	shut jsonb not null default '[]',
	chest jsonb not null default '{}',
	settled int not null default public._fort_day(),
	week int not null default public._game_week()
);
insert into public.forts (id, kind)
	select 'karakol_' || n, 'karakol' from generate_series(1, 16) n union all select 'hisar_' || n, 'hisar' from generate_series(1, 8) n union all select 'taht', 'taht'
	on conflict do nothing;
create table if not exists public.fort_men (
	fort text not null references public.forts (id) on delete cascade,
	user_id uuid not null references public.profiles (id) on delete cascade,
	city text not null,
	units jsonb not null,
	home boolean not null default false,   -- the place fell: they wait to be fetched
	primary key (fort, user_id, city)
);
create table if not exists public.fort_goals (
	alliance_id bigint not null references public.alliances (id) on delete cascade,
	kind text not null,
	fort text not null references public.forts (id) on delete cascade,
	primary key (alliance_id, kind)
);
create table if not exists public.fort_akins (
	user_id uuid not null references public.profiles (id) on delete cascade,
	fort text not null,
	points int not null,
	at timestamptz not null default now()
);
create index if not exists fort_akins_by on public.fort_akins (user_id, at desc);
alter table public.fort_season enable row level security;
alter table public.forts enable row level security;
alter table public.fort_men enable row level security;
alter table public.fort_goals enable row level security;
alter table public.fort_akins enable row level security;
revoke all on public.fort_season, public.forts, public.fort_men, public.fort_goals, public.fort_akins from anon, authenticated;

create or replace function public._fort_rule(p_kind text, p_key text) returns numeric
language sql immutable set search_path = public as $$
	select ((case p_kind
		when 'karakol' then '{"most": 2, "week": 2, "day": 2, "strength": 400, "upkeep": 4000}'
		when 'hisar' then '{"most": 1, "week": 4, "day": 5, "strength": 1200, "upkeep": 15000}'
		else '{"most": 1, "week": 8, "day": 6, "strength": 2400, "upkeep": 40000}' end::jsonb)->>p_key)::numeric
$$;

-- 1..12: the week of the season.
create or replace function public._fort_week() returns int
language sql stable security definer set search_path = public as $$ select mod(mod(_game_week() - week0, 12) + 12, 12) + 1 from fort_season $$;

-- Is it the evening of that kind? Armies that nobody led are told a little after the end.
create or replace function public._fort_open(p_kind text) returns boolean
language sql stable security definer set search_path = public as $$
	select coalesce(now() between s.drill_from and s.drill_until + interval '20 minutes', false)
		or (floor(x.into_ / 86400) = _fort_rule(p_kind, 'day') and mod(x.into_, 86400) between 18 * 3600 and 23 * 3600 + 1200
			and (case when p_kind = 'taht' then _fort_week() in (8, 12) else _fort_week() >= _fort_rule(p_kind, 'week') end))
	from fort_season s, (select extract(epoch from now()) + 3 * 3600 - 4 * 86400 - _game_week()::numeric * 604800 as into_) x
$$;

create or replace function public._fort_name(p_fort text) returns text
language sql immutable set search_path = public as $$
	select case when p_fort = 'taht' then 'Taht Adası' when p_fort like 'hisar%' then split_part(p_fort, '_', 2) || '. Büyük Hisar' else split_part(p_fort, '_', 2) || '. Karakol' end
$$;

create or replace function public._fort_held(p_alliance bigint, p_kind text) returns int
language sql stable security definer set search_path = public as $$ select count(*)::int from forts where lord = p_alliance and (p_kind = '' or kind = p_kind) $$;

-- What the nights have done: chests go to the purses, walls are mended, the week's keep is paid.
create or replace function public._forts_tick() returns void
language plpgsql security definer set search_path = public as $$
declare
	f forts;
	r record;
	bill bigint;
begin
	for f in select * from forts where settled < _fort_day() or week < _game_week() order by id for update loop
		if f.hits <> '{}' then f.last := f.hits; f.hits := '{}'; end if;
		if f.lord is not null then
			perform _hearth_tick(f.lord);
			if f.chest <> '{}' then
				for r in select key, value::text::bigint as n from jsonb_each(f.chest) loop
					update alliance_hearths set stock = jsonb_set(stock, array[r.key], to_jsonb(coalesce((stock->>r.key)::bigint, 0) + r.n)) where alliance_id = f.lord;
				end loop;
				perform _hearth_note(f.lord, '', _fort_name(f.id) || ' vergisi', f.chest, 1);
				f.chest := '{}';
			end if;
			if f.week < _game_week() then
				bill := round(_fort_rule(f.kind, 'upkeep') * (1 + 0.5 * (_fort_held(f.lord, '') - 1)));
				begin
					perform _hearth_pay(f.lord, jsonb_build_object('akce', bill), _fort_name(f.id) || ' bakımı');
					f.worn := greatest(0, f.worn - 1);
				exception when raise_exception then
					f.worn := least(3, f.worn + 1);
					f.str := least(f.str, greatest(0.25, 1 - 0.25 * f.worn));
					perform _alliance_notice(f.lord, _fort_name(f.id) || ' bakımı ödenemedi: surları dökülüyor, faydası yarıya indi.');
				end;
			end if;
		end if;
		f.str := least(greatest(0.25, 1 - 0.25 * f.worn, f.str), f.str + 0.07 * greatest(0, _fort_day() - f.settled));
		update forts set hits = f.hits, last = f.last, chest = f.chest, worn = f.worn, str = f.str, settled = _fort_day(), week = _game_week() where id = f.id;
	end loop;
end $$;

create or replace function public._fort_take(p_fort text, p_alliance bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	was bigint := (select lord from forts where id = p_fort);
begin
	update fort_men set home = true where fort = p_fort;
	update forts set lord = p_alliance, since = now(), str = 0.5, safe = now() + interval '3 days', worn = 0, last = hits, hits = '{}', toll = 5, friends = '[]', shut = '[]' where id = p_fort;
	delete from fort_goals where fort = p_fort;
	if was is not null then perform _alliance_notice(was, _fort_name(p_fort) || ' elimizden çıktı!'); end if;
	perform _alliance_notice(p_alliance, _fort_name(p_fort) || ' alındı: burcunda sancağımız dalgalanıyor!');
end $$;

-- Why an alliance may not have it now, or ''.
create or replace function public._fort_closed(f forts, p_alliance bigint) returns text
language sql stable security definer set search_path = public as $$
	select case when f.id is null then 'no such fort' when f.lord = p_alliance then 'fort is ours'
		when f.kind = 'taht' and _fort_held(p_alliance, 'hisar') = 0 then 'needs a hisar'
		when _fort_held(p_alliance, f.kind) >= _fort_rule(f.kind, 'most') then 'too many forts'
		when f.safe > now() then 'fort is safe' else '' end
$$;

-- An akın on it is over. What a phone tells is held to what one akın can break, and to how many a
-- governor can lead in an evening.
create or replace function public.fort_raid(p_fort text, p_points int) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := my_alliance();
	f forts;
	best bigint;
	why text;
begin
	if a is null then raise exception 'not in an alliance'; end if;
	perform _forts_tick();
	perform 1 from forts order by id for update;      -- one at a time: who falls to whom depends on all of them
	select * into f from forts where id = p_fort;
	why := _fort_closed(f, a);
	if why <> '' then raise exception '%', why; end if;
	if not _fort_open(f.kind) then raise exception 'not the war hour'; end if;
	if p_points is null or p_points not between 0 and 200 then raise exception 'not allowed'; end if;
	if exists (select 1 from fort_akins where user_id = auth.uid() and at > now() - interval '8 minutes')
		or (select count(*) from fort_akins where user_id = auth.uid() and at > now() - interval '12 hours') >= 8 then raise exception 'already raided'; end if;
	insert into fort_akins (user_id, fort, points) values (auth.uid(), p_fort, p_points);
	if p_points = 0 then return; end if;
	update fort_men m set units = (select jsonb_object_agg(k, floor(v::numeric * (1 - 0.0003 * p_points))) from jsonb_each_text(m.units) t(k, v)) where fort = p_fort and not home;
	update forts set str = str - p_points / _fort_rule(kind, 'strength'), hits = jsonb_set(hits, array[a::text], to_jsonb(coalesce((hits->>a::text)::int, 0) + p_points)) where id = p_fort returning * into f;
	if f.str > 0 then return; end if;
	select x.id into best from (select key::bigint as id, value::text::int as n from jsonb_each(f.hits)) x join alliances l on l.id = x.id
		where _fort_held(x.id, f.kind) < _fort_rule(f.kind, 'most') and (f.kind <> 'taht' or _fort_held(x.id, 'hisar') > 0) order by x.n desc, x.id limit 1;
	if best is null then update forts set str = 0.05 where id = p_fort; else perform _fort_take(p_fort, best); end if;
end $$;

create or replace function public.fort_guard(p_fort text, p_city text, p_units jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := my_alliance();
	r record;
	sum_ bigint := 0;
	old jsonb;
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	if jsonb_typeof(p_units) is distinct from 'object' or length(p_city) not between 1 and 40 then raise exception 'not allowed'; end if;
	for r in select key, value from jsonb_each(p_units) loop
		if r.key !~ '^[a-z_]{2,20}$' or jsonb_typeof(r.value) <> 'number' or r.value::text::numeric not between 0 and 20000 then raise exception 'not allowed'; end if;
		sum_ := sum_ + r.value::text::numeric::bigint;
	end loop;
	if sum_ not between 1 and 40000 or not exists (select 1 from forts where id = p_fort) then raise exception 'not allowed'; end if;
	select units into old from fort_men where fort = p_fort and user_id = auth.uid() and city = p_city for update;
	select jsonb_object_agg(k, n) into p_units from (select k, sum(v::numeric)::bigint as n from (select * from jsonb_each_text(p_units) union all select * from jsonb_each_text(coalesce(old, '{}'))) t(k, v) group by k) x;
	-- Came too late: they are sent home again.
	insert into fort_men (fort, user_id, city, units, home) values (p_fort, auth.uid(), p_city, p_units, coalesce((select lord from forts where id = p_fort), -1) is distinct from a)
		on conflict (fort, user_id, city) do update set units = excluded.units, home = excluded.home;
end $$;

-- The caller's men leave it: {city: {unit: count}}.
create or replace function public.fort_recall(p_fort text) returns jsonb
language sql security definer set search_path = public as $$
	with gone as (delete from fort_men where fort = p_fort and user_id = auth.uid() returning city, units)
	select coalesce(jsonb_object_agg(city, units), '{}'::jsonb) from gone
$$;

create or replace function public.fort_goal(p_fort text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _hearth_keeper();
	f forts;
	why text;
begin
	select * into f from forts where id = p_fort;
	why := _fort_closed(f, a);
	if why <> '' then raise exception '%', why; end if;
	insert into fort_goals values (a, f.kind, p_fort) on conflict (alliance_id, kind) do update set fort = excluded.fort;
	perform _alliance_notice(a, 'Yeni hedefimiz: ' || _fort_name(p_fort) || '. Savaş akşamında orada buluşuyoruz.');
end $$;

-- A ship has paid at a strait.
create or replace function public.fort_pay(p_fort text, p_goods jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
	r record;
	f public.forts%rowtype;
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	perform _forts_tick();
	select * into f from forts where id = p_fort and kind = 'hisar' for update;
	if f.lord is null or f.lord = my_alliance() or jsonb_typeof(p_goods) is distinct from 'object' then raise exception 'not allowed'; end if;
	for r in select key, value from jsonb_each(p_goods) loop
		if r.key not in ('akce', 'kereste', 'mermer', 'kahve', 'cini', 'guherchile') or jsonb_typeof(r.value) <> 'number' or r.value::text::numeric not between 0 and 100000 then raise exception 'not allowed'; end if;
		f.chest := jsonb_set(f.chest, array[r.key], to_jsonb(coalesce((f.chest->>r.key)::bigint, 0) + r.value::text::numeric::bigint));
	end loop;
	update forts set chest = f.chest where id = p_fort;
end $$;

create or replace function public.fort_orders(p_fort text, p_toll int, p_friends jsonb, p_shut jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider']);
begin
	if p_toll is null or p_toll not between 0 and 10 or jsonb_typeof(p_friends) is distinct from 'array' or jsonb_typeof(p_shut) is distinct from 'array'
		or exists (select 1 from jsonb_array_elements(p_friends || p_shut) x where jsonb_typeof(x) <> 'string' or not exists (select 1 from alliances where id::text = x #>> '{}' and id <> a)) then
		raise exception 'not allowed';
	end if;
	update forts set toll = p_toll, friends = p_friends, shut = (select coalesce(jsonb_agg(x), '[]') from jsonb_array_elements(p_shut) x where not p_friends @> x)
		where id = p_fort and lord = a and kind = 'hisar';
	if not found then raise exception 'not allowed'; end if;
end $$;

-- All of it for the maps and the pages, in the shape the game keeps. A chest is shown to its owners only.
create or replace function public.fort_state() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	a bigint := my_alliance();
	u uuid := auth.uid();
begin
	perform _forts_tick();
	return jsonb_build_object('season0', (select week0 from fort_season),
		'drill', (select case when drill_until > now() then jsonb_build_object('open', floor(extract(epoch from drill_from)), 'close', floor(extract(epoch from drill_until))) else '{}'::jsonb end from fort_season),
		'goals', coalesce((select jsonb_object_agg(kind, fort) from fort_goals where alliance_id = a), '{}'::jsonb),
		'home', coalesce((select jsonb_agg(distinct m.fort) from fort_men m join forts f on f.id = m.fort where m.user_id = u and (m.home or f.lord is distinct from a)), '[]'::jsonb),
		'forts', (select jsonb_object_agg(f.id, jsonb_build_object('by', coalesce(f.lord::text, ''), 'since', coalesce(floor(extract(epoch from f.since)), 0), 'str', f.str,
			'safe', coalesce(floor(extract(epoch from f.safe)), 0), 'worn', f.worn, 'hits', f.hits, 'last', f.last, 'toll', f.toll, 'friends', f.friends, 'shut', f.shut,
			'chest', case when f.lord = a then f.chest else '{}'::jsonb end,
			'men', coalesce((select jsonb_object_agg(m.city, m.units) from fort_men m where m.fort = f.id and m.user_id = u and not m.home), '{}'::jsonb),
			'mates', coalesce((select sum(v::numeric)::bigint from fort_men m, jsonb_each_text(m.units) t(k, v) where m.fort = f.id and m.user_id is distinct from u and not m.home), 0))) from forts f));
end $$;

revoke all on function public._fort_day(), public._fort_rule(text, text), public._fort_week(), public._fort_open(text), public._fort_name(text), public._fort_held(bigint, text), public._forts_tick(),
	public._fort_take(text, bigint), public._fort_closed(public.forts, bigint), public.fort_raid(text, int), public.fort_guard(text, text, jsonb), public.fort_recall(text), public.fort_goal(text),
	public.fort_pay(text, jsonb), public.fort_orders(text, int, jsonb, jsonb), public.fort_state() from public, anon, authenticated;
grant execute on function public.fort_raid(text, int), public.fort_guard(text, text, jsonb), public.fort_recall(text), public.fort_goal(text), public.fort_pay(text, jsonb),
	public.fort_orders(text, int, jsonb, jsonb), public.fort_state() to authenticated;
