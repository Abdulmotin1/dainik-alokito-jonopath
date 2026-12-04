-- দৈনিক আলোকিত জনপথ: মাসিক বিজ্ঞাপন ব্যবস্থাপনা
create extension if not exists pgcrypto;

create table if not exists public.advertisements (
 id uuid primary key default gen_random_uuid(),
 company_name text not null,
 image_url text not null,
 target_url text not null,
 placement text not null check (placement in ('header','sidebar','inline','footer')),
 start_date date not null default current_date,
 end_date date not null,
 is_active boolean not null default true,
 created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(),
 constraint advertisement_dates_valid check (end_date > start_date)
);

alter table public.advertisements enable row level security;

create or replace function public.is_news_admin()
returns boolean
language sql
security definer
set search_path = public
stable
as $$
 select exists (select 1 from public.admin_users where user_id = auth.uid());
$$;

drop policy if exists "Public can read current active advertisements" on public.advertisements;
create policy "Public can read current active advertisements"
on public.advertisements for select to anon, authenticated
using (is_active = true and current_date >= start_date and current_date <= end_date);

drop policy if exists "Admins can read all advertisements" on public.advertisements;
create policy "Admins can read all advertisements"
on public.advertisements for select to authenticated
using (public.is_news_admin());

drop policy if exists "Admins can insert advertisements" on public.advertisements;
create policy "Admins can insert advertisements"
on public.advertisements for insert to authenticated
with check (public.is_news_admin() and (created_by is null or created_by = auth.uid()));

drop policy if exists "Admins can update advertisements" on public.advertisements;
create policy "Admins can update advertisements"
on public.advertisements for update to authenticated
using (public.is_news_admin())
with check (public.is_news_admin());

drop policy if exists "Admins can delete advertisements" on public.advertisements;
create policy "Admins can delete advertisements"
on public.advertisements for delete to authenticated
using (public.is_news_admin());

grant select on public.advertisements to anon, authenticated;
grant insert, update, delete on public.advertisements to authenticated;
