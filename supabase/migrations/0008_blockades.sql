-- A won 'abluka' shuts the port of the city: for eight hours, or until the attacker withdraws.
alter table public.cities add column if not exists port_by uuid;
alter table public.cities add column if not exists port_until timestamptz;
do $$ begin
	if not exists (select 1 from pg_constraint where conname = 'cities_port_by_fkey') then
		alter table public.cities add constraint cities_port_by_fkey foreign key (port_by) references public.profiles (id) on delete set null;
	end if;
end $$;

-- As in 0007, with blockades.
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
	if p_result->>'won' = 'true' then
		if fight.kind = 'isgal' then
			update cities set held_by = fight.attacker, held_until = now() + interval '1 day'
			where island_id = fight.island_id and spot = fight.spot and user_id = uid;
		elsif fight.kind = 'abluka' then
			update cities set port_by = fight.attacker, port_until = now() + interval '8 hours'
			where island_id = fight.island_id and spot = fight.spot and user_id = uid;
		end if;
	end if;
end $$;

-- Takes the men or the galleys home.
create or replace function public.pvp_withdraw(p_island text, p_spot text) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	freed int;
begin
	if uid is null then raise exception 'not signed in'; end if;
	update cities set
		held_until = case when held_by = uid then null else held_until end,
		held_by = case when held_by = uid then null else held_by end,
		port_until = case when port_by = uid then null else port_until end,
		port_by = case when port_by = uid then null else port_by end
	where island_id = p_island and spot = p_spot and uid in (held_by, port_by);
	get diagnostics freed = row_count;
	if freed = 0 then raise exception 'not held by you'; end if;
end $$;
