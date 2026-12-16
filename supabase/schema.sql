-- Run once in a new Supabase project.
create table public.profiles(id uuid primary key references auth.users(id) on delete cascade, role text not null default 'public' check(role in ('public','worker','operator','admin')));
alter table public.profiles enable row level security;
create policy own_profile on public.profiles for select to authenticated using(id=auth.uid());
create function public.my_role() returns text language sql stable security definer set search_path=public as $$ select coalesce((select role from public.profiles where id=auth.uid()),'public') $$;
revoke all on function public.my_role() from public;
grant execute on function public.my_role() to authenticated;
create function public.new_profile() returns trigger language plpgsql security definer set search_path=public as $$ begin insert into public.profiles(id) values(new.id); return new; end $$;
create trigger new_profile after insert on auth.users for each row execute function public.new_profile();
create table public.cloud_reports(id uuid primary key default gen_random_uuid(), owner uuid not null default auth.uid() references auth.users(id), kind text not null check(kind in ('public','worker')), location text not null check(length(location)<=150), description text not null check(length(description) between 1 and 2000), severity text not null check(severity in ('low','medium','high','critical')), status text not null default 'new' check(status in ('new','verified','progress','resolved','rejected')), created_at timestamptz not null default now());
alter table public.cloud_reports enable row level security;
create policy report_read on public.cloud_reports for select to authenticated using(owner=auth.uid() or public.my_role() in ('operator','admin'));
create policy report_create on public.cloud_reports for insert to authenticated with check(owner=auth.uid() and status='new' and (kind='public' or public.my_role() in ('worker','operator','admin')));
create policy report_update on public.cloud_reports for update to authenticated using(public.my_role() in ('operator','admin')) with check(public.my_role() in ('operator','admin'));
revoke update on public.cloud_reports from authenticated;
grant update(status) on public.cloud_reports to authenticated;
alter publication supabase_realtime add table public.cloud_reports;
-- Assign roles manually in SQL editor after account registration:
-- update public.profiles set role='operator' where id='USER_UUID';
