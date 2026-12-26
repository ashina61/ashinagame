-- Muhtesip: who looks at the complaints of the players, and what comes of them.
-- A complaint takes the words with it: the server itself copies what the accused last wrote where
-- the complainer could read it, so nobody can be accused with words he never wrote.
-- Muhtesip (chief) and his yardımcı read the box, warn, silence and ban. Everything they do is
-- written into a book that nobody can change. The complainer hears that his case was looked at.
-- The first one is named in the SQL editor:  select public.make_muhtesip('Oyundaki adın');

create table if not exists public.moderators (
	user_id uuid primary key references auth.users (id) on delete cascade,
	rank text not null default 'yardimci' check (rank in ('muhtesip', 'yardimci')),
	since timestamptz not null default now()
);
create table if not exists public.penalties (
	id bigserial primary key,
	user_id uuid not null references auth.users (id) on delete cascade,
	kind text not null check (kind in ('uyari', 'ad', 'sus', 'yasak')),
	reason text not null default '',
	at timestamptz not null default now(),
	until timestamptz,                  -- null: a warning, or a ban without an end
	lifted boolean not null default false,
	told boolean not null default false
);
create index if not exists penalties_user on public.penalties (user_id, at desc);
create table if not exists public.moderation_book (
	id bigserial primary key,
	keeper text not null,               -- names, so that the book outlives the accounts
	act text not null,
	target text not null default '',
	note text not null default '',
	at timestamptz not null default now()
);
alter table public.moderators enable row level security;
alter table public.penalties enable row level security;
alter table public.moderation_book enable row level security;
-- No policies: read and written only through the functions below.

alter table public.player_reports add column if not exists words jsonb not null default '[]'::jsonb;
alter table public.player_reports add column if not exists verdict text check (verdict in ('temiz', 'uyari', 'ad', 'sus', 'yasak'));
alter table public.player_reports add column if not exists answered_at timestamptz;
alter table public.player_reports add column if not exists told boolean not null default false;
create index if not exists player_reports_open on public.player_reports (target) where verdict is null;

-- --- Who may do what ------------------------------------------------------------------------------

create or replace function public._keeper_rank(p_user uuid) returns text
language sql stable security definer set search_path = public as
	$$ select rank from moderators where user_id = p_user $$;

create or replace function public._need_keeper() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
	if _keeper_rank(auth.uid()) is null then raise exception 'not allowed'; end if;
	return auth.uid();
end $$;

create or replace function public._banned(p_user uuid) returns boolean
language sql stable security definer set search_path = public as
	$$ select exists (select 1 from penalties where user_id = p_user and kind = 'yasak' and not lifted and (until is null or until > now())) $$;
create or replace function public._silenced(p_user uuid) returns boolean
language sql stable security definer set search_path = public as
	$$ select _banned(p_user) or exists (select 1 from penalties where user_id = p_user and kind = 'sus' and not lifted and until > now()) $$;

-- Every place where a player's words are kept, and his save: one guard for all of them.
create or replace function public._guard_words() returns trigger
language plpgsql security definer set search_path = public as $$
begin
	if auth.uid() is not null and _silenced(auth.uid()) then
		raise exception '%', case when _banned(auth.uid()) then 'banned' else 'silenced' end;
	end if;
	return new;
end $$;
create or replace function public._guard_save() returns trigger
language plpgsql security definer set search_path = public as $$
begin
	if _banned(new.user_id) then raise exception 'banned'; end if;
	return new;
end $$;
drop trigger if exists guard_words on public.chat_messages;
create trigger guard_words before insert on public.chat_messages for each row execute function public._guard_words();
drop trigger if exists guard_words on public.mail;
create trigger guard_words before insert on public.mail for each row execute function public._guard_words();
drop trigger if exists guard_words on public.square_topics;
create trigger guard_words before insert on public.square_topics for each row execute function public._guard_words();
drop trigger if exists guard_words on public.square_posts;
create trigger guard_words before insert on public.square_posts for each row execute function public._guard_words();
drop trigger if exists guard_words on public.alliance_messages;
create trigger guard_words before insert on public.alliance_messages for each row when (new.kind = 'chat') execute function public._guard_words();
drop trigger if exists guard_save on public.saves;
create trigger guard_save before insert or update on public.saves for each row execute function public._guard_save();

