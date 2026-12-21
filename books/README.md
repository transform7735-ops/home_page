# 오늘의 한 편 (books/)

- `index.html` : 두 책에서 하루 한 편을 골라 보여주고 소감·댓글을 받는 페이지. 한국 날짜 기준으로 매일 바뀌고, 같은 날엔 누구에게나 같은 글이 보입니다.
- `posts.json` : 원고. 글 하나 = `{ "id", "chapter", "title", "body" }` (`quote`, `source`는 선택. 책에는 `publisher`, `link`로 출처 표시. 저작권 보호를 위해 일부 글만 싣습니다. 💡·🎯로 시작하는 문단은 상자로 표시). `id`는 댓글이 붙는 열쇠라 한 번 정하면 바꾸지 않습니다. 문단은 빈 줄로 나눕니다.
- `supabase-setup.sql` : 댓글 저장용 표. Supabase 무료 프로젝트의 SQL Editor에서 한 번 실행한 뒤, `index.html`의 `SUPABASE_URL`, `SUPABASE_ANON_KEY`를 채우면 댓글이 모두에게 공유됩니다. 비워 두면 브라우저에만 저장되는 체험 모드입니다.
