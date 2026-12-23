# 블로그·브런치 오늘의 한 편

- `posts.json`: 첫 화면이 하루 한 편을 고르는 글 목록. 매일 밤 22:37과 00:17(한국 시간)쯤 자동으로 갱신됩니다.
- `update_posts.py`: 네이버 블로그와 브런치의 공개 RSS를 읽어 `posts.json`에 모읍니다. 최근 글만 나오지만, 한 번 모은 글은 계속 남습니다.
- 자동 작업: `.github/workflows/update-writing.yml`. GitHub의 Actions 탭에서 직접 실행할 수도 있습니다.
- 오래된 글을 손으로 넣을 때는 `posts.json`에 `"keep": true`를 함께 적으면 지워지지 않습니다.
