#!/usr/bin/env python3
"""Write synthetic Writing Human backups for the first-use study."""

import argparse
from datetime import date, datetime, timezone
import json
from pathlib import Path


def sample_writing(name, title, text, caret, original, *, book_id=None):
    record_id = f"usability-record-{name}"
    page_id = f"usability-page-{name}"
    record = {
        "id": record_id,
        "bookId": book_id,
        "title": title,
        "titleIsManual": True,
        "source": "",
        "originals": [original],
        "keepWithoutBook": book_id is None,
    }
    page = {
        "id": page_id,
        "recordId": record_id,
        "number": 1,
        "text": text,
        "base": caret,
        "extent": caret,
        "scroll": 0,
        "guidedOriginalId": original["id"],
        "passages": [
            {
                "id": f"usability-link-{name}",
                "start": 0,
                "source": original["text"],
                "citation": original["citation"],
                "paragraph": 0,
                "sourceOffset": 0,
                "attached": True,
                "original": original,
            }
        ],
    }
    return record, page


def backup(books, writings):
    records, pages = map(list, zip(*writings))
    return {
        "format": "writing-human-backup",
        "version": 1,
        "createdAt": datetime.now(timezone.utc).isoformat(),
        "library": {
            "version": 1,
            "books": books,
            "records": records,
            "pages": pages,
            "activePageId": pages[0]["id"],
            "bookPositions": {
                record["bookId"]: page["id"]
                for record, page in zip(records, pages)
                if record["bookId"] is not None
            },
            "writing": True,
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output_dir", type=Path)
    parser.add_argument(
        "--date", type=date.fromisoformat, default=date.today(),
        help="Date on the test device (YYYY-MM-DD). Defaults to the host's date.",
    )
    args = parser.parse_args()

    reading = sample_writing(
        "reading", "한 줄 연습", "창을 열자", 4,
        {
            "id": "usability-original-reading",
            "text": "창을 열자 바람이 들어왔다. 커튼 끝이 천천히 흔들렸다.",
            "citation": "실험용 문장",
        },
    )
    book_a = {"id": "usability-book-a", "title": "저녁 노트", "author": "", "coverIndex": 0}
    book_c = {"id": "usability-book-c", "title": "정원 노트", "author": "", "coverIndex": 1}
    current = sample_writing(
        "current", "저녁 산책", "저녁 골목에 불이", 5,
        {
            "id": "usability-original-current",
            "text": "저녁 골목에 불이 하나씩 켜졌다. 나는 가던 길을 잠시 멈췄다.",
            "citation": "실험용 문장",
        },
        book_id=book_a["id"],
    )
    daily = sample_writing(
        "daily", "오늘의 필사", "정원", 1,
        {
            "id": f"writing-daily-{args.date.isoformat()}",
            "text": "정원 담장 아래 작은 잎이 돋았다. 어제와 다른 초록이었다.",
            "citation": "오늘의 필사 · 실험용 문장",
        },
        book_id=book_c["id"],
    )
    args.output_dir.mkdir(parents=True, exist_ok=True)
    outputs = {
        "t2-reading-fallback.json": backup([], [reading]),
        f"t3-t4-books-{args.date.isoformat()}.json": backup(
            [book_a, book_c], [current, daily]
        ),
    }
    if any((args.output_dir / filename).exists() for filename in outputs):
        parser.error("choose a new output folder to preserve existing backups")
    for name, contents in outputs.items():
        destination = args.output_dir / name
        with destination.open("x", encoding="utf-8") as file:
            json.dump(contents, file, ensure_ascii=False, indent=2)
            file.write("\n")
        print(destination)


if __name__ == "__main__":
    main()
