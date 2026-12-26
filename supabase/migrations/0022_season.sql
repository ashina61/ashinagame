-- The season of the strongholds: twelve weeks of glory, the Taht decides, and then everything stands
-- free again. Run after 0021. The numbers are those of data/hisar.json "season".
alter table public.fort_season add column if not exists number int not null default 1;
create table if not exists public.fort_fame (
	alliance_id bigint primary key references public.alliances (id) on delete cascade,
	fame int not null default 0
);
create table if not exists public.fort_seasons (
	no int primary key,
	at timestamptz not null default now(),
	taht boolean not null,                 -- was the Taht held, or did glory decide
	lord uuid references public.profiles (id) on delete set null,
	top jsonb not null                     -- [{id, tag, name, flag, emblem, fame}], the first three
);
-- Who was in which place, so that everybody can be told.
create table if not exists public.fort_season_men (
	no int not null references public.fort_seasons (no) on delete cascade,
	user_id uuid not null references public.profiles (id) on delete cascade,
	place int not null,
	led boolean not null default false,
	primary key (user_id, no)
);
alter table public.fort_fame enable row level security;
alter table public.fort_seasons enable row level security;
alter table public.fort_season_men enable row level security;
revoke all on public.fort_fame, public.fort_seasons, public.fort_season_men from anon, authenticated;

create or replace function public._fort_fame_of(p_kind text, p_key text) returns int
language sql immutable set search_path = public as $$
	select ((case p_kind
		when 'karakol' then '{"night": 1, "take": 5}'
		when 'hisar' then '{"night": 4, "take": 20}'
		else '{"night": 15, "take": 80}' end::jsonb)->>p_key)::int
$$;

create or replace function public._fort_glory(p_alliance bigint, p_n int) returns void
language sql security definer set search_path = public as $$
	insert into fort_fame values (p_alliance, p_n) on conflict (alliance_id) do update set fame = fort_fame.fame + excluded.fame
$$;

-- The alliances in their order: who holds the Taht first, then by glory.
create or replace function public._fort_table() returns table (alliance_id bigint, fame int, place int)
language sql stable security definer set search_path = public as $$
	select f.alliance_id, f.fame, (row_number() over (order by (f.alliance_id = (select lord from forts where id = 'taht')) desc nulls last, f.fame desc, f.alliance_id))::int
	from fort_fame f where f.fame > 0
$$;

-- What the nights have done, up to that day and week: glory, chests to the purses, walls mended, the week's keep.
create or replace function public._forts_settle(p_day int, p_week int) returns void
language plpgsql security definer set search_path = public as $$
declare
	f forts;
	r record;
	bill bigint;
begin
	for f in select * from forts where settled < p_day or week < p_week order by id for update loop
		if f.hits <> '{}' then f.last := f.hits; f.hits := '{}'; end if;
		if f.lord is not null then
			perform _hearth_tick(f.lord);
			if f.settled < p_day then perform _fort_glory(f.lord, _fort_fame_of(f.kind, 'night') * (p_day - f.settled)); end if;
			if f.chest <> '{}' then
				for r in select key, value::text::bigint as n from jsonb_each(f.chest) loop
					update alliance_hearths set stock = jsonb_set(stock, array[r.key], to_jsonb(coalesce((stock->>r.key)::bigint, 0) + r.n)) where alliance_id = f.lord;
				end loop;
				perform _hearth_note(f.lord, '', _fort_name(f.id) || ' vergisi', f.chest, 1);
				f.chest := '{}';
			end if;
			if f.week < p_week then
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
		f.str := least(greatest(0.25, 1 - 0.25 * f.worn, f.str), f.str + 0.07 * greatest(0, p_day - f.settled));
		update forts set hits = f.hits, last = f.last, chest = f.chest, worn = f.worn, str = f.str, settled = greatest(settled, p_day), week = greatest(week, p_week) where id = f.id;
	end loop;
end $$;

-- Twelve weeks are over: the first is written down, prizes and ornament are given, every stronghold is free.
create or replace function public._fort_season_end(p_no int) returns void
language plpgsql security definer set search_path = public as $$
declare
	r record;
	won bigint := (select alliance_id from _fort_table() where place = 1);
	prize int;
