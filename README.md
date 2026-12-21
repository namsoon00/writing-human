# 쓰는 인간 · writing-human

내 취향으로 쓰고, 한 권으로 남기는 즐거움.

Flutter로 만든 타이핑 전용 필사 앱. 서비스 출시와 제품 개발은 iOS·Android를 대상으로 하고 같은 코드를 웹 미리보기로 제공한다. 열면 마지막 글이나 빈 종이가 바로 보인다. 한 번 눌러 쓰고 자동으로 저장한다. 책은 나중에 묶어도 된다.

기획 이미지의 따뜻한 종이빛·브라운 잉크·포도빛 포인트, 면지 결과 명조 제목을 사용한다. 본문과 전체 화면의 기본 글꼴은 쓰는 인간체이며 나눔명조를 번들 대체 글꼴과 선택지로 유지한다. 보관함과 쓰기 취향은 필요할 때만 여는 시트다. 원문 메모, 페이지 추가/이동, 책으로 묶기와 마지막 본문·선택 영역·스크롤 복원을 제공한다. 빈 종이를 열거나 포커스를 주는 것만으로는 기록을 만들지 않는다.

입력하면 작은 펜촉이 실제 커서 위치를 따라 움직인다. 한글 조합 중에는 흔들림을 멈추고, 선택 영역을 펼치면 펜을 숨긴다. 쓰기 도구 → 펜 움직임에서 끌 수 있으며 기기의 동작 줄이기 설정도 따른다.