-- Who is banned can use nothing of what players do with each other.
create or replace function public._need_feature(p_id text) returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
	if auth.uid() is null then raise exception 'not signed in'; end if;
	if not coalesce((select enabled from features where id = p_id), false) then
		raise exception 'feature locked';
	end if;
	if _banned(auth.uid()) then raise exception 'banned'; end if;
	return auth.uid();
end $$;

-- --- The complaint ----------------------------------------------------------------------------------

-- The last words of a player which another one could read, newest first.
create or replace function public._words_of(p_who uuid, p_reader uuid) returns jsonb
language sql stable security definer set search_path = public as $$
	select coalesce(jsonb_agg(jsonb_build_object('where', w, 'text', body, 'at', extract(epoch from at)::bigint) order by at desc), '[]'::jsonb) from (
		select * from (
			select 'dunya' as w, body, at from chat_messages where user_id = p_who and channel = 'genel'
			union all select 'ada', m.body, m.at from chat_messages m where m.user_id = p_who and m.channel <> 'genel'
				and exists (select 1 from cities c where c.user_id = p_reader and 'ada:' || c.island_id = m.channel)
			union all select 'mektup', body, sent_at from mail where sender = p_who and recipient = p_reader
			union all select 'ittifak', a.body, a.created_at from alliance_messages a join alliance_members m on m.alliance_id = a.alliance_id and m.user_id = p_reader
				where a.user_id = p_who and a.kind = 'chat'
			union all select 'meydan', s.body, s.at from square_posts s join square_topics t on t.id = s.topic_id where s.user_id = p_who
				and exists (select 1 from cities c where c.user_id = p_reader and c.island_id = t.island_id)
		) said where at > now() - interval '7 days' order by at desc limit 8) x $$;

create or replace function public.report_player(p_name text, p_reason text, p_context text) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	other uuid := _user_by_name(p_name);
begin
	if uid is null then raise exception 'not signed in'; end if;
	if other is null then raise exception 'no such player'; end if;
	if other = uid then raise exception 'not yourself'; end if;
	if (select count(*) from player_reports where reporter = uid and created_at > now() - interval '1 hour') >= 10 then
		raise exception 'too fast';
	end if;
	-- One man, one open complaint: shouting it ten times does not make it heavier.
	if exists (select 1 from player_reports where reporter = uid and target = other and verdict is null) then
		update player_reports set reason = left(trim(p_reason), 300), context = left(coalesce(p_context, ''), 1000), words = _words_of(other, uid)
			where reporter = uid and target = other and verdict is null;
		return;
	end if;
	insert into player_reports (reporter, target, reason, context, words)
		values (uid, other, left(trim(p_reason), 300), left(coalesce(p_context, ''), 1000), _words_of(other, uid));
end $$;

-- --- The desk of the Muhtesip -----------------------------------------------------------------------

-- One case for each accused, the one with the most complaints first. Nobody sees a case about
-- himself, and one about a keeper lies only before the Muhtesip.
create or replace function public.keeper_box() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
	uid uuid := _need_keeper();
begin
	return coalesce((select jsonb_agg(c order by (c->>'count')::int desc, (c->>'since')::bigint) from (
		select jsonb_build_object('id', r.target, 'name', _player_name(r.target), 'count', count(*),
			'since', extract(epoch from min(r.created_at))::bigint,
			'reasons', jsonb_agg(distinct r.reason),
			'by', jsonb_agg(distinct _player_name(r.reporter)),
			'words', (array_agg(r.words order by r.created_at desc))[1],
			'told', (array_agg(r.context order by r.created_at desc))[1],
			'past', (select coalesce(jsonb_object_agg(kind, n), '{}'::jsonb) from (select kind, count(*) n from penalties where user_id = r.target and not lifted group by kind) q)) c
		from player_reports r where r.verdict is null and r.target <> uid
			and (_keeper_rank(r.target) is null or _keeper_rank(uid) = 'muhtesip')
		group by r.target limit 100) cases), '[]'::jsonb);
