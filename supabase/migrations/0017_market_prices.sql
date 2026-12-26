-- The players' market: offers with their sellers' names, and prices judged by what goods are worth
-- in akçe (data/economy.json market.buy_price) instead of piece for piece.
create or replace function public._res_value(p_res text) returns numeric
language sql immutable set search_path = public as $$
	select case p_res when 'akce' then 1 when 'kereste' then 2 when 'mermer' then 4 when 'kahve' then 6 when 'guherchile' then 7 when 'cini' then 8 end::numeric
$$;

create or replace function public.market_post(p_island text, p_give text, p_give_amount int, p_want text, p_want_amount int)
returns bigint
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('market');
	new_id bigint;
	gives numeric := _res_value(p_give) * p_give_amount;
	wants numeric := _res_value(p_want) * p_want_amount;
begin
	if not exists (select 1 from cities where user_id = uid and island_id = p_island) then raise exception 'not on this island'; end if;
	if (select count(*) from market_offers where seller = uid and status = 'open') >= 5 then raise exception 'too many offers'; end if;
	-- No absurd prices, which would be a way to hand goods from one account to another.
	if gives is null or wants is null or wants > gives * 4 or wants * 4 < gives then raise exception 'bad price'; end if;
	insert into market_offers (seller, island_id, give_res, give_amount, want_res, want_amount)
		values (uid, p_island, p_give, p_give_amount, p_want, p_want_amount) returning id into new_id;
	return new_id;
end $$;

-- The newest hundred offers of the others and all of one's own; nobody sees whom he blocked.
create or replace function public.market_list()
returns table (id bigint, seller text, island_id text, mine boolean, give_res text, give_amount int, want_res text, want_amount int, created_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
declare
	uid uuid := _need_feature('market');
begin
	return query
		(select o.id, p.name, o.island_id, true, o.give_res, o.give_amount, o.want_res, o.want_amount, o.created_at
			from market_offers o join profiles p on p.id = o.seller where o.status = 'open' and o.seller = uid)
		union all
		(select o.id, p.name, o.island_id, false, o.give_res, o.give_amount, o.want_res, o.want_amount, o.created_at
			from market_offers o join profiles p on p.id = o.seller
			where o.status = 'open' and o.seller <> uid and not exists (select 1 from blocks b where b.user_id = uid and b.blocked = o.seller)
			order by o.created_at desc limit 100);
end $$;

revoke all on function public._res_value(text) from public, anon, authenticated;
revoke all on function public.market_post(text, text, int, text, int), public.market_list() from public, anon;
grant execute on function public.market_post(text, text, int, text, int), public.market_list() to authenticated;
