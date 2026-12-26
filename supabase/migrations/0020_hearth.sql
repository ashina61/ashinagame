-- The home island of an alliance, the four houses of its külliye and the common purse. The numbers are
-- those of data/yurt.json; the game shows them, the server decides.
create table if not exists public.alliance_hearths (
	alliance_id bigint primary key references public.alliances (id) on delete cascade,
	island_id text unique,
	stock jsonb not null default '{}',
	works jsonb not null default '{}',
	building text not null default '',
	started timestamptz,
	until timestamptz,
	boosts jsonb not null default '{}',          -- {"hekim": epoch until when}
	week int not null default public._game_week(),
	week_in bigint not null default 0            -- akçe that came in this week
);
create table if not exists public.alliance_purse_log (
	id bigint generated always as identity primary key,
	alliance_id bigint not null references public.alliances (id) on delete cascade,
	at timestamptz not null default now(),
	who text not null default '',
	what text not null,
	goods jsonb not null,
	way int not null check (way in (-1, 1))
);
create index if not exists alliance_purse_log_by on public.alliance_purse_log (alliance_id, id desc);
create table if not exists public.alliance_shares (       -- what the week's end left for a member, until he takes it
	user_id uuid primary key references public.profiles (id) on delete cascade,
	akce bigint not null default 0,
	aided_week int not null default -1
);
alter table public.alliance_hearths enable row level security;
alter table public.alliance_purse_log enable row level security;
alter table public.alliance_shares enable row level security;
revoke all on public.alliance_hearths, public.alliance_purse_log, public.alliance_shares from anon, authenticated;

create or replace function public._hearth_cost(p_work text, p_level int) returns jsonb
language sql immutable set search_path = public as $$
	select jsonb_object_agg(k, round(v::numeric * power(2, p_level - 1))) from jsonb_each_text(case p_work
		when 'kosk' then '{"akce": 15000, "kereste": 20000, "cini": 8000}'
		when 'medrese' then '{"akce": 15000, "mermer": 16000, "kahve": 10000}'
		when 'kisla' then '{"akce": 15000, "kereste": 16000, "guherchile": 10000}'
		when 'kervansaray' then '{"akce": 15000, "mermer": 14000, "cini": 10000}' end::jsonb) as t(k, v)
$$;

create or replace function public._hearth_levels(p_works jsonb) returns int
language sql immutable set search_path = public as $$ select coalesce(sum(v::int), 0)::int from jsonb_each_text(p_works) as t(k, v) $$;

create or replace function public._hearth_places(p_alliance bigint) returns int
language sql stable security definer set search_path = public as
	$$ select coalesce((select 3 * coalesce((works->>'kervansaray')::int, 0) from alliance_hearths where alliance_id = p_alliance), 0) $$;

create or replace function public._hearth_note(p_alliance bigint, p_who text, p_what text, p_goods jsonb, p_way int) returns void
language plpgsql security definer set search_path = public as $$
begin
	insert into alliance_purse_log (alliance_id, who, what, goods, way) values (p_alliance, p_who, p_what, p_goods, p_way);
	delete from alliance_purse_log where alliance_id = p_alliance and id <= (select id from alliance_purse_log where alliance_id = p_alliance order by id desc offset 100 limit 1);
end $$;

-- Takes a bill out of the purse, all of it or nothing.
create or replace function public._hearth_pay(p_alliance bigint, p_bill jsonb, p_what text) returns void
language plpgsql security definer set search_path = public as $$
declare
	s jsonb;
	r record;
begin
	select stock into s from alliance_hearths where alliance_id = p_alliance for update;
	for r in select key, value::text::bigint as n from jsonb_each(p_bill) loop
		if coalesce((s->>r.key)::bigint, 0) < r.n then raise exception 'purse too light'; end if;
		s := jsonb_set(s, array[r.key], to_jsonb((s->>r.key)::bigint - r.n));
	end loop;
	update alliance_hearths set stock = s where alliance_id = p_alliance;
	perform _hearth_note(p_alliance, '', p_what, p_bill, -1);
end $$;

