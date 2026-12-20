-- Only a trusted world service may fill this projection from verified Kervansaray
-- levels. Never trust the editable save. One point is reserved for membership.
create table public.diplomacy_budget(
 user_id uuid primary key references public.profiles(id) on delete cascade,
 points int not null check(points >= 0)
);
alter table public.diplomacy_budget enable row level security;
revoke all on public.diplomacy_budget from public, anon, authenticated;
alter table public.alliance_members add column pledged int not null default 0 check(pledged between 0 and 47);

create function public.alliance_limits() returns jsonb
language sql stable security definer set search_path = '' as $$
 select coalesce(jsonb_object_agg(id::text,cap),'{}'::jsonb) || jsonb_build_object('available',
  coalesce((select greatest(0, b.points-1-m.pledged) from public.alliance_members m
  join public.diplomacy_budget b using(user_id) where m.user_id=auth.uid()),0))
 from (select a.id, least(50,greatest(count(m.user_id),3+coalesce(sum(m.pledged),0))) cap
 from public.alliances a left join public.alliance_members m on m.alliance_id=a.id group by a.id) q
$$;

create function public.alliance_pledge() returns void
language plpgsql security definer set search_path = '' as $$
declare g bigint := public.my_alliance();
begin
 if g is null then raise exception 'not allowed'; end if;
 perform 1 from public.alliances where id=g for update;
 if (select coalesce(sum(pledged),0) from public.alliance_members where alliance_id=g)>=47 then
  raise exception 'alliance full';
 end if;
 update public.alliance_members m set pledged=pledged+1 from public.diplomacy_budget b
 where m.user_id=auth.uid() and m.alliance_id=g and b.user_id=m.user_id and m.pledged+1 < b.points;
 if not found then raise exception 'not allowed'; end if;
 perform public._alliance_notice(g,public._player_name(auth.uid()) || ' bir diplomasi puanı aktardı.');
end $$;
revoke all on function public.alliance_limits(), public.alliance_pledge() from public,anon;
grant execute on function public.alliance_limits(), public.alliance_pledge() to authenticated;

create or replace function public._alliance_add(p_alliance bigint, p_user uuid, p_rank text) returns void
language plpgsql security definer set search_path = '' as $$
begin
 perform 1 from public.alliances where id=p_alliance for update;
 if (select count(*) >= least(50,3+coalesce(sum(pledged),0)) from public.alliance_members where alliance_id=p_alliance) then
  raise exception 'alliance full';
 end if;
 insert into public.alliance_members(user_id, alliance_id, rank) values(p_user,p_alliance,p_rank);
 delete from public.alliance_applications where user_id=p_user;
 perform public._alliance_notice(p_alliance,public._player_name(p_user) || ' ittifaka katıldı.');
end $$;
revoke all on function public._alliance_add(bigint,uuid,text) from public,anon,authenticated;
