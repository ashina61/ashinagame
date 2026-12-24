-- The player can delete their account from the game (Google Play and App Store ask for it).
-- Everything of theirs hangs on auth.users with "on delete cascade" and goes with it:
-- profile, save, cities, letters, wallet, arma picture, reports, alliance membership.
create or replace function public.delete_account() returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	a bigint;
	heir uuid;
begin
	if uid is null then raise exception 'not signed in'; end if;
	-- A leader's alliance goes to the oldest officer, else the oldest member; alone, it closes.
	select alliance_id into a from alliance_members where user_id = uid and rank = 'lider';
	if a is not null then
		select user_id into heir from alliance_members where alliance_id = a and user_id <> uid
			order by (rank = 'vekil') desc, joined_at limit 1;
		if heir is null then
			delete from alliances where id = a;
		else
			delete from alliance_members where user_id = uid;
			update alliance_members set rank = 'lider' where user_id = heir;
			perform _alliance_notice(a, _player_name(heir) || ' ittifakın yeni lideri oldu.');
		end if;
	end if;
	delete from auth.users where id = uid;
end $$;
revoke execute on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;
