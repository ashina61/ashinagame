-- Payitaht online, part 4: everything players do with each other.
-- Mail, general and island chat, rankings, the players' market, shared island
-- sites, alliance pacts, push devices, account reports and player-versus-player
-- attacks. Run after 0001-0003.
--
-- Every feature starts LOCKED. Each client function first calls _need_feature(),
-- which raises 'feature locked' until an admin opens it in the SQL editor:
--   update public.features set enabled = true where id = 'mail';
-- The game reads the same table (features_state) and hides what is locked.

create table if not exists public.features (
	id text primary key,
	enabled boolean not null default false,
	note text not null default ''
);
insert into public.features (id, note) values
	('mail', 'Oyuncular arası mektup'),
	('chat', 'Genel sohbet ve ada sohbeti'),
	('rankings', 'Sıralamalar'),
	('market', 'Oyuncular arası pazar'),
	('island', 'Adadaki ocaklara ortak bağış'),
	('pacts', 'İttifaklar arası anlaşmalar'),
	('push', 'Telefon bildirimleri'),
	('billing', 'Mağazadan Tuğra satın alma'),
	('accounts', 'Hesap bağlama (e-posta / Google)'),
	('pvp', 'Gerçek oyunculara sefer, yağma ve işgal')
on conflict (id) do nothing;

alter table public.features enable row level security;
drop policy if exists "features readable" on public.features;
create policy "features readable" on public.features for select using (true);

create or replace function public._need_feature(p_id text) returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	if not coalesce((select enabled from features where id = p_id), false) then
		raise exception 'feature locked';
	end if;
	return auth.uid();
end $$;

create or replace function public.features_state() returns jsonb
language sql stable security definer set search_path = public as
	$$ select coalesce(jsonb_object_agg(id, enabled), '{}'::jsonb) from features $$;

create or replace function public._user_by_name(p_name text) returns uuid
language sql stable security definer set search_path = public as
	$$ select id from profiles where lower(name) = lower(trim(p_name)) $$;

-- --- Blocks and reports (needed before any player text goes live) -------------

create table if not exists public.blocks (
	user_id uuid not null references auth.users (id) on delete cascade,
	blocked uuid not null references auth.users (id) on delete cascade,
	created_at timestamptz not null default now(),
	primary key (user_id, blocked)
);
create table if not exists public.player_reports (
	id bigserial primary key,
	reporter uuid not null references auth.users (id) on delete cascade,
	target uuid not null references auth.users (id) on delete cascade,
	reason text not null check (char_length(reason) between 1 and 300),
	context text not null default '',
	created_at timestamptz not null default now()
);
alter table public.blocks enable row level security;
alter table public.player_reports enable row level security;
drop policy if exists "own blocks" on public.blocks;
create policy "own blocks" on public.blocks for select using (auth.uid() = user_id);
-- Reports are read by moderators with the service role only.

create or replace function public.block_player(p_name text, p_on boolean) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	other uuid := _user_by_name(p_name);
begin
	if uid is null then raise exception 'not signed in'; end if;
	if other is null then raise exception 'no such player'; end if;
	if other = uid then raise exception 'not yourself'; end if;
	if p_on then
		insert into blocks (user_id, blocked) values (uid, other) on conflict do nothing;
	else
		delete from blocks where user_id = uid and blocked = other;
	end if;
end $$;

create or replace function public.report_player(p_name text, p_reason text, p_context text) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	other uuid := _user_by_name(p_name);
begin
	if uid is null then raise exception 'not signed in'; end if;
	if other is null then raise exception 'no such player'; end if;
	if (select count(*) from player_reports where reporter = uid and created_at > now() - interval '1 hour') >= 10 then
		raise exception 'too fast';
	end if;
	insert into player_reports (reporter, target, reason, context)
		values (uid, other, left(trim(p_reason), 300), left(coalesce(p_context, ''), 1000));
end $$;

-- --- Mail --------------------------------------------------------------------

