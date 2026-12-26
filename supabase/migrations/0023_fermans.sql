-- The orders of Cihan Serdarı: six honours that help and three blows that hold back. Run after 0022.
-- The numbers are those of data/ferman.json; the game counts the effects, the server says who has what.
create table if not exists public.fort_fermans (
	id text primary key check (id in ('mimar', 'aga', 'derya', 'defter', 'molla', 'emin', 'harac', 'usta', 'yol')),
	user_id uuid not null references public.profiles (id) on delete cascade,
	lord bigint not null references public.alliances (id) on delete cascade,      -- whose Serdar gave it
	at timestamptz not null default now(),
	until timestamptz not null
);
create table if not exists public.fort_spared (
	user_id uuid primary key references public.profiles (id) on delete cascade,
	until timestamptz not null
);
alter table public.fort_fermans enable row level security;
alter table public.fort_spared enable row level security;
revoke all on public.fort_fermans, public.fort_spared from anon, authenticated;

create or replace function public._ferman_rule(p_key text) returns int
language sql immutable set search_path = public as $$
	select ('{"honour_days": 7, "blow_days": 2, "spared_days": 5, "again_hours": 24}'::jsonb->>p_key)::int
$$;
create or replace function public._ferman_blow(p_order text) returns boolean
language sql immutable set search_path = public as $$ select p_order in ('harac', 'usta', 'yol') $$;

-- The alliance whose leader is Serdar: it holds the Taht, or won the last season and the Taht has not been open yet.
create or replace function public._crowned() returns bigint
language sql stable security definer set search_path = public as $$
	select coalesce((select lord from forts where id = 'taht'),
		case when _fort_week() < 8 then (select a.id from alliances a where a.id = (select (top->0->>'id')::bigint from fort_seasons order by no desc limit 1)) end)
$$;
create or replace function public._serdar() returns uuid
language sql stable security definer set search_path = public as $$
	select user_id from alliance_members where alliance_id = _crowned() and rank = 'lider' limit 1
$$;

create or replace function public.ferman_give(p_order text, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
	f fort_fermans;
	house bigint := (select alliance_id from alliance_members where user_id = p_user);
	mine bigint;
	ends timestamptz;
begin
	perform _forts_tick();
	perform 1 from fort_season for update;           -- one order at a time
	mine := _crowned();
	if auth.uid() is null or auth.uid() is distinct from _serdar() then raise exception 'Fermanı yalnız Cihan Serdarı verir.'; end if;
	if not exists (select 1 from profiles where id = p_user) or _ferman_blow(p_order) is null then raise exception 'not allowed'; end if;
	select * into f from fort_fermans where id = p_order;
	if f.lord = mine and f.at > now() - make_interval(hours => _ferman_rule('again_hours')) then raise exception 'Bu ferman yeni verildi, biraz bekle.'; end if;
	if exists (select 1 from fort_fermans where user_id = p_user and lord = mine and until > now() and id <> p_order and _ferman_blow(id) = _ferman_blow(p_order)) then
		raise exception '%', case when _ferman_blow(p_order) then 'Bu oyuncu zaten cezalı.' else 'Bu oyuncu zaten bir rütbe taşıyor.' end;
	end if;
	if _ferman_blow(p_order) then
		if house = mine then raise exception 'Kendi ittifakından kimseyi cezalandıramazsın.'; end if;
		if _shielded(p_user) then raise exception 'newcomer protected'; end if;
		if exists (select 1 from fort_spared where user_id = p_user and until > now()) then raise exception 'Bu oyuncu yeni ceza yedi, bir süre dokunulmaz.'; end if;
	end if;
	ends := now() + make_interval(days => _ferman_rule(case when _ferman_blow(p_order) then 'blow_days' else 'honour_days' end));
	insert into fort_fermans values (p_order, p_user, mine, now(), ends)
		on conflict (id) do update set user_id = excluded.user_id, lord = excluded.lord, at = excluded.at, until = excluded.until;
	if _ferman_blow(p_order) then
		insert into fort_spared values (p_user, ends + make_interval(days => _ferman_rule('spared_days'))) on conflict (user_id) do update set until = excluded.until;
	end if;
	if house is not null then
		perform _alliance_notice(house, 'Cihan Serdarı ' || _player_name(p_user) || case when _ferman_blow(p_order) then ' için ceza fermanı kesti!' else ' adına rütbe fermanı yazdı.' end);
	end if;
end $$;

create or replace function public.ferman_take(p_order text) returns void
language plpgsql security definer set search_path = public as $$
begin
	if auth.uid() is null or auth.uid() is distinct from _serdar() then raise exception 'Fermanı yalnız Cihan Serdarı verir.'; end if;
	update fort_fermans set until = now() where id = p_order and lord = _crowned() and until > now();
end $$;

-- The orders in force (and those that still rest), and who gives them.
create or replace function public.ferman_state() returns jsonb
language plpgsql security definer set search_path = public as $$
begin
	perform _forts_tick();
	return jsonb_build_object('serdar', coalesce((select name from profiles where id = _serdar()), ''),
		'given', coalesce((select jsonb_object_agg(f.id, jsonb_build_object('to', f.user_id, 'name', p.name, 'tag', coalesce(a.tag, ''), 'of', coalesce(a.id::text, ''),
			'at', floor(extract(epoch from f.at)), 'until', floor(extract(epoch from f.until))))
			from fort_fermans f join profiles p on p.id = f.user_id left join alliance_members m on m.user_id = f.user_id left join alliances a on a.id = m.alliance_id
			where f.lord = _crowned()), '{}'::jsonb));
end $$;

-- Whom the Serdar may choose from: his own people first, then others by name.
create or replace function public.ferman_people(p_search text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
	q text := replace(replace(replace(left(trim(coalesce(p_search, '')), 24), '\', '\\'), '%', '\%'), '_', '\_');
begin
	if auth.uid() is null or auth.uid() is distinct from _serdar() then return '[]'::jsonb; end if;
	return coalesce((select jsonb_agg(x.o) from (
		select jsonb_build_object('id', p.id, 'name', p.name, 'tag', coalesce(a.tag, ''), 'of', coalesce(a.id::text, ''), 'ours', a.id is not distinct from _crowned(), 'level', 0,
			'spared', coalesce((select floor(extract(epoch from s.until)) from fort_spared s where s.user_id = p.id), 0)) o
		from profiles p left join alliance_members m on m.user_id = p.id left join alliances a on a.id = m.alliance_id
		where (q = '' or p.name ilike '%' || q || '%') and (q <> '' or a.id is not null)
		order by a.id is not distinct from _crowned() desc, m.rank = 'lider' desc nulls last, p.name limit 60) x), '[]'::jsonb);
end $$;

revoke all on function public._ferman_rule(text), public._ferman_blow(text), public._crowned(), public._serdar(), public.ferman_give(text, uuid), public.ferman_take(text),
	public.ferman_state(), public.ferman_people(text) from public, anon, authenticated;
grant execute on function public.ferman_give(text, uuid), public.ferman_take(text), public.ferman_state(), public.ferman_people(text) to authenticated;