-- What time has done: a house is finished, a week is shared out. Locks the hearth.
create or replace function public._hearth_tick(p_alliance bigint) returns alliance_hearths
language plpgsql security definer set search_path = public as $$
declare
	h alliance_hearths;
	pot bigint;
	good uuid[];
	name_ text;
begin
	insert into alliance_hearths (alliance_id) values (p_alliance) on conflict do nothing;
	select * into h from alliance_hearths where alliance_id = p_alliance for update;
	if h.building <> '' and h.until <= now() then
		name_ := case h.building when 'kosk' then 'Kaptan Köşkü' when 'medrese' then 'Ortak Medrese' when 'kisla' then 'Ortak Kışla' else 'Kervansaray' end;
		update alliance_hearths set works = jsonb_set(works, array[h.building], to_jsonb(coalesce((works->>h.building)::int, 0) + 1)), building = '', started = null, until = null
			where alliance_id = p_alliance returning * into h;
		perform _alliance_notice(p_alliance, name_ || ' yükseldi.');
	end if;
	if h.week <> _game_week() then
		pot := h.week_in / 5;
		select array_agg(distinct w.user_id) into good from alliance_task_work w
			join alliance_task_defs d on d.key = w.key join alliance_members m on m.user_id = w.user_id and m.alliance_id = p_alliance
			where w.alliance_id = p_alliance and w.week = h.week and w.amount * 4 >= d.per_member;
		if good is not null and pot >= array_length(good, 1) and coalesce((h.stock->>'akce')::bigint, 0) >= pot then
			perform _hearth_pay(p_alliance, jsonb_build_object('akce', pot), 'Haftanın payı: ' || array_length(good, 1) || ' üye');
			insert into alliance_shares (user_id, akce) select u, pot / array_length(good, 1) from unnest(good) u
				on conflict (user_id) do update set akce = alliance_shares.akce + excluded.akce;
		end if;
		update alliance_hearths set week = _game_week(), week_in = 0 where alliance_id = p_alliance returning * into h;
	end if;
	return h;
end $$;

create or replace function public._hearth_whole(p_alliance bigint, p_island text) returns boolean
language sql stable security definer set search_path = public as $$
	select count(distinct c.user_id) >= 3 and count(*) filter (where m.alliance_id is distinct from p_alliance) = 0
	from cities c left join alliance_members m on m.user_id = c.user_id where c.island_id = p_island
$$;

-- The keys of the purse: the leader and the Kethüda.
create or replace function public._hearth_keeper() returns bigint
language plpgsql stable security definer set search_path = public as $$
declare
	a bigint := my_alliance();
begin
	if a is null then raise exception 'not in an alliance'; end if;
	if not exists (select 1 from alliance_members where user_id = auth.uid() and (rank = 'lider' or office = 'kethuda')) then raise exception 'not allowed'; end if;
	return a;
end $$;