create table if not exists public.mail (
	id bigserial primary key,
	sender uuid not null references auth.users (id) on delete cascade,
	recipient uuid not null references auth.users (id) on delete cascade,
	subject text not null check (char_length(subject) between 1 and 80),
	body text not null check (char_length(body) between 1 and 2000),
	sent_at timestamptz not null default now(),
	read_at timestamptz,
	sender_deleted boolean not null default false,
	recipient_deleted boolean not null default false
);
create index if not exists mail_recipient on public.mail (recipient, sent_at desc);
create index if not exists mail_sender on public.mail (sender, sent_at desc);
alter table public.mail enable row level security;
drop policy if exists "own mail" on public.mail;
create policy "own mail" on public.mail for select using (
	(auth.uid() = recipient and not recipient_deleted) or (auth.uid() = sender and not sender_deleted));

create or replace function public.mail_send(p_to text, p_subject text, p_body text) returns bigint
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('mail');
	other uuid := _user_by_name(p_to);
	new_id bigint;
begin
	if other is null then raise exception 'no such player'; end if;
	if other = uid then raise exception 'not yourself'; end if;
	if (select count(*) from mail where sender = uid and sent_at > now() - interval '1 minute') >= 5 then
		raise exception 'too fast';
	end if;
	-- A blocked sender is told nothing: the letter is simply never delivered.
	insert into mail (sender, recipient, subject, body, recipient_deleted)
		values (uid, other, left(trim(p_subject), 80), left(trim(p_body), 2000),
			exists (select 1 from blocks where user_id = other and blocked = uid))
		returning id into new_id;
	-- Keep the newest 200 letters of each inbox.
	update mail set recipient_deleted = true where recipient = other and id in (
		select id from mail where recipient = other and not recipient_deleted order by sent_at desc offset 200);
	return new_id;
end $$;

