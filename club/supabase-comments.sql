-- 라르 독서클럽 공지 댓글 : supabase-setup.sql 을 실행한 뒤,
-- Supabase 대시보드 > SQL Editor 의 "새 쿼리"에 이 내용만 붙여넣고 Run 하세요. 여러 번 실행해도 괜찮습니다.
create table if not exists public.club_comments (
  id         bigint generated always as identity primary key,
  notice_id  bigint not null references public.club_notices(id) on delete cascade,
  name       text not null check (char_length(name) between 1 and 30),
  body       text not null check (char_length(body) between 1 and 500),
  is_secret  boolean not null default false,
  pw_hash    text check (not is_secret or pw_hash is not null),
  reply      text not null default '' check (char_length(reply) <= 500),
  fail_count int not null default 0,
  fail_since timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists club_comments_notice_idx on public.club_comments (notice_id, id);

-- 표는 운영자만 직접 읽고 지웁니다. 방문자는 아래 함수로만 쓰고 읽으므로 비밀 댓글의 내용을 받을 수 없습니다.
alter table public.club_comments enable row level security;
revoke all on public.club_comments from anon, authenticated;
grant select, delete on public.club_comments to authenticated;
drop policy if exists "club comments owner read" on public.club_comments;
create policy "club comments owner read" on public.club_comments for select to authenticated
  using ((select public.club_is_owner()));
drop policy if exists "club comments owner delete" on public.club_comments;
create policy "club comments owner delete" on public.club_comments for delete to authenticated
  using ((select public.club_is_owner()));

-- 댓글 목록: 비밀 댓글의 내용과 답글은 운영자에게만 보냅니다.
create or replace function public.club_list_comments(p_notices bigint[])
returns table (id bigint, notice_id bigint, name text, is_secret boolean, has_reply boolean, body text, reply text, created_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select c.id, c.notice_id, c.name, c.is_secret, c.reply <> '',
         case when not c.is_secret or o.yes then c.body end,
         case when not c.is_secret or o.yes then c.reply end,
         c.created_at
    from public.club_comments c, (select public.club_is_owner() as yes) o
   where c.notice_id = any (p_notices)
   order by c.id;
$$;

-- 댓글 쓰기: 결과는 ok / short_pw / too_many. 광고 글이 쏟아지지 않도록 10분에 30개까지만 받습니다.
create or replace function public.club_add_comment(p_notice bigint, p_name text, p_body text, p_secret boolean, p_pw text default '')
returns text
language plpgsql security definer set search_path = '' as $$ begin
  if p_secret and char_length(coalesce(p_pw, '')) not between 6 and 20 then return 'short_pw'; end if;
  if (select count(*) from public.club_comments where created_at > now() - interval '10 minutes') >= 30 then
    return 'too_many';
  end if;
  insert into public.club_comments (notice_id, name, body, is_secret, pw_hash)
  values (p_notice, trim(p_name), trim(p_body), p_secret,
          case when p_secret then extensions.crypt(p_pw, extensions.gen_salt('bf')) end);
  return 'ok';
end $$;

-- 비밀 댓글 열기: 글쓴이가 정한 확인 암호가 맞을 때만 내용과 답글을 보냅니다. 10분에 10번 틀리면 그 댓글을 잠시 잠급니다.
create or replace function public.club_open_comment(p_id bigint, p_pw text) returns json
language plpgsql security definer set search_path = '' as $$
declare c public.club_comments;
begin
  select * into c from public.club_comments where id = p_id and is_secret for update;
  if not found then return json_build_object('result', 'wrong_pw'); end if;
  if c.fail_since < now() - interval '10 minutes' then
    update public.club_comments set fail_count = 0, fail_since = now() where id = p_id;
    c.fail_count := 0;
  end if;
  if c.fail_count >= 10 then return json_build_object('result', 'too_many'); end if;
  if c.pw_hash is distinct from extensions.crypt(coalesce(p_pw, ''), c.pw_hash) then
    update public.club_comments set fail_count = fail_count + 1 where id = p_id;
    return json_build_object('result', 'wrong_pw');
  end if;
  return json_build_object('result', 'ok', 'body', c.body, 'reply', c.reply);
end $$;

-- 답글 달기 (운영자만)
create or replace function public.club_reply_comment(p_id bigint, p_reply text) returns void
language plpgsql security definer set search_path = '' as $$ begin
  if not public.club_is_owner() then raise exception '운영자만 답글을 달 수 있습니다.'; end if;
  update public.club_comments set reply = trim(coalesce(p_reply, '')) where id = p_id;
end $$;

revoke execute on function public.club_reply_comment(bigint, text) from public, anon;
grant execute on function public.club_reply_comment(bigint, text) to authenticated;
grant execute on function public.club_list_comments(bigint[]), public.club_add_comment(bigint, text, text, boolean, text),
  public.club_open_comment(bigint, text) to anon, authenticated;

notify pgrst, 'reload schema';
select '공지 댓글 준비 완료' as 결과;
