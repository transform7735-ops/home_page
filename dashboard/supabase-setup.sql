-- 라르마이 대시보드 : Supabase 대시보드 > SQL Editor 의 "새 쿼리"에 이 내용만 붙여넣고 Run 하세요.
-- 여러 번 실행해도 괜찮고, 일기장·자료실·독서클럽·책 소감에는 영향이 없습니다.

-- 할 일: 하나하나 공개/비공개를 정합니다. 기본은 비공개.
create table if not exists public.dashboard_todos (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  text       text not null check (char_length(text) between 1 and 500),
  done       boolean not null default false,
  is_public  boolean not null default false,
  created_at timestamptz not null default now()
);

-- 명언은 누구나 보고, 프로젝트는 주인만 봅니다.
create table if not exists public.dashboard_quotes (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  text       text not null check (char_length(text) between 1 and 2000),
  author     text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.dashboard_projects (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name        text not null check (char_length(name) between 1 and 200),
  description text not null default '',
  link        text not null default '',
  status      text not null default '진행중' check (status in ('진행중', '대기', '완료')),
  created_at  timestamptz not null default now()
);

alter table public.dashboard_todos    enable row level security;
alter table public.dashboard_quotes   enable row level security;
alter table public.dashboard_projects enable row level security;

revoke all on public.dashboard_todos, public.dashboard_quotes, public.dashboard_projects from anon, authenticated;
grant select, insert, update, delete
  on public.dashboard_todos, public.dashboard_quotes, public.dashboard_projects to authenticated;
-- 방문자는 이 칸들만, 그중 아래 규칙이 허락한 항목만 읽습니다.
grant select (id, text, done, is_public, created_at) on public.dashboard_todos to anon;
grant select (id, text, author, created_at) on public.dashboard_quotes to anon;

-- 내 것은 나만 쓰고, 고치고, 지웁니다.
drop policy if exists "dashboard owner todos" on public.dashboard_todos;
create policy "dashboard owner todos" on public.dashboard_todos for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

drop policy if exists "dashboard owner quotes" on public.dashboard_quotes;
create policy "dashboard owner quotes" on public.dashboard_quotes for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

drop policy if exists "dashboard owner projects" on public.dashboard_projects;
create policy "dashboard owner projects" on public.dashboard_projects for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- 공개로 정한 할 일과 모든 명언은 누구나 읽습니다.
drop policy if exists "dashboard public todos" on public.dashboard_todos;
create policy "dashboard public todos" on public.dashboard_todos for select to anon
  using (is_public);

drop policy if exists "dashboard public quotes" on public.dashboard_quotes;
create policy "dashboard public quotes" on public.dashboard_quotes for select to anon
  using (true);

select '대시보드 저장소 준비 완료' as 결과;
