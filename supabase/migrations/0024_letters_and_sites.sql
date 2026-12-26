-- 0.71: the island's koru and ocak grow to level 16 (data/economy.json site_levels), one gift may be as large
-- as a high level asks for, and letters are read as private talks (scripts/core/sohbet.gd).

insert into public.site_levels (kind, level, donation, workers) values
	('kereste', 9, 40000, 340), ('kereste', 10, 62000, 380), ('kereste', 11, 95000, 420), ('kereste', 12, 145000, 460),
	('kereste', 13, 220000, 500), ('kereste', 14, 330000, 540), ('kereste', 15, 480000, 580), ('kereste', 16, 700000, 620),
	('special', 9, 48000, 265), ('special', 10, 74000, 300), ('special', 11, 114000, 335), ('special', 12, 174000, 370),
	('special', 13, 264000, 405), ('special', 14, 396000, 440), ('special', 15, 576000, 475), ('special', 16, 840000, 510)
on conflict (kind, level) do update set donation = excluded.donation, workers = excluded.workers;

create or replace function public.island_donate(p_island text, p_kind text, p_amount int)
returns table (level int, wood int)
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('island');
	s island_sites;
	need int;
begin
	if p_amount not between 1 and 1000000 then raise exception 'bad amount'; end if;
	if not exists (select 1 from cities where user_id = uid and island_id = p_island) then raise exception 'not on this island'; end if;
	insert into island_sites (island_id, kind) values (p_island, p_kind) on conflict do nothing;
	select * into s from island_sites where island_id = p_island and kind = p_kind for update;
	s.wood := s.wood + p_amount;
	loop
		select donation into need from site_levels where kind = p_kind and site_levels.level = s.level + 1;
		exit when need is null or s.wood < need;
		s.wood := s.wood - need;
		s.level := s.level + 1;
	end loop;
	update island_sites set level = s.level, wood = s.wood where island_id = p_island and kind = p_kind;
	insert into island_donations (island_id, user_id, total) values (p_island, uid, p_amount)
		on conflict (island_id, user_id) do update set total = island_donations.total + p_amount;
	return query select s.level, s.wood;
end $$;

-- Letters after p_after in both directions, oldest first: who the other one is, whether I wrote it, and when.
-- What is handed over counts as read.
create or replace function public.mail_talk(p_after bigint)
returns table (id bigint, who text, me boolean, body text, at double precision)
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('mail');
begin
	update mail m set read_at = now() where m.recipient = uid and m.id > p_after and m.read_at is null and not m.recipient_deleted;
	return query
		select t.id, t.who, t.me, t.body, t.at from (
			select m.id, _player_name(case when m.sender = uid then m.recipient else m.sender end) as who,
				m.sender = uid as me, m.body, extract(epoch from m.sent_at)::double precision as at
			from mail m
			where m.id > p_after and ((m.recipient = uid and not m.recipient_deleted) or (m.sender = uid and not m.sender_deleted))
			order by m.id desc limit 200) t
		where t.who is not null order by t.id;
end $$;

revoke execute on function public.mail_talk(bigint) from public, anon;
grant execute on function public.mail_talk(bigint) to authenticated;
