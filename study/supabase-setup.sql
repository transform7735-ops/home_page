-- 라르마이 스터디 자료실 : Supabase 대시보드 > SQL Editor 의 "새 쿼리"에 이 내용만 붙여넣고 Run 하세요.
-- 여러 번 실행해도 괜찮고, 일기장과 책 소감에는 영향이 없습니다.

-- 비공개 보관함
insert into storage.buckets (id, name, public) values ('study', 'study', false)
on conflict (id) do update set public = false;

-- 로그인한 사람이 자기 폴더(자기 사용자 번호)의 파일만 올리고, 보고, 지웁니다.
-- 로그인하지 않은 방문자(anon)에게는 아무 규칙도 주지 않으므로 볼 수 없습니다.
drop policy if exists "study owner upload" on storage.objects;
create policy "study owner upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'study' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "study owner read" on storage.objects;
create policy "study owner read" on storage.objects for select to authenticated
  using (bucket_id = 'study' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "study owner delete" on storage.objects;
create policy "study owner delete" on storage.objects for delete to authenticated
  using (bucket_id = 'study' and (storage.foldername(name))[1] = (select auth.uid())::text);

select '스터디 보관함 준비 완료' as 결과;
