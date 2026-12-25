-- The ornaments of the feasts (data/ornaments.json) and a smaller stream of free Tuğra.
-- Run after 0014. An ornament is bought once with Tuğra and kept for good; it only changes
-- how the town looks. The feast chest for real money (grant_feast_chest) is credited like the purses:
-- only by a server function after the store has confirmed the receipt.

alter table public.shop_items drop constraint if exists shop_items_days_check;
alter table public.shop_items add constraint shop_items_days_check check (days >= 0);
-- days = 0: for good.
insert into public.shop_items (item, cost, days) values
	('sus_kis', 80, 0),
	('sus_fetih', 80, 0)
on conflict (item) do update set cost = excluded.cost, days = excluded.days;

alter table public.wallets add column if not exists ornaments jsonb not null default '[]';
-- When the prize of each feast was last paid: {"kis": unix time}.
alter table public.wallets add column if not exists feasts jsonb not null default '{}';

-- Tuğra in the prize of each feast (data/seasons.json).
create table if not exists public.feast_prizes (
	feast text primary key,
	tugra int not null check (tugra between 1 and 20)
);
insert into public.feast_prizes (feast, tugra) values
	('ramazan', 5), ('kurban', 5), ('nevruz', 4), ('hidirellez', 4), ('fetih', 5), ('deniz', 4), ('bagbozumu', 4), ('kis', 6)
on conflict (feast) do update set tugra = excluded.tugra;
alter table public.feast_prizes enable row level security;
drop policy if exists "feast prizes readable" on public.feast_prizes;
create policy "feast prizes readable" on public.feast_prizes for select using (true);

create or replace function public._wallet_json(w wallets) returns jsonb language sql stable as $$
	select jsonb_build_object(
		'tugra', w.tugra, 'vip_points', w.vip_points, 'reward_level', w.reward_level,
		'berat_until', floor(extract(epoch from w.berat_until)),
		'ledger_until', floor(extract(epoch from w.ledger_until)),
		'boosts', w.boosts, 'last_chest', w.last_chest, 'ornaments', w.ornaments)
$$;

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
	if p_item like 'sus\_%' and w.ornaments ? substr(p_item, 5) then raise exception 'already owned'; end if;
	if w.tugra < s.cost then raise exception 'not enough tugra'; end if;
	if p_item = 'ledger_7' and (w.ledger_until > now() or w.berat_until > now() or vip_rank(w.vip_points) >= 5) then
		raise exception 'already active';
	end if;
	span := make_interval(days => s.days);
	if p_item like 'berat\_%' then
		update wallets set berat_until = greatest(berat_until, now()) + span where user_id = w.user_id;
	elsif p_item = 'ledger_7' then
		update wallets set ledger_until = greatest(ledger_until, now()) + span where user_id = w.user_id;
	elsif p_item like 'ferman\_%' then
		id := substr(p_item, 8);
		update wallets set boosts = boosts || jsonb_build_object(id,
			floor(extract(epoch from greatest(to_timestamp(coalesce((boosts->>id)::double precision, 0)), now()) + span)))
		where user_id = w.user_id;
	elsif p_item like 'sus\_%' then
		update wallets set ornaments = ornaments || to_jsonb(substr(p_item, 5)) where user_id = w.user_id;
	end if;
	perform _wallet_add(w.user_id, -s.cost, p_item);
	select * into w from wallets where user_id = w.user_id;
	return _wallet_json(w);
end $$;

-- Level rewards: 2 Tuğra for each new level, each level once (GameState.TUGRA_PER_LEVEL).
create or replace function public.wallet_claim_level(p_level int) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	w wallets := _my_wallet();
begin
	if p_level > 99 then raise exception 'bad level'; end if;
	if p_level > w.reward_level then
		update wallets set reward_level = p_level where user_id = w.user_id;
		perform _wallet_add(w.user_id, (p_level - w.reward_level) * 2, 'Seviye ödülü');
	end if;
	select * into w from wallets where user_id = w.user_id;
	return _wallet_json(w);
end $$;

-- The day's chest: 2 Tuğra once per day (UTC), +2 at the Vezir rank. The Berat no longer doubles it.
create or replace function public.wallet_claim_chest() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	w wallets := _my_wallet();
begin
	if w.last_chest is not distinct from current_date then raise exception 'chest already opened'; end if;
	update wallets set last_chest = current_date where user_id = w.user_id;
	perform _wallet_add(w.user_id, 2 + (case when vip_rank(w.vip_points) >= 4 then 2 else 0 end), 'Günün sandığı');
	select * into w from wallets where user_id = w.user_id;
	return _wallet_json(w);
end $$;

-- The prize of a feast: once in each feast (they come at most once a year).
create or replace function public.wallet_claim_feast(p_feast text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	w wallets := _my_wallet();
	gift int;
begin
	select tugra into gift from feast_prizes where feast = p_feast;
	if not found then raise exception 'no such feast'; end if;
	if coalesce((w.feasts->>p_feast)::double precision, 0) > extract(epoch from now() - interval '200 days') then
		raise exception 'feast already paid';
	end if;
	update wallets set feasts = feasts || jsonb_build_object(p_feast, floor(extract(epoch from now()))) where user_id = w.user_id;
	perform _wallet_add(w.user_id, gift, 'Etkinlik ödülü');
	select * into w from wallets where user_id = w.user_id;
	return _wallet_json(w);
end $$;

-- The feast chest, after a verified purchase: Tuğra, three days of Berat and the ornament
-- (more Tuğra when it is owned already). Only the service role may call it; one credit per receipt.
create or replace function public.grant_feast_chest(p_user uuid, p_ornament text, p_token text) returns boolean
language plpgsql security definer set search_path = public as $$
declare
	w wallets;
	gift int := 100;
begin
	if not exists (select 1 from shop_items where item = 'sus_' || p_ornament) then raise exception 'no such item'; end if;
	insert into wallets (user_id) values (p_user) on conflict do nothing;
	select * into w from wallets where user_id = p_user for update;
	if w.ornaments ? p_ornament then gift := gift + 80; end if;
	insert into purchases (token, user_id, product, tugra) values (p_token, p_user, 'sandik_' || p_ornament, gift)
		on conflict (token) do nothing;
	if not found then return false; end if;
	update wallets set
		berat_until = greatest(berat_until, now()) + interval '3 days',
		ornaments = case when ornaments ? p_ornament then ornaments else ornaments || to_jsonb(p_ornament) end
	where user_id = p_user;
	perform _wallet_add(p_user, gift, 'Bayram Sandığı');
	return true;
end $$;

revoke execute on function public.grant_feast_chest(uuid, text, text) from public, anon, authenticated;
revoke execute on function public.wallet_claim_feast(text) from public, anon;
grant execute on function public.wallet_claim_feast(text) to authenticated;
do $$ begin
	if exists (select 1 from pg_roles where rolname = 'service_role') then
		execute 'grant execute on function public.grant_feast_chest(uuid, text, text) to service_role';
	end if;
end $$;
