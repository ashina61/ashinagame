-- Haftalık ittifak görevleri. The client (scripts/net/alliance.gd) and this file pick
-- the same three goals: the treasury plus two from a fixed list, by alliance and week.
-- Goal = per_member × members (at least 3). A member takes a goal's reward once a week
-- if the goal is reached and they did a quarter of one member's share.
-- Until the economy moves to the server the amounts come from the client, so each call
-- and each week is capped per player.

create table if not exists public.alliance_task_defs(
	key text primary key,
	title text not null,
	per_member int not null check (per_member > 0),
	step_cap int not null check (step_cap > 0),
	ord int not null
);
insert into public.alliance_task_defs(key, title, per_member, step_cap, ord) values
	('hazine', 'İttifak hazinesi', 3000, 50000, 0),
	('builds', 'Ustalar seferberliği', 5, 20, 1),
	('trained', 'Ortak talim', 30, 500, 2),
	('researched', 'İlim meclisi', 2, 5, 3),
	('donated', 'Ada ocakları', 1500, 50000, 4),
	('trades', 'Bedesten kervanı', 4, 50, 5),
	('raids_won', 'Korsan avı', 2, 10, 6)
on conflict (key) do update set title = excluded.title, per_member = excluded.per_member,
	step_cap = excluded.step_cap, ord = excluded.ord;

create table if not exists public.alliance_task_work(
	alliance_id bigint not null references public.alliances(id) on delete cascade,
	week int not null,
	key text not null references public.alliance_task_defs(key),
	user_id uuid not null references public.profiles(id) on delete cascade,
	amount int not null default 0 check (amount >= 0),
	primary key (alliance_id, week, key, user_id)
);
create table if not exists public.alliance_task_claims(
	user_id uuid not null references public.profiles(id) on delete cascade,
	week int not null,
	key text not null,
	at timestamptz not null default now(),
	primary key (user_id, week, key)
);
alter table public.alliance_task_defs enable row level security;
alter table public.alliance_task_work enable row level security;
alter table public.alliance_task_claims enable row level security;
revoke all on public.alliance_task_defs, public.alliance_task_work, public.alliance_task_claims from public, anon, authenticated;
-- The goals themselves are public, like the game's data files.
drop policy if exists "task defs readable" on public.alliance_task_defs;
create policy "task defs readable" on public.alliance_task_defs for select using (true);
grant select on public.alliance_task_defs to anon, authenticated;

-- The game week: Monday 00:00 Istanbul time.
create or replace function public._game_week() returns int
language sql stable set search_path = '' as
	$$ select floor((extract(epoch from now()) + 3 * 3600 - 4 * 86400) / 604800)::int $$;

create or replace function public._alliance_week_keys(p_alliance bigint, p_week int) returns text[]
language plpgsql immutable set search_path = '' as $$
declare
	pool text[] := array['builds', 'trained', 'researched', 'donated', 'trades', 'raids_won'];
	a int := mod(mod(p_alliance::int * 7 + p_week * 3, 6) + 6, 6);
	b int := mod(a + 1 + mod(mod(p_alliance::int + p_week, 5) + 5, 5), 6);
begin
	return array['hazine', pool[a + 1], pool[b + 1]];
end $$;

create or replace function public._alliance_task_goal(p_alliance bigint, p_key text) returns int
language sql stable security definer set search_path = '' as $$
	select d.per_member * greatest(3, (select count(*)::int from public.alliance_members where alliance_id = p_alliance))
	from public.alliance_task_defs d where d.key = p_key
$$;

create or replace function public._alliance_task_total(p_alliance bigint, p_week int, p_key text) returns int
language sql stable security definer set search_path = '' as $$
	select coalesce(sum(amount), 0)::int from public.alliance_task_work
	where alliance_id = p_alliance and week = p_week and key = p_key
$$;

-- Adds the caller's counted deeds to one of this week's goals.
create or replace function public.alliance_task_add(p_week int, p_key text, p_amount int) returns void
language plpgsql security definer set search_path = '' as $$
declare
	g bigint := public.my_alliance();
	d public.alliance_task_defs;
	before int;
	goal int;
