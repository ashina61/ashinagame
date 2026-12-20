-- Payitaht online: alliances (ittifaklar).
-- Run after 0001_payitaht_online.sql. Everyone can see alliances and who is in them;
-- applications are seen by the applicant and the alliance's officers, the chat and the
-- announcement history only by members. Every change goes through the functions below,
-- which check the caller's rank; there are no insert/update/delete policies.
--
-- Ranks: lider (one per alliance, everything), vekil (officer: applications, members,
-- announcement), uye (member: chat, leave).

create table if not exists public.alliances (
	id bigint generated always as identity primary key,
	tag text not null unique check (tag ~ '^[A-ZÇĞİÖŞÜ0-9]{2,5}$'),
	name text not null unique check (char_length(name) between 3 and 30),
	about text not null default '' check (char_length(about) <= 500),
	announcement text not null default '' check (char_length(announcement) <= 500),
	open boolean not null default true,
	created_at timestamptz not null default now()
);

-- A player is in at most one alliance (user_id is the key).
create table if not exists public.alliance_members (
	user_id uuid primary key references public.profiles (id) on delete cascade,
	alliance_id bigint not null references public.alliances (id) on delete cascade,
	rank text not null default 'uye' check (rank in ('lider', 'vekil', 'uye')),
	joined_at timestamptz not null default now()
);
create index if not exists alliance_members_alliance on public.alliance_members (alliance_id);
create unique index if not exists alliance_one_leader on public.alliance_members (alliance_id) where rank = 'lider';

create table if not exists public.alliance_applications (
	alliance_id bigint not null references public.alliances (id) on delete cascade,
	user_id uuid not null references public.profiles (id) on delete cascade,
	message text not null default '' check (char_length(message) <= 200),
	created_at timestamptz not null default now(),
	primary key (alliance_id, user_id)
);

-- Chat lines and notices (joined, left, promoted ...). user_id is null for notices.
create table if not exists public.alliance_messages (
	id bigint generated always as identity primary key,
	alliance_id bigint not null references public.alliances (id) on delete cascade,
	user_id uuid references public.profiles (id) on delete set null,
	kind text not null default 'chat' check (kind in ('chat', 'notice')),
	body text not null check (char_length(body) between 1 and 300),
	created_at timestamptz not null default now()
);
create index if not exists alliance_messages_recent on public.alliance_messages (alliance_id, id desc);

alter table public.alliances enable row level security;
alter table public.alliance_members enable row level security;
alter table public.alliance_applications enable row level security;
alter table public.alliance_messages enable row level security;

-- The caller's alliance and rank (null when not in one).
create or replace function public.my_alliance() returns bigint
language sql stable security definer set search_path = public as
	$$ select alliance_id from alliance_members where user_id = auth.uid() $$;
create or replace function public.my_alliance_rank() returns text
language sql stable security definer set search_path = public as
	$$ select rank from alliance_members where user_id = auth.uid() $$;

drop policy if exists "alliances readable" on public.alliances;
create policy "alliances readable" on public.alliances for select using (true);
drop policy if exists "members readable" on public.alliance_members;
create policy "members readable" on public.alliance_members for select using (true);
drop policy if exists "applications for applicant and officers" on public.alliance_applications;
create policy "applications for applicant and officers" on public.alliance_applications for select using (
	user_id = auth.uid() or (alliance_id = public.my_alliance() and public.my_alliance_rank() in ('lider', 'vekil')));
drop policy if exists "chat for members" on public.alliance_messages;
create policy "chat for members" on public.alliance_messages for select using (alliance_id = public.my_alliance());

-- Most members an alliance can hold.
create or replace function public.alliance_cap() returns int language sql immutable as $$ select 50 $$;

create or replace function public._alliance_notice(p_alliance bigint, p_body text) returns void
language sql security definer set search_path = public as
	$$ insert into alliance_messages (alliance_id, kind, body) values (p_alliance, 'notice', left(p_body, 300)) $$;

create or replace function public._player_name(p_user uuid) returns text
language sql stable security definer set search_path = public as
	$$ select name from profiles where id = p_user $$;

-- Adds a player to an alliance, checking room; the caller has done the rank checks.
create or replace function public._alliance_add(p_alliance bigint, p_user uuid, p_rank text) returns void
language plpgsql security definer set search_path = public as $$
begin
	perform 1 from alliances where id = p_alliance for update;
	if (select count(*) from alliance_members where alliance_id = p_alliance) >= alliance_cap() then
		raise exception 'alliance full';
	end if;
	insert into alliance_members (user_id, alliance_id, rank) values (p_user, p_alliance, p_rank);
	-- A member's other applications are withdrawn.
	delete from alliance_applications where user_id = p_user;
	perform _alliance_notice(p_alliance, _player_name(p_user) || ' ittifaka katıldı.');
