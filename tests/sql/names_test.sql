-- Names that cannot be seen or look like another's (0026_names.sql).
grant all on all tables in schema public to authenticated, anon;
insert into auth.users (id) values ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b');
do $$ begin
	if not (_good_name('Gülşehir') and _good_name('ÇĞİÖŞÜ çğıöşü') and _good_name('Lâle Hâtun') and _good_name('Ali''nin 2. Yurdu') and _good_name('Kara-Murat')) then raise exception 'good name refused'; end if;
	if _good_name(U&'\200B\200B\200B') or _good_name(U&'\2800\2800\2800') or _good_name(U&'\3164\3164\3164') or _good_name(U&'G\200Bül') or _good_name(U&'\041Aemal')
		or _good_name(U&'\00A0\00A0\00A0') or _good_name('...') or _good_name('123') or _good_name(' Ali') or _good_name('A×÷') or _good_name(E'Ali\nVeli') then raise exception 'bad name let in'; end if;
	if _name_key('GÜLŞEHİR') <> _name_key('Gülşehir') or _name_key('IŞIK') <> _name_key('ışık') or _name_key('Ali') = _name_key('Veli') then raise exception 'wrong key'; end if;
end $$;
set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000a', false);
do $$ begin
	begin
		perform public.join_world(U&'\200B\200B\200B');
		raise exception 'joined unseen';
	exception when check_violation then null;
	end;
end $$;
select public.join_world('Işık Bey');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000b', false);
do $$ begin
	begin
		perform public.join_world('IŞIK BEY');
		raise exception 'two players look the same';
	exception when unique_violation then null;
	end;
end $$;
select public.join_world('Bora');
do $$ begin
	if not public.claim_spot('ada_03', 'spot_01', 'city_2', 'Gülşehir') then raise exception 'claim failed'; end if;
	if not public.claim_spot('ada_03', 'spot_02', 'city_3', U&'\200B\200B') then raise exception 'claim failed'; end if;
end $$;
select public.report_cities(jsonb_build_array(
	jsonb_build_object('city_id', 'city_1', 'name', 'GÜLŞEHİR', 'level', 9),
	jsonb_build_object('city_id', 'city_2', 'name', U&'\2800\2800', 'level', 5),
	jsonb_build_object('city_id', 'city_3', 'name', 'Yeni Kale', 'level', 4)));
do $$ begin
	if (select string_agg(name || level, ',' order by city_id) from public.cities where user_id = '00000000-0000-0000-0000-00000000000b') <> 'Payitaht9,Gülşehir5,Yeni Kale4' then
		raise exception 'names of towns: %', (select string_agg(name || level, ',' order by city_id) from public.cities);
	end if;
end $$;
