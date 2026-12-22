-- 라르마이 일기장 : Supabase 대시보드 > SQL Editor 에 붙여넣고 Run 하세요.
-- (책 소감 comments 표와 같은 프로젝트에 만들어도 서로 영향이 없습니다.)
create table if not exists public.diary_entries (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  entry_date  date not null default (now() at time zone 'Asia/Seoul')::date,
  title       text not null default '',
  body        text not null default '',
  mood        text,                       -- 이모지 한 개 (선택)
  is_public   boolean not null default false,  -- 기본은 비공개
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index if not exists diary_entries_date_idx on public.diary_entries (entry_date desc);

-- 수정 시각 자동 갱신
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at = now(); return new; end $$;
drop trigger if exists diary_touch on public.diary_entries;
create trigger diary_touch before update on public.diary_entries
for each row execute function public.touch_updated_at();

-- 2026-05-30 이후 만든 프로젝트는 표가 API에 자동 공개되지 않으므로 권한을 직접 줍니다.
-- 실제로 누가 어떤 글을 볼 수 있는지는 아래 RLS 규칙이 정합니다.
grant select on public.diary_entries to anon;
grant select, insert, update, delete on public.diary_entries to authenticated;

-- 행 단위 보안(RLS): 내 글은 나만 쓰고 고치고, 공개 글만 누구나 읽기
alter table public.diary_entries enable row level security;

drop policy if exists "owner full access" on public.diary_entries;
create policy "owner full access" on public.diary_entries
  for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "anyone reads public" on public.diary_entries;
create policy "anyone reads public" on public.diary_entries
  for select to anon, authenticated
  using (is_public = true);
