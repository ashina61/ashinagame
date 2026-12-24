-- The sancak of an alliance (colour and arma; -1 and '' mean "from its letters") and the
-- rights its leader leaves to the officers. The client keeps the lists of colours and armas.
alter table public.alliances add column if not exists flag smallint not null default -1 check (flag between -1 and 11);
alter table public.alliances add column if not exists emblem text not null default '' check (emblem ~ '^[a-z]{0,16}$');
alter table public.alliances add column if not exists rights text[] not null default array['decide', 'kick', 'announce']
	check (rights <@ array['decide', 'kick', 'announce', 'banner']);

-- The caller's alliance when he may do this there: the leader everything, an officer what he was given.
create or replace function public._need_right(p_right text) returns bigint
language plpgsql stable security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider', 'vekil']);
begin
	if my_alliance_rank() <> 'lider' and not exists (select 1 from alliances where id = a and p_right = any (rights)) then
		raise exception 'not allowed';
	end if;
	return a;
end $$;
revoke execute on function public._need_right(text) from public, anon, authenticated;

create or replace function public.alliance_set_banner(p_flag int, p_emblem text) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_right('banner');
begin
	update alliances set flag = p_flag, emblem = p_emblem where id = a;
	perform _alliance_notice(a, _player_name(auth.uid()) || ' ittifakın sancağını değiştirdi.');
end $$;

create or replace function public.alliance_set_rights(p_rights text[]) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_rank(array['lider']);
begin
	update alliances set rights = (select coalesce(array_agg(distinct r), '{}') from unnest(p_rights) r) where id = a;
end $$;

-- As in 0002, now asking for the right.
create or replace function public.alliance_decide(p_user uuid, p_accept boolean) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_right('decide');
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

create or replace function public.alliance_kick(p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_right('kick');
	their text := (select rank from alliance_members where user_id = p_user and alliance_id = a);
begin
	if their is null then raise exception 'not a member'; end if;
	if p_user = auth.uid() or their = 'lider' or (their = 'vekil' and my_alliance_rank() <> 'lider') then
		raise exception 'not allowed';
	end if;
	delete from alliance_members where user_id = p_user;
	perform _alliance_notice(a, _player_name(p_user) || ' ittifaktan çıkarıldı.');
end $$;

create or replace function public.alliance_update(p_about text default null, p_announcement text default null, p_open boolean default null)
returns void
language plpgsql security definer set search_path = public as $$
declare
	a bigint := _need_right('announce');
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

revoke all on function public.alliance_set_banner(int, text), public.alliance_set_rights(text[]) from public, anon;
grant execute on function public.alliance_set_banner(int, text), public.alliance_set_rights(text[]) to authenticated;
