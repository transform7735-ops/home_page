-- 라르 독서클럽 : Supabase 대시보드 > SQL Editor 의 "새 쿼리"에 이 내용만 붙여넣고 Run 하세요.
-- 여러 번 실행해도 괜찮고, 일기장·책 소감·자료실에는 영향이 없습니다.
create extension if not exists pgcrypto with schema extensions;

-- 운영자와 모임 암호 (암호는 되돌릴 수 없는 형태로만 저장하고, 밖에서는 이 표를 읽을 수 없습니다)
create table if not exists public.club_private (
  id         int primary key default 1 check (id = 1),
  owner_id   uuid not null references auth.users(id) on delete cascade,
  code_hash  text,
  fail_count int not null default 0,
  fail_since timestamptz not null default now()
);
alter table public.club_private enable row level security;
revoke all on public.club_private from anon, authenticated;

-- 운영자 = 이 프로젝트에 가장 먼저 등록된 사용자(일기장 주인)
do $$ begin
  if not exists (select 1 from auth.users) then
    raise exception '등록된 사용자가 없습니다. 일기장 계정을 먼저 만든 뒤 다시 실행하세요.';
  end if;
end $$;
insert into public.club_private (id, owner_id)
select 1, id from auth.users order by created_at limit 1
on conflict (id) do nothing;

create or replace function public.club_is_owner() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.club_private where owner_id = auth.uid());
$$;

-- 읽는 책
create table if not exists public.club_books (
  id            bigint generated always as identity primary key,
  title         text not null check (char_length(title) between 1 and 100),
  author        text not null default '' check (char_length(author) <= 100),
  publisher     text not null default '' check (char_length(publisher) <= 100),
  reason        text not null default '' check (char_length(reason) <= 1000),
  reading_range text not null default '' check (char_length(reading_range) <= 200),
  is_current    boolean not null default true,
  created_at    timestamptz not null default now()
);
-- 새 책을 '지금 읽는 책'으로 정하면 앞의 책은 '함께 읽은 책'으로 넘어갑니다.
create or replace function public.club_one_current() returns trigger
language plpgsql set search_path = '' as $$ begin
  update public.club_books set is_current = false where is_current and id <> new.id;
  return new;
end $$;
drop trigger if exists club_books_one_current on public.club_books;
create trigger club_books_one_current before insert or update on public.club_books
for each row when (new.is_current) execute function public.club_one_current();

-- 모임 공지
create table if not exists public.club_notices (
  id         bigint generated always as identity primary key,
  title      text not null check (char_length(title) between 1 and 100),
  meet_at    text not null default '' check (char_length(meet_at) <= 200),
  place      text not null default '' check (char_length(place) <= 200),
  bring      text not null default '' check (char_length(bring) <= 200),
  body       text not null default '' check (char_length(body) <= 3000),
  created_at timestamptz not null default now()
);

-- 한 권 한 문장
create table if not exists public.club_sentences (
  id         bigint generated always as identity primary key,
  name       text not null check (char_length(name) between 1 and 30),
  book       text not null check (char_length(book) between 1 and 100),
  sentence   text not null check (char_length(sentence) between 1 and 500),
  note       text not null default '' check (char_length(note) <= 300),
  created_at timestamptz not null default now()
);

-- 권한: 읽기는 누구나, 책·공지 쓰기와 문장 삭제는 운영자만.
-- 문장 쓰기는 아래 club_post_sentence 로만 할 수 있습니다.
alter table public.club_books enable row level security;
alter table public.club_notices enable row level security;
alter table public.club_sentences enable row level security;
revoke all on public.club_books, public.club_notices, public.club_sentences from anon, authenticated;
grant select on public.club_books, public.club_notices, public.club_sentences to anon, authenticated;
grant insert, update, delete on public.club_books, public.club_notices to authenticated;
grant delete on public.club_sentences to authenticated;

drop policy if exists "club books read" on public.club_books;
create policy "club books read" on public.club_books for select to anon, authenticated using (true);
drop policy if exists "club books owner" on public.club_books;
create policy "club books owner" on public.club_books for all to authenticated
  using ((select public.club_is_owner())) with check ((select public.club_is_owner()));

drop policy if exists "club notices read" on public.club_notices;
create policy "club notices read" on public.club_notices for select to anon, authenticated using (true);
drop policy if exists "club notices owner" on public.club_notices;
create policy "club notices owner" on public.club_notices for all to authenticated
  using ((select public.club_is_owner())) with check ((select public.club_is_owner()));

drop policy if exists "club sentences read" on public.club_sentences;
create policy "club sentences read" on public.club_sentences for select to anon, authenticated using (true);
drop policy if exists "club sentences owner delete" on public.club_sentences;
create policy "club sentences owner delete" on public.club_sentences for delete to authenticated
  using ((select public.club_is_owner()));

-- 운영자 화면용: 운영자인지, 모임 암호를 정했는지
create or replace function public.club_status() returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'owner', public.club_is_owner(),
    'code_set', public.club_is_owner() and exists (select 1 from public.club_private where code_hash is not null));
$$;

-- 모임 암호 정하기 (운영자만)
create or replace function public.club_set_code(p_code text) returns void
language plpgsql security definer set search_path = '' as $$ begin
  if not public.club_is_owner() then raise exception '운영자만 바꿀 수 있습니다.'; end if;
  if char_length(coalesce(p_code, '')) not between 6 and 20 then raise exception '모임 암호는 6~20자로 정해 주세요.'; end if;
  update public.club_private
     set code_hash = extensions.crypt(p_code, extensions.gen_salt('bf')), fail_count = 0
   where id = 1;
end $$;

-- 한 문장 남기기 : 결과는 ok / no_code / wrong_code / too_many
-- 10분 안에 30번 틀리면 잠시 멈춰 암호를 마구 넣어 보는 것을 막습니다.
create or replace function public.club_post_sentence(p_code text, p_name text, p_book text, p_sentence text, p_note text default '')
returns text
language plpgsql security definer set search_path = '' as $$
declare s public.club_private;
begin
  select * into s from public.club_private where id = 1 for update;
  if s.code_hash is null then return 'no_code'; end if;
  if s.fail_since < now() - interval '10 minutes' then
    update public.club_private set fail_count = 0, fail_since = now() where id = 1;
    s.fail_count := 0;
  end if;
  if s.fail_count >= 30 then return 'too_many'; end if;
  if s.code_hash is distinct from extensions.crypt(coalesce(p_code, ''), s.code_hash) then
    update public.club_private set fail_count = fail_count + 1 where id = 1;
    return 'wrong_code';
  end if;
  insert into public.club_sentences (name, book, sentence, note)
  values (trim(p_name), trim(p_book), trim(p_sentence), trim(coalesce(p_note, '')));
  return 'ok';
end $$;

revoke execute on function public.club_set_code(text) from public, anon;
grant execute on function public.club_set_code(text) to authenticated;
grant execute on function public.club_is_owner(), public.club_status() to anon, authenticated;
grant execute on function public.club_post_sentence(text, text, text, text, text) to anon, authenticated;

notify pgrst, 'reload schema';
select '독서클럽 준비 완료' as 결과, u.email as 운영자
from public.club_private p join auth.users u on u.id = p.owner_id;
