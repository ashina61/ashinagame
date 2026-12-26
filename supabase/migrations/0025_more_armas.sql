-- Sixty armas and twenty colours. The client keeps the lists (GameState.EMBLEMS, FLAG_COLORS) and shows
-- the first ones for what it does not know, so the server only looks at the shape from now on.
alter table public.profiles drop constraint if exists profiles_flag_check;
alter table public.profiles add constraint profiles_flag_check check (flag between 0 and 63);
alter table public.profiles drop constraint if exists profiles_emblem_check;
alter table public.profiles add constraint profiles_emblem_check check (emblem ~ '^[a-z]{1,16}$');
alter table public.alliances drop constraint if exists alliances_flag_check;
alter table public.alliances add constraint alliances_flag_check check (flag between -1 and 63);