end $$;

create or replace function public._need_rank(p_ranks text[]) returns bigint
language plpgsql stable security definer set search_path = public as $$
declare
	a bigint := my_alliance();
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	if a is null then raise exception 'not in an alliance'; end if;
	if not (my_alliance_rank() = any (p_ranks)) then raise exception 'not allowed'; end if;
	return a;
end $$;

-- Founds an alliance with the caller as its leader.
create or replace function public.alliance_create(p_tag text, p_name text, p_about text default '', p_open boolean default true)
returns bigint
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	a bigint;
begin
	if uid is null then raise exception 'not signed in'; end if;
	if not exists (select 1 from profiles where id = uid) then raise exception 'join the world first'; end if;
	if my_alliance() is not null then raise exception 'already in an alliance'; end if;
	insert into alliances (tag, name, about, open) values (upper(trim(p_tag)), trim(p_name), coalesce(p_about, ''), p_open)
		returning id into a;
	insert into alliance_members (user_id, alliance_id, rank) values (uid, a, 'lider');
	delete from alliance_applications where user_id = uid;
	perform _alliance_notice(a, _player_name(uid) || ' ittifakı kurdu.');
	return a;
end $$;

-- Joins an open alliance directly.
create or replace function public.alliance_join(p_alliance bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	if my_alliance() is not null then raise exception 'already in an alliance'; end if;
	if not coalesce((select open from alliances where id = p_alliance), false) then raise exception 'alliance closed'; end if;
	perform _alliance_add(p_alliance, auth.uid(), 'uye');
end $$;

-- Asks a closed (or any) alliance to take the caller in.
create or replace function public.alliance_apply(p_alliance bigint, p_message text default '') returns void
language plpgsql security definer set search_path = public as $$
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	if my_alliance() is not null then raise exception 'already in an alliance'; end if;
	if not exists (select 1 from alliances where id = p_alliance) then raise exception 'no such alliance'; end if;
	if (select count(*) from alliance_applications where user_id = auth.uid()) >= 3 then raise exception 'too many applications'; end if;
	insert into alliance_applications (alliance_id, user_id, message) values (p_alliance, auth.uid(), left(coalesce(p_message, ''), 200))
		on conflict (alliance_id, user_id) do update set message = excluded.message, created_at = now();
end $$;

create or replace function public.alliance_withdraw(p_alliance bigint) returns void
language sql security definer set search_path = public as
	$$ delete from alliance_applications where alliance_id = p_alliance and user_id = auth.uid() $$;

-- Officers accept or turn down an application.
create or replace function public.alliance_decide(p_user uuid, p_accept boolean) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider', 'vekil']);
begin
	if not exists (select 1 from alliance_applications where alliance_id = a and user_id = p_user) then
		raise exception 'no such application';
	end if;
	delete from alliance_applications where alliance_id = a and user_id = p_user;
	if p_accept then
		if exists (select 1 from alliance_members where user_id = p_user) then raise exception 'already in an alliance'; end if;
		perform _alliance_add(a, p_user, 'uye');
	end if;
end $$;

-- Leaves the alliance. A leader must hand over first, unless alone (the alliance closes).
create or replace function public.alliance_leave() returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider', 'vekil', 'uye']);
begin
	if my_alliance_rank() = 'lider' then
		if (select count(*) from alliance_members where alliance_id = a) > 1 then raise exception 'hand over first'; end if;
		delete from alliances where id = a;
		return;
	end if;
	delete from alliance_members where user_id = auth.uid();
	perform _alliance_notice(a, _player_name(auth.uid()) || ' ittifaktan ayrıldı.');
end $$;

-- The leader removes anyone; an officer removes plain members.
create or replace function public.alliance_kick(p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider', 'vekil']);
	their text := (select rank from alliance_members where user_id = p_user and alliance_id = a);
begin
	if their is null then raise exception 'not a member'; end if;
	if p_user = auth.uid() or their = 'lider' or (their = 'vekil' and my_alliance_rank() <> 'lider') then
		raise exception 'not allowed';
	end if;
	delete from alliance_members where user_id = p_user;
	perform _alliance_notice(a, _player_name(p_user) || ' ittifaktan çıkarıldı.');
end $$;

-- The leader names officers and plain members.
create or replace function public.alliance_set_rank(p_user uuid, p_rank text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider']);
begin
	if p_rank not in ('vekil', 'uye') or p_user = auth.uid() then raise exception 'not allowed'; end if;
	update alliance_members set rank = p_rank where user_id = p_user and alliance_id = a;
	if not found then raise exception 'not a member'; end if;
	perform _alliance_notice(a, _player_name(p_user) || (case when p_rank = 'vekil' then ' vekil oldu.' else ' üye oldu.' end));
end $$;

-- The leader hands the alliance to another member and becomes an officer.
create or replace function public.alliance_transfer(p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider']);
begin
	if p_user = auth.uid() or not exists (select 1 from alliance_members where user_id = p_user and alliance_id = a) then
		raise exception 'not a member';
	end if;
	update alliance_members set rank = 'vekil' where user_id = auth.uid();
	update alliance_members set rank = 'lider' where user_id = p_user;
	perform _alliance_notice(a, _player_name(p_user) || ' ittifakın lideri oldu.');
end $$;

-- Officers change the text and the door; null keeps a field as it is.
create or replace function public.alliance_update(p_about text default null, p_announcement text default null, p_open boolean default null)
returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider', 'vekil']);
begin
	update alliances set
		about = coalesce(p_about, about),
		announcement = coalesce(p_announcement, announcement),
		open = coalesce(p_open, open)
	where id = a;
	if p_announcement is not null and p_announcement <> '' then
		perform _alliance_notice(a, 'Yeni duyuru: ' || p_announcement);
	end if;
end $$;

create or replace function public.alliance_disband() returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider']);
begin
	delete from alliances where id = a;
end $$;

-- A chat line from a member; at most one every two seconds.
create or replace function public.alliance_post(p_body text) returns bigint
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider', 'vekil', 'uye']);
	m bigint;
begin
	if trim(coalesce(p_body, '')) = '' then raise exception 'empty message'; end if;
	if exists (select 1 from alliance_messages where user_id = auth.uid() and created_at > now() - interval '2 seconds') then
		raise exception 'too fast';
	end if;
	insert into alliance_messages (alliance_id, user_id, body) values (a, auth.uid(), left(trim(p_body), 300)) returning id into m;
	-- Keep the newest 200 lines of each alliance.
	delete from alliance_messages where alliance_id = a and id <= m - 200;
	return m;
end $$;

-- Alliances for the list: biggest first, with member count and the members' total city levels.
create or replace function public.alliance_list(p_search text default '')
returns table (id bigint, tag text, name text, about text, open boolean, members int, score int)
language sql stable security definer set search_path = public as $$
	select a.id, a.tag, a.name, a.about, a.open,
		(select count(*) from alliance_members m where m.alliance_id = a.id)::int,
		coalesce((select sum(c.level) from cities c join alliance_members m on m.user_id = c.user_id where m.alliance_id = a.id), 0)::int
	from alliances a
	where coalesce(p_search, '') = '' or a.name ilike '%' || p_search || '%' or a.tag ilike '%' || p_search || '%'
	order by 7 desc, 6 desc, a.id
	limit 50
$$;

-- One alliance with its members (name, rank, total city level) for the alliance page.
create or replace function public.alliance_members_of(p_alliance bigint)
returns table (user_id uuid, name text, rank text, score int, joined_at timestamptz)
language sql stable security definer set search_path = public as $$
	select m.user_id, p.name, m.rank,
		coalesce((select sum(c.level) from cities c where c.user_id = m.user_id), 0)::int, m.joined_at
	from alliance_members m join profiles p on p.id = m.user_id
	where m.alliance_id = p_alliance
	order by case m.rank when 'lider' then 0 when 'vekil' then 1 else 2 end, 4 desc
$$;

-- Internal helpers are not callable from the app.
revoke execute on function public._alliance_notice(bigint, text) from public, anon, authenticated;
revoke execute on function public._alliance_add(bigint, uuid, text) from public, anon, authenticated;
revoke execute on function public._need_rank(text[]) from public, anon, authenticated;

grant execute on function public.alliance_create(text, text, text, boolean) to authenticated;
grant execute on function public.alliance_join(bigint) to authenticated;
grant execute on function public.alliance_apply(bigint, text) to authenticated;
grant execute on function public.alliance_withdraw(bigint) to authenticated;
grant execute on function public.alliance_decide(uuid, boolean) to authenticated;
grant execute on function public.alliance_leave() to authenticated;
grant execute on function public.alliance_kick(uuid) to authenticated;
grant execute on function public.alliance_set_rank(uuid, text) to authenticated;
grant execute on function public.alliance_transfer(uuid) to authenticated;
grant execute on function public.alliance_update(text, text, boolean) to authenticated;
grant execute on function public.alliance_disband() to authenticated;
grant execute on function public.alliance_post(text) to authenticated;
grant execute on function public.alliance_list(text) to authenticated, anon;
grant execute on function public.alliance_members_of(bigint) to authenticated, anon;
