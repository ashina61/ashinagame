-- Payitaht online: the Tuğra wallet and VIP (Hünkâr Beratı, fermans, loyalty rank).
-- Run after 0001 and 0002. Online, the balance lives here, not on the phone:
-- the phone asks for an item by name and the server charges its own price.
-- Real-money purchases are credited only by grant_purchase, which the app cannot call:
-- a server function (Supabase Edge Function) calls it after Google Play / App Store
-- confirm the receipt, with the service_role key.

create table if not exists public.shop_items (
	item text primary key,
	cost int not null check (cost > 0),
	days int not null check (days > 0)
);
-- Same prices as GameState.SHOP (tests/vip_smoke.gd compares them).
insert into public.shop_items (item, cost, days) values
	('berat_7', 40, 7),
	('berat_30', 140, 30),
	('ledger_7', 20, 7),
	('ferman_kereste', 10, 7),
	('ferman_mermer', 10, 7),
	('ferman_luks', 10, 7),
	('ferman_akce', 10, 7)
on conflict (item) do update set cost = excluded.cost, days = excluded.days;

create table if not exists public.wallets (
	user_id uuid primary key references auth.users (id) on delete cascade,
	tugra int not null default 20 check (tugra >= 0),
	vip_points int not null default 0 check (vip_points >= 0),
	reward_level int not null default 1 check (reward_level between 1 and 99),
	berat_until timestamptz not null default 'epoch',
	ledger_until timestamptz not null default 'epoch',
	boosts jsonb not null default '{}',
	last_chest date
);

create table if not exists public.wallet_log (
	id bigint generated always as identity primary key,
	user_id uuid not null references auth.users (id) on delete cascade,
	amount int not null,
	why text not null,
	at timestamptz not null default now()
);
create index if not exists wallet_log_user on public.wallet_log (user_id, id desc);

-- Store receipts: one credit per receipt token, whoever sends it twice.
create table if not exists public.purchases (
	token text primary key,
	user_id uuid not null references auth.users (id) on delete cascade,
	product text not null,
	tugra int not null check (tugra > 0),
	at timestamptz not null default now()
);

alter table public.shop_items enable row level security;
alter table public.wallets enable row level security;
alter table public.wallet_log enable row level security;
alter table public.purchases enable row level security;
drop policy if exists "prices readable" on public.shop_items;
create policy "prices readable" on public.shop_items for select using (true);
drop policy if exists "own wallet" on public.wallets;
create policy "own wallet" on public.wallets for select using (user_id = auth.uid());
drop policy if exists "own wallet log" on public.wallet_log;
create policy "own wallet log" on public.wallet_log for select using (user_id = auth.uid());
drop policy if exists "own purchases" on public.purchases;
create policy "own purchases" on public.purchases for select using (user_id = auth.uid());
-- No write policies: balances change only through the functions below.

-- Rank thresholds, the same as GameState.VIP_RANKS.
create or replace function public.vip_rank(p_points int) returns int language sql immutable as $$
	select case when p_points >= 900 then 5 when p_points >= 450 then 4 when p_points >= 200 then 3
		when p_points >= 80 then 2 when p_points >= 20 then 1 else 0 end
$$;

-- The wallet as the game reads it (times as unix seconds).
create or replace function public._wallet_json(w wallets) returns jsonb language sql stable as $$
	select jsonb_build_object(
		'tugra', w.tugra, 'vip_points', w.vip_points, 'reward_level', w.reward_level,
		'berat_until', floor(extract(epoch from w.berat_until)),
		'ledger_until', floor(extract(epoch from w.ledger_until)),
		'boosts', w.boosts, 'last_chest', w.last_chest)
$$;

create or replace function public._my_wallet() returns wallets
language plpgsql security definer set search_path = public as $$
declare
	w wallets;
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	insert into wallets (user_id) values (auth.uid()) on conflict do nothing;
	if found then
		insert into wallet_log (user_id, amount, why) values (auth.uid(), 20, 'Başlangıç hediyesi');
	end if;
	select * into w from wallets where user_id = auth.uid() for update;
	return w;
end $$;

create or replace function public._wallet_add(p_user uuid, p_amount int, p_why text) returns void
language plpgsql security definer set search_path = public as $$
begin
	update wallets set
		tugra = tugra + p_amount,
		vip_points = vip_points + greatest(0, -p_amount)
	where user_id = p_user;
	insert into wallet_log (user_id, amount, why) values (p_user, p_amount, left(p_why, 60));
	-- Keep the newest 50 lines.
	delete from wallet_log where user_id = p_user and id not in
		(select id from wallet_log where user_id = p_user order by id desc limit 50);
