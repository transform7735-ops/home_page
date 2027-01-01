# 클로드 스터디 자료실 (나만 보기)

- 주소: https://transform7735-ops.github.io/home_page/study/
- 자료 파일은 이 저장소에 넣지 않습니다. 저장소가 공개라서 커밋하면 누구나 볼 수 있습니다.
- 파일은 일기장과 같은 Supabase 프로젝트의 비공개 보관함 `study`에 있고, 올린 본인이 로그인했을 때만 열립니다.
- PDF가 있으면 날마다 한 쪽을 골라 '오늘의 한 쪽'으로 보여줍니다.
- 사진, 워드(docx), 파워포인트(pptx), 글(txt·md·csv)은 '바로 보기'로 화면에서 엽니다. 파일은 브라우저 안에서만 풀어 그리고 외부 보기 서비스로 보내지 않습니다. 그 밖의 형식(한글 hwp, 옛 doc·ppt 등)은 내려받아 봅니다.

## 처음 한 번 설정
1. Supabase **SQL Editor**에서 새 쿼리를 열고 `supabase-setup.sql` 내용만 붙여넣어 Run
2. 자료실 주소에서 로그인한 뒤 파일 올리기

로그인은 일기장과 함께 씁니다. 메일 링크는 `/diary/` 주소로 돌아온 뒤 자료실로 넘어오므로 Redirect URL을 더 추가할 필요가 없습니다.
본인 사용자 등록과 `/diary/` Redirect URL은 `diary/README.md`의 설정을 따릅니다.
