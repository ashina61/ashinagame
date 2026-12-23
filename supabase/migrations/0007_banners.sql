-- Every player's sancak (colour and arma) is seen by the others: on the island map,
-- on the city panel and in letters. The client keeps the list of colours and armas.
alter table public.profiles add column if not exists flag smallint not null default 0 check (flag between 0 and 5);
alter table public.profiles add column if not exists emblem text not null default 'hilal'
	check (emblem in ('hilal', 'yildiz', 'lale', 'nar', 'selvi', 'gemi', 'kule', 'pala', 'kalkan', 'kartal'));

create or replace function public.set_banner(p_flag int, p_emblem text) returns void
language plpgsql security definer set search_path = public as $$
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	update profiles set flag = p_flag, emblem = p_emblem where id = auth.uid();
end $$;
revoke all on function public.set_banner(int, text) from public, anon;
grant execute on function public.set_banner(int, text) to authenticated;

-- An occupied city flies the occupier's sancak for a day, or until he withdraws.
alter table public.cities add column if not exists held_by uuid;
alter table public.cities add column if not exists held_until timestamptz;
do $$ begin
	if not exists (select 1 from pg_constraint where conname = 'cities_held_by_fkey') then
		alter table public.cities add constraint cities_held_by_fkey foreign key (held_by) references public.profiles (id) on delete set null;
	end if;
end $$;

-- As in 0004, and a won 'isgal' puts the attacker's sancak on the city.
-- p_result is the battle report: "won" says whether the attacker won.
create or replace function public.pvp_resolve(p_id bigint, p_result jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('pvp');
	fight pvp_attacks;
begin
	update pvp_attacks set status = 'bitti', result = p_result
	where id = p_id and defender = uid and status = 'yolda' and arrive_at <= now()
	returning * into fight;
	if not found then raise exception 'no such battle'; end if;
	if fight.kind = 'isgal' and p_result->>'won' = 'true' then
		update cities set held_by = fight.attacker, held_until = now() + interval '1 day'
		where island_id = fight.island_id and spot = fight.spot and user_id = uid;
	end if;
end $$;

create or replace function public.pvp_withdraw(p_island text, p_spot text) returns void
language plpgsql security definer set search_path = public as $$
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	update cities set held_by = null, held_until = null where island_id = p_island and spot = p_spot and held_by = auth.uid();
	if not found then raise exception 'not held by you'; end if;
end $$;
revoke all on function public.pvp_withdraw(text, text) from public, anon;
grant execute on function public.pvp_withdraw(text, text) to authenticated;