end $$;

create or replace function public.wallet_state() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	w wallets := _my_wallet();
begin
	return _wallet_json(w);
end $$;

-- Buys an item at the server's price; time-limited items add to what is left.
create or replace function public.wallet_buy(p_item text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	w wallets := _my_wallet();
	s shop_items;
	span interval;
	id text;
begin
	select * into s from shop_items where item = p_item;
	if not found then raise exception 'no such item'; end if;
	if w.tugra < s.cost then raise exception 'not enough tugra'; end if;
	if p_item = 'ledger_7' and (w.ledger_until > now() or w.berat_until > now() or vip_rank(w.vip_points) >= 5) then
		raise exception 'already active';
	end if;
	span := make_interval(days => s.days);
	if p_item like 'berat_%' then
		update wallets set berat_until = greatest(berat_until, now()) + span where user_id = w.user_id;
	elsif p_item = 'ledger_7' then
		update wallets set ledger_until = greatest(ledger_until, now()) + span where user_id = w.user_id;
	elsif p_item like 'ferman_%' then
		id := substr(p_item, 8);
		update wallets set boosts = boosts || jsonb_build_object(id,
			floor(extract(epoch from greatest(to_timestamp(coalesce((boosts->>id)::double precision, 0)), now()) + span)))
		where user_id = w.user_id;
	end if;
	perform _wallet_add(w.user_id, -s.cost, p_item);
	select * into w from wallets where user_id = w.user_id;
	return _wallet_json(w);
end $$;

-- Finishing a building now: the phone knows the time left and asks for 1..500.
create or replace function public.wallet_speedup(p_cost int) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	w wallets := _my_wallet();
begin
	if p_cost < 1 or p_cost > 500 then raise exception 'bad amount'; end if;
	if w.tugra < p_cost then raise exception 'not enough tugra'; end if;
	perform _wallet_add(w.user_id, -p_cost, 'Hızlandırma');
	select * into w from wallets where user_id = w.user_id;
	return _wallet_json(w);
end $$;

-- Level rewards: 5 Tuğra for each new level, each level once.
create or replace function public.wallet_claim_level(p_level int) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	w wallets := _my_wallet();
begin
	if p_level > 99 then raise exception 'bad level'; end if;
	if p_level > w.reward_level then
		update wallets set reward_level = p_level where user_id = w.user_id;
		perform _wallet_add(w.user_id, (p_level - w.reward_level) * 5, 'Seviye ödülü');
	end if;
	select * into w from wallets where user_id = w.user_id;
	return _wallet_json(w);
end $$;

-- The day's chest: once per day (UTC); doubled by the Berat, +2 at the Vezir rank.
create or replace function public.wallet_claim_chest() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	w wallets := _my_wallet();
begin
	if w.last_chest is not distinct from current_date then raise exception 'chest already opened'; end if;
	update wallets set last_chest = current_date where user_id = w.user_id;
	perform _wallet_add(w.user_id,
		2 * (case when w.berat_until > now() then 2 else 1 end) + (case when vip_rank(w.vip_points) >= 4 then 2 else 0 end),
		'Günün sandığı');
	select * into w from wallets where user_id = w.user_id;
	return _wallet_json(w);
end $$;

-- Credits a verified store purchase. Only the service role (a server function) may call it.
create or replace function public.grant_purchase(p_user uuid, p_product text, p_token text, p_tugra int) returns boolean
language plpgsql security definer set search_path = public as $$
begin
	if p_tugra < 1 or p_tugra > 100000 then raise exception 'bad amount'; end if;
	insert into wallets (user_id) values (p_user) on conflict do nothing;
	insert into purchases (token, user_id, product, tugra) values (p_token, p_user, p_product, p_tugra)
		on conflict (token) do nothing;
	if not found then return false; end if;
	perform _wallet_add(p_user, p_tugra, 'Satın alma · ' || p_product);
	return true;
end $$;

revoke execute on function public._my_wallet() from public, anon, authenticated;
revoke execute on function public._wallet_add(uuid, int, text) from public, anon, authenticated;
revoke execute on function public.grant_purchase(uuid, text, text, int) from public, anon, authenticated;
grant execute on function public.wallet_state() to authenticated;
grant execute on function public.wallet_buy(text) to authenticated;
grant execute on function public.wallet_speedup(int) to authenticated;
grant execute on function public.wallet_claim_level(int) to authenticated;
grant execute on function public.wallet_claim_chest() to authenticated;
do $$ begin
	if exists (select 1 from pg_roles where rolname = 'service_role') then
		execute 'grant execute on function public.grant_purchase(uuid, text, text, int) to service_role';
	end if;
end $$;
