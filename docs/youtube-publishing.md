# 쓰는 인간 유튜브 등록 도구

검수한 시리즈의 MP4, 등록 정보, 썸네일을 YouTube Data API v3에 등록한다. 도구는 `tool/youtube_publish.py`이며 Flutter 앱과 독립적으로 운영자가 실행한다.

## 최초 권한 연결

- Google Cloud의 개인 모드 프로젝트에서 데스크톱 OAuth 클라이언트를 만들고 YouTube Data API v3를 활성화한다.
- 로컬 `~/Library/Application Support/WritingHuman/YouTubePublisher/client_secrets.json`에 클라이언트 설정을 보관한다. 접근 권한을 관리하는 토큰과 등록 기록도 같은 비공개 폴더에 저장한다.
- 해당 폴더의 `.venv`에 `google-api-python-client`, `google-auth-oauthlib`, `google-auth-httplib2`를 설치한다. 2026-12-22 검증에서는 각각 2.160.0, 1.2.1, 0.2.0을 사용했다. Python 3.9에서 실행을 확인했으며 새 환경에서는 Python 3.11 이상을 사용한다.
- `auth`를 실행하고 브라우저에서 채널 접근을 승인한다. `channel`로 인증된 채널 ID를 다시 확인한다.

```sh
publisher_dir="$HOME/Library/Application Support/WritingHuman/YouTubePublisher"
"$publisher_dir/.venv/bin/python" tool/youtube_publish.py auth
"$publisher_dir/.venv/bin/python" tool/youtube_publish.py channel
```

## 검수 후 등록

```sh
python3 tool/youtube_publish.py plan output/youtube-analects-20261222
"$publisher_dir/.venv/bin/python" tool/youtube_publish.py upload output/youtube-analects-20261222 --episode 1 --channel-id CHANNEL_ID --synthetic --thumbnail
```

- 편 번호 또는 `--all`로 등록할 영상을 선택한다. `--channel-id`는 실제 채널을 확인한 뒤 지정한다.
- 검수 기록의 SHA-256과 일치하는 영상을 등록하며, 기본값은 비공개다. 이미 등록된 영상 ID와 같은 제목의 채널 영상을 확인해 중복 등록을 막는다.
- 예약 공개를 지시받았을 때 편별 `--publish-at`에 시간대를 포함한 미래 시간(예: `2027-01-05T07:00:00+09:00`)을 지정한다. 예약 공개 시 필요한 라이선스 주소도 설명에 포함한다.
- 등록 전에 영상의 아동용 분류와 합성 콘텐츠 공개 여부를 확인하고 해당하면 `--made-for-kids`, `--synthetic`을 지정한다. 등록된 영상의 채널과 비공개 상태를 다시 조회한다.
- 영상 처리 후 `--thumbnail`로 제목 썸네일 등록을 시도한다. 고정 댓글용 문구는 시리즈 등록 정보에 보관한다. 기존 영상의 예약과 설명 수정에는 영상 수정 권한이 필요하며, 댓글 작성에는 별도 댓글 권한이 필요하다.
- 업로드가 도중에 중단돼 결과를 확인할 수 없으면 기존 채널 영상 및 로컬 등록 기록을 먼저 확인한다.

[YouTube 업로드 API](https://developers.google.com/youtube/data/reference/rest/v3/videos/insert) · [Google OAuth 데스크톱 앱](https://developers.google.com/identity/protocols/oauth2/native-app)
