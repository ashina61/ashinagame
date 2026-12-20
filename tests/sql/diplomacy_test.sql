begin;
insert into auth.users(id) select ('10000000-0000-0000-0000-00000000000'||i)::uuid from generate_series(1,4)i;
insert into public.profiles(id,name) select id,'Elçi'||right(id::text,1) from auth.users where id::text like '10000000-0000-0000-0000-00000000000%';
insert into public.diplomacy_budget values ('10000000-0000-0000-0000-000000000001',3);
set local role authenticated;
do $$
declare prefix text:='10000000-0000-0000-0000-00000000000'; g bigint;
begin
 perform set_config('request.jwt.claim.sub',prefix||'1',true);
 g:=public.alliance_create('LAL','Lale','',true);
 for i in 2..3 loop
  perform set_config('request.jwt.claim.sub',prefix||i,true);
  perform public.alliance_join(g);
 end loop;
 perform set_config('request.jwt.claim.sub',prefix||'4',true);
 begin
  perform public.alliance_join(g);
  raise exception 'over capacity';
 exception when others then if sqlerrm <> 'alliance full' then raise; end if; end;
 perform set_config('request.jwt.claim.sub',prefix||'1',true);
 perform public.alliance_pledge();
 if (public.alliance_limits()->>g::text)::int is distinct from 4 then raise exception 'capacity'; end if;
 perform public.alliance_pledge();
 begin
  perform public.alliance_pledge();
  raise exception 'double spend';
 exception when others then if sqlerrm <> 'not allowed' then raise; end if; end;
 perform set_config('request.jwt.claim.sub',prefix||'4',true);
 perform public.alliance_join(g);
end $$;
rollback;
