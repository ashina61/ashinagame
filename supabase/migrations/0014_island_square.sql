-- Ada meydanı: the board of each island. Topics and their answers; read and written by the
-- players who have a city there. Lines of blocked players are hidden; anyone can be reported
-- with report_player (0004). Locked until the 'square' feature is opened.
insert into public.features (id, note) values ('square', 'Ada meydanı: adadaki oyuncuların konuları') on conflict do nothing;

create table if not exists public.square_topics (
	id bigserial primary key,
	island_id text not null,
	user_id uuid not null references auth.users (id) on delete cascade,
	name text not null,
	kind text not null check (kind in ('genel', 'ticaret', 'savas', 'imece')),
	title text not null check (char_length(title) between 3 and 60),
	at timestamptz not null default now(),
	last_at timestamptz not null default now(),
	last_by text not null,
	answers int not null default 0
);
create table if not exists public.square_posts (
	id bigserial primary key,
	topic_id bigint not null references public.square_topics (id) on delete cascade,
	user_id uuid not null references auth.users (id) on delete cascade,
	name text not null,
	body text not null check (char_length(body) between 1 and 400),
	at timestamptz not null default now()
);
create index if not exists square_topics_island on public.square_topics (island_id, last_at desc);
create index if not exists square_posts_topic on public.square_posts (topic_id, id);
create index if not exists square_posts_user on public.square_posts (user_id, at desc);
alter table public.square_topics enable row level security;
alter table public.square_posts enable row level security;

drop policy if exists "square readable" on public.square_topics;
create policy "square readable" on public.square_topics for select using (
	exists (select 1 from cities c where c.user_id = auth.uid() and c.island_id = square_topics.island_id)
	and not exists (select 1 from blocks b where b.user_id = auth.uid() and b.blocked = square_topics.user_id));
drop policy if exists "square posts readable" on public.square_posts;
create policy "square posts readable" on public.square_posts for select using (
	exists (select 1 from square_topics t where t.id = square_posts.topic_id)
	and not exists (select 1 from blocks b where b.user_id = auth.uid() and b.blocked = square_posts.user_id));

create or replace function public._square_pace(p_user uuid) returns void
language plpgsql stable security definer set search_path = public as $$
begin
	if exists (select 1 from square_posts where user_id = p_user and at > now() - interval '5 seconds')
		or (select count(*) from square_posts where user_id = p_user and at > now() - interval '10 minutes') >= 30 then
		raise exception 'too fast';
	end if;
end $$;

create or replace function public.square_open(p_island text, p_kind text, p_title text, p_body text) returns bigint
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('square');
	who text := _player_name(uid);
	new_id bigint;
begin
	if not exists (select 1 from cities where user_id = uid and island_id = p_island) then raise exception 'not on this island'; end if;
	perform _square_pace(uid);
	if (select count(*) from square_topics where user_id = uid and at > now() - interval '1 hour') >= 3 then raise exception 'too fast'; end if;
	insert into square_topics (island_id, user_id, name, kind, title, last_by) values (p_island, uid, who, p_kind, trim(p_title), who) returning id into new_id;
	insert into square_posts (topic_id, user_id, name, body) values (new_id, uid, who, trim(p_body));
	-- A square keeps its newest hundred topics.
	delete from square_topics where island_id = p_island and id not in
		(select id from square_topics where island_id = p_island order by last_at desc, id desc limit 100);
	return new_id;
end $$;

create or replace function public.square_say(p_topic bigint, p_body text) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('square');
	who text := _player_name(uid);
begin
	if not exists (select 1 from square_topics t join cities c on c.island_id = t.island_id where t.id = p_topic and c.user_id = uid) then
		raise exception 'no such topic';
	end if;
	perform _square_pace(uid);
	insert into square_posts (topic_id, user_id, name, body) values (p_topic, uid, who, trim(p_body));
	update square_topics set last_at = now(), last_by = who, answers = answers + 1 where id = p_topic;
end $$;

-- A player takes down his own topic, with its answers.
create or replace function public.square_drop(p_topic bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_feature('square');
begin
	delete from square_topics where id = p_topic and user_id = uid;
	if not found then raise exception 'not allowed'; end if;
end $$;

revoke all on function public._square_pace(uuid) from public, anon, authenticated;
revoke all on function public.square_open(text, text, text, text), public.square_say(bigint, text), public.square_drop(bigint) from public, anon;
grant execute on function public.square_open(text, text, text, text), public.square_say(bigint, text), public.square_drop(bigint) to authenticated;
