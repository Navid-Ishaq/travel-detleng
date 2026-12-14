begin;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('travel-family-slides-v174','travel-family-slides-v174',false,20971520,array['image/jpeg','image/png','image/webp','image/gif','image/bmp'])
on conflict(id) do update set public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
create or replace function public.travel_slides_access_v174(object_name text, write_access boolean)
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.family_access f where f.user_id=auth.uid()
 and f.family_id::text=split_part(object_name,'/',1)
 and (case when write_access then f.role='admin' else f.role in ('admin','traveler','viewer') end));
$$;
revoke all on function public.travel_slides_access_v174(text,boolean) from public,anon,authenticated;
grant execute on function public.travel_slides_access_v174(text,boolean) to authenticated;
drop policy if exists travel_slides_read_v174 on storage.objects;
create policy travel_slides_read_v174 on storage.objects for select to authenticated using (bucket_id='travel-family-slides-v174' and public.travel_slides_access_v174(name,false));
drop policy if exists travel_slides_insert_v174 on storage.objects;
create policy travel_slides_insert_v174 on storage.objects for insert to authenticated with check (bucket_id='travel-family-slides-v174' and public.travel_slides_access_v174(name,true));
drop policy if exists travel_slides_update_v174 on storage.objects;
create policy travel_slides_update_v174 on storage.objects for update to authenticated using (bucket_id='travel-family-slides-v174' and public.travel_slides_access_v174(name,true)) with check (bucket_id='travel-family-slides-v174' and public.travel_slides_access_v174(name,true));
-- Restrictive policies protect this bucket even if another permissive policy exists.
drop policy if exists travel_slides_guard_read_v174 on storage.objects;
create policy travel_slides_guard_read_v174 on storage.objects as restrictive for select to authenticated using (bucket_id<>'travel-family-slides-v174' or public.travel_slides_access_v174(name,false));
drop policy if exists travel_slides_guard_insert_v174 on storage.objects;
create policy travel_slides_guard_insert_v174 on storage.objects as restrictive for insert to authenticated with check (bucket_id<>'travel-family-slides-v174' or public.travel_slides_access_v174(name,true));
drop policy if exists travel_slides_guard_update_v174 on storage.objects;
create policy travel_slides_guard_update_v174 on storage.objects as restrictive for update to authenticated using (bucket_id<>'travel-family-slides-v174' or public.travel_slides_access_v174(name,true)) with check (bucket_id<>'travel-family-slides-v174' or public.travel_slides_access_v174(name,true));
drop policy if exists travel_slides_guard_anon_v174 on storage.objects;
create policy travel_slides_guard_anon_v174 on storage.objects as restrictive for all to anon using (bucket_id<>'travel-family-slides-v174') with check (bucket_id<>'travel-family-slides-v174');
drop policy if exists travel_slides_guard_delete_v174 on storage.objects;
create policy travel_slides_guard_delete_v174 on storage.objects as restrictive for delete to authenticated using (bucket_id<>'travel-family-slides-v174');
commit;
