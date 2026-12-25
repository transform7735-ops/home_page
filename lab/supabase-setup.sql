-- 라르 알고리즘 연구소 : Supabase 대시보드 > SQL Editor 의 "새 쿼리"에 이 내용만 붙여넣고 Run 하세요.
-- 일기장, 자료실, 책 소감에는 영향이 없습니다.
-- 실행하면 맨 아래 결과에 '서버 비밀값'이 한 번 나옵니다. 서버에만 저장하고 다른 곳에 올리지 마세요.
-- 다시 실행하면 새 비밀값이 나오고 이전 비밀값은 못 쓰게 됩니다.

-- 항목마다 가장 최근 기록 한 줄
create table if not exists public.lab_reports (
  unit       text primary key check (unit in ('unit1', 'unit2')),
  payload    jsonb not null,
  sent_at    timestamptz not null default now()
);

-- 주인과 서버 비밀값(원래 값이 아니라 지문만 저장)
create table if not exists public.lab_settings (
  id         boolean primary key default true check (id),
  owner      uuid not null references auth.users(id) on delete cascade,
  token_hash text not null
);

-- 두 표 모두 기본은 아무도 못 봅니다.
alter table public.lab_reports  enable row level security;
alter table public.lab_settings enable row level security;
revoke all on public.lab_reports, public.lab_settings from anon, authenticated;

-- 로그인한 사람이 주인인지 확인
create or replace function public.lab_is_owner() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.lab_settings where owner = (select auth.uid()))
$$;
revoke all on function public.lab_is_owner() from public, anon;
grant execute on function public.lab_is_owner() to authenticated;

-- 기록은 주인만 읽습니다. 쓰기 권한은 아무에게도 주지 않습니다.
grant select on public.lab_reports to authenticated;
drop policy if exists "lab owner read" on public.lab_reports;
create policy "lab owner read" on public.lab_reports for select to authenticated
  using ((select public.lab_is_owner()));

-- 서버가 기록을 보내는 유일한 길: 비밀값이 맞아야만 저장됩니다.
create or replace function public.lab_report(p_token text, p_unit text, p_payload jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.lab_settings
                 where token_hash = encode(sha256(convert_to(p_token, 'UTF8')), 'hex')) then
    raise exception 'lab: wrong token' using errcode = '42501';
  end if;
  if octet_length(p_payload::text) > 500000 then
    raise exception 'lab: payload too large';
  end if;
  insert into public.lab_reports (unit, payload, sent_at) values (p_unit, p_payload, now())
  on conflict (unit) do update set payload = excluded.payload, sent_at = excluded.sent_at;
end $$;
revoke all on function public.lab_report(text, text, jsonb) from public, authenticated;
grant execute on function public.lab_report(text, text, jsonb) to anon;

-- 주인 등록과 비밀값 만들기. 등록된 사용자가 한 명이 아니면 안전하게 멈춥니다.
with secret as (
  select replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '') as token
), saved as (
  insert into public.lab_settings (id, owner, token_hash)
  select true, (select id from auth.users), encode(sha256(convert_to(token, 'UTF8')), 'hex') from secret
  on conflict (id) do update set owner = excluded.owner, token_hash = excluded.token_hash
  returning 1
)
select token as "서버 비밀값" from secret, saved;
