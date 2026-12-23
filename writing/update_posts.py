"""네이버 블로그와 브런치의 공개 글 목록(RSS)을 읽어 writing/posts.json에 모은다.

제목·주소·날짜·앞부분 한두 줄만 저장한다. RSS에는 최근 글만 나오므로 이미 모은 글은 남겨 둔다.
브런치는 실행하는 컴퓨터에 따라 접속이 안 되는 날이 있다. 읽지 못하면 기존 목록을 그대로 두고
다음 실행에서 채우며, STALE_DAYS일 넘게 한 번도 읽지 못했을 때만 실패(exit 1)로 알린다.
"""
import html
import json
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET
from datetime import date, datetime, timedelta, timezone
from email.utils import parsedate_to_datetime
from pathlib import Path
from urllib.parse import urljoin

OUT = Path(__file__).with_name("posts.json")
KST = timezone(timedelta(hours=9))
EXCERPT = 110
STALE_DAYS = 7
BLOG_RSS = "https://rss.blog.naver.com/7neves.xml"
BRUNCH_HOME = "https://brunch.co.kr/@transform7735"


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (compatible; homepage-rss-reader)"})
    with urllib.request.urlopen(req, timeout=20) as r:
        return r.read()


def brunch_rss():
    """브런치 RSS 주소는 내부 아이디(@@xxxx)를 쓰므로 작가 페이지에서 찾는다."""
    page = get(BRUNCH_HOME).decode("utf-8", "replace")
    m = re.search(r'(?:https?:)?(?://brunch\.co\.kr)?/rss/@@\w+', page)
    if not m:
        raise ValueError("작가 페이지에서 RSS 주소를 찾지 못함")
    return urljoin(BRUNCH_HOME, m.group(0))


def plain(s):
    s = re.sub(r"(?is)<(script|style)\b.*?</\1>", " ", s or "")
    s = html.unescape(re.sub(r"<[^>]+>", " ", s))
    return re.sub(r"[\s\u200b\ufeff]+", " ", s).strip()


def parse(xml):
    posts = []
    for it in ET.fromstring(xml).iter("item"):
        url = (it.findtext("link") or "").strip().split("?")[0]
        title = plain(it.findtext("title"))
        if not title or not url.startswith(("https://", "http://")):
            continue
        text = plain(it.findtext("description"))
        text = re.sub(r"\s*>>\s*", " ", text).strip()  # 인용 표시(>>)는 짧은 미리보기에서 뺀다
        try:
            day = parsedate_to_datetime(it.findtext("pubDate").strip()).astimezone(KST).strftime("%Y-%m-%d")
        except (AttributeError, TypeError, ValueError):
            day = ""
        posts.append({
            "title": title,
            "url": url.replace("http://", "https://", 1),
            "date": day,
            "excerpt": text if len(text) <= EXCERPT else text[:EXCERPT].rstrip() + "…",
        })
    if not posts:
        raise ValueError("글 목록이 비어 있음")
    return posts


def merge(old, new):
    """새 목록 + 목록에서 밀려난 옛 글. 목록 기간 안인데 빠진 글은 삭제·비공개된 것으로 보고 뺀다."""
    urls = {p["url"] for p in new}
    oldest = min((p["date"] for p in new if p["date"]), default="")
    kept = [p for p in old if p["url"] not in urls and (p.get("keep") or p["date"] < oldest)]
    return sorted(new + kept, key=lambda p: (p["date"], p["url"]), reverse=True)


def main():
    data = json.loads(OUT.read_text("utf-8")) if OUT.exists() else {}
    today = datetime.now(KST).date()
    checked = data.setdefault("checked", {})  # 마지막으로 읽는 데 성공한 날
    failed = False
    for key, find in (("blog", lambda: BLOG_RSS), ("brunch", brunch_rss)):
        try:
            rss = find()
            new = parse(get(rss))
            data[key] = merge(data.get(key, []), new)
            checked[key] = today.isoformat()
            print(f"::notice::{key}: {rss} 에서 {len(new)}편, 모두 {len(data[key])}편")
        except Exception as e:
            data.setdefault(key, [])
            last = checked.setdefault(key, today.isoformat())
            stale = (today - date.fromisoformat(last)).days > STALE_DAYS
            failed |= stale
            print(f"::{'error' if stale else 'warning'}::{key}: {type(e).__name__}: {e} (마지막 성공 {last})")
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", "utf-8")
    sys.exit(failed)


if __name__ == "__main__":
    main()
