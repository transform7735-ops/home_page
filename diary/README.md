# 라르마이 일기장

- 주소: https://transform7735-ops.github.io/home_page/diary/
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
5. 일기장 주소에서 이메일 입력 → 메일의 링크 클릭 → 로그인 완료