begin
	if g is null then raise exception 'not in an alliance'; end if;
	if p_week <> public._game_week() then raise exception 'wrong week'; end if;
	if not (p_key = any(public._alliance_week_keys(g, p_week))) then raise exception 'not allowed'; end if;
	select * into d from public.alliance_task_defs where key = p_key;
	if p_amount is null or p_amount < 1 or p_amount > d.step_cap then raise exception 'not allowed'; end if;
	perform 1 from public.alliances where id = g for update;
	before := public._alliance_task_total(g, p_week, p_key);
	insert into public.alliance_task_work(alliance_id, week, key, user_id, amount)
		values (g, p_week, p_key, auth.uid(), least(p_amount, d.per_member * 6))
	on conflict (alliance_id, week, key, user_id)
		do update set amount = least(public.alliance_task_work.amount + p_amount, d.per_member * 6);
	goal := public._alliance_task_goal(g, p_key);
	if before < goal and public._alliance_task_total(g, p_week, p_key) >= goal then
		perform public._alliance_notice(g, 'Görev tamamlandı: ' || d.title || '. Payını yapan herkes ödülünü alabilir.');
	end if;
end $$;

-- This week's totals, the caller's share, the caller's rewards and who did the most.
create or replace function public.alliance_tasks_state(p_week int) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare g bigint := public.my_alliance();
begin
	if g is null then raise exception 'not in an alliance'; end if;
	return jsonb_build_object(
		'rows', (select coalesce(jsonb_agg(jsonb_build_object('key', k,
			'total', public._alliance_task_total(g, p_week, k),
			'mine', coalesce((select amount from public.alliance_task_work w where w.alliance_id = g and w.week = p_week and w.key = k and w.user_id = auth.uid()), 0))), '[]'::jsonb)
			from unnest(public._alliance_week_keys(g, p_week)) k),
		'claimed', (select coalesce(jsonb_agg(key), '[]'::jsonb) from public.alliance_task_claims where user_id = auth.uid() and week = p_week),
		'board', (select coalesce(jsonb_agg(jsonb_build_object('name', p.name, 'amount', s.points, 'me', m.user_id = auth.uid()) order by s.points desc), '[]'::jsonb)
			from public.alliance_members m join public.profiles p on p.id = m.user_id
			cross join lateral (select coalesce(round(sum(w.amount * 10.0 / d.per_member)), 0)::int points
				from public.alliance_task_work w join public.alliance_task_defs d using (key)
				where w.alliance_id = g and w.week = p_week and w.user_id = m.user_id) s
			where m.alliance_id = g));
end $$;

-- Records that the caller took a goal's reward ('bonus' = the chest for all three).
-- The goods themselves are paid by the client until the economy is on the server.
create or replace function public.alliance_task_claim(p_week int, p_key text) returns void
language plpgsql security definer set search_path = '' as $$
declare
	g bigint := public.my_alliance();
	keys text[];
	per int;
begin
	if g is null then raise exception 'not in an alliance'; end if;
	if p_week <> public._game_week() then raise exception 'wrong week'; end if;
	keys := public._alliance_week_keys(g, p_week);
	if exists (select 1 from public.alliance_task_claims where user_id = auth.uid() and week = p_week and key = p_key) then
		raise exception 'already claimed';
	end if;
	if p_key = 'bonus' then
		if (select count(*) from public.alliance_task_claims where user_id = auth.uid() and week = p_week and key = any(keys)) < 3 then
			raise exception 'task not done';
		end if;
	else
		if not (p_key = any(keys)) then raise exception 'not allowed'; end if;
		if public._alliance_task_total(g, p_week, p_key) < public._alliance_task_goal(g, p_key) then
			raise exception 'task not done';
		end if;
		select per_member into per from public.alliance_task_defs where key = p_key;
		if coalesce((select amount from public.alliance_task_work where alliance_id = g and week = p_week and key = p_key and user_id = auth.uid()), 0)
			< ceil(per * 0.25) then
			raise exception 'share too small';
		end if;
	end if;
	insert into public.alliance_task_claims(user_id, week, key) values (auth.uid(), p_week, p_key);
end $$;

revoke all on function public._game_week(), public._alliance_week_keys(bigint, int), public._alliance_task_goal(bigint, text),
	public._alliance_task_total(bigint, int, text) from public, anon, authenticated;
revoke all on function public.alliance_task_add(int, text, int), public.alliance_tasks_state(int), public.alliance_task_claim(int, text) from public, anon;
grant execute on function public.alliance_task_add(int, text, int), public.alliance_tasks_state(int), public.alliance_task_claim(int, text) to authenticated;
