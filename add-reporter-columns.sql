-- Supabase SQL Editor-এ একবার চালান
alter table public.news_posts
  add column if not exists reporter_name text,
  add column if not exists reporter_designation text,
  add column if not exists reporter_location text;
