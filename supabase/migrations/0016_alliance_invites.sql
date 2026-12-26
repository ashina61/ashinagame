-- Posts of an alliance, its invitations, where every member lives, and which alliance the towns of an island belong to.
-- One holder per post; the holder is an officer and may do the post's own work.
alter table public.alliance_members add column if not exists office text not null default '' check (office in ('', 'kethuda', 'serasker', 'reis'));
create unique index if not exists alliance_members_office on public.alliance_members (alliance_id, office) where office <> '';

create or replace function public._office_right(p_office text, p_right text) returns boolean
language sql immutable set search_path = public as $$
	select case p_office when 'kethuda' then p_right in ('decide', 'kick') when 'serasker' then p_right = 'announce'
		when 'reis' then p_right in ('decide', 'banner') else false end
$$;

-- As in 0013, and the holder of a post has its rights too.
create or replace function public._need_right(p_right text) returns bigint
language plpgsql stable security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider', 'vekil']);
begin
	if my_alliance_rank() <> 'lider' and not exists (select 1 from alliances where id = a and p_right = any (rights))
		and not exists (select 1 from alliance_members where user_id = auth.uid() and _office_right(office, p_right)) then
		raise exception 'not allowed';
	end if;
	return a;
end $$;

create or replace function public.alliance_set_office(p_user uuid, p_office text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider']);
begin
	if p_user = auth.uid() then raise exception 'not allowed'; end if;
	if not exists (select 1 from alliance_members where user_id = p_user and alliance_id = a) then raise exception 'not a member'; end if;
	if p_office <> '' then
		update alliance_members set office = '' where alliance_id = a and office = p_office;
	end if;
	update alliance_members set office = p_office, rank = case when p_office <> '' then 'vekil' else rank end where user_id = p_user;
	if p_office <> '' then
		perform _alliance_notice(a, _player_name(p_user) || ' ittifakın ' || case p_office when 'kethuda' then 'Kethüda' when 'serasker' then 'Serasker' else 'Reisülküttap' end || ' makamına getirildi.');
	end if;
end $$;

-- Whoever is no longer an officer, or becomes the leader, leaves his post.
create or replace function public._office_follows_rank() returns trigger
language plpgsql set search_path = public as $$
begin
	if new.rank <> 'vekil' then new.office := ''; end if;
	return new;
end $$;
drop trigger if exists office_follows_rank on public.alliance_members;
create trigger office_follows_rank before insert or update on public.alliance_members for each row execute function public._office_follows_rank();

create table if not exists public.alliance_invites (
	alliance_id bigint not null references public.alliances (id) on delete cascade,
	user_id uuid not null references public.profiles (id) on delete cascade,
	invited_by uuid references public.profiles (id) on delete set null,
	created_at timestamptz not null default now(),
	primary key (alliance_id, user_id)
);
create index if not exists alliance_invites_user on public.alliance_invites (user_id);
alter table public.alliance_invites enable row level security;
drop policy if exists "invites for the invited and the officers" on public.alliance_invites;
create policy "invites for the invited and the officers" on public.alliance_invites for select using (
	user_id = auth.uid() or (alliance_id = public.my_alliance() and public.my_alliance_rank() in ('lider', 'vekil')));

-- Calls a player into the caller's alliance. Whoever blocked the caller is never told.
create or replace function public.alliance_invite(p_name text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_right('decide');
	other uuid := _user_by_name(p_name);
begin
	if other is null then raise exception 'no such player'; end if;
	if other = auth.uid() then raise exception 'not yourself'; end if;
	if exists (select 1 from alliance_members where user_id = other and alliance_id = a) then raise exception 'member already'; end if;
	delete from alliance_invites where created_at < now() - interval '3 days';
	if exists (select 1 from alliance_invites where user_id = other and alliance_id = a) then raise exception 'already invited'; end if;
	if (select count(*) from alliance_invites where alliance_id = a) >= 5 then raise exception 'too many invitations'; end if;
	insert into alliance_invites (alliance_id, user_id, invited_by) values (a, other, auth.uid());
end $$;

create or replace function public.alliance_uninvite(p_name text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_right('decide');
begin
	delete from alliance_invites where alliance_id = a and user_id = _user_by_name(p_name);
	if not found then raise exception 'no such invitation'; end if;
end $$;

create or replace function public.alliance_answer_invite(p_alliance bigint, p_accept boolean) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
begin
	if uid is null then raise exception 'not signed in'; end if;
	if not exists (select 1 from alliance_invites where alliance_id = p_alliance and user_id = uid and created_at > now() - interval '3 days') then
		raise exception 'no such invitation';
	end if;
	if p_accept then
		if my_alliance() is not null then raise exception 'already in an alliance'; end if;
		perform _alliance_add(p_alliance, uid, 'uye');
		delete from alliance_invites where user_id = uid;
	else
		delete from alliance_invites where alliance_id = p_alliance and user_id = uid;
	end if;
end $$;

-- {sent: [{name, at}] of the caller's alliance (officers only), got: [{alliance, tag, name, flag, emblem, by, at}]}.
create or replace function public.alliance_invites_state() returns jsonb
language sql stable security definer set search_path = public as $$
	select jsonb_build_object(
		'sent', coalesce((select jsonb_agg(jsonb_build_object('name', p.name, 'at', i.created_at) order by i.created_at)
			from alliance_invites i join profiles p on p.id = i.user_id
			where i.alliance_id = my_alliance() and my_alliance_rank() in ('lider', 'vekil') and i.created_at > now() - interval '3 days'), '[]'::jsonb),
		'got', coalesce((select jsonb_agg(jsonb_build_object('alliance', a.id, 'tag', a.tag, 'name', a.name, 'flag', a.flag, 'emblem', a.emblem,
				'by', coalesce(_player_name(i.invited_by), ''), 'at', i.created_at) order by i.created_at desc)
			from alliance_invites i join alliances a on a.id = i.alliance_id
			where i.user_id = auth.uid() and my_alliance() is null and i.created_at > now() - interval '3 days'
				and not exists (select 1 from blocks b where b.user_id = auth.uid() and b.blocked = i.invited_by)), '[]'::jsonb))
$$;

-- As in 0002, and now with the member's capital, so that allies find each other on the map.
drop function if exists public.alliance_members_of(bigint);
create function public.alliance_members_of(p_alliance bigint)
returns table (user_id uuid, name text, rank text, score int, joined_at timestamptz, island_id text, spot text, city text, city_level int, office text)
language sql stable security definer set search_path = public as $$
	select m.user_id, p.name, m.rank,
		coalesce((select sum(c.level) from cities c where c.user_id = m.user_id), 0)::int, m.joined_at,
		h.island_id, h.spot, h.name, h.level, m.office
	from alliance_members m join profiles p on p.id = m.user_id
	left join cities h on h.user_id = m.user_id and h.is_capital
	where m.alliance_id = p_alliance
	order by case m.rank when 'lider' then 0 when 'vekil' then 1 else 2 end, 4 desc
$$;

-- The alliances of the players on an island: shown beside their names.
create or replace function public.island_alliances(p_island text)
returns table (player text, alliance_id bigint, tag text, alliance text)
language sql stable security definer set search_path = public as $$
	select distinct p.name, a.id, a.tag, a.name
	from cities c join profiles p on p.id = c.user_id
	join alliance_members m on m.user_id = c.user_id join alliances a on a.id = m.alliance_id
	where c.island_id = p_island
$$;

revoke all on function public._office_right(text, text), public._need_right(text), public._office_follows_rank() from public, anon, authenticated;
revoke all on function public.alliance_set_office(uuid, text), public.alliance_invite(text), public.alliance_uninvite(text), public.alliance_answer_invite(bigint, boolean),
	public.alliance_invites_state(), public.alliance_members_of(bigint), public.island_alliances(text) from public, anon;
grant execute on function public.alliance_set_office(uuid, text), public.alliance_invite(text), public.alliance_uninvite(text), public.alliance_answer_invite(bigint, boolean),
	public.alliance_invites_state(), public.alliance_members_of(bigint), public.island_alliances(text) to authenticated;
grant execute on function public.alliance_members_of(bigint) to anon;
