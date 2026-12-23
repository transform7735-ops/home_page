# 라르마이 일기장

- 주소: https://transform7735-ops.github.io/home_page/diary/
- 로그인: 이메일 + 비밀번호. 한 번 로그인하면 그 기기에서 유지됩니다. 비밀번호를 잊으면 '비밀번호를 잊었어요' → 메일 링크 → 새 비밀번호 저장. 메일 링크 로그인도 남겨 두었습니다. 자료실(study/)도 같은 계정입니다.
- 로그인한 주인만 쓰고, 고치고, 지웁니다. 글마다 공개/비공개를 고릅니다(기본 비공개).
- 방문자는 공개 글만 봅니다. 홈페이지 '일기장' 칸에 최근 공개 글 5편이 나옵니다.
- 데이터: 책 소감과 같은 Supabase 프로젝트의 `diary_entries` 표. 비공개 글은 RLS가 막아 공개용 키로는 읽을 수 없습니다.

## 처음 한 번 설정 (Supabase 대시보드)
1. **SQL Editor** → `supabase-setup.sql` 내용 붙여넣고 Run
2. **Authentication → Users → Add user → Create new user**: 본인 이메일 입력, "Auto Confirm User" 체크
3. **Authentication → Sign In / Providers**: "Allow new users to sign up" 끄기 (다른 사람 가입 차단)
4. **Authentication → URL Configuration**
   - Site URL: `https://transform7735-ops.github.io/home_page/`
   - Redirect URLs에 추가: `https://transform7735-ops.github.io/home_page/diary/`
5. 일기장 주소에서 이메일과 비밀번호로 로그인 (비밀번호를 안 정했다면 '비밀번호를 잊었어요'로 정하기)