end $$;

-- p_verdict: temiz (no fault), uyari, ad (his name is taken from him), sus (p_hours), yasak (p_hours, null without an end).
create or replace function public.keeper_judge(p_target uuid, p_verdict text, p_hours int, p_reason text) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_keeper();
	chief boolean := _keeper_rank(uid) = 'muhtesip';
	why text := left(trim(coalesce(p_reason, '')), 300);
	was text := _player_name(p_target);
	n int := 0;
begin
	if p_verdict is null or p_verdict not in ('temiz', 'uyari', 'ad', 'sus', 'yasak') then raise exception 'bad verdict'; end if;
	if p_target = uid then raise exception 'not yourself'; end if;
	if was is null then raise exception 'no such player'; end if;
	if _keeper_rank(p_target) is not null and not chief then raise exception 'not allowed'; end if;
	if p_verdict = 'yasak' and not chief then raise exception 'not allowed'; end if;
	if p_verdict = 'sus' and (p_hours is null or p_hours not between 1 and 720 or (not chief and p_hours > 168)) then raise exception 'bad verdict'; end if;
	if p_verdict = 'yasak' and p_hours is not null and p_hours not between 1 and 8760 then raise exception 'bad verdict'; end if;
	if p_verdict <> 'temiz' then
		if why = '' then raise exception 'no reason'; end if;
		insert into penalties (user_id, kind, reason, until) values (p_target, p_verdict, why,
			case when p_verdict in ('sus', 'yasak') and p_hours is not null then now() + make_interval(hours => p_hours) end);
	end if;
	if p_verdict = 'ad' then
		loop
			n := n + 1;
			begin
				update profiles set name = 'Bey ' || (1000 + floor(random() * 99000))::int where id = p_target;
				exit;
			exception when unique_violation then
				if n > 20 then raise; end if;
			end;
		end loop;
	end if;
	update player_reports set verdict = p_verdict, answered_at = now() where target = p_target and verdict is null;
	insert into moderation_book (keeper, act, target, note) values (_player_name(uid), p_verdict || coalesce(':' || p_hours, ''), was, why);
end $$;

-- Penalties that are still in force.
create or replace function public.keeper_penalties() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
	perform _need_keeper();
	return coalesce((select jsonb_agg(jsonb_build_object('id', id, 'name', _player_name(user_id), 'kind', kind, 'reason', reason,
		'until', extract(epoch from until)::bigint) order by at desc)
		from (select * from penalties where kind in ('sus', 'yasak') and not lifted and (until is null or until > now()) order by at desc limit 200) x), '[]'::jsonb);
end $$;

