-- Two more things to buy with Tuğra (same prices as GameState.SHOP):
-- the lighthouse of an island and the sarraf's fee for one exchange of goods.
-- wallet_buy (0003) charges them; what they do lives in the player's own save.
insert into public.shop_items (item, cost, days) values
	('fener', 40, 14),
	('takas', 5, 1)
on conflict (item) do update set cost = excluded.cost, days = excluded.days;
