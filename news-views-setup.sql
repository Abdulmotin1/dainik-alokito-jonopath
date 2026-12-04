-- দৈনিক আলোকিত জনপথ: সংবাদ ভিউ কাউন্টার
-- Supabase SQL Editor-এ পুরো ফাইলটি একবার Run করুন।

create table if not exists public.news_view_counts (
  news_id uuid primary key references public.news_posts(id) on delete cascade,
  view_count bigint not null default 0,
  updated_at timestamptz not null default now()
);

alter table public.news_view_counts enable row level security;

revoke all on public.news_view_counts from anon, authenticated;
grant select, insert, update, delete on public.news_view_counts to service_role;

create or replace function public.record_news_view(p_news_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1 from public.news_posts
    where id = p_news_id and status = 'published'
  ) then
    return;
  end if;

  insert into public.news_view_counts(news_id, view_count, updated_at)
  values (p_news_id, 1, now())
  on conflict (news_id)
  do update set
    view_count = public.news_view_counts.view_count + 1,
    updated_at = now();
end;
$$;

create or replace function public.get_news_view_report()
returns table (
  news_id uuid,
  title text,
  category text,
  published_at timestamptz,
  views bigint
)
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.admin_users where user_id = auth.uid()
  ) then
    raise exception 'শুধু Admin এই রিপোর্ট দেখতে পারবেন';
  end if;

  return query
  select n.id, n.title, n.category, n.published_at,
         coalesce(v.view_count, 0)::bigint
  from public.news_posts n
  left join public.news_view_counts v on v.news_id = n.id
  where n.status = 'published'
  order by coalesce(v.view_count, 0) desc, n.published_at desc;
end;
$$;

revoke all on function public.record_news_view(uuid) from public;
grant execute on function public.record_news_view(uuid) to anon, authenticated;
revoke all on function public.get_news_view_report() from public, anon;
grant execute on function public.get_news_view_report() to authenticated;
