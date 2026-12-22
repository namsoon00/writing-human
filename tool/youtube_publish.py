#!/usr/bin/env python3
"""Upload verified writing-human films using the owner's YouTube OAuth client."""
from __future__ import annotations

import argparse
from contextlib import contextmanager
from dataclasses import dataclass
from datetime import datetime, timezone
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import sys
import time

CONFIG = Path.home() / "Library/Application Support/WritingHuman/YouTubePublisher"
SCOPES = [
    "https://www.googleapis.com/auth/youtube.upload",
    "https://www.googleapis.com/auth/youtube.readonly",
]


@dataclass(frozen=True)
class Episode:
    number: int
    file: Path
    title: str
    description: str
    tags: list[str]
    comment: str
    checksum: str
    thumbnail: Path | None


def checksum(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def load_series(folder: Path) -> list[Episode]:
    folder = folder.resolve()
    record = json.loads((folder / "verification.json").read_text(encoding="utf-8"))
    verified = {item["file"]: item["sha256"] for item in record["episodes"]}
    info = (folder / "youtube-shorts-upload-info.txt").read_text(encoding="utf-8")
    blocks = re.split(r"(?m)(?=^\d+편[ \t]+〈)", info)[1:]
    if not blocks:
        raise ValueError("등록 정보에서 편별 문구를 찾지 못했습니다.")
    episodes = []
    for block in blocks:
        match = re.match(r"(\d+)편\s+〈[^\n]+〉\n영상 파일 ([^\n]+?\.mp4)\s*·", block)
        if not match:
            raise ValueError("등록 정보의 영상 파일 형식을 확인해 주세요.")
        number, name = int(match[1]), match[2]
        if Path(name).name != name or name not in verified:
            raise ValueError(f"검증된 파일을 찾지 못했습니다: {name}")
        path = folder / name
        if checksum(path) != verified[name]:
            raise ValueError(f"영상 체크섬이 검수 기록과 다릅니다: {name}")
        title, description, comment, tags = re.split(
            r"(?m)^(?:제목|설명란|고정 댓글|스튜디오 태그)\s*$", block
        )[1:]
        title = title.strip()
        description = description.strip()
        comment = comment.strip()
        tags = tags.strip().split("\n\n", 1)[0]
        tag_list = [tag.strip() for tag in tags.strip().split(",") if tag.strip()]
        if not title or len(title) > 100 or len(description.encode("utf-8")) > 5000:
            raise ValueError(f"영상 등록 문구 길이가 잘못되었습니다: {name}")
        thumbnail = folder / f"{path.stem}-title-thumbnail.png"
        episodes.append(Episode(number, path, title, description, tag_list, comment,
                                verified[name], thumbnail if thumbnail.is_file() else None))
    if len({e.number for e in episodes}) != len(episodes) or len({e.file for e in episodes}) != len(episodes):
        raise ValueError("중복 편 번호 또는 영상 파일이 있습니다.")
    return episodes


def private_write(path: Path, value: str) -> None:
    CONFIG.mkdir(parents=True, exist_ok=True, mode=0o700)
    CONFIG.chmod(0o700)
    temporary = path.with_suffix(path.suffix + ".tmp")
    fd = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as stream:
        stream.write(value)
        stream.flush()
        os.fsync(stream.fileno())
    os.chmod(temporary, 0o600)
    temporary.replace(path)


def connect(interactive: bool = False):
    from google.auth.transport.requests import Request
    from google.oauth2.credentials import Credentials
    from google_auth_oauthlib.flow import InstalledAppFlow
    from googleapiclient.discovery import build

    token_path = CONFIG / "token.json"
    credentials = None
    if token_path.exists():
        credentials = Credentials.from_authorized_user_file(str(token_path), SCOPES)
    if credentials and credentials.expired and credentials.refresh_token:
        credentials.refresh(Request())
    if not credentials or not credentials.valid:
        if not interactive:
            raise RuntimeError("먼저 auth 명령으로 채널 접근 권한을 연결하세요.")
        flow = InstalledAppFlow.from_client_secrets_file(
            str(CONFIG / "client_secrets.json"), SCOPES, autogenerate_code_verifier=True
        )
        credentials = flow.run_local_server(
            port=0, open_browser=False, prompt="consent", access_type="offline",
            authorization_prompt_message="브라우저에서 계정과 채널을 선택하세요.\n{url}",
            success_message="채널 접근 권한 연결 완료. 이 창을 닫아도 됩니다.",
            timeout_seconds=900,
        )
    if not credentials.has_scopes(SCOPES) or not credentials.refresh_token:
        raise RuntimeError("읽기와 업로드 권한 또는 오프라인 갱신 권한이 누락되었습니다.")
    private_write(token_path, credentials.to_json())
    return build("youtube", "v3", credentials=credentials, cache_discovery=False)


def channel(youtube):
    response = youtube.channels().list(part="id,snippet,contentDetails", mine=True).execute(num_retries=3)
    items = response.get("items", [])
    if len(items) != 1:
        raise RuntimeError("인증된 단일 유튜브 채널을 확인할 수 없습니다.")
    selected = items[0]
    return selected["id"], selected["snippet"]["title"], selected["contentDetails"]["relatedPlaylists"]["uploads"]


@contextmanager
def upload_lock():
    CONFIG.mkdir(parents=True, exist_ok=True, mode=0o700)
    file = CONFIG / "upload.lock"
    fd = os.open(file, os.O_CREAT | os.O_RDWR, 0o600)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        yield
    finally:
        os.close(fd)


def find_existing(youtube, playlist: str, titles: set[str]) -> dict[str, str]:
    found = {}
    page = None
    while True:
        result = youtube.playlistItems().list(
            part="snippet,contentDetails", playlistId=playlist, maxResults=50, pageToken=page
        ).execute(num_retries=3)
        for item in result.get("items", []):
            title = item["snippet"].get("title")
            if title in titles:
                found[title] = item["contentDetails"]["videoId"]
        page = result.get("nextPageToken")
        if not page or titles <= set(found):
            return found


def publish_time(value: str | None) -> str | None:
    if not value:
        return None
    when = datetime.fromisoformat(value[:-1] + "+00:00" if value.endswith("Z") else value)
    if when.tzinfo is None or when <= datetime.now(timezone.utc):
        raise ValueError("예약 시간은 시간대가 포함된 미래 시간이어야 합니다.")
    return when.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def metadata(episode: Episode, scheduled: str | None, made_for_kids: bool, synthetic: bool):
    description = episode.description
    if scheduled:
        # Public attribution must be visible when the video is published, even if a comment cannot be pinned.
        links = "\n".join(line for line in episode.comment.splitlines() if "https://" in line)
        if links:
            description += "\n\n원문·음원 출처\n" + links
    if len(description.encode("utf-8")) > 5000:
        raise ValueError("등록 정보에 출처를 포함하면 설명 길이 제한을 초과합니다.")
    status = {"privacyStatus": "private", "selfDeclaredMadeForKids": made_for_kids,
              "containsSyntheticMedia": synthetic}
    if scheduled:
        status["publishAt"] = scheduled
    return {"snippet": {"title": episode.title, "description": description, "tags": episode.tags,
                         "categoryId": "27", "defaultLanguage": "ko"}, "status": status}


def upload_episode(youtube, episode: Episode, body: dict, history: dict, history_path: Path, channel_id: str):
    from googleapiclient.http import MediaFileUpload

    key = f"{channel_id}:{episode.checksum}"
    previous = history.get(key)
    if previous:
        if previous.get("id"):
            requested_schedule = body["status"].get("publishAt")
            if requested_schedule and requested_schedule != previous.get("publishAt"):
                raise RuntimeError("이미 등록된 영상의 예약 변경은 YouTube Studio 또는 추가 동의가 필요한 영상 수정 권한으로 진행하세요.")
            print(f"이미 등록된 영상: {episode.title} / {previous['id']}", flush=True)
            return previous["id"]
        raise RuntimeError("이전 업로드의 결과가 불확실하여 중복 등록을 막았습니다. 채널에서 확인해 주세요.")
    history[key] = {"title": episode.title, "state": "uploading", "file": episode.file.name}
    private_write(history_path, json.dumps(history, ensure_ascii=False, indent=2))
    request = youtube.videos().insert(
        part="snippet,status", body=body, notifySubscribers=bool(body["status"].get("publishAt")),
        media_body=MediaFileUpload(str(episode.file), mimetype="video/mp4", resumable=True,
                                   chunksize=4 * 1024 * 1024),
    )
    response = None
    while response is None:
        progress, response = request.next_chunk(num_retries=5)
        if progress:
            print(f"{episode.file.name}: {progress.progress() * 100:.0f}%", flush=True)
    video_id = response["id"]
    history[key].update(id=video_id, state="uploaded", privacy=response["status"]["privacyStatus"])
    private_write(history_path, json.dumps(history, ensure_ascii=False, indent=2))
    result = youtube.videos().list(part="snippet,status", id=video_id).execute(num_retries=3)
    items = result.get("items", [])
    if len(items) != 1 or items[0]["snippet"]["channelId"] != channel_id:
        raise RuntimeError(f"영상이 등록됐지만 채널 검증이 실패했습니다: {video_id}")
    actual = items[0]
    expected = body["snippet"]
    actual_snippet = actual["snippet"]
    if (actual["status"]["privacyStatus"] != "private" or
            actual_snippet["title"] != expected["title"] or
            actual_snippet["description"] != expected["description"] or
            set(actual_snippet.get("tags", [])) != set(expected["tags"])):
        raise RuntimeError(f"등록된 영상의 상태 또는 등록 문구가 의도와 다릅니다: {video_id}")
    expected_schedule = body["status"].get("publishAt")
    if expected_schedule and actual["status"].get("publishAt") != expected_schedule:
        raise RuntimeError(f"예약 공개 시간을 다시 확인해야 합니다: {video_id}")
    history[key].update(state="verified", privacy=actual["status"]["privacyStatus"],
                        publishAt=actual["status"].get("publishAt"))
    private_write(history_path, json.dumps(history, ensure_ascii=False, indent=2))
    print(f"등록 확인: {episode.title} / https://studio.youtube.com/video/{video_id}/edit / 비공개", flush=True)
    return video_id


def set_thumbnail(youtube, video_id: str, episode: Episode):
    from googleapiclient.http import MediaFileUpload
    if not episode.thumbnail:
        return
    deadline = time.monotonic() + 120
    while time.monotonic() < deadline:
        items = youtube.videos().list(part="status", id=video_id).execute(num_retries=3).get("items", [])
        if items and items[0]["status"].get("uploadStatus") == "processed":
            result = youtube.thumbnails().set(videoId=video_id, media_body=MediaFileUpload(
                str(episode.thumbnail), mimetype="image/png", resumable=False)).execute(num_retries=3)
            print(f"썸네일 등록: {bool(result.get('items'))}", flush=True)
            return
        if items and items[0]["status"].get("uploadStatus") in {"failed", "rejected", "deleted"}:
            raise RuntimeError(f"유튜브 처리 실패: {video_id}")
        time.sleep(5)
    print(f"영상 처리 중입니다. 썸네일은 처리 후 등록할 수 있습니다: {video_id}", flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("auth", help="OAuth 연결 및 채널 확인")
    commands.add_parser("channel", help="현재 연결된 채널 확인")
    plan = commands.add_parser("plan", help="검수 기록과 등록 문구 확인")
    plan.add_argument("folder", type=Path)
    upload = commands.add_parser("upload", help="선택한 검증 영상 자동 등록")
    upload.add_argument("folder", type=Path)
    selection = upload.add_mutually_exclusive_group(required=True)
    selection.add_argument("--episode", type=int)
    selection.add_argument("--all", action="store_true")
    upload.add_argument("--channel-id", required=True, help="등록할 채널의 정확한 ID")
    upload.add_argument("--publish-at", help="한 편의 예약 공개 시간, 시간대 포함 ISO 8601")
    upload.add_argument("--made-for-kids", action="store_true")
    upload.add_argument("--synthetic", action="store_true")
    upload.add_argument("--thumbnail", action="store_true")
    args = parser.parse_args()
    if args.command in {"auth", "channel"}:
        youtube = connect(interactive=args.command == "auth")
        channel_id, title, _ = channel(youtube)
        print(f"채널 연결 확인: {title} ({channel_id})", flush=True)
        return
    episodes = load_series(args.folder)
    if args.command == "plan":
        for item in episodes:
            print(f"{item.number:02d} {item.title} : {item.file.name}")
        return
    selected = episodes if args.all else [item for item in episodes if item.number == args.episode]
    if not selected:
        raise ValueError("등록 대상 편 번호가 없습니다.")
    scheduled = publish_time(args.publish_at)
    if scheduled and len(selected) != 1:
        raise ValueError("편별 예약 시간을 지정하기 위해 한 편씩 등록하세요.")
    youtube = connect()
    channel_id, title, playlist_id = channel(youtube)
    if channel_id != args.channel_id:
        raise RuntimeError(f"현재 연결 채널이 요청한 채널과 다릅니다: {title}")
    history_path = CONFIG / "uploads.json"
    with upload_lock():
        history = json.loads(history_path.read_text()) if history_path.exists() else {}
        matches = find_existing(youtube, playlist_id, {item.title for item in selected})
        for item in selected:
            if item.title in matches and f"{channel_id}:{item.checksum}" not in history:
                print(f"같은 제목의 기존 영상 발견: {item.title} / {matches[item.title]}. 중복 등록을 건너뜁니다.")
                continue
            video_id = upload_episode(youtube, item, metadata(item, scheduled, args.made_for_kids, args.synthetic),
                                      history, history_path, channel_id)
            if args.thumbnail:
                set_thumbnail(youtube, video_id, item)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
