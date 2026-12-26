-- The Sultan's protection lasts until the Divan reaches level 8 (it was 5), as in the
-- client (data/units.json ai.shield_divan): the first days belong to building.
create or replace function public._shielded(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
	select (select count(*) = 1 and max(level) < 8 from cities where user_id = p_user)
		and not exists (select 1 from pvp_attacks where attacker = p_user);
$$;
revoke all on function public._shielded(uuid) from public, anon, authenticated;