begin
	if won is not null then
		insert into fort_seasons (no, taht, lord, top) values (p_no, exists (select 1 from forts where id = 'taht' and lord is not null),
			(select user_id from alliance_members where alliance_id = won and rank = 'lider' limit 1),
			(select jsonb_agg(jsonb_build_object('id', a.id::text, 'tag', a.tag, 'name', a.name, 'flag', a.flag, 'emblem', a.emblem, 'fame', t.fame) order by t.place)
				from _fort_table() t join alliances a on a.id = t.alliance_id where t.place <= 3))
			on conflict do nothing;
		insert into fort_season_men (no, user_id, place, led)
			select p_no, m.user_id, t.place, t.place = 1 and m.rank = 'lider' from _fort_table() t join alliance_members m on m.alliance_id = t.alliance_id
			on conflict do nothing;
		for r in select * from _fort_table() where place <= 3 loop
			prize := (array[120000, 60000, 30000])[r.place];
			perform _hearth_tick(r.alliance_id);
			update alliance_hearths set stock = jsonb_set(stock, '{akce}', to_jsonb(coalesce((stock->>'akce')::bigint, 0) + prize)) where alliance_id = r.alliance_id;
			perform _hearth_note(r.alliance_id, '', p_no || '. sezon ödülü', jsonb_build_object('akce', prize), 1);
			perform _alliance_notice(r.alliance_id, case when r.place = 1 then p_no || '. sezonu kazandık! Liderimiz artık Cihan Serdarı.' else p_no || '. sezonu ' || r.place || '. bitirdik. Ödül kasamızda.' end);
		end loop;
		-- The ornament no Tuğra buys.
		insert into wallets (user_id) select user_id from alliance_members where alliance_id = won on conflict do nothing;
		update wallets set ornaments = ornaments || '["serdar"]'::jsonb
			where user_id in (select user_id from alliance_members where alliance_id = won) and not ornaments ? 'serdar';
		delete from fort_seasons where no <= p_no - 12;
	end if;
	delete from fort_fame;
	delete from fort_goals;
	update fort_men set home = true;
	update forts set lord = null, since = null, str = 1, safe = null, worn = 0, hits = '{}', last = '{}', toll = 5, friends = '[]', shut = '[]', chest = '{}';
end $$;

create or replace function public._forts_tick() returns void
language plpgsql security definer set search_path = public as $$
declare
	s fort_season;
	turn int;
begin
	select * into s from fort_season;
	if s.week0 + 12 * s.number <= _game_week() then
		select * into s from fort_season for update;       -- somebody else may have just done it
		while s.week0 + 12 * s.number <= _game_week() loop
			turn := s.week0 + 12 * s.number;                -- the week the new season begins with
			perform _forts_settle(turn * 7 + 4, turn - 1);
			perform _fort_season_end(s.number);
			update forts set week = turn;                    -- nobody pays for what he has lost
			s.number := s.number + 1;
			update fort_season set number = s.number;
		end loop;
	end if;
	perform _forts_settle(_fort_day(), _game_week());
end $$;

create or replace function public._fort_take(p_fort text, p_alliance bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	was bigint := (select lord from forts where id = p_fort);
begin
	update fort_men set home = true where fort = p_fort;
	update forts set lord = p_alliance, since = now(), str = 0.5, safe = now() + interval '3 days', worn = 0, last = hits, hits = '{}', toll = 5, friends = '[]', shut = '[]' where id = p_fort;
	delete from fort_goals where fort = p_fort;
	perform _fort_glory(p_alliance, _fort_fame_of((select kind from forts where id = p_fort), 'take'));
	if was is not null then perform _alliance_notice(was, _fort_name(p_fort) || ' elimizden çıktı!'); end if;
	perform _alliance_notice(p_alliance, _fort_name(p_fort) || ' alındı: burcunda sancağımız dalgalanıyor!');
end $$;

-- The season for its page; fort_state is asked for with it.
create or replace function public.fort_season_state() returns jsonb
language plpgsql security definer set search_path = public as $$
begin
	perform _forts_tick();
	return jsonb_build_object('no', (select number from fort_season),
		'fame', coalesce((select jsonb_object_agg(alliance_id::text, fame) from fort_fame where fame > 0), '{}'::jsonb),
		'past', coalesce((select jsonb_agg(jsonb_build_object('no', s.no, 'at', floor(extract(epoch from s.at)), 'taht', s.taht, 'top', s.top,
			'lord', coalesce((select name from profiles where id = s.lord), s.top->0->>'name'), 'place', coalesce(m.place, 0), 'led', coalesce(m.led, false)) order by s.no desc)
			from fort_seasons s left join fort_season_men m on m.no = s.no and m.user_id = auth.uid()), '[]'::jsonb));
end $$;

revoke all on function public._fort_fame_of(text, text), public._fort_glory(bigint, int), public._fort_table(), public._forts_settle(int, int), public._fort_season_end(int),
	public._forts_tick(), public._fort_take(text, bigint), public.fort_season_state() from public, anon, authenticated;
grant execute on function public.fort_season_state() to authenticated;
