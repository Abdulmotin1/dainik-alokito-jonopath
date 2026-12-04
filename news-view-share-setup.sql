-- সংবাদ পাতায় ভিউ ও শেয়ার সংখ্যা দেখানোর সেটআপ
-- আগের news-views-setup.sql চালানো থাকলে এই ফাইলটি চালালেই হবে।

create table if not exists public.news_share_counts (
  news_id uuid primary key references public.news_posts(id) on delete cascade,
  share_count bigint not null default 0,
  updated_at timestamptz not null default now()
);
alter table public.news_share_counts enable row level security;
revoke all on public.news_share_counts from anon, authenticated;
grant select, insert, update, delete on public.news_share_counts to service_role;

create or replace function public.record_news_share(p_news_id uuid)
returns void language plpgsql security definer set search_path=public as $$
begin
 if not exists(select 1 from public.news_posts where id=p_news_id and status='published') then return; end if;
 insert into public.news_share_counts(news_id,share_count,updated_at) values(p_news_id,1,now())
 on conflict(news_id) do update set share_count=public.news_share_counts.share_count+1,updated_at=now();
end; $$;
revoke all on function public.record_news_share(uuid) from public;
grant execute on function public.record_news_share(uuid) to anon,authenticated;

create or replace function public.get_news_public_counts(p_news_id uuid)
returns table(views bigint, shares bigint)
language sql security definer set search_path=public as $$
 select coalesce(v.view_count,0)::bigint,coalesce(s.share_count,0)::bigint
 from public.news_posts n
 left join public.news_view_counts v on v.news_id=n.id
 left join public.news_share_counts s on s.news_id=n.id
 where n.id=p_news_id and n.status='published';
$$;
revoke all on function public.get_news_public_counts(uuid) from public;
grant execute on function public.get_news_public_counts(uuid) to anon,authenticated;
