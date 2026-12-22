-- Supabase 대시보드 > SQL Editor 에 붙여넣고 Run 하세요.
create table if not exists public.comments (
  id bigint generated always as identity primary key,
  post_id text not null,
  name text not null check (char_length(name) between 1 and 30),
  body text not null check (char_length(body) between 1 and 1000),
  created_at timestamptz not null default now()
);
create index if not exists comments_post_id_idx on public.comments (post_id, created_at);

alter table public.comments enable row level security;

-- 2026-05-30 이후 만든 프로젝트는 표가 API에 자동 공개되지 않으므로 권한을 직접 줍니다.
grant select, insert on public.comments to anon;

-- 누구나 읽기·쓰기 가능, 수정·삭제는 불가(관리자는 대시보드에서 삭제)
create policy "comments read"   on public.comments for select to anon using (true);
create policy "comments insert" on public.comments for insert to anon with check (true);