[웹 미리보기 열기](https://namsoon00.github.io/writing-human/)

GitHub Pages는 로그인 없이 열 수 있으며 이 브라우저에 기록을 저장한다. 열 가지 스타일 요소는 일반 화면에 적용되며 Aa → 책의 디테일에서 즉시 바꿀 수 있다. 이전 데모 링크로 들어와도 같은 실제 기록을 연다.

소유자 ChatGPT 계정으로 로그인하면 작품 목록에서 《데미안》 한국어 전문을 읽을 수 있다. 공개 웹과 미리보기의 기록 저장 위치는 다르다. [비공개 웹 미리보기](https://writing-human.giving-box-8515.chatgpt.site)

## 실행

Flutter 3.41.2 / Dart 3.11.0에서 확인했다.

GitHub의 최신 `main`을 열 때는 아래 명령을 사용한다. 로컬 `main`을 GitHub에
맞춘 뒤 해당 작업 폴더에서 Flutter를 실행한다.

```sh
python3 tool/sync_main.py
python3 tool/sync_main.py run -d <device-id>
# 웹 미리보기:
python3 tool/sync_main.py run -d chrome
```

작업 브랜치의 파일을 유지한 채, 깨끗한 `main`만 앞으로 갱신한다. `main`에
작업 중인 파일이 있거나 히스토리가 갈라졌으면 작업 브랜치에 보관한 뒤 사용한다.
공개 웹과 기기 버전을 비교할 때는 아래의 공개 배포 고정 도구를 사용한다.

작업 중인 코드는 개발 폴더에서 직접 실행한다.

```sh
flutter pub get
flutter devices
flutter run -d chrome
# iOS Simulator를 실행한 상태에서:
flutter run -d <device-id>
# Android 환경과 SDK 라이선스 준비 후:
flutter run -d <android-device-id>
```

## 웹 미리보기 동기화 개발 실행

```sh
npm ci
npm run db:local
npm run build
npm run dev
```

http://127.0.0.1:4173 에서 사용한다. 로컬 로그인은 개발용 합성 계정이며 실제 배포의 ChatGPT 로그인과 다르다. `flutter run -d chrome`만 실행하면 UI 전용 미리보기이며 동기화 서버는 포함하지 않는다.

## GitHub Pages 미리보기

```sh
flutter pub get
node tool/build_github_pages.mjs /writing-human/
```

출력은 `build/github-pages`다. `.github/workflows/github-pages.yml`은 main에 푸시하면 검사·빌드 후 Pages에 배포한다. 저장소의 Settings → Pages → Source를 GitHub Actions로 설정해야 한다. 다른 저장소 이름은 Actions의 GITHUB_REPOSITORY 값으로 자동 적용한다. Pages가 아직 활성화되지 않아도 build 작업은 산출물을 업로드하고, 설정을 마친 후 deploy 작업만 재시도할 수 있다.

GitHub Pages 버전은 실제 브라우저 로컬 저장만 제공하며 계정 로그인·기기 간 동기화를 요청하지 않는다. 기존 Sites의 동기화 버전과 기록 저장 위치가 다르다. 예시 화면은 배포 주소 뒤에 `?demo=reference`를 붙여 연다. 설정과 배포 상태는 [GitHub Pages 배포 문서](docs/github-pages.md)를 따른다.

## 공개 웹과 같은 앱 빌드

완료한 변경을 GitHub `main`에 머지하고 Pages 배포 성공을 확인한다.
Mac에서 같은 소스의 검수 앱을 준비하거나 연결된 기기에 설치한다.

```sh
python3 tool/build_published_ios.py --show-source
python3 tool/build_published_ios.py --device <iPhone-id>
python3 tool/build_published_ios.py --simulator --device <simulator-id>
python3 tool/build_published_android.py --device <Android-id>
```

`--device`를 빼면 검수용 앱 파일까지만 만든다. 두 도구는 성공한 Pages 배포의
커밋을 별도 폴더에 열고, 완성된 앱에 내장된 커밋을 대조한다. 설치 직전과 실행 직후에
공개 웹 커밋을 다시 확인한다. 웹이 바뀌면 현재 배포를 기준으로 다시 실행한다.

iPhone 도구는 같은 커밋의 유효한 서명본이나 전용 작업 폴더의 빌드 캐시를
재사용한다. 캐시가 6GiB 이상이거나 디스크 여유가 30GiB 미만이면 재생성 가능한
캐시를 줄인다. 시뮬레이터와 Android는 배포 커밋을 임시 폴더에 추출해 빌드한다.

로컬 개발에서는 `flutter run -d <device-id>`로 작업 중인 코드를 실행한다.
공개 웹과 비교하는 검수 결과에는 위 도구가 확인한 커밋과 시험한 기기를 남긴다.
스토어에 올릴 Android 앱은 배포용 AAB로 별도 준비한다.

《데미안》 한국어 완역이 필요한 국내 검수용 iOS 앱은 같은 도구에 비공개 판본 ZIP과
새 출력 폴더를 지정한다. `--simulator`와 `--device`도 같이 쓸 수 있다.

```sh
python3 tool/build_published_ios.py --demian-edition <private-edition.zip> --private-output <private-directory>
```

비공개 미리보기와 iOS·Android 검수 빌드를 같은 소스로 만들 때는 다음 명령을
사용한다. `sites-preview`의 결과는 소유자 전용 Site에만 배포한다.

```sh
python3 tool/build_korean_demian.py <private-edition.zip> <private-directory> sites-preview ios-device android-apk --verify-reader
```

## 검사

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
python3 -m unittest discover -s tool -p test_published_builds.py
python3 -m unittest discover -s tool -p test_sync_main.py
# 예시 데이터로 Flutter 위젯 화면 캡처 (브라우저·실기기 검증과 구별):
flutter test tool/capture_preview_test.dart --no-pub
npm run test:server
npm run build
# npm run dev 실행 후:
node --test server/http.integration.mjs
```

빌드는 dist/client의 Flutter 정적 리소스와 dist/server의 동기화 Worker를 만든다. 웹을 완전한 오프라인 PWA로 설치·캐시하는 기능은 아직 제공하지 않는다.

## 데이터

설치형 앱은 SQLite의 writing-human-v1.db 파일에 보관한다. 웹은 기기·계정별 localStorage에 먼저 보관하고 같은 ChatGPT 계정의 PC·모바일 브라우저와 동기화한다. 기존 익명 기기 기록은 구름 버튼의 ‘이 기기 기록 가져오기’로 합친다. 설치형 앱 계정 인증은 아직 연결하지 않았다. 배포 서버와 localhost는 서로 다른 데이터베이스다. 자동 저장 실패는 재시도하고, 기기 저장과 서버 동기화 상태를 구분해서 확인한다. 더 보기 → 기록 보관에서 전체 백업 파일을 내보내고 가져올 수 있다. 필사 TXT와 책 PDF도 같은 메뉴에서 내보낸다.

## 문서

- [페르소나 팀과 새 역할 입사](docs/personas/README.md)
- [제품 원칙과 후속 단계](docs/product.md)
- [구현 구조와 저장 한계](docs/architecture.md)
- [PC·모바일 동기화와 충돌 처리](docs/sync.md)
- [이번 앱의 검증 기록](docs/verification.md)
- [화면 소재와 생성 프롬프트](docs/visual-assets.md)
- [폰트 라이선스](assets/fonts/OFL.txt): Google Fonts가 배포하는 Nanum Myeongjo Regular. ‘쓰는 인간체’가 아니다.

Git 기본 브랜치는 main이다. 소스 저장소는 [namsoon00/writing-human](https://github.com/namsoon00/writing-human)이다. GitHub Pages 배포는 위 워크플로를 사용하며 진행 상태는 저장소의 Actions에서 확인한다. 기존 Sites 배포용 비공개 소스 Git도 유지한다.