create or replace function public.keeper_lift(p_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_keeper();
	x penalties;
begin
	select * into x from penalties where id = p_id and not lifted;
	if not found then raise exception 'no such penalty'; end if;
	if x.user_id = uid or (x.kind = 'yasak' and _keeper_rank(uid) <> 'muhtesip') then raise exception 'not allowed'; end if;
	update penalties set lifted = true where id = p_id;
	insert into moderation_book (keeper, act, target, note) values (_player_name(uid), 'af', _player_name(x.user_id), x.kind);
end $$;

create or replace function public.keeper_book() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
	perform _need_keeper();
	return coalesce((select jsonb_agg(jsonb_build_object('keeper', keeper, 'act', act, 'target', target, 'note', note, 'at', extract(epoch from at)::bigint) order by id desc)
		from (select * from moderation_book order by id desc limit 100) x), '[]'::jsonb);
end $$;

create or replace function public.keeper_men() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
	perform _need_keeper();
	return (select jsonb_agg(jsonb_build_object('name', _player_name(user_id), 'rank', rank) order by rank, since) from moderators);
end $$;

create or replace function public.keeper_appoint(p_name text, p_on boolean) returns void
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := _need_keeper();
	other uuid := _user_by_name(p_name);
begin
	if _keeper_rank(uid) <> 'muhtesip' then raise exception 'not allowed'; end if;
	if other is null then raise exception 'no such player'; end if;
	if other = uid then raise exception 'not yourself'; end if;
	if p_on then
		insert into moderators (user_id) values (other) on conflict do nothing;
	else
		delete from moderators where user_id = other and rank = 'yardimci';
	end if;
	if found then
		insert into moderation_book (keeper, act, target) values (_player_name(uid), case when p_on then 'atama' else 'azil' end, _player_name(other));
	end if;
end $$;

-- Only from the SQL editor: the first Muhtesip, or another one.
create or replace function public.make_muhtesip(p_name text) returns text
language plpgsql security definer set search_path = public as $$
declare
	who uuid := _user_by_name(p_name);
begin
	if who is null then raise exception 'no such player'; end if;
	insert into moderators (user_id, rank) values (who, 'muhtesip') on conflict (user_id) do update set rank = 'muhtesip';
	insert into moderation_book (keeper, act, target) values ('Kurucu', 'muhtesip', _player_name(who));
	return _player_name(who) || ' artık Muhtesip';
end $$;

-- --- What a player hears --------------------------------------------------------------------------

-- His rank as a keeper, whether he may speak and play, and the news he has not heard yet: his
-- penalties, and that his complaints were looked at (not what the other one got).
create or replace function public.my_standing() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
	uid uuid := auth.uid();
	news jsonb;
	answers jsonb;
begin
	if uid is null then raise exception 'not signed in'; end if;
	with t as (update penalties set told = true where user_id = uid and not told and not lifted returning kind, reason, until, at)
		select coalesce(jsonb_agg(jsonb_build_object('kind', kind, 'reason', reason, 'until', extract(epoch from until)::bigint) order by at), '[]'::jsonb) into news from t;
	with t as (update player_reports set told = true where reporter = uid and verdict is not null and not told returning target, verdict)
		select coalesce(jsonb_agg(jsonb_build_object('name', _player_name(target), 'fault', verdict <> 'temiz')), '[]'::jsonb) into answers from t;
	return jsonb_build_object('rank', coalesce(_keeper_rank(uid), ''), 'name', _player_name(uid), 'news', news, 'answers', answers,
		'waiting', case when _keeper_rank(uid) is null then 0 else jsonb_array_length(keeper_box()) end,
		'silenced', (select extract(epoch from max(until))::bigint from penalties where user_id = uid and kind = 'sus' and not lifted and until > now()),
		'banned', _banned(uid),
		'banned_until', case when not exists (select 1 from penalties where user_id = uid and kind = 'yasak' and not lifted and until is null)
			then (select extract(epoch from max(until))::bigint from penalties where user_id = uid and kind = 'yasak' and not lifted and until > now()) end,
		'reason', (select reason from penalties where user_id = uid and kind = 'yasak' and not lifted and (until is null or until > now()) order by until desc nulls first limit 1));
end $$;

revoke all on function public._keeper_rank(uuid), public._need_keeper(), public._banned(uuid), public._silenced(uuid), public._guard_words(), public._guard_save(),
	public._words_of(uuid, uuid), public.make_muhtesip(text) from public, anon, authenticated;
revoke all on function public.keeper_box(), public.keeper_judge(uuid, text, int, text), public.keeper_penalties(), public.keeper_lift(bigint),
	public.keeper_book(), public.keeper_men(), public.keeper_appoint(text, boolean), public.my_standing() from public, anon;
grant execute on function public.keeper_box(), public.keeper_judge(uuid, text, int, text), public.keeper_penalties(), public.keeper_lift(bigint),
	public.keeper_book(), public.keeper_men(), public.keeper_appoint(text, boolean), public.my_standing() to authenticated;