create or replace function public.hearth_declare(p_island text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider']);
	h alliance_hearths := _hearth_tick(a);
begin
	if not exists (select 1 from world_spots where island_id = p_island) then raise exception 'no such island'; end if;
	if h.island_id = p_island or exists (select 1 from alliance_hearths where island_id = p_island) then raise exception 'island is a home'; end if;
	if (select count(distinct c.user_id) from cities c join alliance_members m on m.user_id = c.user_id where m.alliance_id = a and c.island_id = p_island) < 3 then
		raise exception 'too few members there';
	end if;
	if h.island_id is not null then
		perform _hearth_pay(a, jsonb_build_object('akce', 100000 + 25000 * _hearth_levels(h.works)), 'Yurdun taşınması');
	end if;
	begin
		update alliance_hearths set island_id = p_island where alliance_id = a;
	exception when unique_violation then raise exception 'island is a home';
	end;
	perform _alliance_notice(a, case when h.island_id is null then 'İttifakımızın bir yurdu var. Boş yerleri artık yalnız bizim üyelerimizin.' else 'Yurdumuz ve külliyemiz yeni adasına taşındı.' end);
end $$;

create or replace function public.hearth_give(p_res text, p_amount bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := my_alliance();
begin
	if a is null then raise exception 'not in an alliance'; end if;
	if p_res not in ('akce', 'kereste', 'mermer', 'kahve', 'cini', 'guherchile') or p_amount is null or p_amount not between 1 and 5000000 then raise exception 'not allowed'; end if;
	perform _hearth_tick(a);
	update alliance_hearths set stock = jsonb_set(stock, array[p_res], to_jsonb(coalesce((stock->>p_res)::bigint, 0) + p_amount)),
		week_in = week_in + case when p_res = 'akce' then p_amount else 0 end where alliance_id = a;
	perform _hearth_note(a, _player_name(auth.uid()), 'bağışladı', jsonb_build_object(p_res, p_amount), 1);
end $$;

create or replace function public.hearth_begin(p_work text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _hearth_keeper();
	h alliance_hearths := _hearth_tick(a);
	to_ int := coalesce((h.works->>p_work)::int, 0) + 1;
begin
	if h.island_id is null or p_work not in ('kosk', 'medrese', 'kisla', 'kervansaray') or to_ > 5 then raise exception 'not allowed'; end if;
	if h.building <> '' then raise exception 'already building'; end if;
	perform _hearth_pay(a, _hearth_cost(p_work, to_), case p_work when 'kosk' then 'Kaptan Köşkü' when 'medrese' then 'Ortak Medrese' when 'kisla' then 'Ortak Kışla' else 'Kervansaray' end || ' ' || to_ || '. seviye');
	update alliance_hearths set building = p_work, started = now(), until = now() + make_interval(days => (array[3, 7, 14, 21, 28])[to_]) where alliance_id = a;
end $$;

create or replace function public.hearth_prepare(p_kind text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _hearth_keeper();
	h alliance_hearths := _hearth_tick(a);
begin
	if p_kind not in ('hekim', 'lagim') then raise exception 'not allowed'; end if;
	if coalesce((h.boosts->>p_kind)::numeric, 0) > extract(epoch from now()) then raise exception 'already prepared'; end if;
	perform _hearth_pay(a, case p_kind when 'hekim' then '{"akce": 12000, "kahve": 6000}' else '{"akce": 12000, "guherchile": 6000}' end::jsonb, case p_kind when 'hekim' then 'Hekim çadırı' else 'Lağımcı ocağı' end);
	update alliance_hearths set boosts = jsonb_set(boosts, array[p_kind], to_jsonb(floor(extract(epoch from now())) + 86400)) where alliance_id = a;
	perform _alliance_notice(a, case p_kind when 'hekim' then 'Hekim çadırı' else 'Lağımcı ocağı' end || ' kuruldu: bir gün boyunca bütün üyelerin ordusuna.');
end $$;

-- A sacked member is sent goods to mend his town, once a week.
create or replace function public.hearth_aid() returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := my_alliance();
begin
	if a is null then raise exception 'not in an alliance'; end if;
	perform _hearth_tick(a);
	insert into alliance_shares (user_id) values (auth.uid()) on conflict do nothing;
	update alliance_shares set aided_week = _game_week() where user_id = auth.uid() and aided_week <> _game_week();
	if not found then raise exception 'already aided'; end if;
	perform _hearth_pay(a, '{"kereste": 3000, "mermer": 2000}', 'Onarım yardımı: ' || _player_name(auth.uid()));
end $$;

-- The hearth of the caller's alliance in the shape the game keeps it.
create or replace function public.hearth_state() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	a bigint := my_alliance();
	h alliance_hearths;
begin
	if a is null then return '{}'; end if;
	h := _hearth_tick(a);
	return jsonb_build_object('island', coalesce(h.island_id, ''), 'stock', h.stock, 'works', h.works, 'boosts', h.boosts, 'week', h.week_in, 'week_no', h.week,
		'now', case when h.building = '' then '{}'::jsonb else jsonb_build_object('id', h.building, 'start', floor(extract(epoch from h.started)), 'until', floor(extract(epoch from h.until))) end,
		'whole', h.island_id is not null and _hearth_whole(a, h.island_id),
		'share', coalesce((select akce from alliance_shares where user_id = auth.uid()), 0),
		'log', coalesce((select jsonb_agg(jsonb_build_object('at', floor(extract(epoch from l.at)), 'who', l.who, 'what', l.what, 'goods', l.goods, 'way', l.way) order by l.id desc)
			from (select * from alliance_purse_log where alliance_id = a order by id desc limit 40) l), '[]'::jsonb));
end $$;

-- The member takes his part of the week.
create or replace function public.hearth_take() returns bigint
language sql security definer set search_path = public as $$
	with old as (select user_id, akce from alliance_shares where user_id = auth.uid() for update),
	done as (update alliance_shares s set akce = 0 from old where s.user_id = old.user_id returning old.akce)
	select coalesce((select akce from done), 0)
$$;

-- Every yurt of the sea, for the maps.
create or replace function public.hearth_all() returns jsonb
language sql stable security definer set search_path = public as $$
	select coalesce(jsonb_object_agg(h.island_id, jsonb_build_object('id', a.id::text, 'tag', a.tag, 'name', a.name, 'flag', a.flag, 'emblem', a.emblem,
		'works', h.works, 'whole', _hearth_whole(a.id, h.island_id))), '{}'::jsonb)
	from alliance_hearths h join alliances a on a.id = h.alliance_id where h.island_id is not null
$$;

-- As in 0019, and the free places of a yurt are for its own people.
create or replace function public._spot_free(p_island text, p_spot text) returns boolean
language sql stable security definer set search_path = public as $$
	select exists (select 1 from world_spots w where w.island_id = p_island and w.spot = p_spot)
		and not exists (select 1 from cities c where (c.island_id = p_island and c.spot = p_spot) or (c.to_island = p_island and c.to_spot = p_spot))
		and not exists (select 1 from alliance_hearths h where h.island_id = p_island and h.alliance_id is distinct from my_alliance());
$$;

-- As in 0005, with the places of the Kervansaray of the külliye.
create or replace function public.alliance_limits() returns jsonb
language sql stable security definer set search_path = '' as $$
 select coalesce(jsonb_object_agg(id::text,cap),'{}'::jsonb) || jsonb_build_object('available',
  coalesce((select greatest(0, b.points-1-m.pledged) from public.alliance_members m
  join public.diplomacy_budget b using(user_id) where m.user_id=auth.uid()),0))
 from (select a.id, least(50,greatest(count(m.user_id),3+coalesce(sum(m.pledged),0)+public._hearth_places(a.id))) cap
 from public.alliances a left join public.alliance_members m on m.alliance_id=a.id group by a.id) q
$$;
create or replace function public._alliance_add(p_alliance bigint, p_user uuid, p_rank text) returns void
language plpgsql security definer set search_path = '' as $$
begin
 perform 1 from public.alliances where id=p_alliance for update;
 if (select count(*) >= least(50,3+coalesce(sum(pledged),0)+public._hearth_places(p_alliance)) from public.alliance_members where alliance_id=p_alliance) then
  raise exception 'alliance full';
 end if;
 insert into public.alliance_members(user_id, alliance_id, rank) values(p_user,p_alliance,p_rank);
 delete from public.alliance_applications where user_id=p_user;
 perform public._alliance_notice(p_alliance,public._player_name(p_user) || ' ittifaka katıldı.');
end $$;

revoke all on function public._hearth_cost(text, int), public._hearth_levels(jsonb), public._hearth_places(bigint), public._hearth_note(bigint, text, text, jsonb, int),
	public._hearth_pay(bigint, jsonb, text), public._hearth_tick(bigint), public._hearth_whole(bigint, text), public._hearth_keeper(),
	public.hearth_declare(text), public.hearth_give(text, bigint), public.hearth_begin(text), public.hearth_prepare(text), public.hearth_aid(), public.hearth_state(),
	public.hearth_take(), public.hearth_all(), public._alliance_add(bigint, uuid, text) from public, anon, authenticated;
grant execute on function public.hearth_declare(text), public.hearth_give(text, bigint), public.hearth_begin(text), public.hearth_prepare(text), public.hearth_aid(),
	public.hearth_state(), public.hearth_take(), public.hearth_all() to authenticated;
