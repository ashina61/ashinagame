-- Wider than in the game (0028_gates.sql): the test looks into every table, and the row rules must hold by themselves.
grant all on all tables in schema public to authenticated, anon;
begin;
insert into auth.users(id) select ('20000000-0000-0000-0000-00000000000'||i)::uuid from generate_series(1,4)i;
insert into public.profiles(id,name) select id,'Kaptan'||right(id::text,1) from auth.users where id::text like '20000000-0000-0000-0000-00000000000%';
set local role authenticated;
do $$
declare prefix text:='20000000-0000-0000-0000-00000000000'; g bigint; w int; keys text[]; st jsonb; k text;
begin
 perform set_config('request.jwt.claim.sub',prefix||'1',true);
 g:=public.alliance_create('GRV','Görev Ehli','',true);
 for i in 2..3 loop
  perform set_config('request.jwt.claim.sub',prefix||i,true);
  perform public.alliance_join(g);
 end loop;
 perform set_config('request.jwt.claim.sub',prefix||'1',true);
 w:=floor((extract(epoch from now()) + 3*3600 - 4*86400)/604800)::int;
 st:=public.alliance_tasks_state(w);
 if jsonb_array_length(st->'rows') <> 3 or st->'rows'->0->>'key' <> 'hazine' then raise exception 'three goals: %', st; end if;
 select array_agg(x->>'key') into keys from jsonb_array_elements(st->'rows') x;
 if keys[2] = keys[3] then raise exception 'distinct goals'; end if;
 -- Wrong week, foreign goal, too much at once, outsiders.
 begin perform public.alliance_task_add(w+1,'hazine',100); raise exception 'week';
 exception when others then if sqlerrm <> 'wrong week' then raise; end if; end;
 select t into k from unnest(array['builds','trained','researched','donated','trades','raids_won']) t where not t = any(keys) limit 1;
 begin perform public.alliance_task_add(w,k,1); raise exception 'foreign';
 exception when others then if sqlerrm <> 'not allowed' then raise; end if; end;
 begin perform public.alliance_task_add(w,'hazine',60000); raise exception 'cap';
 exception when others then if sqlerrm <> 'not allowed' then raise; end if; end;
 -- Not done yet.
 perform public.alliance_task_add(w,'hazine',5000);
 begin perform public.alliance_task_claim(w,'hazine'); raise exception 'early';
 exception when others then if sqlerrm <> 'task not done' then raise; end if; end;
 -- Two members fill the goal (3 members × 3000 = 9000).
 perform set_config('request.jwt.claim.sub',prefix||'2',true);
 perform public.alliance_task_add(w,'hazine',4000);
 st:=public.alliance_tasks_state(w);
 if (st->'rows'->0->>'total')::int <> 9000 or (st->'rows'->0->>'mine')::int <> 4000 then raise exception 'totals: %', st; end if;
 perform public.alliance_task_claim(w,'hazine');
 begin perform public.alliance_task_claim(w,'hazine'); raise exception 'twice';
 exception when others then if sqlerrm <> 'already claimed' then raise; end if; end;
 -- Member 3 did nothing: no reward.
 perform set_config('request.jwt.claim.sub',prefix||'3',true);
 begin perform public.alliance_task_claim(w,'hazine'); raise exception 'freeloader';
 exception when others then if sqlerrm <> 'share too small' then raise; end if; end;
 -- The chest needs all three.
 begin perform public.alliance_task_claim(w,'bonus'); raise exception 'chest';
 exception when others then if sqlerrm <> 'task not done' then raise; end if; end;
 -- Member 1 finishes the other two and opens the chest.
 perform set_config('request.jwt.claim.sub',prefix||'1',true);
 perform public.alliance_task_claim(w,'hazine');
 foreach k in array keys[2:3] loop
  perform public.alliance_task_add(w,k,(select least(step_cap, per_member*3) from public.alliance_task_defs where key=k));
  while (public.alliance_tasks_state(w)->'rows'->(array_position(keys,k)-1)->>'total')::int < (select per_member*3 from public.alliance_task_defs where key=k) loop
   perform set_config('request.jwt.claim.sub',prefix||'2',true);
   perform public.alliance_task_add(w,k,(select step_cap from public.alliance_task_defs where key=k));
   perform set_config('request.jwt.claim.sub',prefix||'1',true);
  end loop;
  perform public.alliance_task_claim(w,k);
 end loop;
 perform public.alliance_task_claim(w,'bonus');
 st:=public.alliance_tasks_state(w);
 if jsonb_array_length(st->'claimed') <> 4 then raise exception 'claims: %', st; end if;
 if jsonb_array_length(st->'board') <> 3 then raise exception 'board: %', st; end if;
 -- Outsiders see nothing.
 perform set_config('request.jwt.claim.sub',prefix||'4',true);
 begin perform public.alliance_tasks_state(w); raise exception 'outsider';
 exception when others then if sqlerrm <> 'not in an alliance' then raise; end if; end;
end $$;
reset role;
do $$ begin
 if not exists (select 1 from public.alliance_messages where body like 'Görev tamamlandı:%') then raise exception 'notice'; end if;
end $$;
rollback;
