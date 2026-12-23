-- Run with: psql -v ON_ERROR_STOP=1 -f tests/sql/wallet_test.sql
-- (after supabase_stub.sql, the migrations and seed_world.sql).
grant all on all tables in schema public to authenticated, anon;
insert into auth.users values ('00000000-0000-0000-0000-0000000000e1'), ('00000000-0000-0000-0000-0000000000f1');

create or replace function pg_temp.fails(stmt text, msg text) returns void language plpgsql as $$
begin
	begin
		execute stmt;
	exception when others then
		if sqlerrm <> msg then raise exception 'expected "%" from %, got "%"', msg, stmt, sqlerrm; end if;
		return;
	end;
	raise exception 'expected "%" from %', msg, stmt;
end $$;

set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000e1', false);
do $$ begin
	if (public.wallet_state()->>'tugra')::int <> 20 then raise exception 'new wallet should hold 20'; end if;
	if (public.wallet_state()->>'tugra')::int <> 20 then raise exception 'start gift given twice'; end if;
end $$;

-- Nobody writes balances directly.
update public.wallets set tugra = 99999;
do $$ begin
	if (public.wallet_state()->>'tugra')::int <> 20 then raise exception 'balance written directly'; end if;
end $$;
select pg_temp.fails($$insert into public.wallet_log (user_id, amount, why) values ('00000000-0000-0000-0000-0000000000e1', 999, 'x')$$,
	'new row violates row-level security policy for table "wallet_log"');
select pg_temp.fails($$select public.grant_purchase('00000000-0000-0000-0000-0000000000e1', 'kese', 'tok', 999)$$,
	'permission denied for function grant_purchase');

-- Buying: the server's price, the balance can't go below zero.
do $$ declare w jsonb; begin
	w := public.wallet_buy('ferman_kereste');
	if (w->>'tugra')::int <> 10 or (w->>'vip_points')::int <> 10 then raise exception 'ferman price wrong: %', w; end if;
	if (w->'boosts'->>'kereste')::double precision < extract(epoch from now()) + 6.9 * 86400 then raise exception 'ferman time wrong'; end if;
	-- A second ferman adds seven more days.
	w := public.wallet_buy('ferman_kereste');
	if (w->'boosts'->>'kereste')::double precision < extract(epoch from now()) + 13.9 * 86400 then raise exception 'ferman does not stack'; end if;
end $$;
select pg_temp.fails($$select public.wallet_buy('berat_7')$$, 'not enough tugra');
select pg_temp.fails($$select public.wallet_buy('fener')$$, 'not enough tugra');
do $$ begin
	if (select cost from public.shop_items where item = 'takas') <> 5 then raise exception 'exchange fee wrong'; end if;
end $$;
select pg_temp.fails($$select public.wallet_buy('bedava')$$, 'no such item');
select pg_temp.fails($$select public.wallet_speedup(0)$$, 'bad amount');
select pg_temp.fails($$select public.wallet_speedup(5)$$, 'not enough tugra');

-- Earning: each level once, the chest once a day.
do $$ declare w jsonb; begin
	w := public.wallet_claim_level(5);
	if (w->>'tugra')::int <> 20 then raise exception 'level reward wrong: %', w; end if;
	w := public.wallet_claim_level(5);
	if (w->>'tugra')::int <> 20 then raise exception 'level reward paid twice'; end if;
	w := public.wallet_claim_chest();
	if (w->>'tugra')::int <> 22 then raise exception 'chest wrong: %', w; end if;
end $$;
select pg_temp.fails($$select public.wallet_claim_chest()$$, 'chest already opened');
select pg_temp.fails($$select public.wallet_claim_level(500)$$, 'bad level');

-- A verified purchase (by the server function) is credited once per receipt.
reset role;
do $$ begin
	if not public.grant_purchase('00000000-0000-0000-0000-0000000000e1', 'kese_100', 'receipt-1', 100) then raise exception 'grant failed'; end if;
	if public.grant_purchase('00000000-0000-0000-0000-0000000000e1', 'kese_100', 'receipt-1', 100) then raise exception 'receipt used twice'; end if;
end $$;
set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000e1', false);
do $$ declare w jsonb; begin
	w := public.wallet_buy('berat_7');
	if (w->>'tugra')::int <> 82 or (w->>'berat_until')::double precision < extract(epoch from now()) + 6.9 * 86400 then raise exception 'berat wrong: %', w; end if;
	-- The Berat includes the Defter.
	perform pg_temp.fails($q$select public.wallet_buy('ledger_7')$q$, 'already active');
	if (select count(*) from public.wallet_log) < 6 then raise exception 'history missing'; end if;
	if public.vip_rank((w->>'vip_points')::int) <> 1 then raise exception 'rank wrong'; end if;
end $$;

-- Another player sees nothing of it.
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000f1', false);
do $$ begin
	if (select count(*) from public.wallets) <> 0 or (select count(*) from public.wallet_log) <> 0 then raise exception 'saw another wallet'; end if;
	if (select count(*) from public.purchases) <> 0 then raise exception 'saw another purchase'; end if;
end $$;
reset role;
select 'WALLET SQL OK';
