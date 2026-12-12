begin;
create or replace function public.travel_gps_names_v171() returns table(user_id uuid,full_name text)
language sql stable security definer set search_path='' as $$
select m.user_id, coalesce(nullif(u.raw_user_meta_data->>'full_name',''),nullif(u.raw_user_meta_data->>'name',''),initcap(replace(m.username,'.',' ')))
from public.family_access m join auth.users u on u.id=m.user_id
where exists(select 1 from public.family_access me where me.user_id=auth.uid() and me.family_id=m.family_id and me.role in ('admin','traveler','viewer'))
and m.role in ('admin','traveler') and public.travel_active(m.family_id);
$$;
create or replace function public.travel_delete_gps_v171(record_id bigint) returns boolean
language plpgsql security definer set search_path='' as $$
declare f uuid; affected integer;
begin
 select family_id into f from public.family_access where user_id=auth.uid() and role='admin';
 if f is null then raise exception 'Forbidden' using errcode='42501'; end if;
 delete from public.location_history where id=record_id and family_id=f;
 get diagnostics affected = row_count;
 return affected=1;
end; $$;
revoke all on function public.travel_gps_names_v171(),public.travel_delete_gps_v171(bigint) from public,anon,authenticated;
grant execute on function public.travel_gps_names_v171(),public.travel_delete_gps_v171(bigint) to authenticated;
commit;
