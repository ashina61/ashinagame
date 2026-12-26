-- Names that can be seen and told apart, as in the game (scripts/core/isim.gd): Latin letters with
-- all those of Turkish, digits, spaces and - ' . , with at least one letter. No signs that are not
-- seen, no letters of other scripts that look alike.
create or replace function public._good_name(p_name text) returns boolean
language sql immutable as $$
	select p_name ~ '^[A-Za-zÀ-ÖØ-öø-ſ0-9 .''-]+$' and p_name ~ '[A-Za-zÀ-ÖØ-öø-ſ]' and p_name !~ '^ | $|  ';
$$;

-- Two names with the same key look the same: great or small letters, dotted i or not.
create or replace function public._name_key(p_name text) returns text
language sql immutable as $$
	select translate(lower(translate(trim(p_name), 'İIÇĞÖŞÜÂÎÛ', 'iiçğöşüâîû')), 'ı', 'i');
$$;
revoke all on function public._good_name(text), public._name_key(text) from public, anon, authenticated;

alter table public.profiles add constraint profiles_name_seen check (_good_name(name)) not valid;
create unique index if not exists profiles_name_look on public.profiles (_name_key(name));
alter table public.alliances add constraint alliances_name_seen check (_good_name(name)) not valid;
create unique index if not exists alliances_name_look on public.alliances (_name_key(name));

-- A town keeps its old name when the new one cannot be read or looks like another town of its owner.
-- It is not refused with an error: the levels reported with it still count.
create or replace function public._town_name() returns trigger
language plpgsql security definer set search_path = public as $$
begin
	if tg_op = 'UPDATE' and new.name is not distinct from old.name then return new; end if;
	new.name := trim(new.name);
	if not coalesce(_good_name(new.name), false)
		or exists (select 1 from cities c where c.user_id = new.user_id and c.city_id <> new.city_id and _name_key(c.name) = _name_key(new.name)) then
		new.name := case when tg_op = 'UPDATE' then old.name else 'Sancak ' || coalesce(nullif(regexp_replace(new.city_id, '\D', '', 'g'), ''), '1') end;
	end if;
	return new;
end $$;
revoke all on function public._town_name() from public, anon, authenticated;
drop trigger if exists town_name on public.cities;
create trigger town_name before insert or update of name on public.cities for each row execute function public._town_name();

create or replace function public._user_by_name(p_name text) returns uuid
language sql stable security definer set search_path = public as
	$$ select id from profiles where _name_key(name) = _name_key(p_name) $$;
revoke all on function public._user_by_name(text) from public, anon, authenticated;
