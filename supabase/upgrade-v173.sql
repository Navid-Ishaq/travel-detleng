begin;
create table if not exists public.travel_banner_defaults_v173 (
 family_id uuid primary key,
 mode text not null check (mode in ('A','B','C'))
);
alter table public.travel_banner_defaults_v173 enable row level security;
revoke all on public.travel_banner_defaults_v173 from public, anon, authenticated;
create or replace function public.travel_banner_get_v173() returns text
language plpgsql stable security definer set search_path='' as $$
declare f uuid; v text;
begin
 select family_id into f from public.family_access where user_id=auth.uid() and role in ('admin','traveler','viewer');
 if f is null then raise exception 'Forbidden' using errcode='42501'; end if;
 select mode into v from public.travel_banner_defaults_v173 where family_id=f;
 return coalesce(v,'C');
end; $$;
create or replace function public.travel_banner_set_v173(new_mode text) returns text
language plpgsql security definer set search_path='' as $$
declare f uuid;
begin
 select family_id into f from public.family_access where user_id=auth.uid() and role='admin';
 if f is null then raise exception 'Forbidden' using errcode='42501'; end if;
 if new_mode is null or new_mode not in ('A','B','C') then raise exception 'Invalid mode'; end if;
 insert into public.travel_banner_defaults_v173(family_id,mode) values(f,new_mode) on conflict(family_id) do update set mode=excluded.mode;
 return new_mode;
end; $$;
revoke all on function public.travel_banner_get_v173(), public.travel_banner_set_v173(text) from public,anon,authenticated;
grant execute on function public.travel_banner_get_v173(), public.travel_banner_set_v173(text) to authenticated;
commit;