create or replace function public.mail_read(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
	perform _need_feature('mail');
	update mail set read_at = coalesce(read_at, now()) where id = p_id and recipient = auth.uid();
end $$;

create or replace function public.mail_delete(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('mail');
begin
	update mail set recipient_deleted = true where id = p_id and recipient = uid;
	update mail set sender_deleted = true where id = p_id and sender = uid;
	delete from mail where id = p_id and recipient_deleted and sender_deleted;
end $$;

create or replace function public.mail_unread() returns int
language sql stable security definer set search_path = public as
	$$ select count(*)::int from mail where recipient = auth.uid() and not recipient_deleted and read_at is null $$;

-- --- Chat: the whole world and each island -----------------------------------

create table if not exists public.chat_messages (
	id bigserial primary key,
	channel text not null check (channel = 'genel' or channel like 'ada:%'),
	user_id uuid not null references auth.users (id) on delete cascade,
	name text not null,
	body text not null check (char_length(body) between 1 and 300),
	at timestamptz not null default now()
);
create index if not exists chat_channel on public.chat_messages (channel, id desc);
alter table public.chat_messages enable row level security;
drop policy if exists "chat readable" on public.chat_messages;
-- The general channel is open to everyone signed in; an island channel only to
-- players with a city on that island. Blocked players' lines are hidden.
create policy "chat readable" on public.chat_messages for select using (
	auth.uid() is not null
	and (channel = 'genel' or exists (select 1 from cities c where c.user_id = auth.uid() and 'ada:' || c.island_id = channel))
	and not exists (select 1 from blocks b where b.user_id = auth.uid() and b.blocked = chat_messages.user_id));

create or replace function public.chat_post(p_channel text, p_body text) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('chat');
	who text := _player_name(uid);
begin
	if who is null then raise exception 'not signed in'; end if;
	if p_channel <> 'genel' then
		if p_channel not like 'ada:%' then raise exception 'no such channel'; end if;
		if not exists (select 1 from cities where user_id = uid and 'ada:' || island_id = p_channel) then
			raise exception 'not on this island';
		end if;
	end if;
	if exists (select 1 from chat_messages where user_id = uid and at > now() - interval '3 seconds') then
		raise exception 'too fast';
	end if;
	insert into chat_messages (channel, user_id, name, body) values (p_channel, uid, who, left(trim(p_body), 300));
	delete from chat_messages where channel = p_channel and id < (
		select id from chat_messages where channel = p_channel order by id desc offset 499 limit 1);
end $$;

-- --- Rankings ----------------------------------------------------------------

-- Each client reports its own score (GameState.score()). The economy still runs
-- on the phone, so a jump larger than a day's honest play is refused.
create table if not exists public.player_scores (
	user_id uuid primary key references auth.users (id) on delete cascade,
	total bigint not null default 0 check (total >= 0),
	buildings bigint not null default 0 check (buildings >= 0),
	research bigint not null default 0 check (research >= 0),
	army bigint not null default 0 check (army >= 0),
	cities int not null default 0 check (cities >= 0),
	updated_at timestamptz not null default now()
);
alter table public.player_scores enable row level security;
drop policy if exists "scores readable" on public.player_scores;
create policy "scores readable" on public.player_scores for select using (true);

create or replace function public.report_score(p_score jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('rankings');
	old player_scores;
	b bigint := greatest(coalesce((p_score->>'buildings')::bigint, 0), 0);
	r bigint := greatest(coalesce((p_score->>'research')::bigint, 0), 0);
	a bigint := greatest(coalesce((p_score->>'army')::bigint, 0), 0);
	c int := greatest(coalesce((p_score->>'cities')::int, 0), 0);
	hours double precision;
begin
	select * into old from player_scores where user_id = uid;
	if found then
		hours := greatest(extract(epoch from now() - old.updated_at) / 3600.0, 0.1);
		-- Generous on purpose: about 2.000 points an hour.
		if (b + r + a + c * 100) - old.total > 2000 * hours + 500 then raise exception 'score jump'; end if;
	end if;
	insert into player_scores (user_id, total, buildings, research, army, cities, updated_at)
		values (uid, b + r + a + c * 100, b, r, a, c, now())
		on conflict (user_id) do update set total = excluded.total, buildings = excluded.buildings,
			research = excluded.research, army = excluded.army, cities = excluded.cities, updated_at = now();
end $$;

-- p_kind: total, buildings, research, army or cities. Returns one page.
create or replace function public.rankings(p_kind text, p_offset int, p_limit int)
returns table (place bigint, name text, tag text, value bigint, is_me boolean)
language plpgsql stable security definer set search_path = public as $$
begin
	perform _need_feature('rankings');
	if p_kind not in ('total', 'buildings', 'research', 'army', 'cities') then raise exception 'no such ranking'; end if;
	return query execute format(
		'select ranked.place, ranked.name, ranked.tag, ranked.value, ranked.user_id = auth.uid() from (
			select row_number() over (order by s.%1$I desc, s.updated_at) as place, p.name, a.tag, s.%1$I::bigint as value, s.user_id
			from player_scores s join profiles p on p.id = s.user_id
			left join alliance_members m on m.user_id = s.user_id left join alliances a on a.id = m.alliance_id) ranked
		order by ranked.place offset $1 limit $2', p_kind)
		using greatest(p_offset, 0), least(greatest(p_limit, 1), 100);
end $$;

-- --- Players' market ---------------------------------------------------------

-- Goods leave the seller's phone when the offer is posted and arrive through
-- deliveries, which each phone claims once. While the economy runs on the phone
-- the server cannot check that the seller really had the goods; the limits
-- below keep the damage of a cheat small until it moves to the server.
create table if not exists public.market_offers (
	id bigserial primary key,
	seller uuid not null references auth.users (id) on delete cascade,
	island_id text not null,
	give_res text not null check (give_res in ('kereste', 'mermer', 'kahve', 'cini', 'guherchile', 'akce')),
	give_amount int not null check (give_amount between 1 and 100000),
	want_res text not null check (want_res in ('kereste', 'mermer', 'kahve', 'cini', 'guherchile', 'akce')),
	want_amount int not null check (want_amount between 1 and 100000),
	status text not null default 'open' check (status in ('open', 'taken', 'cancelled')),
	taker uuid references auth.users (id) on delete set null,
	created_at timestamptz not null default now(),
	check (give_res <> want_res)
);
create index if not exists market_open on public.market_offers (status, give_res, created_at desc);
create table if not exists public.deliveries (
	id bigserial primary key,
	user_id uuid not null references auth.users (id) on delete cascade,
	res text not null,
	amount int not null check (amount > 0),
	reason text not null,
	created_at timestamptz not null default now(),
	claimed_at timestamptz
);
create index if not exists deliveries_user on public.deliveries (user_id) where claimed_at is null;
alter table public.market_offers enable row level security;
alter table public.deliveries enable row level security;
drop policy if exists "offers readable" on public.market_offers;
create policy "offers readable" on public.market_offers for select using (status = 'open' or seller = auth.uid() or taker = auth.uid());
drop policy if exists "own deliveries" on public.deliveries;
create policy "own deliveries" on public.deliveries for select using (user_id = auth.uid());

create or replace function public.market_post(p_island text, p_give text, p_give_amount int, p_want text, p_want_amount int)
returns bigint
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('market');
	new_id bigint;
begin
	if not exists (select 1 from cities where user_id = uid and island_id = p_island) then raise exception 'not on this island'; end if;
	if (select count(*) from market_offers where seller = uid and status = 'open') >= 5 then raise exception 'too many offers'; end if;
	-- No absurd prices: between a quarter and four times the same amount.
	if p_want_amount > p_give_amount * 4 or p_want_amount * 4 < p_give_amount then raise exception 'bad price'; end if;
	insert into market_offers (seller, island_id, give_res, give_amount, want_res, want_amount)
		values (uid, p_island, p_give, p_give_amount, p_want, p_want_amount) returning id into new_id;
	return new_id;
end $$;

create or replace function public.market_cancel(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('market');
	o market_offers;
begin
	select * into o from market_offers where id = p_id and seller = uid and status = 'open' for update;
	if not found then raise exception 'no such offer'; end if;
	update market_offers set status = 'cancelled' where id = p_id;
	insert into deliveries (user_id, res, amount, reason) values (uid, o.give_res, o.give_amount, 'Pazar teklifi geri alındı');
end $$;

-- The taker's phone has already paid want_amount; both sides get deliveries.
create or replace function public.market_take(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('market');
	o market_offers;
begin
	select * into o from market_offers where id = p_id and status = 'open' for update;
	if not found then raise exception 'no such offer'; end if;
	if o.seller = uid then raise exception 'not yourself'; end if;
	update market_offers set status = 'taken', taker = uid where id = p_id;
	insert into deliveries (user_id, res, amount, reason) values
		(uid, o.give_res, o.give_amount, 'Pazardan alındı'),
		(o.seller, o.want_res, o.want_amount, 'Pazarda satıldı');
end $$;

-- Hands over every waiting delivery once: the phone adds them to the capital.
create or replace function public.deliveries_claim() returns table (res text, amount int, reason text)
language plpgsql security definer set search_path = public as $$
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	return query
		update deliveries d set claimed_at = now()
		where d.user_id = auth.uid() and d.claimed_at is null
		returning d.res, d.amount, d.reason;
end $$;

-- --- Shared island sites -----------------------------------------------------

-- Everyone with a city on an island donates kereste to the same koru and ocak,
-- as in the single-player game (data/economy.json site_levels).
create table if not exists public.site_levels (
	kind text not null check (kind in ('kereste', 'special')),
	level int not null,
	donation int not null,
	workers int not null,
	primary key (kind, level)
);
insert into public.site_levels (kind, level, donation, workers) values
	('kereste', 1, 0, 40), ('kereste', 2, 600, 60), ('kereste', 3, 1500, 85), ('kereste', 4, 3200, 115),
	('kereste', 5, 6000, 150), ('kereste', 6, 10500, 190), ('kereste', 7, 17000, 240), ('kereste', 8, 26000, 300),
	('special', 1, 0, 20), ('special', 2, 900, 35), ('special', 3, 2200, 55), ('special', 4, 4500, 80),
	('special', 5, 8000, 110), ('special', 6, 13500, 145), ('special', 7, 21000, 185), ('special', 8, 31000, 230)
on conflict do nothing;
create table if not exists public.island_sites (
	island_id text not null,
	kind text not null check (kind in ('kereste', 'special')),
	level int not null default 1,
	wood int not null default 0,
	primary key (island_id, kind)
);
create table if not exists public.island_donations (
	island_id text not null,
	user_id uuid not null references auth.users (id) on delete cascade,
	total bigint not null default 0,
	primary key (island_id, user_id)
);
alter table public.site_levels enable row level security;
alter table public.island_sites enable row level security;
alter table public.island_donations enable row level security;
drop policy if exists "levels readable" on public.site_levels;
create policy "levels readable" on public.site_levels for select using (true);
drop policy if exists "sites readable" on public.island_sites;
create policy "sites readable" on public.island_sites for select using (true);
drop policy if exists "donations readable" on public.island_donations;
create policy "donations readable" on public.island_donations for select using (true);

create or replace function public.island_donate(p_island text, p_kind text, p_amount int)
returns table (level int, wood int)
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('island');
	s island_sites;
	need int;
begin
	if p_amount not between 1 and 100000 then raise exception 'bad amount'; end if;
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

-- --- Pacts between alliances -------------------------------------------------

create table if not exists public.alliance_pacts (
	id bigserial primary key,
	a bigint not null references public.alliances (id) on delete cascade,
	b bigint not null references public.alliances (id) on delete cascade,
	kind text not null check (kind in ('dostluk', 'saldirmazlik', 'ticaret')),
	status text not null default 'teklif' check (status in ('teklif', 'yururlukte')),
	created_at timestamptz not null default now(),
	check (a <> b)
);
create unique index if not exists pacts_pair on public.alliance_pacts (least(a, b), greatest(a, b), kind);
alter table public.alliance_pacts enable row level security;
drop policy if exists "pacts readable" on public.alliance_pacts;
create policy "pacts readable" on public.alliance_pacts for select using (true);

create or replace function public.pact_propose(p_other bigint, p_kind text) returns bigint
language plpgsql security definer set search_path = public as $$
declare
	mine bigint;
	new_id bigint;
begin
	perform _need_feature('pacts');
	mine := _need_rank(array['lider', 'vekil']);
	if p_other = mine then raise exception 'not yourself'; end if;
	if not exists (select 1 from alliances where id = p_other) then raise exception 'no such alliance'; end if;
	insert into alliance_pacts (a, b, kind) values (mine, p_other, p_kind) returning id into new_id;
	perform _alliance_notice(p_other, (select name from alliances where id = mine) || ' bir anlaşma teklif etti.');
	return new_id;
end $$;

create or replace function public.pact_answer(p_id bigint, p_yes boolean) returns void
language plpgsql security definer set search_path = public as $$
declare
	mine bigint;
	p alliance_pacts;
begin
	perform _need_feature('pacts');
	mine := _need_rank(array['lider', 'vekil']);
	select * into p from alliance_pacts where id = p_id and b = mine and status = 'teklif' for update;
	if not found then raise exception 'no such pact'; end if;
	if p_yes then
		update alliance_pacts set status = 'yururlukte' where id = p_id;
		perform _alliance_notice(p.a, (select name from alliances where id = mine) || ' anlaşmayı kabul etti.');
	else
		delete from alliance_pacts where id = p_id;
	end if;
end $$;

create or replace function public.pact_cancel(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	mine bigint;
	p alliance_pacts;
begin
	perform _need_feature('pacts');
	mine := _need_rank(array['lider', 'vekil']);
	delete from alliance_pacts where id = p_id and (a = mine or b = mine) returning * into p;
	if not found then raise exception 'no such pact'; end if;
	perform _alliance_notice(case when p.a = mine then p.b else p.a end,
		(select name from alliances where id = mine) || ' anlaşmayı bozdu.');
end $$;

-- --- Push devices ------------------------------------------------------------

create table if not exists public.push_devices (
	token text primary key check (char_length(token) between 10 and 4096),
	user_id uuid not null references auth.users (id) on delete cascade,
	platform text not null check (platform in ('android', 'ios')),
	topics text[] not null default array['insaat', 'saldiri', 'mektup']::text[],
	updated_at timestamptz not null default now()
);
alter table public.push_devices enable row level security;
drop policy if exists "own devices" on public.push_devices;
create policy "own devices" on public.push_devices for select using (user_id = auth.uid());

create or replace function public.push_register(p_token text, p_platform text, p_topics text[]) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('push');
begin
	if (select count(*) from push_devices where user_id = uid and token <> p_token) >= 5 then
		delete from push_devices where token in (
			select token from push_devices where user_id = uid order by updated_at limit 1);
	end if;
	insert into push_devices (token, user_id, platform, topics) values (p_token, uid, p_platform, coalesce(p_topics, array[]::text[]))
		on conflict (token) do update set user_id = uid, platform = excluded.platform, topics = excluded.topics, updated_at = now();
end $$;

create or replace function public.push_unregister(p_token text) returns void
language sql security definer set search_path = public as
	$$ delete from push_devices where token = p_token and user_id = auth.uid() $$;

-- --- Player versus player ----------------------------------------------------

-- The attacker's phone sends the army; the defender's phone fights the battle
-- with its own garrison when it next opens (or when the arrival time passes
-- while it is open) and posts the result. A defender who stays away for a day
-- loses by default. Newcomers are protected for three days.
create table if not exists public.pvp_attacks (
	id bigserial primary key,
	attacker uuid not null references auth.users (id) on delete cascade,
	defender uuid not null references auth.users (id) on delete cascade,
	from_island text not null,
	island_id text not null,
	spot text not null,
	kind text not null check (kind in ('yagma', 'isgal', 'abluka')),
	army jsonb not null,
	arrive_at timestamptz not null,
	status text not null default 'yolda' check (status in ('yolda', 'bitti', 'geri')),
	result jsonb,
	created_at timestamptz not null default now()
);
create index if not exists pvp_defender on public.pvp_attacks (defender, status);
alter table public.pvp_attacks enable row level security;
drop policy if exists "own battles" on public.pvp_attacks;
create policy "own battles" on public.pvp_attacks for select using (attacker = auth.uid() or defender = auth.uid());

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
	if (select created_at from profiles where id = target.user_id) > now() - interval '3 days' then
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

-- Only the defender settles a battle, once, after it arrived.
create or replace function public.pvp_resolve(p_id bigint, p_result jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('pvp');
begin
	update pvp_attacks set status = 'bitti', result = p_result
	where id = p_id and defender = uid and status = 'yolda' and arrive_at <= now();
	if not found then raise exception 'no such battle'; end if;
end $$;

-- The attacker may turn back while the army is still on the way.
create or replace function public.pvp_recall(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('pvp');
begin
	update pvp_attacks set status = 'geri' where id = p_id and attacker = uid and status = 'yolda' and arrive_at > now();
	if not found then raise exception 'no such battle'; end if;
end $$;

-- --- Grants ------------------------------------------------------------------

revoke execute on function public._need_feature(text) from public, anon, authenticated;
revoke execute on function public._user_by_name(text) from public, anon, authenticated;
grant execute on function public.features_state() to anon, authenticated;
grant execute on function public.block_player(text, boolean) to authenticated;
grant execute on function public.report_player(text, text, text) to authenticated;
grant execute on function public.mail_send(text, text, text) to authenticated;
grant execute on function public.mail_read(bigint) to authenticated;
grant execute on function public.mail_delete(bigint) to authenticated;
grant execute on function public.mail_unread() to authenticated;
grant execute on function public.chat_post(text, text) to authenticated;
grant execute on function public.report_score(jsonb) to authenticated;
grant execute on function public.rankings(text, int, int) to authenticated;
grant execute on function public.market_post(text, text, int, text, int) to authenticated;
grant execute on function public.market_cancel(bigint) to authenticated;
grant execute on function public.market_take(bigint) to authenticated;
grant execute on function public.deliveries_claim() to authenticated;
grant execute on function public.island_donate(text, text, int) to authenticated;
grant execute on function public.pact_propose(bigint, text) to authenticated;
grant execute on function public.pact_answer(bigint, boolean) to authenticated;
grant execute on function public.pact_cancel(bigint) to authenticated;
grant execute on function public.push_register(text, text, text[]) to authenticated;
grant execute on function public.push_unregister(text) to authenticated;
grant execute on function public.pvp_attack(text, text, text, text, jsonb, int) to authenticated;
grant execute on function public.pvp_resolve(bigint, jsonb) to authenticated;
grant execute on function public.pvp_recall(bigint) to authenticated;
