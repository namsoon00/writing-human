# 검증 기록

## 2026-12-26 · 태블릿 손글씨 필사 포함 iOS·Android 테스트 빌드 7 배포

- 두 플랫폼의 `1.0.0 (7)`에 [Pages 검사를 통과한 같은 소스](https://github.com/namsoon00/writing-human/actions/runs/51347801777) `4bfe188865473dde2b88e6d2e47bae67f67f6e88`를 사용했다. 12월 26일의 후속 main 변경은 검증 문서와 검수 자료뿐이다. 공개 미리보기에서 번들 `beb570be415a77e1`을 다시 대조했다. 768×1024 독립 Chrome에서 17개 좌표가 담긴 합성 획과 직접 확인한 글을 같은 쪽에 저장하고 새로고침 뒤 ‘내 손글씨’에서 다시 열었다. 웹은 문자를 직접 입력했고 한국어 인식 채널은 위젯 테스트에서 모의 응답으로 검사했다.
- Google Play 내부 테스트에 12월 23일 올린 Android 버전 코드 7의 상태를 12월 26일 독립 조회로 재확인했다. `completed`, 서명 split APK 171개, universal APK 메타데이터 1개. 빌드 6과 동일한 업로드 인증서, AAB의 ZIP 및 서명 무결성, 소스 식별자, 3개 ABI의 Flutter·디지털 잉크 라이브러리와 Play API 체크섬을 대조했다. AAB SHA-256 `160579ef3222c772673ec82eb48ef2f3cabef626cbacbbc6ba09a18f13252666`.
- iOS 최초 내보내기에서 App Group이 빠져 아카이브 서명 후 다시 내보냈다. 최종 IPA의 ZIP과 앱·공유 확장 서명을 검사하고 실제 entitlements가 빌드 6과 일치하는지 대조했다. 번들 ID·버전·소스 식별자, 프로비저닝 유효기간, iPad 기기군·가로/세로 지원도 확인했다. IPA SHA-256 `5c9c2e80b806b7a4e4754111c5a46ae240deea893254a04d3e6ad8ed793da8c3`.
- Apple 업로드 오류 0건, 후속 SDK 요구 경고 1건. 업로드 `COMPLETE`, 빌드 `VALID`, 만료 전, 내부·외부 테스트 그룹 할당 및 두 상태 모두 `IN_BETA_TESTING`, 자동 알림과 기존 공개 링크 활성 상태를 별도 조회했다. 앱의 인식 모델 다운로드와 새 의존성의 URLSession·CommonCrypto 사용을 검토하고 수출 규정 항목을 처리했다. 정식 출시 트랙에는 변경이 없다.
- [빌드 7 호환성 자료](../test/fixtures/storage/releases/1.0.0-7/)는 배포한 소스에서 생성했다. 인식 당시의 글과 잉크 색·좌표·시간을 고정해 과거 저장 형식부터 백업 반복 복원과 SQLite 재개봉까지 확인했다. iOS·Android 플랫폼 설정과 세로·가로 조합 4건에서 스타일러스의 앞·뒤 쪽 넘김과 편집 초점 중 쪽 유지, 두 쪽의 본문 보존을 검증했다. 최종 정적 분석 오류 없음. 전체 Flutter 검사 903개 통과·조건부 제외 7개. 빌드 7 원본 보존 검사항목을 명시한 뒤 저장 호환성·스타일러스 검사 54개를 다시 통과했다. 실제 iPad·Android 태블릿의 업데이트 설치, 펜 입력감과 한글 필체별 인식 품질은 미검증이다.

## 2026-12-26 · 일일 실사용 검수 · 긴 글 중간 수정과 복원

- 현행 main `4bfe1888`에서 격리된 합성 자료와 개발 드라이버를 넣은 iPhone 17 Pro iOS 26.2(23C54) 검수 앱을 설치해 402×874pt·기본 large에서 책장→책→목차→이어서 쓰기와 XCTest 4건을 수행했다. iOS 두벌식으로 한글을 쓰고 문장 중간을 고쳐 앱 종료·재실행 뒤 동일 본문 19자·커서 [9,9]를 대조했다. 합성 원문 담기·필사하기·기존 쪽으로 이어서 쓰기, 책갈피 올리브·제비꼬리 적용과 재실행도 확인했다. 검수 전용 첫 빌드에서 자산이 누락되어 iOS용 동일 소스의 Flutter 자산을 다시 조립해 글꼴 12종과 아이콘을 확인한 뒤 네 영역과 심층 사용을 모두 다시 검사했다.
- 1,852자 합성 편지를 스크롤해 중간을 고치고 키보드를 닫아 저장한 뒤 종료·재실행했다. 두 번째는 다른 줄에서 한글 조합을 공백으로 끝내고 자판을 연 채 저장 후 종료했다. 본문 1,854·1,856자 해시와 커서 [141,141]·[221,221], 스크롤 295.83·574pt가 각각 복원됐다. [중단 직전](../output/user-review-20261226/proof/13-keyboard.jpg) · [복귀](../output/user-review-20261226/proof/14-return.jpg) · [저장 대조](../output/user-review-20261226/proof/result.json).
- 일반 산문 ‘창가에 놓인 종이를 펼쳐 오늘 붙잡아 두고 싶은 문장을 읽습니다.’에서 ‘붙잡아 두고 싶은 문장을 읽습니다’가 당일 시간 미정 후보로 선택됐다. 같은 합성 쪽에서 드라이버로 ‘오늘’ 2/2, ‘지금’ 0/1, ‘오늘 오후 3시 독서 모임’ 1/1을 대조했다. 달력 확정 0건. [원문](../output/user-review-20261226/proof/17-today.jpg) · [잘못 추출한 제목](../output/user-review-20261226/proof/16-candidate.jpg) · [대조](../output/user-review-20261226/proof/18-now.jpg) · [정상 약속](../output/user-review-20261226/proof/20-appointment.jpg).
- [12월 23일 쪽 목록 문제](#2026-12-23--일일-실사용-검수)를 수정 반영 후 실제 iOS 시뮬레이터 자판 열림 2회·닫힘 1회에서 대조했다. 현재 2쪽에서 진입한 목록의 표지·첫 쪽 카드와 메뉴가 같은 위치에 완전히 보였다. [화면 위치 대조](../output/user-review-20261226/proof/screen-check.json). [공개 Pages](https://github.com/namsoon00/writing-human/actions/runs/51347801777) 번들 `beb570be415a77e1` 및 별도 로컬 웹의 Chrome 320×690 모의에서 글 가운데 삽입·새로고침 후 쪽·커서·스크롤을 복원했다. 소유자 웹은 HTTP 401. 실제 휴대전화·Safari 미검수. 격리 앱·러너 삭제, 전용 시뮬레이터 Shutdown 확인. [일일 보고](../output/user-review-20261226/README.md). 제품 수정·배포 없음.

## 2026-12-23 · 글자 선택·직접 복사 개선 포함 iOS·Android 테스트 빌드 6 배포

- 사용자 설치 오류 제보 뒤 최신 공개 Pages 소스 `76663db018383b5af41ddde3bc27cf4ba44e4f10`을 두 플랫폼의 `1.0.0 (6)`으로 빌드했다. 공개판과 작업 시작 main `05990b17`의 차이는 검증 문서뿐이다. 글자 선택 표시·스크롤·자판 복귀·작품 구절 직접 복사 개선이 포함된다. [기존 소스 CI 및 Pages](https://github.com/namsoon00/writing-human/actions/runs/51333182219) 전체 Flutter 검사 886개 통과·7개 조건부 제외, Chrome 6그룹·배포 성공 기록을 대조했다. 배포 과정에서 앱 기능 소스 수정과 전체 검사를 재실행하지 않았다.
- Android AAB ZIP·JAR 서명 무결성, 이전 빌드 5와 동일한 업로드 인증서, 3개 ABI의 Flutter·낭독 네이티브 라이브러리, 앱 관리 채널·내장 소스 식별자 확인. AAB SHA-256 `c2aa263c6a0433b621fcdc689dae72cad00c27fc45f3c97de11597e8d1326546`. Google Play API 응답의 체크섬·버전 코드 6 일치 및 내부 테스트 Edit 커밋 후 독립 조회에서 `completed` 확인. Google Play generated APKs API로 빌드 5와 6 모두 서명된 split APK 171개 및 universal APK 메타데이터가 반환되는 것을 확인했다.
- Play Console에서 내부 테스트 이메일 목록을 새로고침한 뒤 사용자가 추가 요청한 계정이 등록된 4명 목록에 실제 남아 있고 해당 목록이 선택된 상태임을 대조했다. 설치 전 오류 화면은 Google Play의 일반 오류였다. 해당 사용자의 실기기·로그인 계정·개별 참여 여부와 설치 오류 상세 원인은 아직 확인할 수 없었다. [Google Play 내부 테스트 참여 안내](https://support.google.com/googleplay/android-developer/answer/9845334?hl=ko).
- iOS 서명된 아카이브 내보내기, IPA ZIP·`codesign --verify --deep --strict`, 앱·공유 확장의 버전 6·번들 ID·App ID 접두사·실제 서명 App Group이 이전 빌드 5와 일치함, 앱 관리 채널·내장 소스 식별자 확인. IPA SHA-256 `a984b642de697a7cad506cc13ea969dab9873e2646bbca39c37ab388076e0745`. Apple API 업로드 오류 0건, 처리 완료·`VALID`, 이전 iOS 네이티브 의존성과 암호화 관련 소스 불변으로 기존 분류 적용. 별도 조회에서 내부·외부 그룹 빌드 6 배정·양쪽 `IN_BETA_TESTING`·자동 알림·공개 링크 활성 및 100명 제한을 확인했다. SDK 26.4의 2027년 4월 이후 SDK 27 요구와 Flutter 기본 시작 이미지 경고가 있었다.
- 최종 AAB·IPA와 내보내기 설정을 로컬 배포 보관 폴더에 보존하고 작업의 임시 소스·빌드·검수·Xcode 파생 데이터·배포 중간 로그를 정리했다. 실제 전화기에서의 설치 및 기존 기록 복원은 미검증이다.

## 2026-12-23 · 원본 표지 삽화 개선 포함 iOS·Android 테스트 빌드 5 배포

- 작업 시작 시 최신 공개 Pages 소스 `e155cf6a6c0b9c5c17ad42702152eab0bfd9f321`을 두 플랫폼의 `1.0.0 (5)`로 빌드했다. 원본 삽화와 짙은 리넨 표지의 가는 윤곽선을 포함한다. [기존 소스 CI 및 Pages](https://github.com/namsoon00/writing-human/actions/runs/51311285830) 전체 Flutter 검사 883개 통과·7개 조건부 제외, Chrome 6개 그룹·배포 성공 기록을 대조했다. 이번 배포에서는 앱 기능 소스 수정 및 전체 검사를 재실행하지 않았다. 빌드 후 원격 main에 글자 선택 관련 후속 변경이 올라왔으므로 이 배포본에는 그 변경이 포함되지 않는다.
- Android AAB ZIP·JAR 서명 무결성, 이전 빌드 4와 동일한 업로드 인증서, 3개 ABI에서 Flutter·낭독 라이브러리, 앱 관리 채널·내장 소스 식별자 확인. AAB SHA-256 `679c82ef5cb83a93fb72ce92b8fce8874bb7cc66518a438d07fefc1dc3f577cf`. Google Play API 업로드 체크섬·버전 코드 5 일치, 내부 테스트 Edit 커밋과 독립 조회에서 `completed` 확인.
- iOS 서명된 아카이브 내보내기, IPA ZIP·`codesign --verify --deep --strict`, 앱·공유 확장의 버전 5와 번들 ID·App ID 접두사·실제 서명 App Group의 이전 빌드 4 일치, 앱 관리 채널·내장 소스 식별자 확인. IPA SHA-256 `975d76d064959a627abe205bbb67feee0dd08b78a2237b28ee9f89a3f24843f7`. Apple API 업로드 오류 0건, 처리 완료·`VALID`, 이전 iOS 네이티브 의존성과 암호화 관련 소스 변화 없음 확인 후 기존 분류 적용. 별도 조회로 내부·외부 테스트 그룹 빌드 5 배정 및 양쪽 `IN_BETA_TESTING`, 자동 알림·공개 링크 활성, 100명 제한을 확인했다. SDK 26.4의 2027년 4월 이후 SDK 27 요구 및 Flutter 기본 시작 이미지 경고가 있었다.
- 사용자가 추가 요청한 Google Play 내부 테스터 계정 1명을 기존 사용 중인 이메일 목록에 추가했다. 콘솔 저장 후 등록 인원 3명에서 4명으로 증가와 목록 선택 유지 확인. 이메일 주소는 공개 저장소에 기록하지 않았다.
- 최종 AAB·IPA 및 내보내기 설정을 로컬 배포 보관 폴더에 보존하고 이번 작업의 임시 소스·빌드·검수·Xcode 파생 데이터·배포 중간 로그를 정리했다. 실제 휴대폰 업데이트 설치 및 필사 기록 복원은 미검증이다.

## 2026-12-23 · 글자 선택 표시와 스크롤, 자판 및 작품 복사

- 사용자 화면에서 선택 색이 짧은 마지막 글줄의 끝을 지나고 스크롤한 뒤 글과 다른 위치에 표시되었다. Flutter 편집기의 기본 최대 폭 선택과 스크롤된 상자를 스크롤 전 텍스트 크기에 맞춰 자르는 페인트 경로를 확인했다. `PaperSelectionHighlight`로 실제 글자 상자의 표시 영역만 칠하고 기본 손잡이를 유지하며 돋보기를 제거했다. 선택 범위·본문·조합·저장 경로는 기존 값을 사용한다.
- 실제 위젯 페인트에서 길이가 다른 두 행의 글자 범위와 그려진 면을 대조했다. +24px 스크롤과 -48px 경계 이동에서도 글자 상자와 표시 영역이 일치하고 저장된 본문·선택 범위가 유지됐다. 포커스가 이미 사라진 후 책장을 열어 시스템 자판 닫기 요청을 명시적으로 보내는 iOS 플랫폼 변형 검사를 통과했다.
- 320px 작품 화면과 카페 작품에서 길게 누른 구절의 복사 버튼을 직접 누르고 클립보드의 원문, 버튼 48px 이상, 추가 조작과 오류 없음 여부를 확인했다. 기존 구절 저장 재시도와 밑줄 보존 검사도 통과했다. 최초 관련 검사에서 버튼 텍스트 스타일 전환 예외 한 건을 확인해 버튼 상태와 스타일을 보완하고 재검사했다. 최종 배포 및 설치형 검수는 아래에 이어 기록한다.
- 최종 소스 `c7522a47`의 Flutter 정적 분석 정상. 변경한 선택·자판·작품 복사·기존 구절 저장 검사 4개를 다시 통과했다. iPhone 17 Pro iOS 26.2 격리 시뮬레이터에 Debug 빌드를 설치했다. 실제 자판으로 단어 선택, 전체 선택, 종이 드래그, 복사, 책장 이동을 조작했다. 선택 표시가 두 줄의 실제 너비를 따랐고 자판이 사라진 책장을 확인했다. 클립보드와 SQLite 본문이 같고 선택 범위 0–26 및 쪽 ID를 유지했다. 검수 기기를 종료·삭제했다. [두 줄 선택](../output/selection-geometry-20261223/02-unequal-lines-selection.png) · [드래그 후](../output/selection-geometry-20261223/03-after-paper-scroll.png) · [자판 없는 책장](../output/selection-geometry-20261223/05-shelf-settled.png) · [저장과 복사 결과](../output/selection-geometry-20261223/native-sqlite.json). iOS·Android 실기기는 미검증이다.
- 최초 [CI](https://github.com/namsoon00/writing-human/actions/runs/51331153492)에서 7개 검사 실패를 확인했다. 전체 879개 통과 및 Chrome 6그룹 성공. 두 플랫폼의 쪽 넘김 검사는 새 글자의 실제 글자 상자와 이전 미리보기의 최대 선택 상자를 비교하고 있었다. 두 화면을 동일한 tight 글자 상자로 대조하도록 수정했다. 다른 5개 원문 찾기 검사에서는 비활성 포커스 문맥 조회가 실패해 명시적인 노트 자판 닫기와 일반 검색 입력 닫기를 구분하고 사용 가능한 컨트롤러 값을 먼저 읽도록 보완했다. 실패했던 7개와 추가 선택·자판·원문 저장 검사 등을 포함한 재검사 10개를 모두 통과했다.
- 로컬 웹 `740881a82e16f128`의 모바일 Chrome 390px에서 단어 2개를 각각 골라 복사한 뒤 책장과 작품 〈감자〉로 진입했다. 읽던 문장을 길게 누르고 하단의 복사를 직접 눌렀으며 읽기 문장과 클립보드가 동일하고 기존 노트 본문이 보존됐다. 실행 오류 0건. [작품 복사](../output/selection-geometry-20261223/local-final-4/07-reader-copy.png) · [로컬 브라우저 결과](../output/selection-geometry-20261223/local-final-4/result.json). 이 브라우저 검수는 최초 구현 소스이며 후속 보완은 동일한 실제 공개 검수로 확인한다.
- 보완 소스 `76663db0`으로 다시 설치한 iPhone 17 Pro iOS 26.2 시뮬레이터에서 실제 단어 선택·전체 선택·종이 드래그·복사·책장 및 작품 목록 이동을 통과했다. 원래 본문, 범위 0–26, 같은 쪽 ID, 클립보드 일치와 자판이 내려간 책장을 확인했다. [최종 두 줄 선택](../output/selection-geometry-20261223/final-native/02-unequal-lines-selection.png) · [책장](../output/selection-geometry-20261223/final-native/04-shelf-without-keyboard.png) · [최종 SQLite·복사 결과](../output/selection-geometry-20261223/final-native/native-sqlite.json). 추가 시뮬레이터 자동 조작에서 추천 표지·작품 목록의 해당 작품 진입을 완료하지 못해 작품 복사는 해당 환경에서 직접 확인하지 못했다. 위젯 검사와 실제 브라우저에서 작품 복사를 확인했다. 검수용 기기를 종료·삭제했다.
- [최종 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51333182219) 8개 작업 전부 성공. 전체 Flutter 검사 886개 통과·조건부 제외 7개, 과거 저장 형식 41개, Chrome 6그룹, 낭독 DSP 6개 통과. 공개 페이지가 가리키는 번들과 실제 파일 SHA-256 앞 16자리 `0ad1eff9af05b41a` 일치. 390px 모바일 Chrome 터치 모의에서 두 단어의 정확한 복사, 키보드 입력 영역이 사라진 책장, 〈감자〉의 구절 선택 및 하단 직접 복사, 기존 노트 보존을 확인했다. 실행 오류 0건. [공개 작품 복사](../output/selection-geometry-20261223/public-final/07-reader-copy.png) · [공개 검수 결과](../output/selection-geometry-20261223/public-final/result.json). 별도 배포한 앱 빌드 5에는 이번 글자 선택 변경이 포함되지 않는다.

## 2026-12-23 · 원본 삽화와 표지 외곽선

- 사용자가 미색 사각 라벨을 보고 표지가 어색하다고 판단하고 원본 삽화는 그대로 두고 테두리만 다듬어 달라고 요청했다. [원본 삽화·외곽선 비교 시안](../output/cover-original-ink-outline-20261223/원본삽화_테두리_시안.png).
- 공용 `BookCover`의 짙은 리넨에는 원본 그림의 투명 외곽을 따라 가는 미색 윤곽을 더한다. 원본 이미지 위젯의 색 필터와 이미지 자산은 바꾸지 않는다. 위젯 검사에서 작은 녹색·푸른 표지의 윤곽이 원본 이미지 제공자를 사용하고 원본 색상 값이 없는 상태인지, 밝은 표지와 그림 없는 표지에는 윤곽이 생기지 않는지 확인했다. 정적 분석 오류 없음.
- 관련 Flutter 검사 120개 통과(6개 건너뜀), 전체 883개 통과(7개 건너뜀). [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51311285830)의 빌드·Chrome 6개 작업·배포 성공.
- 실제 공개 웹 Chrome 390×844에서 배포 번들 `98e6e3960f4e9cc9`의 동백꽃·날개·운수 좋은 날·초혼을 검색해 사각 라벨 제거, 원본 삽화와 가는 외곽, 작은 표지의 배치를 확인했다. 실행 오류 0건. [동백꽃](../output/cover-original-ink-outline-20261223/after/동백꽃.png) · [날개](../output/cover-original-ink-outline-20261223/after/날개.png) · [운수 좋은 날](../output/cover-original-ink-outline-20261223/after/운수%20좋은%20날.png) · [검사 결과](../output/cover-original-ink-outline-20261223/after/result.json). 모바일 실기기 설치 검수는 수행하지 않았다.

## 2026-12-23 · 짙은 리넨 표지의 삽화 대비

- 실제 공개 웹 390×844 작품 검색에서 동백꽃·날개·운수 좋은 날의 작은 녹색 표지에 어두운 삽화가 묻히는 것을 확인했다. 공용 `BookCover`에서 짙은 리넨의 삽화 뒤에 미색 종이 면과 가는 테두리를 두고 제목이 없는 작은 표지는 그림을 가운데에 배치했다.
- 44px 폭의 녹색·푸른 표지의 종이 면 크기와 밝기, 중앙 배치, 밝은 표지와 삽화 없는 표지의 표시를 위젯 검사로 확인했다. Flutter 정적 분석 오류 없음.
- 관련 검사 120개 통과(6개 건너뜀), 전체 Flutter 검사 883개 통과(7개 건너뜀). [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51301375750)의 빌드·Chrome 검사 6개 작업·배포 성공.
- 실제 공개 웹 Chrome 390×844에서 수정 전 번들 `01cd7744acda0f8a`와 수정 후 번들 `e984bb6cdff32956`의 동백꽃·날개·운수 좋은 날·초혼 표지를 동일한 검색 위치에서 캡처해 비교했다. 녹색 리넨 위에 그림의 형태와 선이 드러났고 밝은 표지도 중앙에 그림이 표시됐다. 실행 오류 0건. [수정 전 동백꽃](../output/cover-contrast-20261223/before/동백꽃.png) · [수정 후 동백꽃](../output/cover-contrast-20261223/after/동백꽃.png) · [수정 후 날개](../output/cover-contrast-20261223/after/날개.png) · [검사 결과](../output/cover-contrast-20261223/after/result.json). 모바일 실기기 설치 검수는 수행하지 않았다.

## 2026-12-23 · 첫 필사와 카페 개선 포함 iOS·Android 테스트 빌드 4 배포

- 최신 공개 Pages 소스 `b359b356f45656aab3ad6fd7178bf826f69ba68b`를 두 플랫폼의 `1.0.0 (4)`로 빌드했다. 작업 시작과 배포 확인 시 main `cd162008` 및 공개판의 차이는 검증 문서뿐이었다. 첫 책·원문 추천·오늘의 필사 미리보기, 문학 펜 드로잉 삽화, 카페 읽기·쓰기·달력, 글자 선택 및 일정 개선이 포함됐다. [기존 소스 CI 및 Pages](https://github.com/namsoon00/writing-human/actions/runs/51275462098) 전체 Flutter 검사 882개 통과·조건부 제외 7개, Chrome 6개 그룹·배포 성공 기록을 대조했다. 배포 작업에서 앱 소스를 수정하거나 전체 검사를 다시 실행하지 않았다.
- Android AAB의 ZIP·JAR 서명 검사, 이전 빌드 3과 업로드 인증서 일치, 3개 ABI의 Flutter 및 낭독 라이브러리와 앱 관리 채널, 내장 소스 식별자 확인. AAB SHA-256 `e2bde8567e129be2e1c4bfda6ea9e714e9c900659264475ca0d8ac8997f4b22a`. Google Play API의 업로드 체크섬·버전 코드 4 일치, 내부 테스트 Edit 커밋 이후 독립 조회에서 `completed`를 확인했다.
- iOS는 기존 배포용 팀·수동 프로파일로 서명된 아카이브를 바로 내보냈다. IPA ZIP 무결성·`codesign --verify --deep --strict`, 앱·공유 확장의 버전 4·번들 식별자·App ID 접두사·실제 서명 App Group이 이전 빌드 3과 일치함, 앱 관리 채널 및 내장 소스 식별자를 확인했다. IPA SHA-256 `d484218ee9688c14e9802e7a9d6ddb25e30b686bea757aeae5b9d255abeb0bd8`. Apple API 업로드 오류 0건, 처리 완료·`VALID`, 기존 암호화 분류 적용(이전 배포 이후 iOS 네이티브 의존성 및 암호화 관련 변경 없음), 외부 베타 검토 제출 후 별도 조회에서 내부·외부 그룹 빌드 4 배정·양쪽 `IN_BETA_TESTING`·자동 알림 활성·공개 링크 활성 및 100명 제한을 확인했다. SDK 26.4의 2027년 4월 이후 SDK 27 요구 경고 및 Flutter 기본 시작 이미지 경고가 있었다.
- 최종 서명 AAB·IPA 및 iOS 내보내기 설정을 로컬 배포 보관 폴더에 남기고 이번 임시 소스·빌드·검수·Xcode 파생 데이터와 내보내기 로그를 정리했다. 실제 휴대폰 업데이트 설치 및 기존 필사 기록 복원은 미검증이다.

## 2026-12-23 · 빈 책장과 원문 담기 추천 구절

- 첫 책 만들기 표지와 상단 세 동작의 가운데 달력, 원문 담기 첫 화면의 가져오기 도구·가로 서가·추천 구절을 승인 시안에 맞춰 공통 Flutter 화면에 적용했다.
- 관련 Flutter 검사 134개 통과, 6개 건너뜀. 추천 구절의 취소와 필사, 담기 저장 실패 후 재시도, 날짜별 순환·이미 필사한 구절 제외, 오늘의 필사 후보의 삽화와 첫 책 만들기 취소를 다시 다룬 검사 5개 통과.
- 전체 Flutter 테스트 882개 통과, 7개 건너뜀. 정적 분석 오류 없음. [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51275462098)의 빌드·Chrome 검사 6개 작업·배포 모두 성공.
- 메밀꽃 필 무렵의 ‘장터가 가까워질 때’ 구절 그림은 사용자가 선택한 문학 펜 드로잉 기준에 맞춰 허 생원과 나귀, 저녁 마을 등불을 ImageGen으로 그렸다. 원본 1536×1024 투명 PNG에서 768×512 투명 WebP를 만들고 해당 구절과 판본에 정확히 연결했다. [시안](../output/daily-passage-illustration-concept-20261223/오늘의필사_장면삽화.png) · [생성 지시](../output/daily-passage-illustration-concept-20261223/prompt.txt). 다른 구절에 장면 삽화가 준비되지 않은 경우 해당 작품의 대표 삽화로 표시한다.
- 실제 공개 웹 번들 `01cd7744acda0f8a`의 Chrome 390×844 터치 환경에서 첫 책 만들기 취소, 달력 중앙 좌표, 오늘의 필사 장터 삽화, 추천 구절 미리보기 취소와 필사 진입을 확인했다. 책장에 읽는 작품이 0권과 5권일 때 사진 고르기의 화면 좌표는 모두 (20, 61), 크기는 171×48px이었다. 실행 오류 0건. [빈 책장](../output/intake-first-book-20261223/public-verified/empty-shelf.png) · [오늘의 필사](../output/intake-first-book-20261223/public-verified/daily-preview.png) · [원문 담기와 책](../output/intake-first-book-20261223/public-verified/intake-with-books.png) · [구절 미리보기](../output/intake-first-book-20261223/public-verified/recommended-preview.png) · [검사 결과](../output/intake-first-book-20261223/public-verified/result.json). 모바일 실기기 설치 및 카메라 촬영 검수는 수행하지 않았다.

## 2026-12-23 · 첫 필사의 상황과 오늘의 필사 미리보기

- 승인한 두 화면 시안의 구절·삽화·상황, 글을 쓰기 전 다른 구절 선택과 책장 복귀, 갈색 기본 잉크를 공통 Flutter 코드에 적용했다.
- `flutter analyze` 오류 없음. 관련 위젯·원문·SQLite 검사 50개 통과. 미리보기 취소 및 저장 전·후, 기존 빈 쪽 재사용, 작성 도중 재실행과 기존 잉크 보존을 검사했다.
- 추가한 첫 필사 기록의 상황 표시 및 새 SQLite 저장소 초기 잉크 검사를 포함해 전체 Flutter 테스트 876개 통과, 7개 건너뜀. [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51261998836)의 빌드·Chrome 검사 6개 작업·배포 모두 성공했다.
- 실제 공개 웹 번들 `f1f4b4d547c63789`의 Chrome 390×844 터치 환경에서 첫 필사 입력과 재실행 후 갈색 획 및 하단 상황·삽화, 오늘의 필사 미리보기의 다른 구절과 취소, 필사하기 뒤 첫 입력 전 미저장 및 입력 후 기존 글 보존을 확인했다. 실행 오류 0건. 해당 구절에 맞는 삽화가 준비된 경우 미리보기에도 표시한다. [첫 필사](../output/daily-preview-brown-20261223/public/restored-first-scene.png) · [오늘의 필사](../output/daily-preview-brown-20261223/public/daily-preview.png) · [브라우저 확인 결과](../output/daily-preview-brown-20261223/public/result.json).
- 모바일 실기기 설치·입력 검수는 수행하지 않았다.

## 2026-12-23 · 노트 글자 범위 선택과 반복 편집

- 실제 iOS 플랫폼 변형의 두 번 누르기 검사에서 선택한 단어 ‘문장이’ 대신 빈 선택을 확인했다. 본문 위 단일 탭 인식기가 기본 `TextField`의 연속 탭을 가로채던 흐름을 변경했다. 단일 탭의 글자 좌표와 빈 종이 입력, 한글 조합 보호, 자판 다시 열기 검사를 유지했다.
- 같은 합성 한국어 문장에서 두 번 누르기로 단어를 선택하고 실제 선택 손잡이를 다음 줄까지 움직였다. 복사 문자열 ‘문장이 평범한 날의 한가운데’, 밑칠 범위 ‘평범한’, 다시 선택한 ‘떠올랐어’를 대조했다. 대기 중이던 저장을 선택 중 완료시켜 편집기와 본문·선택·하단 메뉴의 동일성과 저장된 밑칠을 확인했다. 모바일 플랫폼 변형 위젯 검증이다.
- 임시 SQLite에서 첫 저장을 대기시킨 상태로 선택 위치를 연속 변경하고 본문 수정도 한 번 끼웠다. 변경 전 19번의 저장, 변경 후 4번의 순차 저장을 확인했다. 최종 본문과 선택 위치, 최신 저장 실패 후 재시도 및 실제 SQLite 재조회가 통과했다. 선택 전용 대기 저장을 합치며 본문 및 기타 저장의 순서를 유지한다.
- 관련 위젯·SQLite·기존 저장 형식·복귀·카페 검사 130개 통과. 이후 줄을 건너는 실제 손잡이 이동 검사와 iOS 단어 반복 선택을 추가 확인했다. 최초 [CI](https://github.com/namsoon00/writing-human/actions/runs/51234122139)의 두 손가락 확대·축소 재검사에서 빈 종이 탭 인식기가 본문 터치의 포인터 ID 재사용 시 이전 제스처를 종료하는 문제가 발견됐다. 본문 터치가 빈 종이 탭 인식기에 영향을 주지 않도록 `77de8212`에서 보완했다. 최종 확대·축소, 빈 종이, 반복 선택 검사 6개, SQLite 검사 2개 및 Flutter 정적 분석을 통과했다.
- 소스 `db1a9bda`를 iPhone 17 Pro iOS 26.2의 격리 시뮬레이터에 설치하고 실제 자판과 두 번 누르기를 사용했다. ‘문장이’ 복사, ‘한가운데’ 밑칠, ‘잊고’ 재선택과 복사를 수행했고, SQLite에서 정확한 밑칠 범위 11–15와 선택 범위 21–23, 원래 본문·쪽 ID 유지 및 앱 다시 열기 후 동일한 상태를 확인했다. 검수용 기기를 종료·삭제했다. [세 번째 선택](../output/repeated-selection-20261223/04-third-word-after-highlight.png) · [선택과 저장 결과](../output/repeated-selection-20261223/native-sqlite.json) · [다시 연 노트](../output/repeated-selection-20261223/native-reopened.png). 최종 확대·축소 보완은 위젯 검사로 확인했으며 iOS·Android 실기기는 미검증이다.
- 최종 소스 `77de8212`의 로컬 웹 빌드 `bb05b93d4d648fc6`에서 Chrome 390×844 터치 모의와 자판 크기 viewport 변경을 사용해 단어 선택 → 복사 → 다른 단어 선택 → 밑칠 → 세 번째 단어 선택 → 복사를 수행했다. 복사 문자열·저장 본문·선택 위치·밑칠 범위 일치 및 실행 오류 0건을 확인했다. [로컬 브라우저 결과](../output/repeated-selection-20261223/local-final/result.json).
- 최종 [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51236090280) 8개 작업 전부 성공. 전체 Flutter 검사 874개 통과·조건부 제외 7개, 기존 저장 형식 41개, Chrome 6그룹·낭독 DSP 6개 통과. 실제 공개 페이지 실행 번들과 SHA-256 앞 16자리 `bb05b93d4d648fc6` 일치. 동일한 Chrome 모바일 터치 검수에서 ‘문장이’, ‘한가운데’, ‘잊고’ 선택과 복사·밑칠, 저장 범위 및 원래 본문이 일치했고 실행 오류는 0건이었다. [공개 화면](../output/repeated-selection-20261223/public-final/03-third-word-after-highlight.png) · [공개 검수 결과](../output/repeated-selection-20261223/public-final/result.json). 이번 작업에서 스토어 빌드는 변경하지 않았다.

## 2026-12-23 · 문장형 노트 일정명 인식

- 사용자 제보 `태오의 첫 축구 시합은 1월 2일이다.`에서 날짜 뒤의 서술어 ‘이다’를 제목으로 인식했던 문제를 재현했다. 같은 형태의 합성 노트로 공개 수정 전 번들 `512ab496171a1598`의 제목 ‘이다’를 확인했다. 문장형 날짜 앞의 주어, 날짜 뒤의 조사·서술어, 명확한 방문·만남 표현, 날짜 앞뒤 시간과 날짜 뒤 연결 어미를 처리한다. 날짜만 있는 문장·과거·취소·명확한 감정과 회상 표현은 후보에서 제외하며 기존 메모와 동일한 일정은 같은 후보 ID를 유지한다. 이미 확정한 일정 저장값은 보존한다.
- 소스 `7f81340f`의 Dart 포맷·Flutter 정적 분석 정상, 일정 검사 23개 통과. [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51211386501) 8개 작업 성공, 전체 Flutter 검사 872개 통과·조건부 제외 7개, 저장 형식 41개, Chrome 6그룹 및 낭독 DSP 6개 통과.
- 실제 공개 Chrome 390×844 격리 터치 모의에서 번들 `6efed10e7a733f33`의 실제 SHA-256 앞 16자리 일치 확인. 같은 합성 문장의 일정명이 ‘민서의 첫 축구 시합’으로 표시되고 2027-01-02 시간 미정 일정 하나로 저장됐다. 1월 2일을 선택하고 새로고침한 뒤 노트·일정 동일, 실행 오류 0건. [수정 전](../output/sentence-schedule-20261223/public-before/02-review.png) · [수정 후](../output/sentence-schedule-20261223/public-after/02-review.png) · [저장·복원 결과](../output/sentence-schedule-20261223/public-after/result.json).
- 같은 소스를 iPhone 17 Pro iOS 26.2 검수 전용 시뮬레이터의 별도 개발 드라이버 앱으로 설치·실행했다. 노트 → 발견한 일정 → 달력에 담기 → 1월 2일 선택을 실제 조작했다. 동일 제목·날짜·시간 미정인 일정 하나를 SQLite 읽기 전용으로 확인했으며 앱 종료·재실행 후 쪽 본문과 저장 상태가 동일했다. 격리 검수 앱을 삭제하고 `Shutdown`을 확인했다. [iOS 화면](../output/sentence-schedule-20261223/simulator/02-review.png) · [달력](../output/sentence-schedule-20261223/simulator/04-calendar-event.png) · [저장·복원](../output/sentence-schedule-20261223/simulator/sqlite-check.json) · [종료 기록](../output/sentence-schedule-20261223/simulator/shutdown.json). 실제 설치형 iOS·Android 기기는 미검증이다.

## 2026-12-23 · 카페 공용 작성·작품·달력과 나가기

- 창가 책상의 쓰는 책 선택은 공용 책장, 작품 목록·전문은 공용 작품 화면, 필사는 공용 종이와 편집기, 잉크·오늘의 필사는 기존 라이브러리 값으로 연결했다. 차·소품·음악은 공간 상태를 사용한다. 다이어리는 독립적인 메시와 조작 대상으로 배치해 책상 메뉴와 함께 공용 달력을 연다. 일반 오늘의 필사에서 카페에 들어와 같은 쪽 ID와 본문을 이어 쓰는 검사, 달력 기록을 열고 원래 카페 시점으로 복귀하는 검사, 시스템 뒤로와 가장자리 스와이프로는 카페 자체를 닫지 않고 명시적인 나가기 버튼으로 복귀하는 검사를 통과했다.
- 첫 다이어리 위치가 좁은 화면에서 시야를 벗어나 책상 안쪽의 빈 자리에 다시 배치했다. 320×690 및 390×844에서 기존 차 도구·책·펜꽂이와 다이어리의 레이 선택 검사를 통과했다. 중간 전체 로컬 검사 868개 통과·조건부 제외 7개이며 이전 카페 전용 잉크와 출처 표시 검사 두 건은 실패했다. 공용 화면에 맞춘 두 개별 재검사는 모두 통과했다. 브라우저 위젯 환경에서는 전문 자산 로드 완료를 기다리지 않고 공용 전문 화면 진입과 복귀를 검수한다.
- 기능 소스 `d521acf1`, 검수 보완 `25a2c611`의 [최종 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51208320989) 8개 작업 전부 성공. Dart 포맷·Flutter 정적 분석 정상, 전체 Flutter 검사 870개 통과·조건부 제외 7개, 과거 저장 형식 호환 검사 41개와 여섯 Chrome 작업 성공. 최초 CI는 카페 전용 표시를 검사한 조건에서 실패하여 공용 화면에 맞춰 다시 검수했다. 실제 로컬 웹 빌드 `512ab496171a1598`의 Chrome WebGL 모바일 모사 390×844 터치에서 다이어리→달력→카페, 공용 작품 목록→카페, 공용 노트→카페, 명시적인 카페 나가기→책장을 검수했다. 실행 오류 0건. [책상](../output/cafe-common-20261223/local-browser/01-desk.png) · [달력](../output/cafe-common-20261223/local-browser/02-calendar.png) · [공용 노트](../output/cafe-common-20261223/local-browser/05-shared-notebook.png) · [로컬 실제 브라우저 결과](../output/cafe-common-20261223/local-browser/browser-result.json).


- 공개 페이지의 로더가 가리키는 웹 번들 `512ab496171a1598`와 실제 실행 번들의 식별자가 일치했다. 새 Chrome 프로필의 390×844 터치에서 로컬 검수와 같은 다이어리·달력·공용 작품·노트·명시적인 나가기 흐름을 모두 완료했고 실행 오류 0건이었다. [공개 책상](../output/cafe-common-20261223/public-390/01-desk.png) · [공개 달력](../output/cafe-common-20261223/public-390/02-calendar.png) · [공개 공용 작품](../output/cafe-common-20261223/public-390/04-shared-works.png) · [공개 공용 노트](../output/cafe-common-20261223/public-390/05-shared-notebook.png) · [공개 검수 결과](../output/cafe-common-20261223/public-390/browser-result.json). 로컬 서버와 독립 브라우저 프로필을 정리했다. iOS·Android 실기기의 설치 버전은 이번 변경으로 다시 배포하거나 검증하지 않았다.


## 2026-12-23 · 쪽 목록 진입 및 원문 담기 접근성

- 오전 검수의 iOS 쪽 목록 미리보기 위로 밀림(2/2)과 공개 Chrome 402×540→874에서 첫 행 31.17px 잘림을 대조했다. [iOS 비교](../output/user-review-20261223/page-list-keyboard-comparison.jpg) · [공개 비교](../output/prelaunch-review-20261223/page-list-resize/result.json). 초기 목록 높이로 고정되던 시작 위치를 자판/화면 크기 변경 뒤 다시 맞추며, 실제 스크롤이 시작된 이후에는 사용자가 움직인 위치를 유지한다.
- 수정 전 신규 위젯 검사에서 자판 해제 뒤 목록 오프셋 31.1667(기대 0)을 재현했다. 수정 후 자판 높이 334→220→100→0에서 메뉴 위치가 닫힌 자판으로 진입할 때와 일치하고 두 쪽 본문이 보존됐다. 26쪽의 현재 쪽 진입 및 사용자가 직접 스크롤한 뒤 높이 전환 검사도 통과했다.
- 원문 담기의 작품 둘러보기 접근성 이름이 다음 제목과 합쳐지는 문제는 수정 전 정확한 접근성 이름을 찾는 회귀 검사 실패로 확인했다. 작품 행과 다음 제목을 별도 의미 노드로 구분한 뒤 실제 행 높이, 접근성 활성화와 원문 찾기 진입, 글이 생성되지 않음을 확인했다.
- Dart 포맷·Flutter 정적 분석 정상. 관련 쪽 이동·원문 담기 검사 122개 통과·조건부 제외 6개. 병렬 로컬 전체 검사 중 카페 이미지 수명 검사가 시간 초과되어 전체 실행을 중단했으나, 최종 소스 `9f75c478`의 [전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51205739422)에서 Flutter 전체 검사 868개 통과·조건부 제외 7개, Chrome 여섯 그룹을 포함한 8개 작업 모두 성공했다.
- 실제 공개 번들 `020e0947fbc276d0`과 로컬 JS 파일 SHA-256 전체 64자리가 일치했다. 공개 402px Chrome에서 540→874px의 높이 전환 뒤와 874px에서 직접 연 쪽 목록의 첫 행과 이전 쪽·현재 쪽 메뉴의 좌표가 일치했다. 1쪽 메뉴의 높이 48px, 두 쪽의 글과 선택 위치 보존. [높이 전환 후](../output/page-list-fix-20261223/public-page-list-retry/03-expanded-list.png) · [직접 진입](../output/page-list-fix-20261223/public-page-list-retry/04-full-list.png) · [좌표와 저장](../output/page-list-fix-20261223/public-page-list-retry/result.json).
- 공개 320×690 별도 Chrome에서 작품 둘러보기의 의미 요소가 280×66px 행과 일치하고 별도 접근성 이름을 가진 것을 확인했다. 해당 영역의 중심 터치로 작품 찾기가 열리며 저장 쪽은 0개였다. 첫 공개 검사에서는 새 브라우저의 로딩이 제한 시간을 넘겼고 더 긴 대기로 두 경로 모두 재검사하여 실행 오류·네트워크 오류 0건을 확인했다. [원문 찾기](../output/page-list-fix-20261223/public-intake-retry/02-catalog.png) · [결과](../output/page-list-fix-20261223/public-intake-retry/result.json). 실제 iOS·Android 설치형 기기 및 VoiceOver/TalkBack은 이번 변경으로 재검증하지 않았다.

## 2026-12-23 · 일일 실사용 검수

- 짧은 아침 시간에 한 글을 두 쪽으로 나누어 쓰는 가상 40대 여성 독자의 과업으로 iPhone 17 Pro iOS 26.2(23C54), 402×874pt·시스템 글씨 `large`에서 최신 main `bb51c005` 동일 소스의 격리 검수 앱을 사용했다. Flutter 개발 드라이버 앱 식별자 연결 5.1초, 실제 두벌식 자모키 XCTest로 기본 3개 검사 통과. 글쓰기·중간 수정과 재실행에서 본문 19자·커서 [9,9], 원문 직접 담기와 새 필사·기존 필사 복귀, 책장과 목차 진입, 천 책갈피 올리브·제비꼬리 적용 및 재실행 보존을 SQLite 읽기 전용으로 대조했다.
- 심층 과업은 첫 쪽에서 키보드를 열고 원문을 두 번 왕복한 뒤 ‘한 쪽 더’를 눌러 두 번째 쪽에 실제 한글을 작성했다. 기존 글과 새 글의 본문 11·2자, 커서 [11,11]·[2,2], 첫 쪽 원문 연결이 유지됐다. 키보드에서 쪽 목록을 열고 1·2쪽을 왕복한 뒤 앱 종료·재실행에서 동일했다. [심층 입력](../output/user-review-20261223/deep/20-first-page-keyboard.png) · [복귀 확인](../output/user-review-20261223/deep-complete-sqlite.json). 최초 자동 탐색·제목 조회 실패 및 0건 실행 뒤 검수 러너를 재설치하여 미완료 조작을 실제 화면 좌표로 완료했다.
- 새로 관찰한 쪽 목록 문제는 2쪽에서 자판을 연 채 가운데 쪽수를 누르면 표지와 1쪽 카드가 같은 최종 화면에서 약 126pt 위로 이동해 이전 글의 본문 미리보기와 메뉴가 보이지 않는 것이다(2/2). 자판을 닫은 상태에서 같은 2쪽의 목록을 열면 양쪽 카드 전체가 나타났다(1/1). 이전 쪽을 선택할 수 있고 글·커서는 보존됐다. 키보드 해제 전의 높이로 초기 스크롤이 정해지는 부분을 원인으로 의심한다. [두 실제 화면 비교](../output/user-review-20261223/page-list-keyboard-comparison.jpg). 전날의 긴 산문 어절 분절은 후속 수정 뒤 실제 iOS 자판 열림·닫힘에서 ‘붙잡아’, ‘기억합니다’가 온전하게 표시되는 것을 확인했다. [자판 열림](../output/user-review-20261223/deep/20-first-page-keyboard.png) · [닫힘](../output/user-review-20261223/deep/21-source-return.png).
- 공개 판 `3ce35a5e` [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51185022011), 번들 `a5090baf987a0bde`의 320×690 Chrome 터치 모의에서 원문 왕복, 쪽 추가·입력, 이전·다음 카드 선택 및 새로고침 보존을 확인했다(최종 실행 오류 0). 실제 한글 자판은 iOS 검수에서만 검증했다. 소유자 전용 웹 HTTP 401, iOS·Android 실기기와 큰 글씨·화면 읽기는 미검증. 격리 검수 앱과 러너 삭제 및 기기 `Shutdown` 확인. [전체 보고서](../output/user-review-20261223/README.md) · [공개 검수](../output/user-review-20261223/public-final/result.json) · [종료](../output/user-review-20261223/simulator-state.json). 이번 실행에서 앱 수정과 배포는 없다.

## 2026-12-23 · 카페 첫 장면과 책상 소품

- 사용자가 창가 입장 화면의 색 변화, 높은 시점, 스탠드와 꽃이 있는 화병의 개선을 요청했다. 기본 도형·Meshy 모델·기본 및 보조 재질이 연속 표시되던 코드에서 창가 장면에 필요한 자산을 함께 준비하고 렌더러의 최종 프레임 통지를 받은 뒤 준비 화면을 걷도록 했다. 1인칭 카메라의 기본 눈높이를 132cm에서 122cm로 낮추고 14cm 앞으로 이동했다. 기존 화면에서 390px 기준 약 160px이었던 펼친 노트의 폭은 약 214px이다. 두 화면 크기에서 책상 위 물건의 직접 선택과 배치 검사를 통과했다.
- 기존 Meshy 스탠드의 크기와 위치·광원 위치·갓의 가장자리·재질을 조정했고 기본 화병에 세 송이의 작은 들꽃을 각각 입체 줄기·잎·꽃잎으로 추가했다. 기존 세 종류의 저장 인덱스와 별도 배치 기능을 유지한다. 저사양용 세부 모델의 면 수를 줄여 기존 35,000면 미만 검사를 통과했다. 320×690과 390×844에서 개별 차 도구·스탠드·화병·펜통·책의 실제 메시를 투영하고 레이 선택을 확인했다. 첫 장면 테스트에서 준비 화면이 보인 뒤 모델과 원목·벽·나무·꽃 재질 및 문자 그림판의 로드가 모두 끝난 렌더가 표시되는 것을 대조했다. 브라우저 위젯 검사 환경에서는 실제 rootBundle 모델·이미지 응답이 대기한 상태를 진단했다. 준비 중의 임시 공간 래스터화를 생략하고, 이 환경에서는 준비 중에 임시 모델을 그리지 않는 상태를 검사하며 실제 웹 브라우저에서 자산 로드 완료 구간을 검증한다.


- 최초 구현 `aafb5b01`의 로컬 Dart 포맷·Flutter 정적 분석 정상, 전체 Flutter 검사 865개 통과·조건부 제외 7개. 최초 CI `51182098056`의 브라우저 위젯 검사에서 rootBundle 응답이 대기하는 경우를 확인했다. 최종 소스 `3ce35a5e`에서 준비 중 임시 렌더링을 생략하고 해당 상태를 브라우저와 네이티브에서 재검사했다. [최종 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51185022011) 8개 작업 전부 성공. 공개 웹의 로더와 실제 번들의 SHA-256 앞 16자리가 `a5090baf987a0bde`로 일치한다.
- 실제 Chrome WebGL 모바일 모사 390×844 터치 환경에서 로컬 웹 빌드와 공개 페이지의 첫 준비 화면→완성된 책상, 화병의 들꽃 선택, 스탠드 끄기·켜기를 확인했다. 공개 검수의 `loadingObserved` 및 `completed`는 참, 기본 화병 선택 인덱스는 0, 조명 변경은 꺼짐→켜짐, 실행 오류는 0건이며 별도 검수 브라우저 프로필을 정리했다. [공개 책상 화면](../output/cafe-desk-detail-20261223/public-390/02-loaded-desk.png) · [화병 선택](../output/cafe-desk-detail-20261223/public-390/03-vase-choices.png) · [공개 검수 결과](../output/cafe-desk-detail-20261223/public-390/browser-result.json). iOS·Android 설치형 실기기는 이번 변경으로 다시 설치하거나 검증하지 않았다.

## 2026-12-23 · 앱 관리 포함 iOS·Android 테스트 빌드 3 배포

- 공개 Pages와 같은 소스 `8cac47dfc57f8491fe1c018e8f1704cafc5b7354`를 두 플랫폼으로 빌드했다. 작업 시작 main `ba4e0b02`와의 차이는 검증 문서뿐이다. 설치 버전 `1.0.0 (3)`을 부여했고 소스 식별 정보를 앱에 내장했다. [기존 소스 CI 및 Pages](https://github.com/namsoon00/writing-human/actions/runs/51076039145) 8개 작업 성공 및 앱 관리 검사·전체 Flutter 검사 864개 통과 기록을 사용했다. 이번 배포에서 소스 기능 변경이나 전체 검사의 재실행은 없었다.
- Android AAB ZIP·JAR 서명 무결성, 이전 버전 2의 업로드 인증서 SHA-256 일치, 3개 ABI의 Flutter·낭독 네이티브 라이브러리와 앱 관리 채널을 확인했다. AAB SHA-256 `c2d6ea5e487d3ab5bc11b7dc8e3856b5741699872ac54c7a90cd29ba016fc3e1`. Google Play API 업로드 체크섬·버전 코드 3 일치, Edit 검증·커밋 후 독립 조회에서 내부 테스트 상태 `completed`를 확인했다.
- iOS는 일치하는 ONNX Runtime 잠금의 로컬 캐시를 재사용했다. 이전 배포본과 동일한 앱·공유 확장 번들 ID 및 App ID 접두사, Apple Distribution 팀을 유지했다. 이전 IPA의 실제 코드 서명에는 프로파일에 있는 App Group 권한이 빠져 있었다. 새 배포 아카이브를 수동 프로파일로 서명하고 내보낸 IPA의 두 실행 번들에서 동일한 배포용 App Group 권한이 서명에 실제 포함됨과 `codesign --verify --deep --strict`, 버전 3·소스 식별자·앱 관리 채널·ZIP 무결성을 확인했다. IPA SHA-256 `602a3097b5b2e2b1686ce04b3170364b6f703f41390d05fc7812910699d3b892`.
- Apple API 키 업로드 응답 오류 0건, 서버 처리 `COMPLETE`·빌드 `VALID`. iOS 의존성 잠금과 암호화 분류에 영향을 주는 변경이 없음을 확인하고 기존 분류를 적용했다. 내부·외부 그룹에 빌드 3 배정, 외부 베타 검토 제출 후 양쪽 `IN_BETA_TESTING`, 자동 알림 활성, 공개 테스트 링크 활성 및 제한 100명을 별도 API 조회로 확인했다. SDK 26.4에 대한 2027년 4월 이후 SDK 27 요구 경고가 있었다.
- 최종 서명 AAB·IPA를 Mac의 배포 보관 폴더에 보존하고 이번 빌드의 임시 소스·빌드·Xcode 파생 데이터·내보내기 중간 로그를 제거했다. 실제 기기에서의 업데이트 설치, App Group 공유 동작, 필사 기록 복원은 아직 검증하지 않았다.

## 2026-12-22 · 앱 관리

- 변경 소스 `1ff22969`의 앱 관리·책장 검사 28개 통과, 최종 전체 Flutter 검사 864개 통과·조건부 제외 7개. 이후 첫 필사 버튼 글꼴 변경을 포함한 `8cac47df`의 [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51076039145) 8개 작업이 모두 성공했다. 공개 주소의 성공 배포 소스 `8cac47df`, 로더 `06b86c0942f07104`, 웹 번들 `ca2a06f8acbe833f`의 SHA-256 앞 16자리가 각각 실제 응답과 일치했다. 임시 작업 트리와 빌드·검사 캐시를 정리했다.
- 책장 설정 하단에 설치 버전, 업데이트 확인·설치와 Android 새 버전 알림을 추가했다. Android Play Core 업데이트 조회·사용자 설치와 스토어 이동, iOS 설치 영수증에 따른 TestFlight·App Store 이동을 연결했다. 웹 미리보기에는 설치 앱 관리 항목을 표시하지 않는다.
- 앱 관리 위젯·채널 모의 검사 4개에서 현재 설치 버전, 자동 확인과 알림 해제, 설치 전 저장 실패 보호, 설치 요청 중 설정 복귀 보호, iOS 스토어 전달을 확인했다. 최신 main을 합친 뒤 Dart 포맷과 Flutter 정적 분석에서 오류가 없었다. 최초 전체 검사 실행 중 이전 구현을 읽은 앱 관리 검사 한 건은 최신 코드의 개별 검사에서 통과하여 다시 확인했다.
- Android `:app:compileDebugKotlin`에서 앱 관리 클래스가 컴파일됐고 iOS 시뮬레이터 SDK와 Flutter 프레임워크를 사용한 Swift 소스 타입 검사도 통과했다. 실제 Google Play·TestFlight 설치, 업데이트 후 기록 복원, 현재 설치 기기에서의 스토어 동작은 아직 검증하지 않았다.

## 2026-12-22 · 간결한 첫 종이와 첫 글을 책에 담기

- 승인 시안의 ‘필사하기’, ‘다른 원문’, ‘빈 종이에 쓰기’를 적용했다. 번들 쓰는 인간체로 320×690과 390×844에서 시의 실제 두 행과 버튼 누름 영역을 대조하고, 320×600의 시스템 글씨 1.8배에서도 스크롤로 필사 버튼에 접근할 수 있음을 확인했다.
- 첫 필사·자유 글의 첫 입력과 한글 조합, 원문 담기 취소·저장, 책장에서 새 책 만들기, 쓴 글을 첫 책에 담기 취소·저장 실패·재시도 검사 8개 통과. 실제 SQLite에서 책을 만들기 전에 쓴 본문, 중간 커서, 원문과 표지를 저장하고 재실행하여 그대로 이어 쓰는 검사와 글줄 검사 4개 통과. 초기 검사의 SQLite 비동기 대기와 이전 첫 화면 버튼 참조는 수정 후 재검사했다. Dart 포맷과 Flutter 정적 분석 통과. 설치형 iOS·Android 실기기는 미검증이다.
- 이전 원문 목록 진입을 가정한 전체 검사 두 건을 첫 종이의 직접 담기와 쓰는 종이의 목록 진입·복귀에 맞춰 검증하여 모두 통과했다. 실제 Flutter 테스트 렌더에서 필사 버튼의 글꼴 상속을 바로잡고 시의 행, 공통 글꼴, 표기와 조작을 다시 확인했다. [390px 렌더](../output/first-page-simple-20261222/renderer/first-paper-390.png) · [320px 렌더](../output/first-page-simple-20261222/renderer/first-paper-320.png). 로컬 Chrome 글꼴 초기화 검사 대기는 중단했고 최종 공개판의 실제 Chrome에서 확인했다.
- 공개판 `8cac47df`의 [전체 CI와 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51076039145) 8개 작업 성공. 전체 Flutter 검사·이전 저장 형식·Chrome 6개 그룹 통과. 공개 번들 `ca2a06f8acbe833f`의 독립 Chrome에서 390×844·320×690 첫 화면, 원문 안내 필사와 빈 종이 입력, 첫 입력 전의 빈 기록, 각 재실행 후 같은 글·쪽 보존, '하루 한 줄'에 담은 뒤 같은 쪽 ID, 다른 원문의 담기 화면을 확인했다. 실행 오류 0건. [공개 화면](../output/first-page-simple-20261222/public-final/welcome-390.png) · [검증 결과](../output/first-page-simple-20261222/public-final/result.json).

## 2026-12-22 · 노트 일정 기간 표기

- 합성 노트의 `2월 12일 ~ 15일 : 동계 훈련`이 수정 전 공개 앱에서 2027년 1월 15일 하루 일정으로 인식됐다. 물결 기호(`~ ～ ∼ 〜`), 하이픈·대시(`- ‐ ‑ ‒ – — −`), `부터…까지`와 `에서…까지`, 숫자 날짜의 기간 표기를 인식하고 생략한 월·연도를 이어받는다. 월·연도 경계 및 성립하지 않는 범위도 검증했고 이미 확정하여 저장한 일정은 유지한다.
- 소스 `0cbaa562`의 Dart 포맷·Flutter 정적 분석 정상, 일정 검사 21개와 기간 표기·무효 범위 직접 검사 74개 통과. [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51063648908) 전체 855개 통과·조건부 제외 7개, 저장 41개, Chrome 6그룹과 낭독 DSP 6개 통과.
- 실제 공개 Chrome 390×844 터치에서 번들 `c2194af0b5bc40f7`를 확인하고 합성 노트의 일정 4개를 저장했다. `동계 훈련`은 2027-02-12~2027-02-15 시간 미정인 일정 하나로 저장됐고 달력 12·13·14·15일 모두에 표시됐다. 11·16일에는 표시되지 않았다. 15일 일정 선택과 새로고침 후 노트·저장 범위 보존, 최종 실행 오류 0건을 확인했다. [수정 전](../output/schedule-ranges-20261222/public-before/02-review.png) · [수정 후](../output/schedule-ranges-20261222/public-verified/02-review.png) · [달력](../output/schedule-ranges-20261222/public-verified/04-february.png) · [실행 결과](../output/schedule-ranges-20261222/public-verified/result.json). 격리된 Chrome 검수 프로필을 사용했다.
- iPhone 17 Pro 검수 전용 iOS 26.2 시뮬레이터에 동일 소스 트리의 별도 Flutter 개발 드라이버 검수 앱을 빌드·설치했다. 첫 설치 요청 120초 시간 초과 뒤 재시도하여 정상 설치·실행했다. 노트의 일정 검토 → 4개 저장 → 2월 달력 이동 → 12~15일 표시 및 11·16일 미표시 → 15일 일정 열기를 직접 조작했다. 앱 종료·재실행 후 SQLite 읽기 전용 대조에서 쪽 본문과 일정 4개가 모두 동일했다. [달력](../output/schedule-ranges-20261222/simulator/04-february.png) · [종료일](../output/schedule-ranges-20261222/simulator/05-end-day.png) · [복원 검수](../output/schedule-ranges-20261222/simulator/sqlite-check.json). 격리 검수 앱 삭제 및 시뮬레이터 `Shutdown` 상태를 확인했다. 설치형 iOS·Android 실기기는 이번 검수 범위에 포함하지 않았다.

## 2026-12-22 · 유튜브 자동 등록 연결

- 사용자가 쇼츠 제작 이후 유튜브 등록까지 자동화하기를 원했다. Google 개인 모드에서 데스크톱 OAuth 클라이언트를 등록하고 YouTube Data API v3을 활성화했다. 계정 소유자의 동의로 접근 권한을 연결하고, 쓰는인간 채널의 채널 정보를 실제 API에서 조회했다. 클라이언트 설정과 갱신 토큰, 등록 기록은 사용자 로컬 비공개 디렉터리에 보관했다.
- 논어와 톨스토이 등록 정보의 10개 파일을 검수 기록과 대조했다. 기존 채널과 제목이 같은 논어 첫 편은 중복 등록을 건너뛰었다. 아직 등록되지 않은 논어 세 번째 편을 비공개로 업로드한 뒤 영상 처리 완료, 제목·설명·태그 일치, 9:16 쇼츠 썸네일 등록을 API에서 확인했다.
- `python3 -m unittest discover -s tool -p test_youtube_publish.py` 4개 테스트가 통과했다. 검사 범위는 변경된 영상 거부, 비공개 기본값, 예약 시간 검증 및 공개용 크레디트 주소 포함이다. 실제 공개 예약은 운영자가 공개 일정을 지정할 때 검증한다. [등록 도구](youtube-publishing.md) · [API 문서](https://developers.google.com/youtube/data/reference/rest/v3/videos/insert)
## 2026-12-22 · Google Play API 내부 테스트 업데이트

- 사용자 요청으로 작업 시작 시 원격 `main`의 `e3d705df`를 추출하여 Android `1.0.0 (2)` AAB를 빌드했다. 빌드 도중 이후 원격 커밋과 공개 웹이 갱신됐다. 이 배포본의 내장 소스 파일은 `e3d705df88d54671ee8b194a06552e17f6a8fec5`, 앱 패키지는 `com.writinghuman.writing_human`이다. 세 ABI의 음성 네이티브 라이브러리, ZIP 무결성, JAR 서명 검증 및 이전 배포용 AAB의 업로드 인증서 SHA-256 일치를 확인했다. AAB SHA-256 `c3615ebc915edf9430902beda93a670d435cc8fb128cae10f85631ee6f47b27b`.
- Google Cloud에 앱 배포 전용 프로젝트와 서비스 계정을 생성하고 Google Play Developer API를 사용 설정했다. Play Console에서 쓰는 인간 앱의 조회·테스트 트랙 출시 권한을 부여했다. JSON 개인 키는 Mac의 소유자 전용 보호 폴더에 저장했다. 로컬 도구 `~/.codex/local-tools/writing-app-play.py`의 `status`, `publish <AAB> --version-code <번호> --notes <안내>`로 반복 배포한다.
- API 인증 후 기존 내부 테스트 버전 코드 1과 기존 배포 트랙을 확인했다. 새 AAB 업로드 API에서 파일 체크섬 일치와 버전 코드 2를 확인하고 기존 내부 테스트 트랙에 한국어 출시 안내와 함께 출시했다. Edit 검증 및 커밋 성공 후 새 Edit의 트랙 조회에서 `1.0.0 (2) 내부 테스트`, `completed`, 버전 코드 2를 다시 확인했다. 프로덕션·공개·비공개 트랙은 비활성 상태다. 실제 휴대폰 업데이트 설치 및 데이터 복원은 미검증이다. 최종 AAB는 보관하고 작업에 사용한 임시 소스·빌드 폴더를 정리했다.


## 2026-12-22 · 차를 따르고 마실 때 그릇 간격과 궤적

- 기존 공개판과 같은 소스에서 물 붓기·잔에 따르기·마시기의 실제 Meshy 모델 중간 프레임을 렌더했다. 41개 진행 시점의 CFM1 모델 삼각형 교차 검사에서 물주전자가 다관과 5개 시점에서, 다관이 찻잔과 3개 시점에서 교차했다. 세 가지 색의 메시 위치와 인덱스가 동일함을 확인했다. 물주전자와 다관은 먼저 13.5cm 위로 들어 올리고 수평 이동·기울이기·복귀를 분리하자 같은 41개 시점에서 두 대상 간 교차가 0건이었다.
- 기존 차 마시기 화면에서 찻잔이 노트 위를 낮게 지나가고 시선이 잔보다 앞서 움직이는 구간을 확인했다. 찻잔의 수직 들어 올리기 14cm, 입 쪽 이동·기울이기, 수평 복귀와 수직 내려놓기를 분리했고 시선은 같은 실제 잔의 위치에서 계산한다. 받침 위치와 잔의 복귀, 320×510 및 390×530 화면 투영, 기존 따르기의 독립 물건 선택·카메라와 동작 관련 로컬 검사 4개 통과. [기존 차 따르기 중간 화면](../output/cafe-tea-motion-review-20261222/before/pourDeskTea-16.png) · [기존 차 마시기 중간 화면](../output/cafe-tea-motion-review-20261222/before/sipDeskTea-12.png).
- 수정 소스에서 실제 렌더링에 전달된 정점으로 물 붓기 41개, 잔에 따르기 41개, 가득 찬 잔 마시기 41개, 마지막 한 모금 마시기 41개 총 164개 시점을 대조했다. 서로 다른 차 도구 사이의 삼각형 교차는 0건이다. 다관과 닫힌 뚜껑의 결합부 교차는 기존 모델 접합 상태와 일치했다. 마지막 다관을 비운 후 뚜껑이 옆에 놓이는 19개 시점에서도 다른 그릇과의 교차는 없었다. 물줄기 끝과 수면 중심 최대 거리는 0.18cm, 시작점과 주둥이 가장 가까운 메시 정점은 물주전자 0.54cm·다관 0.36cm였다. [중간 동작 비교](../output/cafe-tea-motion-review-20261222/motion-verification.jpg) · [정확한 메시 검사](../output/cafe-tea-motion-review-20261222/exact-after-full.log). 이전 세 재질의 중복 전체 좌표 출력은 중단했고 모델 정점·인덱스 해시 동일성과 이전 동작 33장의 캡처를 보존했다.
- `6e423fc2` Dart 포맷 및 Flutter 정적 분석 정상, [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51066418897) 전체 Flutter 검사와 Chrome 여섯 묶음 등 8개 작업 성공. 공개 번들 `4e937bbe7c7e595a`의 WebGL 머리 없는 Chrome 검사에서는 실제 카페 진입과 모델 다운로드를 확인했으나 소프트웨어 GPU 화면 캡처가 지연되어 중단했다. 새 프로필 Canvas 대체 경로 390×844 터치에서 현미 녹차 선택·찻잎 담기·물 붓기·잔에 따르기·마시기·책상 돌아가기를 완료했다. 다관 3모금·찻잔 2모금·작성된 쪽 0개·실행 오류 0건, 두 임시 프로필 정리를 확인했다. [물 붓기](../output/cafe-tea-motion-review-20261222/public-canvas-390/05-water.png) · [잔에 따르기](../output/cafe-tea-motion-review-20261222/public-canvas-390/06-pour.png) · [마시기](../output/cafe-tea-motion-review-20261222/public-canvas-390/07-sip.png) · [실행 결과](../output/cafe-tea-motion-review-20261222/public-canvas-390/browser-result.json). 해당 변경을 포함한 설치형 iOS·Android 실기기 검수 및 새 설치형 배포는 미수행이다.

## 2026-12-22 · 노트 선택 메뉴와 작품 키보드

- 사용자 선택 B안을 구현했다. 320×640 화면과 290px 키보드 인셋을 적용한 위젯 검사에서 편집 도구가 한 줄로 이동하고 더 보기에서 같은 높이를 유지하며, 복사·선택 범위·본문 위치와 기존 하단 조작의 복원을 확인했다. 기존 밑칠 저장 실패와 재시도 검사도 통과했다.
- iOS·Android 플랫폼 변형에서 노트 입력 후 책장과 작품으로 이동, 검색 중 한글 조합 상태의 바깥 터치, 조합 완료 뒤 바깥 터치, 작품 열기와 작품 목록 복귀를 검증했다. 검색어를 유지하고 키보드가 자동으로 다시 나타나지 않는다. 두 플랫폼 위젯 검사 모두 통과했다. 최초 검사의 텍스트 탐색기가 입력창을 눌렀던 부분은 실제 작품 키를 지정해 재검사했다.
- Dart 포맷과 정적 분석을 실행했다. 실제 iOS·Android 설치형 앱의 키보드 및 터치 조작은 아직 검증하지 않았다.
- 첫 구현 `adf1fe77`의 [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51067584272) 8개 작업 성공. 같은 화면의 테스트 렌더를 비교하면서 더 보기와 키보드 내리기가 도구 수에 따라 이동하는 부분을 고정했다. iOS에서 시스템 선택 메뉴가 부분 선택 중 전체 선택을 제공하지 않는 조건에도 기존 편집기의 전체 선택 동작을 연결했다. 320×640 iOS·Android 플랫폼 변형에서 더 보기·키보드 버튼 위치와 전체 선택 범위, 복사·원래 하단 복구 검사 각각 통과.
- 최종 구현 `522a32c7`의 Dart 포맷·Flutter 정적 분석 성공, [전체 CI와 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51070710566) 8개 작업 성공. 실제 공개 Chrome의 모바일 모사 화면에서 번들 `16668843c032a458`을 확인했다. 390×554로 자판 영역을 모사하고 글을 선택해 하단 복사·잘라내기·밑칠·더 보기·키보드 내리기의 같은 높이와 48px 이상 조작 영역을 확인했다. 별도 390×844 검수에서 노트 입력→책장→작품 검색→바깥 터치→작품 읽기→검색 화면 복귀를 완료했다. 저장 본문은 같고 두 공개 검수의 실행 오류는 0건이다. [선택 화면](../output/selection-keyboard-20261222/public-final-menu/01-selection.png) · [작품 검수](../output/selection-keyboard-20261222/public-final-works-retry/result.json).
- 동일 최종 소스를 iOS 26.2 iPhone 17 Pro 검수 전용 시뮬레이터에 설치했다. 실제 소프트웨어 키보드로 노트 입력 상태에서 책장과 작품으로 들어가기, 검색어 `a` 입력 후 제목 터치로 키보드 닫기와 검색어 유지, 청포도 열기, 왼쪽 가장자리 스와이프로 작품 화면 복귀 시 키보드가 나타나지 않음을 확인했다(`testBWorksKeyboard`, 재검사 통과). 첫 실행은 키보드 초기 표시 지연과 자동 뒤로 조작 실패가 있었으며, 별도 `testASelectionMenu`는 두 번째 실행에서 키보드를 열었으나 길게 누르기·두 번 누르기로 범위 선택을 만들지 못해 메뉴 조작을 끝까지 확인하지 못했다. 후속 검수에서는 첫 줄을 길게 눌러 실제 전체 선택을 만든 뒤 복사·잘라내기·밑칠의 하단 배치, 먹갈색 선택 손잡이, 더 보기의 붙여넣기, 두 버튼의 가로 위치 고정, 원래 줄 복귀와 키보드 내리기를 확인했다. 전체 선택된 상태에서는 ‘전체 선택’이 더 보기에서 사라지는 조건을 반영해 검사를 고친 마지막 `testASelectionMenu`도 통과했다. 부분 선택 상태에서의 전체 선택 동작과 밑칠 저장은 플랫폼 변형 위젯 검사에서 대조했다. SQLite의 원래 쪽 ID와 본문을 그대로 확인했다. [실제 iOS 선택 메뉴](../output/selection-keyboard-20261222/final-04-native-select-all.png) · [실제 iOS 더 보기](../output/selection-keyboard-20261222/final-03-native-more.png) · [작품 키보드 검수 결과](../output/selection-keyboard-20261222/native-retry.xcresult) · [선택 메뉴 검수 결과](../output/selection-keyboard-20261222/native-selection-corrected.xcresult). iOS·Android 실기기와 Android 설치 앱은 미검증이다.


## 2026-12-22 · 차 그릇의 쟁반 접촉과 안쪽 면

- 현미 녹차를 담고 물을 붓기 전 첨부 화면을 실제 Meshy 메시로 재현했다. 이전 찻잎 접시·찻잔·퇴수기 경계가 쟁반 테두리와 교차했고, 그릇의 밑면이 쟁반 내부보다 약 1cm 높았다. 쟁반의 완성 폭을 60cm로 조정하고 모든 그릇이 안쪽 바닥 높이 75.9cm에 닿도록 했다. 뚜껑 위치를 잔과 퇴수기에서 분리하고 빈 그릇에 인공 수면을 그리지 않으며 도자기 내부의 깊이에 따라 음영을 보정했다.
- 390×530 실제 모델 렌더에서 차 상세 시점을 20cm 앞으로, 8cm 위로 이동했다. 찻잎 면의 실제 레이 도달이 0/72에서 34/72로 개선됐다. 세 가지 모델 소재에서 320×510 화면의 그릇별 선택·화면 내 투영, 따르는 동작의 두 그릇 투영 및 쟁반 바닥 높이 검사와 차 정보·필사 복귀 관련 7개 검사 통과. [수정 전](../output/cafe-tea-vessel-fix-20261222/before/detail.png) · [수정 후](../output/cafe-tea-vessel-fix-20261222/final/detail.png).
- 최종 소스 `ceab79d3` Dart 포맷·정적 분석 정상, 전체 Flutter 검사 853개 통과·조건부 제외 7개. [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51057451174) 8개 작업 성공. 실제 공개 Chrome 390×844 터치에서 번들 `9ce836a764d43ec4`로 현미 녹차 선택·찻잎 담기·물 붓기·따르기·마시기·휴식 후 재진입을 확인했다. 저장된 찻잔 2모금·다관 3모금, 작성된 필사 쪽 0개, 실행 오류 0건, 검수 프로필 정리 완료. [현미 녹차를 담은 상태](../output/cafe-tea-vessel-fix-20261222/public-390/04a-dry-ready.png) · [공개 검수 결과](../output/cafe-tea-vessel-fix-20261222/public-390/browser-result.json). 이번 변경은 설치형 iOS·Android 실기기에서 미검증이며 기존 TestFlight 빌드 2에는 반영되지 않았다.

## 2026-12-22 · 책을 추가할 때 선반 빈자리부터 채우기

- 기존 책장의 앞 선반에 자리가 남고 마지막 선반이 찬 상태를 재현했다. 390px에서 읽는 작품과 쓰는 책 세 권을 차례로 추가해 실제 책의 아랫변 좌표와 저장 배치를 대조했다. 기존 선반에 표지와 책등이 들어가고 모두 찬 뒤 새 선반이 생겼다. 320px에서는 기존 한 선반의 책등 여섯 권이 두 줄로 접힌 상태에서 새 노트를 만들어 두 번째 줄의 빈자리를 사용함을 확인했다. 기존 책 배치와 직렬화·복원 결과를 검사했다.
- 변경 파일 Dart 포맷과 Flutter 정적 분석 정상. 책장·SQLite 저장 검사 47개 통과. 설치형 iOS·Android 실기기는 미검증이다.
- Chrome의 두 신규 검사도 통과했다. [공개판 `defd71ee`의 전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51056239007) 8개 작업 성공. 390×844 독립 Chrome에서 동일한 합성 책장으로 ‘새 책’ → 책 이름 입력 → ‘책 만들고 쓰기’ → 책장 복귀를 수정 전 번들 `b56f9afde6abc179`, 수정 후 `d3ffaf738214248f`에서 비교했다. 새 책은 수정 후 기존 앞 선반의 책등 자리(row 1, order 1)에 저장되고 아래 선반의 화면 높이와 기존 책 배치·글이 그대로 유지됐다. 화면 전환 완료를 기다린 뒤 재검사했으며 실행 오류는 0건이다. [수정 전](../output/bookshelf-fill-20261222/baseline/result.json) · [수정 후](../output/bookshelf-fill-20261222/public-final/result.json) · [공개 화면](../output/bookshelf-fill-20261222/public-final/after.png).


## 2026-12-22 · TestFlight API 키를 이용한 iOS 베타 업로드

- 이전에 공개 웹과 같은 `7d56d794` 소스로 준비한 iOS `1.0.0 (2)`를 업로드했다. 현재 원격의 이후 커밋 변경은 이 빌드에 포함되지 않는다. Xcode 아카이브와 App Store 서명 IPA를 내보냈고 앱 및 공유 확장의 `codesign --verify --deep --strict`, 이전 TestFlight 배포판과 번들 ID·팀·App Group 일치 여부를 확인했다. IPA SHA-256 `85222fa9d5c7c5793023da8ec3c4eb914c5be59c4ecb187cfdb28b3678d44321`.
- Xcode 계정 인증 오류로 이전 업로드가 중단되어 사용자의 요청에 따라 App Store Connect API 접근 승인을 받고 App Manager 역할의 팀 키를 발급했다. 개인 키를 Mac의 `~/.appstoreconnect/private_keys`에 소유자만 접근하도록 보관하고 설정·키의 내용은 Git에 넣지 않았다. 로컬 도구 `~/.codex/local-tools/writing-app-testflight.py`에서 `upload <서명된 IPA>`, `status` 명령을 사용할 수 있다. 실제 API 키 인증으로 앱·빌드·테스트 그룹 조회를 검증했고 `altool`이 87,506,831바이트 업로드 성공을 반환했다.
- Apple 업로드 식별자로 서버의 처리 상태를 확인했다. 기존 1.0.0 (1)의 내부·외부 테스트가 진행 중이고 기존 공개 링크 제한은 100명이다. 신규 빌드는 20:04 KST에 서버 처리 완료·VALID로 확인했다. 이전 배포판과 암호화 분류에 영향이 있는 의존성·Info.plist 변경이 없음을 대조한 뒤 동일한 암호화 분류를 적용했다. 로컬 도구의 `distribute` 명령으로 한국어 테스트 안내, 자동 알림, 내부·외부 그룹 배정 및 베타 검토 제출을 수행했다. 최종 API 조회에서 양쪽 그룹에 빌드 1·2가 있고 빌드 2는 두 그룹 모두 `IN_BETA_TESTING`, 자동 알림 활성, 공개 링크 활성 및 100명 제한임을 확인했다. 테스트 기기의 실제 업데이트 설치와 데이터 복원은 미검증이다. SDK 26.4 사용에 대한 2027년 4월 이후 SDK 27 요구 경고가 있다.


## 2026-12-22 · 창가 차 경험의 구도·찻잎·차 도감

- 사용자가 [차 준비](../output/cafe-tea-ritual-concepts-20261222/01-preparation.png), [우리기와 마시기](../output/cafe-tea-ritual-concepts-20261222/02-brew-and-drink.png), [차 정보](../output/cafe-tea-ritual-concepts-20261222/03-tea-info.png)의 시안을 승인했다. 기존 3종 Meshy 차 도구의 위치를 조정하고 12가지 마른 잎과 우린 잎을 공유한 입체 면, 산지 삽화 아틀라스, 찻잎을 담고 물을 붓는 동작과 다관 뚜껑의 복귀, 두 물건을 따라가는 착석 카메라를 적용했다. 새로운 Meshy 메시 생성은 없었다. 기본 차 도구의 기존 사용·저장·다시 우리기를 유지하고 정보의 선택 및 차 화면에서 바로 필사를 시작하는 경로를 검사했다.
- 실제 Meshy 모델 3종의 320px 상세 화면 투영·각 물건 레이 선택, 차를 따르는 중 다관과 잔이 함께 화면 안에 있는지 검사했다. 12가지 잎의 형태가 다르고 우롱이 펼쳐지는 모습, 차액·물이 도착하는 높이와 이전 저장 상태를 대조했다. [차 따르기 중간 프레임](../output/cafe-tea-ritual-concepts-20261222/local-verified-geometry/pourDeskTea-0.53.png).
- 첫 공개판 `52b797fc`의 [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51022816349) 8개 작업 성공. 실제 공개 Chrome 390×844 번들 `95ecabf844d870ef`에서 호지차 고르기·정보에서 확정·담기·물 붓기·따르기·마시기·휴식·재진입과 저장, 0쪽·실행 오류 0건을 대조했다. [공개 결과](../output/cafe-tea-ritual-concepts-20261222/public-390/browser-result.json).
- 첫 공개판과 같은 커밋에서 `build_published_ios.py --simulator`로 빌드·설치·실행을 확인했다. 새 iPhone 17 Pro iOS 26.2 시뮬레이터에서 XCTest 터치로 같은 전체 순서를 통과했다. SQLite에 잔의 호지차 2모금, 다관 3모금, 창가 자리, 0 책·기록·쪽을 확인했다. [잔에 따르기](../output/cafe-tea-ritual-concepts-20261222/native-screens/07-pour.png) · [차 정보](../output/cafe-tea-ritual-concepts-20261222/native-screens/03-tea-info.png) · [iOS 검사](../output/cafe-tea-ritual-concepts-20261222/native-summary.json) · [저장 결과](../output/cafe-tea-ritual-concepts-20261222/native-sqlite.json).
- 첫 공개판 320×690 터치에서 차 준비·마시기·휴식까지 성공했지만 늦게 처리되는 찻잔 터치가 꾸미기로 연결되는 현상을 확인했다. 착석 책상에서 길게 누르기는 손을 뗀 포인터 시간으로 확인하게 하고 타이머가 이미 지난 짧은 접촉이 물건 사용을 한 번만 실행하도록 수정했다. 지연된 120ms 접촉과 실제 800ms 접촉으로 대조하는 검사 및 종전 길게 누르기 검사 통과.
- 최종 `581e3c75` Dart 포맷·Flutter 정적 분석 정상, 전체 Flutter 검사 845개 통과·조건부 제외 7개, [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51027419892) 8개 작업 성공. 실제 공개 Chrome 320×690의 새 프로필과 번들 `50ca766e436eff89`에서 터치 시각을 140ms 간격으로 보내 차 만들기·마시기·휴식 후 책상 찻잔에 직접 짧게 터치·재진입·저장(호지차 2모금)과 런타임 오류 0건을 확인했다. [최종 재진입](../output/cafe-tea-ritual-concepts-20261222/public-corrected-320/09-restored-tea.png) · [최종 공개 결과](../output/cafe-tea-ritual-concepts-20261222/public-corrected-320/browser-result.json). iOS 시뮬레이터는 후속 터치 보정 이전 차 동선을 확인한 버전이며, 설치형 iOS·Android 실기기와 저사양 기기의 프레임 성능은 미검증이다.

## 2026-12-22 · 캡처 본문 스마트 선택

- 공개 커밋 `ffbb3328`의 [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51032226435) 8개 작업 모두 성공. 저장 호환성 검사 41개, Flutter 전체 검사 850개 통과·7개 제외, Chrome 여섯 묶음 및 음성 DSP 검사 통과. 공개 앱 로더 `86459590536f016f`를 확인했다. 실제 공개 Chrome의 분리된 새 프로필 네 개에서 첨부 캡처, 밝은 카드, 어두운 카드, 흰 웹페이지 합성 사진 모두 본문 후보 선택·필사 저장·새로고침을 완료했다. 첨부 캡처의 본문 세 줄과 제목·작가가 정확히 일치하고 저장한 사진 ID가 원본 SHA-256과 같았다. 모든 경우 쪽 ID·사진 범위·세 글줄의 저장과 복원을 대조했다. [공개 검수 결과](../output/smart-screenshot-20261222/public/result.json).
- 같은 구현 소스의 iOS 26.2 iPhone 17 Pro 검수 전용 시뮬레이터 앱을 빌드·설치했다. 사진 선택기의 로드 지연 및 사진 접근성 요소가 누르기 불가능하게 표시되어 처음 두 번의 자동 조작은 실패했다. 사진 격자의 실제 좌표를 눌러 첨부 파일을 선택한 마지막 XCUITest는 통과했다. 실제 Vision OCR과 원문 확인·필사를 진행한 뒤 SQLite의 본문 세 줄·제목과 작가·원본 전체 크기 588×1280·파일과 사진 ID의 해시·선택 범위 및 쪽 ID를 확인했고 앱 재실행에서 동일했다. 사진 선택기가 전달한 파일의 해시는 첨부 JPEG와 달랐으나 저장된 전체 사진의 파일 해시는 자체 ID와 일치한다. [시뮬레이터 저장 및 복귀](../output/smart-screenshot-20261222/native-sqlite.json) · [최종 조작 기록](../output/smart-screenshot-20261222/native-coordinate.xcresult). iOS·Android 실기기에서의 인식 및 성능, Android 설치 앱은 미검증이다.

- 사용자 첨부 캡처에서 실제 중앙 카드의 세로 범위를 39.79~65.83%로 감지했다. 최초 로컬 Chrome의 카드 OCR에서는 시의 세 줄 외에 음량 표시 및 카드 테두리의 인식 조각이 남았다. 가운데 글줄의 단어 위치와 떨어진 가장자리 토큰을 대조해 제거한 후 세 줄만 본문으로 선택되고 제목·작가가 출처 정보로 이동하는 화면을 확인했다. 밝은 카드와 어두운 카드의 합성 캡처에서도 본문과 출처를 구분했다. 사용자 캡처 원본은 저장소에 추가하지 않았다.
- 단일 흰 배경의 합성 브라우저 캡처에서는 주소 오인식과 하단 조작부가 남아 있었다. 시각·분리된 하단 표시와 주소 영역의 비문자 토큰을 대조하는 경우를 추가하고, 아래아 형태의 구분점도 검사했다. 확실한 단서가 없는 일반 사진의 OCR과 직접 고른 범위는 기존 결과를 유지한다.
- Dart 포맷과 Flutter 정적 분석 통과. 사진 원문·카메라·글줄 배치·캡처 후보 검사 97개 통과와 6개 조건부 제외를 확인했다. 이후 화면 경계 검사 4개를 다시 통과했다. 합성 캡처의 자동 범위 선택, 전체 사진 재인식, 제목·작가 출처, OCR 글줄 좌표, 원본 사진 바이트 저장을 위젯으로 대조했다.
- macOS Apple Vision 엔진의 동일한 한국어·영어 정확 인식 설정으로 첨부 캡처의 중앙 영역을 읽어 본문 세 줄 및 제목·작가를 확인했다. 이 결과는 iOS·Android 설치 앱 검증을 대체하지 않는다. 연결된 Android 실기기는 없고 iPhone은 연결 불가 상태였으므로 모바일 실기기 OCR 및 처리 시간은 미검증이다.
- 검수용 합성 사진, 화면, 실행 기록은 로컬 `output/smart-screenshot-20261222/`에 보관한다.


## 2026-12-22 · 검토한 필사 구절과 오늘의 필사 적용

- 산문·고전 291개를 검토 결과에 맞춰 우선 추천 171개, 장면형 84개, 선정 종료 36개로 적용했다. 검토 대상의 고정 한국 소설 판본 10편과 내장 세계문학에 실제 앱 로더 및 선택 함수를 실행했다. 발췌 291개를 모두 대조해 255개가 표시되고, 53개 본문 범위는 기존 발췌의 정확한 연속 문자열이며, 9개는 상황을 보완했음을 확인했다. 새 발췌의 출처·상황과 기존에 있었던 삽화, 선정 종료한 원문 기록의 연결을 검사했다. 오늘의 필사는 한국 소설 10개, 세계문학 145개와 진달래꽃으로 156개 후보를 갖는다.
- 발췌 편집·오늘의 필사·작품 추천·원문 상황·삽화·전문 연결의 회귀 검사 78개 및 새 대표 구절의 선택·저장 재시도 등 위젯 검사 4개 통과. 고정 판본 전수 대조와 저장 형식 호환 검사 42개, Dart 정적 분석도 통과했다. 기존 긴 구절이나 같은 장면의 이전 번역을 쓴 이력 또한 다음 추천에서 반영한다. [선정 검토 및 적용](catalog-passage-review.md)
- 공개판 `f7968240`의 [전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51006627494) 8개 작업 성공. Flutter 정적 분석, 전체 검사와 Chrome 검사 통과. 로컬 원문 가져오기·검색·쇼츠 읽기 검사 87개 통과(조건부 제외 6개), Chrome 발췌·추천 검사 6개 통과. 공개 번들의 SHA-256 `85322692602f11a7` 앞자리를 확인하고 390×844 독립 Chrome에서 수정 전(번들 `10567c3a3fb1fbba`)과 비교했다. 셜록 홈즈 37개·‘낡은 모자’ → 28개·‘보는 각도를 바꾸면’, 오디세이아 10개·‘귀를 막고 바다를 건너다’ → 7개·‘날마다 돌아가고 싶다’를 원문 담기, 작품 검색, 첫 구절과 대목 선택 목록에서 확인했다. 기존 합성 쪽의 본문과 활성 ID가 보존되고 실행 오류 0건. [전수 판본 검사](../output/catalog-curation-20261222/passage-verification.json) · [수정 전](../output/catalog-curation-20261222/baseline-retry2/result.json) · [공개 결과](../output/catalog-curation-20261222/public-final/result.json). 설치형 iOS·Android 및 새 TestFlight 빌드는 미검증이다.

## 2026-12-22 · 카페 책상 물건 배치와 펜통 조작 점검

- 창가 1인칭 책상에서 실제 Meshy 펜의 고정 위치·깊이·기울기를 나누고 읽던 책과 쓰는 펜을 독립된 위치로 조정했다. 320×690 실제 메시의 가시 면적을 3픽셀 간격 레이로 샘플링했을 때 연필과 함께 꽂힌 만년필은 개선 전 약 630px²에서 배치 조정 후 1,629px²로 늘었다. 신규 검사에서 선택한 펜 6가지와 펜통 변형 3가지에 걸친 6개 조합, 각 남은 펜의 가시 영역, 책상 물건 점유 영역, 펜을 올리고 되돌리는 경로와 화면 가장자리를 대조했다. [수정 전](../output/cafe-desk-audit-20261222/before/pen-320.png) · [중간 프레임](../output/cafe-desk-audit-20261222/final-stages/pen-raised-320.png).
- 첫 개선 공개판 `fdec0388`의 [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51000772322) 8개 작업 성공. 실제 공개 번들 `0876ad2ff1492870`에서 Chrome 320×690 터치·390×844 포인터로 펜통, 연필 들기, 돌려놓기, 젤펜 선택·책상 복귀·저장까지 검증했다. 펜통 아래쪽에 비쳐 보인 펜의 윤곽선을 펜 선택 화면에서 마스킹하고 가려진 픽셀을 검사했다.
- 최종 변경 Dart 포맷·정적 분석 정상, 전체 Flutter 검사 837개 통과·조건부 제외 7개. 최종 공개 `e1b13576`의 [CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51002801337) 8개 작업 모두 성공. 차 우리기, 책·노트 선택·입력·복귀 관련 Chrome 검사도 통과했다.
- 최종 실제 공개 번들 `10567c3a3fb1fbba`에서 위 조작을 같은 두 뷰포트로 다시 확인했다. 실제 모델과 아틀라스 로드, 선택한 젤펜의 저장값, 펜통 안 윤곽선 정리와 런타임 오류 0건을 확인했다. [책상](../output/cafe-desk-audit-20261222/public-final-390/01-seated.png) · [펜통 확대](../output/cafe-desk-audit-20261222/public-final-320/02-pen-picker.png) · [펜 시필](../output/cafe-desk-audit-20261222/public-final-320/05-gel-held.png) · [320 결과](../output/cafe-desk-audit-20261222/public-final-320/browser-result.json) · [390 결과](../output/cafe-desk-audit-20261222/public-final-390/browser-result.json). 연결된 Android·접근 가능한 iPhone 실기기는 없어 설치형 앱의 터치와 프레임 속도는 미검증이다.

## 2026-12-22 · 작품별 필사 구절 선정 검토

- main `bc9e3bf0`의 앱 카탈로그 함수를 임시 Flutter 검사에서 실행해 세계문학·고전 37편의 발췌 247개, 한국 소설 10편의 44개와 한국 시 전문 86편을 추출했다. 위키문헌 고정 판본의 HTML 및 판본 번호 대조를 사용했고 호출한 로더는 96개 한국 작품을 모두 읽었다. 초기 parse API 제한은 고정 개정판 HTML에서 복구했다. 산문·고전 발췌 291개를 개별 편집 검토해 137개 우선 추천, 56개 장면형, 62개 범위·문맥 보완, 36개 대표 후보 교체·통합으로 분류했다. 오늘의 필사 후보와 장면 중복도 확인했다. 시 전문은 빈 본문·대체 문자 여부 및 분량을 확인했다. 원어 판본 대조 범위 및 검토 제안은 [작품별 선정 검토](catalog-passage-review.md)에 기록한다.

## 2026-12-22 · 숫자로 쓴 일정 날짜

- 일반 노트에서 ‘내 생일 1.21’을 쓰고 키보드를 닫은 뒤 후보가 없었다는 제보를 받았다. 수정 전 iOS·Android 플랫폼 위젯 검사에서 같은 문자열의 발견과 확정 저장은 성공했다. 설치된 실기기의 입력·저장 상태는 재현하지 못했다. 점 주변 공백과 날짜 뒤의 점에서 누락되는 표기를 확인했다.
- 날짜 앞·뒤의 제목, 점·빗금, 전각 구분 기호, 날짜 끝 점, 잘못된 날짜와 일반 문장 경계의 단위 검사와 일반 노트에서 숫자를 차례로 입력하고 키보드를 닫아 연간 생일로 담는 위젯 검사를 추가했다. 같은 일정의 날짜·제목·ID 및 원래 본문을 대조한다.
- 변경 파일 Dart 포맷과 Flutter 정적 분석 정상. 달력·일정 키보드·저장 형식 호환 검사 63개 통과.
- 첫 개선 공개판 `24290728`의 [전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50982891050) 8개 작업 성공. 수정 전 공개 앱 `ff44d92f6e9ff68a`와 첫 개선 공개 앱 `a384d09dd9dcc7d8`에서 390×690 독립 Chrome에 일반 노트와 자유 글 경계의 합성 데이터를 두고 각각 `내 생일 1.21`, `내 생일 1. 21`을 입력했다. 키보드 내리기 조작과 일정 확인·저장, 제목 `내 생일`, 날짜 `2027-01-21`, 연간 반복, 동일 ID와 입력·커서 보존을 확인했다. 두 버전의 런타임 오류 0건.
- 추가 질문을 받아 첫 개선 파서에 ‘원주율 3.14’, ‘버전 1.21’, ‘1. 21쪽 읽기’, ‘2. 3가지 목표’, ‘오늘 기온은 1.5도’ 등을 대입해 잘못 발견되는 후보를 확인했다. 수치명·붙여 쓴 수치 단위·비율 기호를 구분하고 수치 문장에 붙은 상대 날짜의 후보도 제외했다. ‘1.21 점심 약속’, ‘1.21 도서관’, ‘1.21 원고 마감’, ‘1.21 배 타기’처럼 날짜 뒤의 실제 일정 이름을 함께 대조한다. 로컬 정적 분석 정상, 달력·일정 키보드·저장 호환 검사 64개 및 수치 입력 후 후보가 없음을 확인하는 최종 키보드 검사 4개 통과.


- 최종 `338b20a1`의 [전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50985037032) 8개 작업 성공. 공개 번들 `95d9403c4a99391f`의 SHA-256을 확인했다. 390×690 독립 Chrome의 일반·자유 글 경계 노트에서 ‘내 생일 1.21’ 입력 2건의 연간 생일 등록과 ‘원주율 3.14’, ‘1. 21쪽 읽기’ 입력 4건의 후보 제외를 확인했다. 원래 본문 및 생일 등록 후 커서를 보존했고 실행 오류는 0건이었다. [생일](../output/numeric-note-dates-20261222/final-birthday/result.json) · [원주율](../output/numeric-note-dates-20261222/final-value/result.json) · [쪽수](../output/numeric-note-dates-20261222/final-page/result.json). 실제 설치형 기기의 원래 제보 상황과 TestFlight 새 빌드는 미검증이다.

## 2026-12-22 · Google Play 앱 설명 갱신

- 사용자가 제거한 낭독 기능이 소개에 남았다고 알려 주었다. 기본 빌드의 쪽 목록·책 상세 낭독 조작은 비활성화되어 있다. Google Play Console의 한국어 기본 등록정보에서 해당 문장을 ‘담아 둔 원문을 다시 읽고, 필사 기록을 나만의 책으로 정리하세요.’로 바꾸고 임시보관함에 저장했다. 화면의 ‘변경사항이 저장되었습니다.’ 표시와 수정한 설명을 확인했다. 스토어 게시 심사는 별도다.

## 2026-12-22 · 쓰기·원문·백업의 어절 줄바꿈

- 오전 실사용 검수에서 320×690 화면의 카페 쓰기와 백업 확인에 한글 어절 중간 줄바꿈을 발견했다. 동일 글꼴과 실제 폭으로 글줄을 배치하고 원문 안내와 쪽 미리보기에도 같은 규칙을 적용한다. 저장된 본문·한글 조합·선택 위치는 원래 값으로 대조한다.
- 좁은 종이의 실제 쓰는 인간체·한글 조합과 원문 줄맞춤 신규 검사 2개, 백업 가져오기 확인과 V2 복원 검사 3개, 320×690 카페 창가에서 차와 펜통을 열고 고른 펜을 책상에 가져오는 통합 검사 1개 통과. 펜통의 조작 불안정은 이 경로에서 재현되지 않았다.
- 차 우리기 후 책상 복귀는 후속 공개판 `7d56d794`의 Chrome 320×690·390×844와 iOS 시뮬레이터 검증을 이어받는다. 실제 설치형 기기의 한글 키보드 입력과 낮은 사양에서의 카페 조작은 남은 확인이다.
- 매일 오전 9시 검수 보고를 화면·발생 조건·재현 상태·근거·우선순위·완료 기준과 바로 개선할 작업 중심으로 갱신했다.
- 로컬 정적 분석 정상, 전체 Flutter 검사 831개 통과·조건부 제외 7개. 공개 `f1734099`의 [전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50950861675) 8개 작업 모두 성공.
- 공개 웹의 새 Chrome 320×690 프로필 두 개에서 동일 번들 `ff44d92f6e9ff68a`를 확인했다. 백업 확인의 어절, 합성 V2 가져오기 취소·복원·내보내기·재실행·본문/커서/사진/북마크/카페 설정을 대조했다. 카페에서 한 줄 쓰고 책상으로 돌아갔다가 다시 열어 같은 쪽과 본문·커서 [17,17]을 확인했다. 두 경로 모두 실행 오류 0건. [백업 확인](../output/word-wrap-20261222/public-backup-320/02-import-confirmation.png) · [백업 결과](../output/word-wrap-20261222/public-backup-320/result.json) · [카페 쓰기](../output/word-wrap-20261222/public-cafe-320/06-reopen.png) · [카페 결과](../output/word-wrap-20261222/public-cafe-320/result.json). 실제 iOS·Android 설치형 기기의 한글 조합·선택 및 펜통 조작은 미검증이다.



## 2026-12-22 · 첫 책 기본 이름

- 사용자 선택에 따라 새로 만드는 첫 책의 기본 이름을 ‘하루 한 줄’로 변경했다. 직접 책 이름을 바꾸는 조작과 기존 저장 책의 제목을 유지한다.
- Dart 포맷, Flutter 정적 분석, 첫 책 SQLite 복원과 취소·저장 실패 재시도·한글 필사 등 관련 3개 검사 통과. 공개 소스 `5566febd`의 [전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50939944525) 8개 작업 모두 성공. 실제 공개 Chrome 390×844 새 프로필에서 번들 `59776d93eedd46f4` 확인 뒤 이름과 표지 선택, 책 생성·첫 입력·책장·재실행의 이름과 쪽·본문 복원을 확인했다. 런타임 오류는 없었다. [책 만들기](../output/first-book-title-20261222/public-390/02-book.png) · [책장](../output/first-book-title-20261222/public-390/05-bookshelf.png) · [검증 결과](../output/first-book-title-20261222/public-390/result.json). 설치형 모바일 실기기는 미검증이다.

## 2026-12-22 · 감각 중심 차 우리기 여섯 단계

- [찻잎 고르기·담기·물 붓기 시안](../output/cafe-visual-tea-20261222/concept-1.png)과 [우리기·따르기·마시기 시안](../output/cafe-visual-tea-20261222/concept-2.png)을 승인받았다. 기존 차 세트의 실제 메시와 컵 수면, 다관 뚜껑과 물줄기를 크게 보여 준다. 12가지 찻잎을 실제 모델 접시에서 고르고 산지·향·우리는 법·카페인은 ‘차 정보’ 전체 화면에서 본다. 차 도구의 부차 조작은 메뉴에서 접근할 수 있다. 기존 차와 필사 저장 구조를 사용한다.
- 첫 로컬 390×844 Chrome에서 실제 입장부터 찻잎 선택·정보 열기·담기·물 붓기·우리는 시간·따르기·마시기·잠시 쉬기까지 조작했다. 장면에서 김의 사각 면이 보이는 문제를 발견해 부드러운 꼭짓점 알파와 굽은 면으로 바꾸고, 잔의 상태와 휴식 동작을 간결하게 정리했다. 실제 카페 착석 좌표에서 차 세트를 가까이 보는 휴식 카메라와 기존 책상 복귀를 연결했다. [첫 렌더](../output/cafe-visual-tea-20261222/local-390/05a-steeping.png)
- 최종 변경 파일 Dart 포맷, Flutter 정적 분석, 차 정보·물빛/김·실제 차 도구를 선택해 담고 따르고 비우며 같은 자리로 돌아가는 회귀 검사 3개를 통과했다. 변화한 차 상태는 저장 직전·직후와 휴식 후 대조했다. 소리 자산 및 설정은 이번에 추가하지 않았다.
- 동시 원격의 첫 책 이름 변경과 합류할 때 진행 중이던 로컬 전체 검사를 중단한 뒤 합류한 `7d56d794`에서 다시 실행했다. Flutter 전체 검사 829개 통과, 조건부 제외 7개. [Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/50940052345)에서 포맷·정적 분석·이전 저장 형식 호환 검사·전체 Flutter 검사·Chrome 여섯 묶음·음성 DSP·빌드·배포를 모두 통과했다.
- 공개 커밋 `7d56d794`, 앱 스크립트 `2601e9f7f8474b99`를 확인했다. 독립 Chrome 320×690·390×844에서 모두 책장에서 입장, 실제 찻잎 선택, 차 정보, 담기, 물 붓기, 기다리기, 따르기, 마시기, 잠시 쉬기, 책상 복귀와 실제 찻잔 다시 열기를 조작했다. 마지막 호지차 두 모금·다관 잔량 3·준비 시각을 대조했으며 새 필사 쪽과 실행 오류는 0건이었다. [320px](../output/cafe-visual-tea-20261222/public-320/browser-result.json) · [390px](../output/cafe-visual-tea-20261222/public-390/browser-result.json) · [공개 여섯 단계 화면](../output/cafe-visual-tea-20261222/public-six-steps.png) · [공개 번들](../output/cafe-visual-tea-20261222/published-bundle.json).
- 프로젝트의 공개판 빌드 도구로 같은 커밋을 iPhone 17 Pro iOS 26.2(402×874pt) 신규 검수 시뮬레이터에 설치·실행했다. XCUITest에서 찻잎 고르기부터 6단계와 차 정보, 휴식, 책상 복귀, 실제 찻잔 터치·재확인까지 통과했다(1개 검사, 실패 0). 실제 SQLite의 호지차, 잔 2모금, 다관 3, 창가 자리, 책·기록·쪽 0개를 대조했다. [시뮬레이터 결과](../output/cafe-visual-tea-20261222/native-summary.json) · [저장 대조](../output/cafe-visual-tea-20261222/native-sqlite.json) · [차 우리는 장면](../output/cafe-visual-tea-20261222/native-screens/06-steep.png) · [잠시 쉬기](../output/cafe-visual-tea-20261222/native-screens/10-rest.png). 연결된 iPhone·Android 실기기는 없었고 실기기 프레임 성능·사운드 검수는 남아 있다.


## 2026-12-22 · 첫 작품과 첫 책 만들기

- 김영랑 〈돌담에 속삭이는 햇발〉의 사용자가 고른 두 줄을 작품명·작가와 기존 수채화로 보여 준다. 현대 표기는 [충북교육청 필사 자료](https://www.cbe.go.kr/upload/dept-21/na/bbs_1934/2025/06/0E8B3C04-D5D8-AE2F-57FB-CA31E8A5B310.pdf#page=10)와 대조했다. 원전과 현대 표기를 구분하여 출처에 기록했다. 첫 책의 기본 이름과 리넨 표지를 확인하고 완료 시 실제 책·원문·첫 쪽을 함께 저장한다. 책 없이 바로 필사와 직접 원문 담기를 계속 제공한다.
- Dart 포맷, Flutter 정적 분석 및 첫 책·첫 필사·원문 가져오기 관련 5개 검사 통과. 320px 위젯에서 첫 책 취소 및 저장 실패 후 같은 선택으로 재시도했고 실제 SQLite 파일 재실행으로 책·표지·원문 ID·본문·중간 커서를 확인했다. Flutter 전체 검사 829개 통과·7개 건너뜀. [공개 소스 `b9f4ce1f` 전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50935924862) 8개 작업 모두 성공.
- 실제 공개 Chrome 새 모바일 크기 프로필 390×844·320×690에서 번들 `95f659d83bc10c88`을 확인했다. 첫 책 제목·푸른 표지·원문·필사 쪽을 저장하고 첫 줄을 쓴 다음 책장에서 책을 확인했으며, 다시 열어 같은 글에 복귀하고 저장된 표지·본문·쪽 ID를 대조했다. 320px 첫 자동 입력은 종이 밖 좌표를 눌러 재시도했으며 종이 영역 안을 누른 재검수에서 완료했다. 런타임 오류 0건. [첫 화면](../output/first-book-implementation-20261222/public-390/01-first.png) · [표지 고르기](../output/first-book-implementation-20261222/public-390/03-cover.png) · [첫 필사](../output/first-book-implementation-20261222/public-390/04-first-writing.png) · [책장](../output/first-book-implementation-20261222/public-390/05-bookshelf.png) · [390px 검증](../output/first-book-implementation-20261222/public-390/result.json) · [320px 검증](../output/first-book-implementation-20261222/public-320-retry/result.json).
- 실제 설치형 앱 휴대폰은 연결되지 않아 화면과 입력을 실기기에서 검증하지 못했다. Flutter 위젯의 렌더링과 SQLite 확인, 공개 Chrome의 검증은 실기기 설치 결과와 구분한다.

## 2026-12-22 · 저장 형식 하위 호환성

- 첫 TestFlight 1.0.0 (1)의 `13ad78ce`, V2 백업의 `97b13ffb`, 최초 Git 라이브러리 및 카페 v1~v7의 실제 직렬화 코드로 합성 자료를 만들었다. SQLite v3~v20은 각 버전 도입 소스의 생성 SQL, Git 이전 v1·v2는 초기 변환과 기존 검증에서 복원한 스키마를 고정한다. [자료·출처·생성 방법](../test/fixtures/storage/README.md)과 `manifest.json`에 체크섬을 남겼다. 실제 사용자 기록은 포함하지 않았다.
- SQLite 1~20의 각각 독립된 파일을 생성해 이전 필드를 채우고 최신 버전으로 변환했다. 최신 빈 DB와 스키마·외래 키를 대조하고 본문·선택·스크롤·책·도구·원문·사진 표시를 저장하고 다시 열었다. 중간 변환 실패의 트랜잭션 롤백과 미래 버전 거부 뒤 기존 데이터를 대조했다. 이전 백업 v1과 v2는 SQLite와 별도 파일 저장소에 복원·재시도했고, 카페에만 남은 한 줄 책갈피의 사진도 보존하는지 검사했다.
- 버전별 변환 진입점, 출시 형식 자료 생성 도구, CI 전용 검증 단계와 작업 규칙을 추가했다. Dart 포맷 및 정적 분석, 데이터·카페·백업·달력 회귀 검사 107개(고정 호환성 검사 41개 포함)가 통과했다. 실제 출시본의 바이너리나 기기에 있는 기록을 변환한 검사는 아니며 모바일 실기기 검증은 미실시다.
- 출시 자료 생성 도구를 별도 임시 자료 디렉터리에서 실행해 새 스냅샷 네 개와 출처·체크섬이 추가되고 이전 자료가 유지되는지 확인했다. 같은 출시 이름의 재실행은 거부했다. 스키마 v19까지 있는 임시 목록에서 새 v20 생성 SQL을 실제 코드로 추가한 후 SQLite 파일에 적용했다.
- iPhone 16 Pro(iOS 26.4) 검수용 시뮬레이터에서 새 앱을 설치하고 실행 전에 합성 SQLite v1 파일을 Documents에 넣었다. 앱이 v20으로 변환한 뒤 `fixture-page`의 본문과 선택 영역 2~4, 스크롤 12.5, 활성 쪽 ID를 보존했으며 앱 종료·재실행 후 같음을 확인했다. [복원된 화면](../output/storage-compatibility-20261222/ios-v1-to-v20.jpg). 검수 전용 시뮬레이터를 정리했다. Android 디버그 APK 빌드 성공, 기기 설치 및 실행 미검증.
- [GitHub Pages 전체 검사](https://github.com/namsoon00/writing-human/actions/runs/50931022422)의 독립 호환성 검사와 전체 Flutter 검사, Chrome 검사 6개 작업, 빌드 및 배포가 성공했다. 공개 소스 `910a0d88`의 번들 `main.dart.js?v=50d49b4fb15fca5e`를 내려받아 로컬 빌드와 바이트 단위로 일치함을 확인했다. TestFlight 새 빌드는 업로드하지 않았다.

## 2026-12-22 · 일일 실사용 검수

- 최신 main `6a8a6816`에서 검수용 iPhone 17 Pro(iOS 26.2, 402×874pt, 시스템 글씨 `large`) 앱을 빌드했다. 공개 성공 배포 `d4b30e22`와 앱 코드·자산이 일치하는 문서 후속 판본이다. Flutter 개발 드라이버 앱 식별자 연결 3.5초, 이후 XCTest 실제 화면·두벌식 조작 5개 통과. 글쓰기 중간 수정 후 재실행 시 19자 본문 해시·커서 [9,9], 합성 원문 새 쪽과 기존 쪽 복귀, 책장·목차, 천 책갈피 올리브·제비꼬리 적용 및 재실행을 확인했다.
- 1,852자 합성 산문의 읽던 대목을 스크롤하고 위치 선택·취소·재진입·적용했다. 동일 쪽과 커서 [7,7] 및 수동 시작 문자 위치 424를 재실행 후 보존했고 실제 한글 ‘기록’을 이어 써 11자 본문·커서 [11,11]의 재실행 보존도 확인했다. 최초 빠른 스크롤 뒤 취소 1회는 읽기 화면이 -25.7pt 이동했고 스크롤이 멎은 뒤 두 번 반복한 취소는 0pt였다. 공개 Chrome 320×690 터치 모의에서도 같은 취소 위치, 적용한 문자 위치 276와 본문·커서 보존을 확인했다.
- 12월 21일 큰 글씨의 필사 안내 음절 분절 문제에 기본 글씨·긴 산문·실제 iOS 자판 및 320px 공개 Chrome에서의 추가 재현 근거를 연결했다. 실제 입력과 안내가 맞물린 두 표시 영역의 어절과 문자 위치를 함께 검수한다. 검수 앱·러너 제거와 지정 시뮬레이터 Shutdown 확인. 소유자 전용 웹 HTTP 401. 실제 단말·Safari·Android 확인, 앱 코드 및 배포 변경은 이번 범위에 포함되지 않았다. [보고서](../output/user-review-20261222/README.md) · [취소 대조](../output/user-review-20261222/reading-position-comparison.json) · [한글 이어 쓰기](../output/user-review-20261222/deep-repeat/30-long-korean-continuation.png) · [종료 근거](../output/user-review-20261222/simulator-state.json)

## 2026-12-22 · 전체 앱 상태 백업과 복원

- 재설치·기기 변경에서 필사, 사진, 책장, 독서 위치, 카페 설정을 함께 옮기도록 JSON 백업 v2를 추가했다. v1도 읽고, 충돌하는 글은 별도 사본으로 병합하며 기존 독서 위치와 꾸민 카페를 보호한다.
- 실제 SQLite 및 파일 저장소를 서로 다른 임시 디렉터리로 만들고 이전 기기에서 본문·커서·스크롤·사진·읽는 책·책장 순서·작품별 독서 위치·한글 읽기·카페 원문 위치·카페 배치와 방문을 백업했다. 새 저장소로 복원 후 DB를 닫아 다시 열어 대조했다. 복원 재시도 및 기존 설정 보존, 충돌 ID 연결, 이전 v1 파일, 잘못된 북마크 키와 값, 기존 32MiB보다 큰 사진 백업을 검사했다. 실제 모바일 기기 데이터는 사용하지 않았다.
- Dart 포맷, Flutter 정적 분석 통과. 책장·기록·달력·백업 회귀 91개와 최종 백업 및 기록 관리 집중 검사 11개 통과. 실제 파일 선택기는 위젯 검수에서 테스트용 선택기로 대체했다. iOS·Android 실기기에서의 파일 앱 내보내기 및 재설치 후 복원은 미검증이다.
- iOS 시뮬레이터 빌드 성공. 새로 생성한 iPhone 16 Pro(iOS 26.4)에 설치해 실행 프로세스 및 [첫 화면](../output/complete-app-backup-20261222/ios-fresh-launch.jpg)을 확인하고 검수용 기기를 정리했다. 시뮬레이터에서 파일 선택기 조작은 확인하지 못했다. Android 디버그 APK 빌드 성공, 설치 및 실행 미검증.
- [GitHub Pages 전체 검증](https://github.com/namsoon00/writing-human/actions/runs/50923471237)에서 전체 Flutter 검사, Chrome 6개 검사 작업, 웹 빌드 및 배포가 성공했다. 공개 소스 `97b13ffb`의 `main.dart.js?v=b1c1e1e461b561f9`를 내려받아 로컬 빌드와 바이트 단위로 일치함을 확인했다. TestFlight 새 빌드 업로드는 이번 범위에 포함되지 않는다.

## 2026-12-22 · TestFlight 첫 설치 오류 조사

- 사용자가 `1.0.0 (1)` 설치에서 5G 다운로드 시간이 길고 설치 오류가 표시됐다고 제보했다. 이전 개발용 앱이 같은 기기에 있음을 확인했다. 배포 소스 `13ad78ce`의 내보낸 IPA는 87.5 MB이며 ZIP 무결성 검사와 앱·공유 확장의 `codesign --verify --deep --strict` 검사를 통과했다. 앱 본체의 압축 데이터는 71.5 MB, 펼친 크기는 132.4 MB다. App Store Connect의 기기별 실제 다운로드 크기는 미확인이다.
- 배포 앱과 로컬 개발 앱은 같은 번들 ID를 사용하지만 프로비저닝 프로파일의 App ID 접두사와 Apple 개발 팀이 다르다. 배포 앱·확장의 App Group은 각각 프로파일에 지정된 공통 그룹을 사용한다. Apple은 기존 앱의 App ID 접두사가 다른 경우 업데이트 설치가 거부될 수 있다고 설명한다. [설치 권한 진단](https://developer.apple.com/documentation/bundleresources/diagnosing-issues-with-entitlements). 실패한 실기기가 연결되어 있지 않아 설치 오류 로그로 원인을 확정하지는 못했다.
- 기존 앱의 `책장 → 설정 → 기록 관리 → 전체 백업 내보내기`에서 앱 외부에 JSON을 보관하고 사진 누락·용량 오류가 없는지 확인한 뒤 교체하도록 안내했다. TestFlight 설치 후 같은 메뉴에서 백업을 가져오는 경로를 확인했다. 실제 백업·삭제·설치·복원은 사용자 확인 전이며 수행하지 않았다. 앱 코드 변경은 없다.

## 2026-12-22 · 논어 필사 쇼츠 다섯 편

- 사용자 요청에 따라 학이 첫 장, 위정 4장, 술이 삼인행 장, 자한 19장, 위령공 기소불욕 장의 고대 한문 원문을 새로 옮겼다. 원문 출처와 장번호 차이를 기록했다. 현대 출판판의 번역과 별개로 직접 옮긴 문장을 사용하고, 구절의 비유와 문답을 상징적으로 보여 주는 삽화를 새로 제작했다. [원문 판본](https://zh.wikisource.org/wiki/論語) · [저작권법 제39조](https://www.law.go.kr/lsLinkCommonInfo.do?lsJoLnkSeq=1029475235)
- 최신 원격 앱의 쓰는 인간체 0.010으로 제목과 6~8줄 본문을 렌더링하고, 30곳의 의미 단위·문장·화자에 따른 쉼을 두었다. 1080×1920, 24fps, 48kHz 스테레오 AAC 영상 5편(42.79~56.33초)의 5,833프레임, 1,406획 접촉 및 오디오를 디코딩하고 제목·필사 중·완성·상황·질문·도장을 확인했다. 편별 오리지널 피아노곡은 필사 구간에서 필기음보다 11.6~12.8dB 낮았고, 통합 음량은 -25.9~-25.8 LUFS, 트루피크는 -11.6~-11.3 dBFS였다. 재생 기기에서의 청취 평가는 남아 있다.
- 사용자가 저작권을 확인해 달라고 했다. 피아노 샘플은 Alexander Holm의 Salamander Grand Piano V3(CC BY 3.0), 필기·도장·종이·물소리 녹음은 CC0의 이전 확인 자료와 SHA-256을 대조했다. 공개 등록용 설명란에는 제작자·라이선스를, 고정 댓글에는 원문과 음원 출처·라이선스 주소를 넣었다. [샘플 라이선스](https://github.com/sfzinstruments/SalamanderGrandPiano/blob/master/LICENSE) · [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)
- 비공개 Drive의 영상 5편, BGM 5곡, 등록 정보, 출처, 미리보기 및 검수 자료 14개의 크기와 SHA-256을 대조했다. [Drive 폴더](https://drive.google.com/drive/folders/1tiKi2i5lsF7lYEmFsX1CiHgdiOK6ajiR)

## 2026-12-22 · 캐릭터 없는 1인칭 필사 카페

- 창가 책상과 차·펜 상세에서 캐릭터 및 손 표시, 책상 메뉴의 캐릭터 선택을 제거했다. 소품이 착석자 좌표에서 움직이는 경로와 같은 눈높이의 구도, 기존 차 상태 및 필사 기록을 유지한다. 책상과 소품 미리보기는 공유 가구 메시와 아틀라스만 불러온다.
- Dart 포맷과 Flutter 정적 분석 통과. 관련 검사 26개 통과, 로컬 Flutter 전체 검사 781개 통과·7개 건너뜀. 공개 소스 `d4b30e22`의 [전체 CI·Chrome 검사 6개 묶음과 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50896710322) 8개 작업 모두 성공.
- 실제 공개 Chrome 390×844 새 프로필에서 번들 `944dd57aeea3db56`을 확인했다. 책상 메뉴에 캐릭터 선택이 없고 캐릭터 메시·텍스처 요청이 0건임을 확인했다. 호지차 찻잎 넣기·물 붓기·따르기·마시기(잔량 2), 연필 꺼내기·책상에 놓기 및 저장을 완료했고 런타임 오류는 없었다. 첫 시도에서 차 동작 후 접근성 버튼 라벨 갱신이 늦어져 재시도했다. 재시도의 복귀 자동 입력은 책장까지 지나쳐 실제 책장과 카페 버튼을 눌러 다시 입장하고 펜 선택을 검수했다. [창가](../output/cafe-no-avatar-20261222/public-retry-390/01-seated.png) · [차 마시기](../output/cafe-no-avatar-20261222/public-retry-390/07-sip.png) · [연필](../output/cafe-no-avatar-20261222/public-retry-390/09-pen-held.png) · [검증 결과](../output/cafe-no-avatar-20261222/public-retry-390/browser-result.json).
- 연결된 Android 실기기가 없었고 iPhone은 연결 불가였다. 설치형 앱 실기기 화면 및 프레임 성능은 미검증이다.

## 2026-12-22 · 모바일 출시 우선과 웹 미리보기

- `50ca3f73`의 소스에서 공통 필사·책장·달력 기능과 플랫폼별 조건을 검토했다. `store_factory.dart`, `source_platform.dart`, `cafe_scene.dart`, `user_audio.dart`, `context_factory.dart`의 연결과 공개 Pages의 로컬 저장 빌드 설정을 확인했다. 사용자 확정 방향에 따라 프로젝트 작업 규칙, 제품·구현 기준과 역할 판단을 갱신했다.
- 문서 기준 변경이며 앱 코드·설정·배포 자산의 변경은 없다. 문서 차이 및 기준의 일관성을 검토했다. Flutter 실행과 모바일 실기기 검증은 이번 작업의 범위에 포함되지 않는다.

## 2026-12-21 · 착석 캐릭터의 1인칭 손동작

- 사용자가 캐릭터를 유지하면서 1인칭 시점과 손동작 개선을 원했다. 창가에 앉은 눈 위치에서 노트와 창밖을 보며 시선을 돌릴 수 있도록 변경했다. 차 상세도 같은 눈 위치에서 차에 시선을 맞추고, 펜통에서 꺼낸 펜은 같은 착석 위치를 기준으로 본다. 얼굴과 머리가 카메라를 가리는 현상을 막고 Meshy 손가락의 피부 메시와 팔꿈치·손목에 연결된 연속 니트 소매를 렌더링한다. 초기 공개 렌더링에서 일부 하의 메시가 잘린 모습이 보여 1인칭의 표시 범위를 손과 소매로 정리했다. 손이 가까이 보일 때의 손목 굽힘과 엄지·검지의 집기 방향, 찻잔의 바깥면을 감싸는 위치를 보정했다.
- 남녀 실제 모델의 일곱 시점 접촉 거리·소품을 잡는 손·가벼운 메시 및 작은 화면에서의 도구 선택을 검사한다. 실제 Canvas의 390×844 기본 창가와 차의 세 동작 및 펜을 든 시점을 촬영하고, 기존 꾸민 공간에서 책과 원문을 보고 쓰던 쪽으로 복귀하는 위젯 흐름, 차 선택·우리기·마시기 및 필기구 선택 흐름을 확인했다. [창가](../output/cafe-firstperson-20261221/final-firstperson/woman-seat.png) · [차 따르기](../output/cafe-firstperson-20261221/final-firstperson/woman-tea-pourDeskTea.png) · [펜 들기](../output/cafe-firstperson-20261221/final-firstperson/woman-pen-held.png).
- 최종 정적 분석 통과. 로컬 Flutter 전체 검사 781개 통과·7개 건너뜀, 실제 Meshy와 소품 선택 관련 최종 검사 4개 통과. 차·책·노트 복귀 관련 검사를 함께 완료했다. [초기 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50821784900) 8개 작업 성공, 초기 공개 웹에서 하의 일부 절단면을 확인해 1인칭에는 손·소매만 사용하는 후속 수정을 배포했다. 공개 소스 `ba31b3bd`의 [최종 전체 CI·Chrome 검사 6개 묶음 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50824650794) 8개 작업 모두 성공.
- 최종 공개 웹 390×844 Chrome 새 프로필에서 번들 `313a1e7f3b5dd846`을 확인했다. 남녀 모델 선택, 호지차 찻잎 넣기 → 물 붓기 → 차 따르기 → 한 모금 마시기 및 잔량 2 저장까지 완료했다. 자동화의 첫 복귀 입력이 제한 시간 안에 완료되지 않아 새 프로필에서 상단 복귀 버튼을 직접 눌러 차 상세에서 책상 복귀 및 연필 선택·책상에 놓기까지 다시 확인했다. 두 검수에서 런타임 오류는 없었다. [1인칭 창가](../output/cafe-firstperson-20261221/public-final-390/03-woman-seated.png) · [차 따르기](../output/cafe-firstperson-20261221/public-final-390/06-pour.png) · [차 마시기](../output/cafe-firstperson-20261221/public-final-390/07-sip.png) · [연필 고르기](../output/cafe-firstperson-20261221/public-pen-390/04-pen-held.png) · [차 동작 검수](../output/cafe-firstperson-20261221/public-final-390/browser-result.json) · [복귀·펜 검수](../output/cafe-firstperson-20261221/public-pen-390/browser-result.json).
- 실제 설치형 iOS·Android 휴대폰의 손동작 및 프레임 성능은 미검증이다. 손의 자세는 기존 실제 모델 골격을 이용한 절차적 동작이며 실제 촬영 모션 데이터의 적용이나 모든 자세의 물리적 충돌 제거를 검증한 결과는 아니다.

## 2026-12-21 · 착석 캐릭터 손동작과 소품 접촉

- 사용자가 손동작이 어색하다고 제보했다. 기존 주전자·다관·펜의 중간 프레임에서 손이 닿는 범위를 넘겨 떠 있는 것을 실제 Meshy 모델로 재현했다. 손잡이 방향과 손바닥 회전, 손목과 팔꿈치, 손가락 굽힘, 다관 뚜껑과 찻잎 접시의 실제 회전을 연결했다. 뻗기→쥐기→들기→놓기→풀기의 순서를 맞추고 움직이는 동안 사용하는 손을 유지한다. 착석 모델의 바인드 메시와 뼈를 같은 비율로 16% 확대하여 책상 높이에 맞추고, 의자와 차 도구 및 펜통을 가까이 배치했다. 저장된 배치가 있는 경우도 모델 로딩 전후의 관찰 시점을 같은 사선 구도로 유지하여 원문·노트를 보고 돌아오는 중 시점이 바뀌지 않도록 했다.
- 실제 남녀 모델의 일곱 시점에서 같은 손의 사용, 유한한 메시 및 손바닥과 도구 접촉점 사이의 거리를 확인한다. 차 마시기·따르기·물 붓기·찻잎 넣기·잔과 다관 비우기·펜 꺼내기·책 누르기를 검사하고, 320×690 및 390×844에서 도구 선택과 가구 배치 충돌 여부를 확인한다. [여성 다관 따르기](../output/cafe-seated-hand-refinement-20261221/publish/woman-pourDeskTea.png) · [남성 물 붓기](../output/cafe-seated-hand-refinement-20261221/publish/man-fillTeapot.png).
- 최종 정적 분석 통과. 로컬 Flutter 전체 검사 781개 통과·7개 건너뜀, 최종 완료를 확인했다. 초기 배포 검사에서 꾸민 책상의 로딩 전후 관찰 시점과 복귀가 달라지는 문제가 드러났다. 같은 사선 관찰 시점을 유지하도록 수정한 뒤 기존 책장·원문·노트 복귀의 실제 Flutter 위젯 검사를 통과했다. [최종 전체 CI·Chrome 검사 6개 묶음 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50807816953) 8개 작업 모두 성공(공개 소스 `b86d3c74`).
- 실제 공개 웹의 390×844 Chrome 새 프로필에서 번들 `17a75fd885078b77` 확인 후 남녀 선택 → 호지차 찻잎 넣기 → 물 붓기 → 차 따르기 → 마시기 → 책상 복귀 → 연필 꺼내기와 놓기를 완료했다. 잔량과 펜 선택을 저장했으며 런타임 오류는 없었다. [공개 물 붓기](../output/cafe-seated-hand-refinement-20261221/public-390/05-water.png) · [차 따르기](../output/cafe-seated-hand-refinement-20261221/public-390/06-pour.png) · [차 마시기](../output/cafe-seated-hand-refinement-20261221/public-390/07-sip.png) · [펜 선택](../output/cafe-seated-hand-refinement-20261221/public-390/09-pen-held.png) · [공개 검증 결과](../output/cafe-seated-hand-refinement-20261221/public-390/browser-result.json).
- 실제 설치형 iOS·Android 휴대폰의 손동작과 프레임 성능은 미검증이다. 이번 접촉 거리 검사는 기본 책상 배치의 표본 시점이며 사용자 저장 배치의 모든 조합을 검증하지 않았다.

## 2026-12-21 · 의자에 앉은 Meshy 캐릭터와 책상 동작

- 승인 A안의 남녀 GLB 골격과 텍스처를 연결했다. 캐릭터와 책상은 사선 시점으로 보여 주고 차와 펜을 집을 때 같은 소품 이동 좌표와 손 관절을 연동한다. 선택한 캐릭터와 기존 책상 상태를 저장하고 필사와 원문 읽기는 기존 화면으로 이어진다. 모바일 인덱스는 남성 5,612·여성 4,200 삼각형이며 착석 중 정지 메시를 재사용한다. 모바일 사용 애니메이션의 갱신은 최대 약 30Hz로 제한하며 동작 시간과 종료 상태는 유지한다.
- Dart 포맷과 정적 분석 통과. 카페 실제 Meshy·착석·기존 필사 복귀·차 도구·필기구·캐릭터 선택 관련 통합 Flutter 검사 35개 통과. 별도 실제 모델 검사는 320×690·390×844에서 캐릭터에 가려지지 않은 찻잔·다관·주전자·펜통·책·노트의 선택 영역, 경량 메시 및 같은 의자 위치에서 동작하는지 확인했다. [실제 Canvas 착석](../output/cafe-seated-avatar-implementation-20261221/local-canvas/man-seat.png) · [차 따르기](../output/cafe-seated-avatar-implementation-20261221/local-canvas/woman-pourDeskTea.png) · [한 모금 마시기](../output/cafe-seated-avatar-implementation-20261221/local-canvas/woman-sipDeskTea.png).
- 로컬 Flutter 전체 검사 780개 통과·7개 건너뜀, 웹 빌드 성공. [첫 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50785983350) 성공. 초기 공개 Chrome 검수에서 같은 세계를 재사용하며 성별 전환 시 이전 캐릭터 텍스처가 남는 오류를 발견했다. 메시별 재질 연결과 캐릭터 선택 자세를 수정하고, 차 동작 시 카메라를 한 단계 가까이 조정했다. 수정 후 로컬 정적 분석과 관련 검사 4개 통과.
- 공개 소스 `bfb63965`의 [최종 전체 CI·Chrome 검사 6개 묶음 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50788688978) 8개 작업 모두 성공. 실제 공개 웹의 새 Chrome 390×844 프로필에서 번들 `ea5e0197b5ced4ed`을 확인하고 남성 → 여성 캐릭터 교체, 호지차 찻잎 넣기 → 물 붓기 → 차 따르기 → 한 모금 마시기 → 책상 복귀, 연필 선택 및 책상에 놓기, 필사 화면 진입·책상 복귀를 완료했다. 선택된 성별·연필·차 잔량의 저장 상태를 확인했고 런타임 오류는 없었다. [캐릭터 선택](../output/cafe-seated-avatar-implementation-20261221/public-fixed-390/02-character-picker.png) · [착석](../output/cafe-seated-avatar-implementation-20261221/public-fixed-390/03-woman-seated.png) · [차 따르기](../output/cafe-seated-avatar-implementation-20261221/public-fixed-390/06-pour.png) · [차 마시기](../output/cafe-seated-avatar-implementation-20261221/public-fixed-390/07-sip.png) · [필기구 선택](../output/cafe-seated-avatar-implementation-20261221/public-fixed-390/09-pen-held.png) · [검수 기록](../output/cafe-seated-avatar-implementation-20261221/public-fixed-390/browser-result.json).
- 연결된 Android 실기기는 없었고 iPhone 무선 연결은 오류로 사용할 수 없어 실제 설치 앱과 저사양 휴대폰의 프레임 성능은 미검증이다. 모바일 크기 Chrome 검수는 실기기 성능 검수가 아니다.




## 2026-12-21 · 원문 없는 글과 생일 일정 발견

- 사용자 화면의 문장 ‘내 생일 1월 21일’을 공개 웹 번들 `36d22987dfd0e6a1`의 별도 Chrome 390×690 프로필에서 재현했다. 일반 쪽은 일정 1개를 발견했으며, 자유 글쓰기 경계(`PagePassage`에 원문 없음)가 남은 쪽에서 발견하지 못했다. [변경 전 비교](../output/free-note-calendar-20261221/before-retry/result.json)
- 빈 연결 경계와 실제 원문 연결 범위를 구분하여 자유롭게 쓴 앞뒤 글에서 후보를 추출한다. 날짜 이름이 앞에 있는 생일을 2027-01-21 매년 반복으로 인식하고, 실제 원문·중복·삭제 후보는 제외한다. 일정 삭제 재발견 방지에도 동일 계산을 사용한다. 한글 조합·본문·커서·원래 원문 정보는 변경하지 않는다.
- Flutter 달력·키보드 검사 19개 통과. 모바일 iOS·Android 위젯 조건에서 빈 연결 경계가 있는 쪽에 문장을 입력한 뒤 키보드가 닫힐 때 후보가 나오고 확인 후 생일을 저장한다. 설치형 iOS·Android 실기기는 미검증이다.
- 최종 정적 분석 및 로컬 Flutter 검사 780개 통과·7개 건너뜀. 공개 소스 `843f43f6`의 [전체 CI와 Chrome 검사 6개 묶음 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50783394612) 성공. 로컬·공개 Chrome 390×690 별도 기록에서 일반 쪽과 빈 연결 경계가 있는 쪽 모두 ‘일정 1개 발견’ → 확인 → 달력에 담기를 실행했다. 동일 문장이 2027-01-21 생일·매년 반복·시간 미정으로 저장됐고 본문과 선택 위치를 보존했다. 공개 번들 `028a9f973109f698` 일치, 실행 오류 없음. [공개 검수](../output/free-note-calendar-20261221/public/result.json) · [발견 표시](../output/free-note-calendar-20261221/public/free-boundary-note.png) · [생일 확인](../output/free-note-calendar-20261221/public/free-boundary-review.png)

## 2026-12-21 · 쓰기 도구의 열린 필통

- 사용자가 펜을 모두 작게 보여 주고 필통에서 한 자루를 꺼내는 경험을 승인했다. 기존 필기구 그림을 재사용한 열린 필통, 여섯 48px 이상 선택 행, 고른 펜을 옆으로 꺼내는 220ms 움직임과 이전 펜 복귀, 이름·잉크 점·접근성 상태를 연결했다. 동작 줄이기에서는 즉시 반영한다. 펜을 바꾸면 쓰기 견본과 열어 둔 책의 기존 설정에 적용된다.
- Dart 포맷, Flutter 정적 분석, 쓰기 도구·SQLite 편집기·화면 이동 검사 18개 통과. 최종 필통 조정 후 쓰기 도구 검사 8개 통과. 최대 시스템 글씨에서 스크롤해야 보이는 크기 조절 항목의 검사도 실제 스크롤로 갱신하여 글꼴 검사 5개를 통과했다. 320×640·160% 글씨와 동작 줄이기, 펜 이동 중 누름 영역, 필기 견본 스크롤·저장 실패 재시도를 확인했다.
- 로컬 Chrome 390×844·320×690의 별도 합성 기록에서 여섯 펜, 옅은 볼펜·연필 선택, 형광펜 전환·펜 복귀, 본문·커서 [3,3] 및 새로고침 뒤 연필 선택을 확인했다. 다른 책의 설정은 유지됐고 실행 오류는 없었다. 최종 필통의 고리 위치와 펜 이동 거리를 조정한 빌드에서도 두 화면의 같은 절차를 통과했다. 설치형 iOS·Android 실기기는 미검증이다. [390px 검사](../output/pen-case-20261221/local-final-390/result.json) · [320px 검사](../output/pen-case-20261221/local-final-320/result.json)
- 최초 CI에서 최대 글씨 크기 검사의 스크롤 전 탐색이 실패해 검사 경로를 수정했다. 최종 로컬 Flutter 전체 검사 779개 통과·7개 건너뜀, 공개 소스 `68ad555f`의 [전체 CI 및 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50776718038) 성공. 실제 공개 Chrome 390×844·320×690의 독립 프로필에서 모든 펜 선택 영역·옅은 볼펜과 연필 선택·형광펜 전환·펜 복귀·새로고침을 실행했다. 본문과 커서 [3,3], 다른 책의 설정, 선택한 연필을 보존했다. 공개 번들 `36d22987dfd0e6a1`과 최종 로컬 번들이 일치했고 실행 예외는 없었다. [390px 공개 화면](../output/pen-case-20261221/public-390/02-light.png) · [390px 검수](../output/pen-case-20261221/public-390/result.json) · [320px 검수](../output/pen-case-20261221/public-320/result.json)

## 2026-12-21 · 공휴일과 개인 기념일 배지

- 승인 시안에 맞춰 적색 공휴일 배지와 황갈색 기념일 배지를 적용했다. 390×844에서 실제 앱 글꼴과 종이로 2027년 1월 1일 신정, 21일 생일, 기록과 일정 점, 선택한 기념일 정보를 함께 캡처했다. [달력 화면](../output/calendar-anniversaries-20261221/calendar.png). 320×690·160% 글씨로 공휴일·기념일·기록·일반 일정이 같은 날짜에 있어도 스크롤과 상세 표시가 유지되는지 검사했다.
- 2024~2027년 공휴일을 발표 자료와 추가 공고로 확인했다. 기존 생일은 배지를 표시하고 기존 반복은 유지한다. 기념일 유형 제안, 사용자 변경, 매년 반복, 윤년의 2월 29일, 중복 방지, 확인·수정·삭제·휴지통·백업 및 동기화 저장 형식을 검사했다. 이미 지나간 연간 기념일을 담으면 다가오는 날짜를 선택한다. 기념일은 양력 기준으로 등록한다.
- Dart 포맷과 Flutter 정적 분석, 달력·키보드·데이터 저장·동기화 회귀 검사 62개, 실제 글꼴 캡처 검사 1개, 서버 형식 검사 18개가 통과했다. 연간 기념일을 SQLite에서 다시 열고 백업으로 복사한 쪽에도 종류와 반복이 유지되는지 확인했다. Chrome에서 iOS·Android 조건 키보드 검사 2개도 통과했다. 실제 iPhone·Android 실기기는 이번 검증에서 확인하지 않았다.

- GitHub Pages [배포 검사](https://github.com/namsoon00/writing-human/actions/runs/50764250484)에서 전체 Flutter 검사와 Chrome 검사 6개 작업, 웹 빌드 및 배포가 통과했다. 공개 미리보기에서 배포 커밋 `b9971437`의 `main.dart.js?v=1d2625b677927798`을 받아 로컬 빌드와 바이트 단위로 일치하는 것을 확인했다.

## 2026-12-21 · 키보드를 닫은 노트의 일정 발견

- 사용자가 보여 준 `1월 21일 내 생일`과 줄바꿈을 2026년 12월 21일 작성한 쪽에 입력했다. 390×844에서 iOS·Android 조건으로 키보드를 연 동안에는 일정 확인이 숨고, 키보드가 닫힌 뒤 편집 초점이 남아 있어도 ‘일정 1개 발견’이 나타나는지 확인했다. 확인 후 ‘달력에 담기’를 눌러 2027년 1월 21일, 내 생일, 시간 미정으로 저장하고 원래 본문이 보존되는지 검사했다.
- 기록에 이전 원문이 있을 때 원문 연결이 없는 개인 쪽의 일정은 발견하고 그 원문 자체와 같은 후보는 제외했다. 원문 연결 쪽 제외, 저장 전 일정 미등록과 기존 달력 회귀 검사를 함께 확인했다.
- Dart 포맷과 Flutter 정적 분석, 달력 검사 12개가 통과했다. Chrome에서도 iOS·Android 플랫폼을 재현해 키보드 인셋 및 화면 높이 축소가 원래 상태로 돌아가는 동작을 각각 확인했고 2개 검사가 통과했다. 배포 Chrome 검사에도 추가했다. 실제 iPhone Safari에서 사용자 데이터와 같은 조건으로 재검증하는 작업은 남아 있다.
- 공개 소스 `92e6fb3a`의 [전체 검사 및 GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50724741535)가 성공했다. 전체 Flutter·Chrome 여섯 묶음과 웹 빌드가 통과했고 공개 앱 번들이 로컬 빌드와 바이트 단위로 일치했다(SHA-256 `4b589fc00c428caa9327b610c6057d253c2678943bf926bbca7b04735a848f22`).


## 2026-12-21 · 창가 책의 입체 한 줄 책갈피

- 승인한 시안대로 책 표지 아래쪽에 종이 앞·뒷면과 두께, 얇게 접힌 천 리본을 실제 3D 기하로 만들었다. 개인 문장은 기존 글자 atlas에 표시한다. 책을 바꾸면 같은 개인 책갈피를 이어 보여 준다.
- 320×690·390×844에서 오늘의 책과 읽던 책 각각의 드러난 표지 및 책갈피 선택을 검증했다. 새 원문을 선택한 뒤 실제 3D 책갈피를 눌러 보관된 원문과 밑줄을 열고, 비우면 메시와 저장값이 없어지는 Flutter 검사도 통과했다. 읽기 동안 필사 요청은 0번이었다. 최종 Dart 포맷 및 정적 분석 통과.
- 첫 로컬 Chrome 390×844 빌드 `973ff3f24d0bc163`의 독립 프로필에서 한 줄 선택·저장·새로고침 후 책갈피 직접 클릭·밑줄·현재 원문 별도 열기와 필사 재입장을 확인했다. 쪽·책 ID, 본문과 커서 [18,18]을 대조했고 런타임 오류는 없었다. 이 화면에서 표지가 많이 가려져 최종 기하의 종이 각도와 깊이를 줄이고 책 제목을 위로 옮겼다. [첫 검수](../output/cafe-bookmark-model-20261221/local-390/browser-result.json)
- 두 번째 로컬 화면에서 책 제목이 드러나는 것을 확인했다. 천 텍스처가 기본 흰색으로 그려지던 리본은 적갈색 재질값을 적용하고 회귀 검사로 색을 확인했다. 정적 분석도 다시 통과했다.
- 작업 중 시작한 로컬 전체 검사는 뒤이어 받은 작품 변경으로 삽화 수 대조가 달라졌고, 재질 수정 전 시작한 전체 검사에서는 기존 컴파일과 새 색 검사 간 불일치가 한 건 발생했다. 최종 기하·색·읽기/비우기 회귀 검사를 개별 실행해 통과했고 최종 커밋의 깨끗한 전체 CI에서 다시 검증했다. 로컬 중복 전체 검사는 중단했다.
- [최종 Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/50712523239)의 Dart 포맷·Flutter 정적 분석·전체 Flutter 검사·Chrome 여섯 묶음·음성 DSP 검사·빌드·배포가 성공했다. 공개 커밋 `0354f6db`, 앱 스크립트 `0094ea59b1852e9c`의 SHA-256이 로컬 최종 빌드와 일치했다. [공개 번들](../output/cafe-bookmark-model-20261221/published-bundle.json)
- 공개 Chrome 320×690·390×844의 독립 프로필로 책장에서 입장, 한 줄 선택·저장, 새로고침과 재입장, 책 위 책갈피 직접 클릭, 정확한 밑줄과 원문 읽기, 같은 자리 복귀, 현재 원문 메뉴 및 드러난 책 표지 직접 클릭을 모두 확인했다. 두 폭에서 오늘의 책 〈행복한 왕자〉가 열렸으며 읽기만 한 경우 쪽은 0개, 실행 오류 0건이었다. [320px 결과](../output/cafe-bookmark-model-20261221/public-320/browser-result.json) · [390px 결과](../output/cafe-bookmark-model-20261221/public-390/browser-result.json) · [책갈피 화면](../output/cafe-bookmark-model-20261221/public-390/04-desk-after-reload.png) · [원문 화면](../output/cafe-bookmark-model-20261221/public-390/05-bookmarked-reading.png). iOS·Android 설치형 실기기 화면 검증은 남아 있다.


## 2026-12-21 · 《작은 아씨들》 16장 번역 교정

- 구텐베르크 37106의 16장과 한국어판 61개 본문 항목을 대조해 55개를 교정했다. 편지 일곱 통과 시 네 연 24행을 유지했다. 영어판 56개 항목의 영문자·숫자 순서가 구텐베르크 514와 일치했다. 다른 장과 영어판 파일을 보존했다. [원문 대조](catalog-translation-review.md#작은-아씨들-16장-편지)
- ImageGen으로 베스와 에이미가 편지와 팬지꽃을 나누는 장면을 그려 900×600 WebP로 저장했다. 네 모서리 알파가 0이고 두 판본의 베스 편지 바로 뒤에 삽화를 연결했다. 교정 본문에서 필사 구절 두 개를 골랐다. [자산 검증](../output/little-women-chapter-16-20261221/source-audit.json)
- 개정 전후 61개 항목의 시작 위치와 장 끝을 대조했다. [책갈피 위치](../output/little-women-chapter-16-20261221/bookmark-offsets.json)
- 변경 Dart 파일 5개의 포맷, Flutter 정적 분석과 전문·판본·필사 구절·삽화·책갈피·쇼츠 검사 53개가 통과했다. 로컬 전체 검사는 436개 통과 뒤 같은 소스의 배포 CI 전체 검사 성공을 확인해 중복 실행을 종료했다.
- 공개 빌드 `38fc6247`의 Flutter 검사 768개 통과 및 조건부 검사 7개 건너뜀, Chrome 검사 여섯 묶음, 음성 DSP 검사 6개, 웹 빌드 및 Pages 배포 성공. 공개 주소의 한국어판 `1609006623ae4ac2`, 영어판 `55a6449159b4eb9c`, 삽화 `d446c2b59a0aab3b`의 SHA-256이 검증값과 일치했다. 실제 공개 Chrome 390×844의 독립 프로필에서 합성 책갈피로 작품 16장의 19/25쪽을 열어 베스 편지의 마지막 문장·서명과 삽화를 같은 화면에서 확인했다. 공개 앱 스크립트 `5d7aba0ba5d3ecde`. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50711566380) · [공개 자산 대조](../output/little-women-chapter-16-20261221/public-release.json) · [실제 읽기 화면](../output/little-women-chapter-16-20261221/public-390-chapter/02-pansies.png). 설치형 iOS·Android 실기기 검수와 독립 번역 감수는 남아 있다.

## 2026-12-21 · 사진 원문의 쪽 번호 제외

- 사용자가 사진 원문 확인에 지면 하단의 12가 포함되는 화면을 보내 주었다. 전체 사진에서 본문 행의 높이·폭·위치와 가장자리의 고립된 숫자를 비교해 쪽 번호를 본문·사진 글줄 범위에서 제외한다. 본문 숫자, 단독 연도, 큰 장 번호, 짧은 사진 및 직접 선택한 영역은 보존한다. 원본 사진 bytes는 그대로 남긴다.
- Flutter 정적 분석 통과. 최신 소스의 직접 관련 회귀 5개(여백 숫자·본문 숫자, 짧은 사진·불확실한 장 번호, 원문 선택과 사진 줄바꿈·저장) 통과. 더 넓은 로컬 검사는 48개 통과·6개 건너뜀 이후 진행 지연으로 중단했고 CI에서 전체 검증을 이어 간다.
- 실제 인쇄 책 사진의 바닥에 있는 12가 기존 공개본에서는 사진 OCR 본문에 포함됐다. 같은 합성 책 사진으로 로컬 웹 빌드의 일반 OCR·전체 선택·필사를 실행해 마지막 숫자가 빠지고 동일 원본 사진 ID, 문장, 새로고침 후 쪽이 보존되는 것을 확인했다. 설치형 iOS·Android 실기기 OCR은 미검증이다. [이전 OCR](../output/prelaunch-review-20261221/photo-book-390/browser-result.json) · [로컬 OCR 및 저장](../output/photo-page-number-20261221/local-retry/browser-result.json) · [로컬 화면](../output/photo-page-number-20261221/local-retry/01-simple-photo-review.png)

- 공개 소스 `33a7060d`의 [CI 검사·Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50705698237)가 성공했다. 공개 Chrome 390×844 새 프로필에서 동일 합성 책 사진의 전체 OCR·원문 선택·필사·새로고침을 직접 확인했다. 쪽 번호 12가 제외되고 본문과 원본 사진 ID, 저장된 쪽을 다시 확인했다. 실행 예외는 없었다. [공개 화면](../output/photo-page-number-20261221/public/01-simple-photo-review.png) · [저장·재실행 결과](../output/photo-page-number-20261221/public/browser-result.json)


## 2026-12-21 · 시 원문의 어절 줄바꿈

- 실사용 검수의 〈봄비〉 어절 중간 분절을 작품 미리보기, 담은 원문 읽기와 필사 위치 선택에 적용하는 표시용 줄바꿈으로 개선했다. 기존 공백의 문자 위치를 유지하며 작가의 행·연, 접근성용 원문, 검색·필사 위치 및 저장한 문자열을 보존한다. 한 줄보다 긴 어절은 기존 자동 줄바꿈을 사용한다.
- 변경 Dart 포맷 및 정적 분석, 320px·1.65배 글씨의 실제 글꼴 위젯 검사 2개, 필사 위치 저장 실패 후 재시도 검사와 기존 원문 검사 4개 통과. 로컬 전체 Flutter 검사 756개 통과, 7개 조건부 건너뜀. 최초 Pages 실행 `50701084352`의 화면 문자열 비교 검사 4개는 표시용 공백을 원문으로 오인하여 실패했고 기존 원문 및 위치 보존 조건과 화면 표시 검사를 함께 만족하도록 수정했다. 같은 배포의 별도 카페 읽기 위치 실패는 후속 커밋 `690ad7a7`에서 수정됐다.
- 원격 구현 `d9f61b5f`와 동일 소스 트리의 검수 앱을 별도 iPhone 17 Pro iOS 26.2(402×874pt)에 설치했다. `large`, `accessibility-medium`에서 각각 앱을 재실행하여 〈봄비〉 미리보기와 담은 원문을 확인했다. ‘피아노를’의 어절이 유지됐고 현재 쪽, ‘하나님이’ 본문, 커서 [4,4] 및 원문 전체 문자열을 SQLite로 대조했다. 검수 전용 앱 제거와 시뮬레이터 Shutdown을 확인했다. 앱 개발 드라이버의 완성형 한글 입력을 사용했으며 iOS 한글 조합 및 Safari 실기기 재검수는 별도다. 글쓰기의 흐린 필사 안내에서는 큰 글씨의 음절 단위 분절이 남아 있어 편집기 입력·커서와 함께 별도 검수한다. [수정 전후 화면](../output/poetry-word-wrap-20261221/poetry-word-wrap-comparison.jpg) · [상세 근거](../output/poetry-word-wrap-20261221/README.md)
- 공개 빌드 `690ad7a7`의 Flutter 검사 763개 통과·7개 건너뜀, Chrome 검사 여섯 묶음, 음성 DSP 검사 및 Pages 배포를 확인했다. 실제 공개 Chrome 320×790에서 〈봄비〉 미리보기, 담은 원문, 같은 필사 쪽 복귀를 격리된 자료로 조작했다. ‘손은’, ‘소리만’이 한 어절로 표시되고 원래 시 문자열과 기존 쪽을 보존했다. 공개 스크립트 `78f0964adce85de5`. [Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/50703966428) · [공개 화면과 저장 대조](../output/poetry-word-wrap-20261221/public-after/result.json)

## 2026-12-21 · 정기 카페 점검 · 한 줄 책갈피와 원문 복귀

- 공개 소스 `117e8f27`, 앱 번들 `6e7442906dcd9106`의 새 Chrome 프로필 320×690에서 책장·카페 입장, 원문 읽기, 한 줄 선택·저장·재입장과 원문 밑줄을 확인했다. 읽는 동안 새 필사 쪽은 생기지 않았다.
- 최신 main `f78cdd64`에서 새 원문을 책상에 펼친 뒤 저장된 한 줄로 들어갈 메뉴가 없는 문제를 320×690 Flutter 검사로 재현했다. 책상 메뉴에 현재 원문 읽기와 남긴 한 줄의 원문 펼치기를 각각 연결하고, 새 원문·저장 범위·밑줄·읽기만 한 경우의 기록 생성 여부를 대조하는 회귀 검사를 통과했다.
- 공개 Chrome 320px와 390px에서 필사를 저장하고 문장 중간에 커서를 두었다. 키보드 내리기를 누르면 쓰기 도구가 열리는 상황을 발견했다. 누르는 도중 입력 초점이 사라지면 버튼의 동작이 바뀌는 것을 Flutter 마우스 이벤트로 재현해 두 버튼의 식별자를 분리했다. 빠른 Chrome 클릭에서는 제스처 위젯 식별자 외에 접근성 노드도 각각으로 분리해야 했으며, 390×844 로컬 Chrome에서 키보드를 내린 뒤 필사 쪽과 커서를 다시 확인했다.
- 별도 main 검사에서 기존 한 줄 재입장 검사 1개와 시 읽기·차·필기구·카페 물건 동작 검사 20개가 통과했다.
- 두 수정의 회귀 검사 2개, 변경 파일 포맷과 `d54fec20` 정적 분석을 통과했다. 보완 작업 중 실행한 로컬 전체 Flutter 검사 765개 통과·조건부 건너뜀 7개를 확인했다.
- 최종 카페 수정이 들어 있는 로컬 Chrome 빌드 `fd1d42808421cf9e`의 독립 프로필 320×690·390×844에서 실제 마우스 클릭으로 원문 열기·복귀, 키보드 내리기, 필사 저장·재입장·복귀를 확인했다. 320px에서는 새로 만든 '주간 카페 검수' 책과 저장한 한 줄을 열었다. 양쪽의 같은 문장과 쪽 ID, 중간 커서 [18,18]이 일치했고 320px의 책 ID도 보존됐다. [320px](../output/cafe-weekly-review-20261221/local-semantic-320-retry/browser-result.json) · [390px](../output/cafe-weekly-review-20261221/local-semantic-390/browser-result.json)
- [최종 Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/50706965174)에서 전체 Flutter 검사, Chrome 여섯 묶음, 웹 빌드 및 배포가 성공했다. 공개 커밋 `d54fec20`과 앱 스크립트 `83965b4aa2873ef0`의 SHA-256을 확인했다.
- 같은 [공개 웹](https://namsoon00.github.io/writing-human/)에서 320×690과 390×844 각각 실제 마우스 클릭으로 원문 읽기·복귀, 필사 저장, 키보드 내리기, 책상 복귀, 새로고침·재입장과 같은 쪽 열기를 다시 확인했다. 320px에서는 남겨 둔 한 줄과 현재 원문을 각각 열고 새 책 ID까지 확인했다. 두 폭의 저장·복귀 본문, 쪽 ID, 자리와 커서 [18,18]가 일치하고 실행 오류가 없었다. [공개 320px](../output/cafe-weekly-review-20261221/public-fixed-320/browser-result.json) · [공개 390px](../output/cafe-weekly-review-20261221/public-fixed-390/browser-result.json) · [공개 번들](../output/cafe-weekly-review-20261221/published-bundle.json). 검수 당시 연결된 iOS·Android 기기나 실행 중인 시뮬레이터는 없었고, 실제 한글 조합과 모바일 성능 검수는 남아 있다.

## 2026-12-21 · 작품 삽화와 책장 배치

- 작품 둘러보기의 한국 작품 96편(대표 29편·추가 시 67편)과 세계 작품 39편을 대조했다. 그림이 없던 〈돌담에 속삭이는 햇발〉·〈유언〉·〈인형의 가〉·〈향수〉·〈가는 길〉의 새 수채 삽화 5장을 WebP로 등록했다. 각 파일의 네 모서리가 투명하며 작품 표지·전문·원문 담기에 연결된다. [삽화 대조](../output/illustration-shelf-20261221/new-poems.jpg)
- 세계 작품의 읽을 수 있는 판본을 불러와 그림이 없던 19개 한국어·원어 판본에 기존 작품 그림을 해당 본문 문단 뒤에 연결했다. 어린 왕자와 공개 웹 데미안의 외부 판본 안내는 기존 방식으로 열었다. [기존 삽화 대조](../output/illustration-shelf-20261221/existing-scene-art.jpg)
- 쓰는 책을 열기 전 자동 배치를 보존하고 기존 저장 위치와 독립적으로 읽던 쪽을 변경하도록 구현했다. Android 플랫폼 위젯에서 폭 390의 책장, 책 두 권 선택 전후의 선반·표지 좌표와 저장 데이터 재해석을 비교하는 검사를 추가했다. 실제 Android 기기가 연결되지 않아 설치형 검수는 남아 있다.
- 변경 Dart 파일의 포맷, Flutter 정적 분석과 책장·작품 삽화·시 확장·추천·디스크 저장 검사 62개를 통과했다.

- 전체 검사에서 카페 원문 복원에 사용한 화면 좌표가 접근 확대 애니메이션에 영향을 받는 오류(700px에서 637.14px로 복원)를 재현했다. 스크롤 뷰포트의 좌표로 계산을 바꾼 뒤 같은 원문 복원 검사 1개가 통과했다. 첫 로컬 전체 검사는 실패를 확인한 뒤 중단했고, 최종 코드는 로컬 472개 통과 뒤 동일 소스 CI 전체 검사 완료로 중복 실행을 취소했다. 최종 포맷·정적 분석 통과.
- [Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/50703966428)에서 `690ad7a7`의 Flutter 테스트 763개 통과·7개 조건부 제외, Chrome 검사 여섯 묶음, 음성 DSP 검사, 웹 빌드와 배포가 모두 성공했다. 공개 번들 `78f0964adce85de5`와 새 삽화 5개 파일의 SHA-256을 대조했다. [공개 자산](../output/illustration-shelf-20261221/public-assets.json)
- 공개 Chrome 390×844의 독립 프로필에 합성 책 7권을 넣었다. 기존 공개판에서는 책을 열고 돌아오면 첫 선반의 표지가 바뀌고 이웃 책이 이동했다. 수정판에서는 두 권을 차례로 읽고 돌아와 선반·순서·모양의 저장값과 같은 위치를 대조했고 원래 기록의 본문도 유지됐다. [수정 전](../output/illustration-shelf-20261221/baseline/shelf.json) · [수정 후](../output/illustration-shelf-20261221/public-retry/shelf.json) · [전문 내 새 삽화](../output/illustration-shelf-20261221/public-poem/03-reader.png)
- Android 플랫폼 위젯 검사를 통과했으며 32비트 x86 API 29 에뮬레이터도 기동해 CPU 지원 범위를 확인했다. 현재 Flutter APK의 지원 아키텍처(ARM/ARM64/x86-64)와 맞지 않아 설치 및 화면 검사는 실행하지 못했다. 실제 Android 기기 연결은 확인되지 않았다.


## 2026-12-21 · 《작은 아씨들》 15장 번역 교정

- 구텐베르크 37106의 15장과 한국어판 81개 본문 항목을 대조해 76개를 교정했다. 전보 네 항목과 기존 항목 순서를 유지했다. 영어판 78문단은 구텐베르크 514의 영문자·숫자 순서와 일치했다. 다른 장과 영어판 파일을 보존했다. [원문 대조](catalog-translation-review.md#작은-아씨들-15장-전보)
- ImageGen으로 머리카락을 자른 조와 가족을 그려 900×600 WebP로 저장했다. 네 모서리 알파가 0이고 두 판본의 동일한 대목 뒤에 삽화를 연결했다. 교정 본문에서 필사 구절 두 개를 골랐다. [자산 검증](../output/little-women-chapter-15-20261221/source-audit.json)
- 개정 전후 81개 항목의 시작 위치와 장 끝을 대조했다. [책갈피 위치](../output/little-women-chapter-15-20261221/bookmark-offsets.json)
- 변경 Dart 파일 5개의 포맷, 최신 main 합류 뒤 Flutter 정적 분석과 전문·판본·필사 구절·삽화·책갈피·쇼츠 검사 51개가 통과했다. 이후 별도 달력 변경이 main에 합쳐져 로컬 전체 검사를 13개 통과 후 취소하고 다시 시작했다. 로컬 전체 검사 재실행에서는 119개 통과와 카페 원문 복귀 위치 검사 1개 실패를 확인하고 중복 실행을 종료했다. 화면 확대 전환 시 읽던 줄의 좌표를 뷰포트 기준으로 환산하는 교정으로 재검사 1개가 통과했다. 같은 교정이 `690ad7a7`에 반영됐고 그 코드에서 Flutter 정적 분석과 관련 검사 54개를 다시 통과했다.
- 공개 빌드 `690ad7a7`의 Flutter 검사 763개 통과·조건부 검사 7개 건너뜀, Chrome 검사 여섯 묶음, 음성 DSP 검사 6개, 웹 빌드와 Pages 배포 성공. 공개 주소의 한국어판 `5fae26de8328cfaf`, 영어판 `55a6449159b4eb9c`, 삽화 `196be5a19f4f82a1`의 SHA-256이 검증값과 일치했다. 실제 공개 Chrome 390×844의 독립 프로필에서 합성 책갈피로 작품 15장의 17/27쪽을 열어 조의 대사와 가족 삽화를 같은 화면에서 확인했다. 공개 앱 스크립트 `78f0964adce85de5`. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50703966428) · [공개 자산 대조](../output/little-women-chapter-15-20261221/public-release.json) · [실제 읽기 화면](../output/little-women-chapter-15-20261221/public-390-chapter/02-jo-hair.png). 설치형 iOS·Android 실기기 검수와 독립 감수는 남아 있다.

## 2026-12-21 · 달력 좌우 넘김과 연결 일정 관리

- 사용자가 세로 넘김과 스크롤이 겹친다고 확인한 뒤 월 넘김을 좌우 종이 움직임으로 바꿨다. 390×844와 320×690·160% 글씨에서 달력 위 세로 드래그가 목록을 스크롤하고 월은 유지하는지, 좌우 드래그가 월을 바꾸는지 확인했다. 드래그 도중 취소, 새해 경계, 월 이동 버튼, 동작 줄이기와 기록 열기도 검사했다.
- 입력을 마친 뒤 일정 확인을 열어도 저장 전에는 일정이 없는지 확인했다. 같은 노트의 문장에서 날짜·시간이 바뀌었을 때 담은 일정을 직접 수정하고 같은 후보가 중복으로 제안되지 않는지, 저장한 일정만 삭제해도 원래 글이 유지되고 같은 후보가 돌아오지 않는지 확인했다. 새 후보가 없는 쪽에서 ‘담은 일정’으로 기존 일정을 다시 여는 동작도 검사했다. 원래 쪽 휴지통 이동, 복원, 영구 삭제에 따라 연결 일정의 표시·제거를 확인했다.
- Dart 포맷·Flutter 정적 분석 및 달력·데이터 저장·동기화 검사 53개가 모두 통과했다. 실제 iOS·Android 기기의 터치 감도는 미검증이다.
- 공개 소스 `690ad7a7`의 [전체 검사 및 GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50703966428)가 성공했다. 최초 배포 검사의 카페 읽던 위치 복원 실패는 해당 수정 커밋으로 해결되었고, 후속 전체 Flutter·Chrome·음성 검사와 웹 배포가 통과했다. 공개 앱 번들의 실제 응답과 로컬 빌드가 일치했다(SHA-256 `78f0964adce85de522c331dca0746c69ed2152e673f9fc2a31d5406e110c387e`).

## 2026-12-21 · 《작은 아씨들》 14장 번역 교정

- 구텐베르크 37106의 14장 127문단을 한국어판과 대조해 115문단을 교정했다. 앱 영어판 124문단은 구텐베르크 514와 영문자·숫자 순서가 일치했다. 다른 장과 영어판 파일을 보존했다. [원문 대조](catalog-translation-review.md#작은-아씨들-14장-비밀)
- ImageGen으로 다락방에서 원고를 바라보는 조를 그려 900×600 WebP로 저장했다. 네 모서리 알파가 0이고 두 판본의 동일한 대목 뒤에 삽화를 연결했다. 교정 본문에서 필사 구절 두 개를 골랐다. [자산 검증](../output/little-women-chapter-14-20261221/source-audit.json)
- 개정 전후 127문단 시작 위치와 장 끝을 대조했다. [책갈피 위치](../output/little-women-chapter-14-20261221/bookmark-offsets.json)
- 변경 Dart 파일 5개의 포맷, Flutter 정적 분석과 전문·판본·필사 구절·삽화·책갈피·쇼츠 검사 51개가 통과했다. 로컬 전체 검사는 244개 통과 뒤 같은 소스의 CI 전체 검사가 통과하여 중복 실행을 취소했다.
- 공개 빌드 `117e8f27`의 Flutter 검사 754개 통과·조건부 검사 7개 건너뜀, Chrome 검사 여섯 묶음, 음성 DSP 검사 6개, 웹 빌드와 Pages 배포 성공. 공개 주소의 한국어판 `b4b9e5971e42d6db1`, 영어판 `55a6449159b4eb9c`, 삽화 `2e7c616fc4a769b9`의 SHA-256이 검증값과 일치했다. 실제 공개 Chrome 390×844의 독립 프로필에서 합성 책갈피로 작품 14장의 2/30쪽을 열어 다락방 본문과 원고 삽화를 같은 화면에서 확인했다. 공개 앱 스크립트 `6e7442906dcd9106`. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50700450115) · [공개 자산 대조](../output/little-women-chapter-14-20261221/public-release.json) · [실제 읽기 화면](../output/little-women-chapter-14-20261221/public-390-chapter/02-manuscript.png). 설치형 iOS·Android 실기기 검수와 독립 감수는 남아 있다.

## 2026-12-21 · 창가 책상의 차·필기구·독서 경험

- 기존 Meshy v3 찻잎 접시와 다관·뚜껑·물주전자·잔, 여섯 필기구와 노트 표지·종이 모델을 사용했다. 찻잎 접시와 다관이 동시에 움직인 뒤 같은 위치에 돌아오는지, 잔의 수평 액면과 받침, 펜이 통을 비켜 올라온 뒤 원래 위치에 돌아오는지 검사했다. 직접 물주전자 누르기, 차 상태와 잔량 저장, 펜 시필 전후 기록 보존, 선택한 펜 적용과 원문·필사 복귀를 테스트했다. 로컬 관련 검사 55개와 최종 읽던 위치·찻잔·펜 기하 검사 3개가 통과했다. Dart 포맷·정적 분석 및 WebGL 스크립트 구문도 확인했다.
- [최종 공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/50704157021) 소스 `f78cdd64`, 번들 `e0223aa3eb412c3a`에서 Flutter 763개·Chrome 264개·음성 6개가 통과했다(조건부 Flutter 7개와 Chrome 1개 건너뜀). 공개 번들의 SHA-256은 `e0223aa3eb412c3a45f226b5d1d47500fa621ae0fe7fb632d6eca0ec866e0a6a`였다. 앞선 공개 소스 `690ad7a7`의 브라우저에서 호지차 6모금 우리기, 3모금 따르기, 한 모금 마시기, 다관을 비우고 세작으로 바꾸어도 잔의 호지차 2모금이 유지되는 과정을 확인했다. [차 따르는 화면](../output/cafe-ritual-detail-20261221/public-base-390/07-pour-tea.png), [차 상태](../output/cafe-ritual-detail-20261221/public-base-390/browser-result.json).
- 최종 공개 Chrome의 독립 프로필 390×844에서 호지차 접시의 움직임과 이름, 실제 연필 모델을 꺼내 시험지에 선을 그리고 선택, 《행복한 왕자》 읽기, 책상으로 돌아와 필사 노트에 글을 쓰고 다시 열 때 같은 쪽과 연필 잉크가 보존됨을 확인했다. 실행 중 예외는 없었다. [찻잎 담기](../output/cafe-ritual-detail-20261221/public-final-390/04-add-leaves.png) · [연필 시필](../output/cafe-ritual-detail-20261221/public-final-390/10-pencil-trial.png) · [책 읽기](../output/cafe-ritual-detail-20261221/public-final-390/11-open-book.png) · [필사와 저장](../output/cafe-ritual-detail-20261221/public-final-390/14-written-notebook.png) · [브라우저 기록](../output/cafe-ritual-detail-20261221/public-final-390/browser-result.json). 설치형 iOS·Android 실기기와 실제 키보드·프레임 시간은 미검수다.

## 2026-12-20 · 벽걸이 달력과 월 넘김

- 승인받은 벽걸이 달력 시안에 맞춰 얇은 적갈색 제본, 보통 굵기의 큰 월·날짜 숫자와 청회색 토요일, 옅은 격자를 적용했다. 390×844 Flutter의 실제 번들 글꼴로 기본 화면, 대각선 곡면이 생긴 종이, 다음 달 화면을 캡처해 대조했다. [달력](../output/wall-calendar-20261220/calendar.png) · [넘기는 중](../output/wall-calendar-20261220/turn.png) · [다음 달](../output/wall-calendar-20261220/new-month.png).
- Dart 포맷·Flutter 정적 분석, 달력 회귀 검사 6개와 캡처 검사 1개가 통과했다. 위로 넘기기, 아래로 되돌리기, 드래그 취소 시 기존 날짜 유지, 날짜 선택, 새해 경계 및 31일 표시, 월 버튼, 노트 열기와 저장 보존을 확인했다. 320×690·160% 글씨에서 달력 스크롤과 하단 넘김 영역을 확인했고 동작 줄이기를 사용하면 월이 즉시 바뀐다.
- 실제 iPhone·Android의 제스처 감도는 이번 Flutter 검사에서 확인하지 않았다.
- 공개 소스 `1976b1de`의 [전체 검사 및 GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50634219450)가 성공했다. Flutter 전체 검사, Chrome 여섯 묶음, 음성 검사, 웹 빌드와 배포가 통과했다. 공개 주소에서 내려받은 실제 앱 번들이 로컬 빌드와 바이트 단위로 일치했다(SHA-256 `1d59feb4bfecf140dfd679f4729f7c2f15e61e39e9026cb70780b20f9ef43762`).

## 2026-12-20 · 사진 원문 가져오기 단순화

- 로컬 전체 Flutter 검사 752건 통과·7건 건너뜀(기존 1건, 중단 기능 6건)을 확인했다. 중단 기능은 별도 플래그에서 모두 통과했다. GitHub 통합 커밋 `49ee8d7a`에서도 Flutter 752건 통과·7건 건너뜀, Chrome 여섯 작업, 내레이션 6건 및 Pages 배포 성공을 확인했다. [전체 검사](../output/simple-photo-20261220/full-test.log) · [배포](https://github.com/namsoon00/writing-human/actions/runs/50632989881)
- 로컬 웹 통합 빌드에서 실제 OCR로 시험 문제집 사진을 읽어 일반 구절 고르기와 사진 편집 더 보기에서 중단 기능이 보이지 않는 것을 확인했다. 전체 글과 원본 사진 ID, 필사 쪽을 저장하고 재실행 뒤 복원했다. [로컬 검증](../output/simple-photo-20261220/local/browser-result.json)
- 공개 배포 커밋 `49ee8d7a` 및 실제 응답 부트스트랩 `5460bb5f24946aea`, 본문 번들 `ca32e194ecedf974`의 SHA-256을 대조했다.
- 실제 공개 Chrome 390×844에서 동일한 시험 사진을 실제 OCR로 읽고, 기본 원문 확인과 사진 편집 더 보기에서 중단 기능이 없음을 검사했다. 전체 선택·필사하기 후 재실행에서 저장 글과 사진 ID를 복원하고, 새 페이지에 문항 정보나 개인 노트 사진이 추가되지 않았으며 런타임 오류가 없음을 확인했다. [공개 검증](../output/simple-photo-20261220/public/browser-result.json) · [공개 화면](../output/simple-photo-20261220/public/01-simple-photo-review.png)

- 사용자가 문제집과 손글씨 기능을 당분간 내려두기로 했다. 일반 배포에서 사진의 종류 분석 실행과 문제·풀이/손글씨 필터, ‘내 노트에 담기’ 진입을 중단했다. 기존 원문·문항별 정보·개인 노트의 사진은 저장 구조와 읽기 경로를 유지한다.
- `flutter analyze --no-pub`와 기본 가져오기 검사 3건을 통과했다. 합성 사진의 인쇄·손글씨 혼합 및 문제집 글줄이 일반 구절 고르기 화면으로 열리고 종류 선택·개인 노트 진입이 보이지 않으며, 전체 글과 원본 사진 바이트를 저장하는 것을 확인했다. [기본 검사](../output/simple-photo-20261220/default-test.log)
- 개발 플래그 `WRITING_HUMAN_ADVANCED_PHOTO_IMPORT=true`로 이전 흐름의 검사를 별도로 실행하여 개인 노트 및 사진 조각, 종류 선택, 문항별 원문 저장·복원 검사 6건을 통과했다. 일반 배포에서 해당 기능은 기본 꺼짐 상태이며, 실기기 검수는 이번 작업에서 하지 않았다. [보존 검사](../output/simple-photo-20261220/retained-test.log)

## 2026-12-20 · 《작은 아씨들》 13장 번역 교정

- 구텐베르크 37106의 13장을 한국어판 93문단과 대조해 90문단을 교정했다. 앱 영어판 93문단은 구텐베르크 514와 영문자·숫자 순서가 일치했다. 다른 장과 영어판 파일을 보존했다. [원문 대조](catalog-translation-review.md#작은-아씨들-13장-공중누각)
- ImageGen으로 숲속의 네 자매와 로리를 그려 900×600 WebP로 저장했다. 네 모서리 알파가 0이고 두 판본의 동일한 대목 뒤에 삽화를 연결했다. 교정 본문에서 필사 구절 두 개를 골랐다. [자산 검증](../output/little-women-chapter-13-20261220/source-audit.json)
- 개정 전후 93문단 시작 위치와 장 끝을 대조했다. [책갈피 위치](../output/little-women-chapter-13-20261220/bookmark-offsets.json)
- 변경 Dart 파일 5개의 포맷, 전체 Flutter 정적 분석과 전문·판본·필사 구절·삽화·책갈피·쇼츠 검사 51개가 통과했다. 로컬 전체 검사는 684개 통과 이후 같은 소스의 배포 CI 전체 검사가 통과해 중복 실행을 취소했다.
- 공개 빌드 `52629288`의 Flutter 검사 756개 통과 및 조건부 검사 1개 건너뜀, Chrome 검사 여섯 묶음, 음성 DSP 검사 6개, 웹 빌드 및 Pages 배포 성공. 공개 주소의 한국어판 `505a479849c14355`, 영어판 `55a6449159b4eb9c`, 삽화 `c8c0e4743a25516d`의 SHA-256이 검증값과 일치했다. 실제 공개 Chrome 390×844의 독립 프로필에서 합성 책갈피로 13장의 5/29쪽을 열고 숲속 이야기 본문과 삽화를 같은 화면에서 확인했다. 공개 앱 스크립트 `369622bfa7c7c2d0`. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50632804472) · [공개 자산 대조](../output/little-women-chapter-13-20261220/public-release.json) · [실제 읽기 화면](../output/little-women-chapter-13-20261220/public-390-chapter/02-busy-bees.png). 설치형 iOS·Android 실기기 검수와 독립 번역 감수는 남아 있다.

## 2026-12-20 · 카페 노트 조작 정리

- 카페 노트에 글이 저장돼 있어도 첫 문장 재생 아이콘이 보이지 않게 했다. 쓰기 도구는 하단 기존 위치에서 열고 같은 쪽에 돌아온다. 좁은 폭과 큰 시스템 글씨에서 제목·음악·책 고르기 조작을 확인했다. 쓰기 도구를 직접 열고 닫은 뒤 내 책에 담아 일반 책장에서 같은 기록과 원문으로 복귀하는 검사도 통과했다. 쓰기 도구는 카페의 별도 화면으로 열어 책장의 복귀 경로를 유지했다. [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/50632989881)의 소스 `49ee8d7a`와 번들 `ca32e194ecedf974`에서 Flutter 752개와 Chrome 263개, 음성 검사 6개 통과를 확인했다. Flutter 7개와 Chrome 1개는 건너뛰었다. 공개 Chrome 390×844에서 글을 저장하고 재생 아이콘이 보이지 않는 상태로 쓰기 도구를 직접 열어 같은 글에 복귀했으며 책상으로 돌아갔다가 같은 쪽을 다시 열었다. 실행 중 예외는 없었다. [필사 화면](../output/cafe-quiet-controls-20261220/public-390/04-written-notebook.png) · [쓰기 도구](../output/cafe-quiet-controls-20261220/public-390/04a-writing-tools.png) · [검수 기록](../output/cafe-quiet-controls-20261220/public-390/browser-result.json). iOS·Android 설치 앱 실기기는 미검수다.

## 2026-12-20 · 《작은 아씨들》 12장 번역 교정

- 구텐베르크 37106의 12장을 한국어판 195개 항목과 처음부터 끝까지 대조해 178개를 교정했다. 앱 영어판 185문단은 구텐베르크 514와 영문자·숫자 순서가 일치했다. 편지·서명·세레나데의 항목 및 행, 다른 장과 영어판 파일을 유지했다. [원문 대조](catalog-translation-review.md#작은-아씨들-12장-캠프-로런스)
- ImageGen으로 조와 로리, 롱메도 소풍터를 그려 900×600 WebP로 저장했다. 네 모서리 알파가 0이고 두 판본의 같은 캠프 소개 뒤에 삽화를 연결했다. 두 필사 구절을 교정한 장에서 골랐다. [자산 검증](../output/little-women-chapter-12-20261220/source-audit.json)
- 개정 전 한국어판 195개 항목의 시작 위치와 장 끝이 개정판의 같은 위치로 매핑됨을 확인했다. [책갈피 위치 검증](../output/little-women-chapter-12-20261220/bookmark-offsets.json)
- 변경 Dart 파일 5개의 포맷, 전체 Flutter 정적 분석과 전문·판본·필사 구절·삽화·책갈피 검사 49개가 통과했다. 로컬 전체 검사는 137개 통과 후 동일 소스의 CI 전체 검사 성공을 확인해 중복 실행을 취소했다. 취소 과정에서 테스트 채널 종료 오류가 기록됐다.
- 최종 공개 빌드 `c83b3be5`의 Flutter 검사 756개 통과 및 조건부 검사 1개 건너뜀, Chrome 검사 여섯 묶음, 음성 DSP 검사, 웹 빌드 및 Pages 배포 성공. 공개 주소에서 한국어판 `6bdbaa40f246cf43`, 영어판 `55a6449159b4eb9c`, 삽화 `954d972531b10648`의 SHA-256이 검증값과 일치했다. 실제 공개 Chrome 390×844의 독립 프로필에서 합성 책갈피로 작품 12장의 17/59쪽을 열어 캠프 안내 본문과 삽화를 같은 화면에서 확인했다. 공개 앱 스크립트 `be00d77c2f46f759`. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50622713532) · [공개 자산 대조](../output/little-women-chapter-12-20261220/public-release.json) · [실제 읽기 화면](../output/little-women-chapter-12-20261220/public-390-chapter/02-camp.png). 설치형 iOS·Android 실기기 검수와 독립 번역 감수는 남아 있다.


## 2026-12-20 · 카페 노트의 실물 근접 보기

- 책상과 같은 Meshy 표지·종이·책갈피를 투영하고 노트 한 면을 화면 전체에 펼친다. 새 시점에서 페이지와 필기구 메시의 구조를 실제 Flutter 합성 이미지로 확인했다. [푸른 리넨 노트](../output/cafe-immersive-notebook-20261220/model-2-0-false.png), [연필](../output/cafe-immersive-notebook-20261220/pen-pencil.png), [볼펜](../output/cafe-immersive-notebook-20261220/pen-ballpoint.png). 실제 판매 제품의 촬영 사진이나 제조 규격과의 대조는 아직 하지 않았다.
- 연필 잉크를 별도 저장하고 여섯 펜의 렌더링이 다르며 각각 접촉 지점이 보이는지 검사했다. 선택한 내지와 표지, 키보드가 열린 상태의 글씨 크기·줄 높이, 한글 조합 및 같은 쪽 복귀, 빈 쪽과 기존 글 넘김, SQLite 기록 보존, 실패 뒤 재시도 검사를 실행했다. 변경 코드 Dart 포맷 및 분석, 카페·노트·필기구 관련 검사 39개가 통과했다. 원문을 페이지 아래쪽으로 배치한 뒤 빈 쪽 넘김, 원문 복귀, 키보드와 차·펜 선택을 포함한 검사 4개도 다시 통과했다. 원문을 위에 붙이던 이전 검사의 기준을 넓은 쓰기 면적과 원문의 화면 내 노출을 함께 검사하도록 변경하고 Flutter·Chrome에서 통과했다.
- [공개 웹 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/50616142514)에서 전체 Flutter 756개 통과·1개 건너뜀, Chrome 263개 통과·1개 건너뜀, 웹 음성 6개 통과를 확인했다. 공개 소스 `d72ce676`과 번들 `5f004ce89a7d1c9b`를 확인하고, 로컬 빌드와 공개 번들의 SHA-256이 일치했다. 새 Chrome 프로필의 390×844 공개 화면에서 펜통의 연필을 고르고 한글 글을 쓴 뒤 잉크와 같은 쪽의 저장, 책상으로 복귀하고 다시 쓰기를 확인했다. 짧은 화면은 키보드 높이에 맞춰 뷰포트만 줄여 확인했다. 실행 중 예외는 없었다. [공개 필사 화면](../output/cafe-immersive-notebook-20261220/public-390/04-written-notebook.png), [입력·복귀 기록](../output/cafe-immersive-notebook-20261220/public-390/browser-result.json). 설치 앱의 iOS·Android 실기기와 실제 키보드 사용은 미검수다.

## 2026-12-20 · 《작은 아씨들》 11장 번역 교정

- 구텐베르크 37106의 11장을 한국어판의 82개 항목과 처음부터 끝까지 대조해 81개를 교정했다. 앱 영어판은 구텐베르크 514의 83문단과 영문자·숫자 순서가 일치했다. 기존 문단 순서, 핍의 묘비명 4행, 다른 장과 영어판 파일을 유지했다. [원문 대조](catalog-translation-review.md#작은-아씨들-11장-실험)
- ImageGen으로 어머니와 네 자매가 툇마루에 모인 장면을 생성하고 900×600 WebP로 저장했다. 네 모서리 알파가 0이고 양쪽 판본의 같은 장면 뒤에 삽화를 연결했다. 두 필사 구절은 교정한 장에서 골랐다. [자산 검증](../output/little-women-chapter-11-20261220/source-audit.json)
- 변경 전 한국어판 82개 항목의 시작 위치와 장 끝을 개정 후 같은 항목 위치로 매핑되는 것과 대조했다. [책갈피 위치 검증](../output/little-women-chapter-11-20261220/bookmark-offsets.json)
- 변경 Dart 파일 5개의 포맷, 전체 Flutter 정적 분석과 전문·판본·필사 구절·삽화·책갈피 검사 49개가 통과했다. 로컬 전체 Flutter 검사 755개 통과, 기존 조건부 검사 1개 건너뜀.
- 최종 공개 빌드 `bfdb5906`의 Flutter 검사 755개 통과·조건부 검사 1개 건너뜀, Chrome 검사 여섯 묶음과 음성 DSP 검사, 웹 빌드 및 Pages 배포 성공. 공개 주소에서 한국어판 `a3b69d1250548aeaf`, 영어판 `55a6449159b4eb9c`, 삽화 `cd9ca7d3008133e7`의 SHA-256이 검증값과 일치했다. 실제 공개 Chrome 390×844의 독립 프로필에서 합성 책갈피로 작품 11장 27/31쪽을 열어 어머니와 자매들의 대목과 삽화를 함께 보이는 화면으로 확인했다. 공개 앱 스크립트 `1f2721ccb2b2d999`. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50614754512) · [공개 자산 대조](../output/little-women-chapter-11-20261220/public-release.json) · [실제 읽기 화면](../output/little-women-chapter-11-20261220/public-390-chapter/02-porch.png). 설치형 iOS·Android 실기기 실행과 독립 번역 감수는 이번 검증 범위에 포함되지 않았다.


## 2026-12-20 · 문제집 사진의 문항별 문제·공식 해설·내 풀이

- 최종 소스 `aceb4a8d`의 로컬 전체 Flutter 검사는 755건 통과·1건 건너뜀을 확인했다. [최종 전체 검사](../output/exercise-photo-parts-20261220/final-all-test.log) · [SQLite·이전 스키마 재검수](../output/exercise-photo-parts-20261220/sqlite.log). GitHub에서도 Flutter 755건 통과·1건 건너뜀, 내레이션 6건 및 독립 Chrome 6개 작업 통과, Pages 배포 성공을 확인했다. 공개 커밋과 `flutter_bootstrap.js` 버전 `6200cbedda8f4256`, 본문 번들 `bd1bf1b8657baf58`의 SHA-256을 대조했다. [배포](https://github.com/namsoon00/writing-human/actions/runs/50613110052)
- 공개 Chrome 390×844에서 실제 Tesseract로 같은 시험 문제집 이미지를 읽었다. 두 문항의 일곱 줄에 대한 분류, 필사 저장, 원본 사진 ID와 문항별 범위의 재실행 복원, 저장 원문의 문항별 보기를 검사했다. 실제 OCR 글자의 일부 오류는 위와 같고 런타임 오류는 없었다. 먼저 저장이 확인된 실행의 재실행에서 접근성 화면 로딩이 지연되어 다시 실행했고, 브라우저 기본 캐시를 사용한 마지막 실행은 저장 데이터와 화면 모두 일치했다. [공개 결과](../output/exercise-photo-parts-20261220/public-verified/browser-result.json) · [문항별 읽기](../output/exercise-photo-parts-20261220/public-verified/07-open-original.png)

- 로컬 Chrome에서 실제 Tesseract로 인쇄체와 파란 손글씨체가 들어간 시험 이미지를 읽으니 빠른 인식 자체는 일곱 줄을 반환했지만 넓은 여백 때문에 두 문항의 첫 줄만 연결되었다. 같은 단의 인접 글줄 간격을 기준으로 연결을 유지하고 손글씨가 아래로 이어지는 경우를 보강했다. 정적 분석과 회귀 검사 3건이 통과했고 동일한 시험 이미지의 실제 OCR을 다시 실행해 첫 문항 (문제 2줄·내 풀이 1줄·공식 해설 2줄), 두 번째 문항 (문제만 2줄)의 저장, 새 쪽 원문 사본 및 재실행 후 문항별 읽기를 확인했다. OCR에는 `x`와 `×`, `뺍니다`와 `삐다` 같은 오인식이 남았다. [보강 전](../output/exercise-photo-parts-20261220/local-real-ocr/browser-result.json) · [보강 후](../output/exercise-photo-parts-20261220/local-real-ocr-final/browser-result.json)

- 합성 사진의 알려진 OCR 좌표와 글줄 색·명암을 사용했다. 첫 문항의 문제·손글씨 풀이·인쇄 해설을 연결하고 다음 문항은 문제만 저장했다. 해설이 없는 문제, 분리된 번호의 해설, 종류 및 문항 선택, 수정, 원본 사진과 선택한 글의 저장을 검사했다.
- 사진 원문과 필사 원문 사본의 문항별 범위를 대조하고 JSON 및 문항별 보기·전체 글의 전환을 확인했다. 현재 필사 위치가 있는 읽기에서도 문항별 보기로 전환할 수 있다. `flutter analyze --no-pub`는 문제가 없고 최신 통합 소스의 원문·저장·읽기·마이그레이션 검사 146건을 통과했다. [통합 검사](../output/exercise-photo-parts-20261220/integrated-test.log)
- 최초 전체 실행 중 추가한 읽기 전환 검사가 이전 컴파일 결과와 함께 실행되어 실패했고, 원래 기준의 역사적 SQLite 시험 두 건도 실패했다(750건 통과, 1건 건너뜀). 읽기 전환 검사는 최신 소스에서 다시 통과했으며, SQLite 시험은 원격의 역사 스키마 생성 수정 `73118ea4`를 통합한 뒤 통과했다. 실제 종이 문제집의 손글씨 인식률과 iOS·Android 실기기 조작, 손글씨가 인쇄 글과 겹친 경우는 직접 검증하지 않았다.

## 2026-12-20 · 종이 노트의 글과 사진 조각 가져오기

- Dart 포맷 및 정적 분석이 통과했다. 원문 담기·쪽 이동·책장·SQLite·동기화 관련 검사 183개와 서버 검사 18개가 통과했다. 노트 가져오기 취소 보호를 보강한 뒤 신규 집중 검사 4개도 다시 통과했다.
- 혼합 사진에서 골라 온 손글씨와 직접 지정한 사진 조각을 새 쪽에 함께 저장했다. 원문 목록에 추가하지 않고 기존 본문을 보존하는지 확인했다. 사진 조각 선택 뒤 뒤로가기 취소, 저장 실패 뒤 재시도, 원본 사진 열기와 복귀, 사진 바이트가 포함된 백업 및 PDF 생성도 검사했다.
- 읽힌 글이 없는 그림 사진을 사진 기록으로 저장하고, 공유 받은 사진을 개인 노트로 한 번만 가져오는 동작을 확인했다. SQLite를 다시 열고 본문 편집·다른 책으로 이동·백업·동기화 병합 뒤에 사진과 조각 좌표가 유지되는지 검사했다.
- 문자 인식 엔진의 한국어 손글씨 정확도와 실제 iPhone·Android의 사진 가져오기 및 화면 동작은 이번 작업에서 직접 검증하지 않았다. 원문 확인에서 받은 결과와 시험용 이미지로 동선을 검증했다.
- 최신 전체 배포 검사에서 v18·v13 재현 테스트가 새 `notebook_photo` 컬럼을 남긴 채 버전 번호만 되돌리는 문제를 발견했다. 실제 당시 스키마를 재현하도록 컬럼을 제거했고, 두 시나리오 및 읽기 상세를 포함한 검사 15개가 통과했다.
- 공개 소스 `a4632809`의 [전체 검사 및 GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50611159925)가 성공했다. Flutter 전체 검사, Chrome 여섯 묶음, 음성 검사와 웹 빌드가 통과했다. 공개 주소의 HTML과 부트스트랩이 가리키는 실제 앱 번들을 내려받아 로컬 빌드와 바이트 단위 일치를 확인했다(SHA-256 `5869f2d486465b93c86092e2857d53b55468c762941bfc2f1b518b36c446d59d`).

## 2026-12-20 · 톨스토이 필사 쇼츠 다섯 편

- 사용자가 톨스토이 작품을 골랐고 문장의 흐름에 맞춘 줄 이동과 배경음악을 요청했다. 〈사람은 무엇으로 사는가〉, 〈세 가지 질문〉, 〈사람에게는 얼마만큼의 땅이 필요한가〉, 〈사랑이 있는 곳에 하느님이 있다〉, 〈바보 이반〉의 승인된 구절을 9~10줄의 의미 단위로 편집했다. 문장과 화자 전환, 이어지는 구절의 줄 이동마다 서로 다른 쉼을 정했다. 삽화는 작품별로 ImageGen으로 제작했다.
- 최신 원격 앱의 쓰는 인간체 0.010을 제목과 본문에 적용하고 본문 크기를 69pt로 통일했다. 최종 영상 다섯 편(56.88~58.42초, 1080×1920, 24fps, 48kHz 스테레오 AAC)의 6,924프레임과 오디오를 디코딩했다. 1,751개 획 접촉과 45곳의 쉼에 필기음을 맞추고, 편별 피아노곡의 필사 구간 음량은 필기음보다 11.9~13.1dB 낮았다. 통합 음량 -25.9~-25.8 LUFS, 트루피크 -11.4~-11.2 dBFS. 최종 화면의 제목·본문·상황·질문·도장을 확인했다. 재생 기기에서의 청취 평가는 남아 있다.
- 비공개 Drive의 영상 5편, 편별 BGM 5곡, 등록 정보·출처·미리보기·검수 기록 14개 파일의 크기와 체크섬을 대조했다. 영상 설명란 5개에는 URL이 없다. [Drive 폴더](https://drive.google.com/drive/folders/11a2kPP6T6UaABQPMNt4bqmdH71M8hy7F)

## 2026-12-20 · 독립 달력과 노트 일정 발견

- 12월 20일 작성한 합성 노트에서 ‘내일 오전 10시 치과 예약’, ‘23일 오후 2시 친구와 약속’을 21일 10시 및 23일 14시로 추출했다. 주간 반복, 다음 주 요일, 여러 날의 기간, 메모에 섞인 약속을 검사했다. 과거 서술과 원문 연결 쪽은 제안에서 제외했다.
- 390×844 Flutter 위젯에서 일정 확인·담기, 달력 날짜 선택·수정·삭제, 원래 글로 복귀, 책장에서 달력 열기를 실행했다. 글 본문과 쪽 ID를 보존했다. 실제 임시 SQLite 파일을 닫고 다시 열어 일정 저장을 확인했고, 백업에서 ID가 겹친 쪽 복사 시 연결 및 중복 복원 방지를 확인했다. 삭제 식별자의 병합도 확인했다.
- Dart 포맷, Flutter 정적 분석, 일정·SQLite·백업·전체화면 탐색 검사 35개가 통과했다. 최신 main 변경을 합친 뒤 정적 분석과 일정·책장 검사 22개가 통과했다. 서버 저장 형식 검사 17개 및 공개 웹 방식의 로컬 빌드가 통과했다. 기기 캘린더 권한과 연동은 추가하지 않았다. 임의 문맥 전반의 인식률과 실제 iOS·Android 설치 앱은 미검증이다.


## 2026-12-20 · 《작은 아씨들》 10장 번역 교정

- 구텐베르크 37106의 10장을 한국어판의 107개 항목과 처음부터 끝까지 대조해 83개 항목을 고쳤다. 영어판은 구텐베르크 514의 71개 본문 항목과 영문자·숫자 순서가 일치했다. 기존 한국어판의 장·항목 순서, 기념 시 40행·추모시 24행, 다른 장 본문과 영어판 파일을 보존했다. [원문 대조](catalog-translation-review.md#작은-아씨들-10장-픽윅-클럽과-우체통)
- 수채화 우체통 삽화는 ImageGen으로 생성하고 900×600 WebP로 저장했다. 모서리의 알파가 0이며 두 판본의 우체통 설명 뒤에 같은 삽화를 연결했다. 새 필사 구절 두 개를 해당 장 본문에서 골랐다. [자산 검증](../output/little-women-chapter-10-20261220/source-audit.json)
- 개정 전 한국어 전문의 107개 항목 시작 오프셋과 장 끝이 개정판의 대응 위치로 매핑되는 것을 모두 대조했다. [책갈피 위치 대조](../output/little-women-chapter-10-20261220/bookmark-offsets.json)
- 변경 Dart 파일 5개의 포맷과 전체 Flutter 정적 분석이 통과했다. 전문·판본·필사 구절·삽화·책갈피 관련 Flutter 검사 49개가 통과했고 이후 합쳐진 코드에서도 같은 49개를 다시 확인했다. 로컬 전체 Flutter 검사 744개 통과, 기존 조건부 검사 1개 건너뜀. 한글 어절 줄바꿈으로 바뀐 쓰기 도구·원문 행·표지 제목 찾기 검사를 실제 조작·제목 값과 연결해 다시 검사했다. 별도로 합쳐진 사진 노트의 구버전 SQLite 스키마 및 새 한국 시의 웹 검색 검사용 ID도 교정된 뒤 관련 재검사를 통과했다.
- 최종 공개 빌드 `a4632809`에서 Flutter 검사 754개 통과, 조건부 검사 1개 건너뜀, Chrome 검사 여섯 묶음과 음성 DSP 검사, 웹 빌드 및 Pages 배포 성공. 공개 주소에서 한국어판 `c0f060b0fb600b21`, 영어판 `55a6449159b4eb9c`, 삽화 `7b7b98b6222c6b39`의 SHA-256이 검증값과 일치했다. 실제 공개 Chrome 390×844의 독립 프로필에 합성 책갈피를 넣고 작품을 검색해 10장의 27/29쪽을 열어 로리의 우체통 설명과 삽화를 함께 보이는 화면으로 확인했다. 공개 앱 스크립트 `5869f2d486465b93`. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50611159925) · [공개 자산 대조](../output/little-women-chapter-10-20261220/public-release.json) · [실제 읽기 화면](../output/little-women-chapter-10-20261220/public-390-chapter/02-post-office.png). 설치형 iOS·Android 실기기 실행과 독립 번역 감수는 이번 검증 범위에 포함되지 않았다.

## 2026-12-20 · 한글 어절과 사진 글줄 재인식

- 공개 Pages 배포 `a4632809` ([실행 기록](https://github.com/namsoon00/writing-human/actions/runs/50611159925))에서 Flutter 검사 754개 통과·1개 건너뜀, Chrome 6개 묶음과 배포 성공을 확인했다. 실제 공개 주소의 `source_ocr.js?v=5` 및 정밀 한국어 모델의 압축 해제 SHA-256을 대조했다. 320×690·390×844 화면에서 표지 확인, 기울어진 합성 사진에서 두 줄 재인식·직접 교정·본문 반영을 완료했다. 두 교정 결과의 정확한 문자열을 확인했다. 로컬 근거 `output/label-photo-retry-20261220/public-catalog/` 및 `public-photo/result.json`. 실제 저장 사진의 보존은 앞선 위젯 검사에서 확인했다. 설치형 iOS·Android는 미검증이다.

- 최종 로컬 Chrome 320×690·390×844 화면에서 ‘크리스마스’와 ‘캐럴’이 각각 한 줄에 배치됐다. 실제 합성 사진에서 남은 두 오자를 비교 화면의 입력란에 직접 고쳐 ‘편지를 씁니다’, ‘항구에 닿습니다’가 원문 확인 본문에 나타난 것을 접근성 텍스트로 대조했다. 로컬 근거는 `output/label-photo-retry-20261220/complete-local/01-320-works.png` 및 `complete-local-photo-3/result.json`과 해당 캡처다. 표지의 장식 영역, 현재 SQLite 스키마의 구버전 마이그레이션 검사 6개도 통과했다.

- 최신 main에 이미 반영된 ‘작품 둘러보기’의 이름과 위치는 유지했다. 한글 어절이 중간에서 끊기던 책 표지, 원문 목록과 쓰기 조작에 공통 줄바꿈 기준을 적용했다.
- 기존 날짜의 기울어진 합성 검수 사진을 실제 Chrome에서 읽었다. 빠른 OCR 모델은 ‘편지를 쓰다’, ‘항구에 당습니다’로 읽었고, 글줄을 확대하여 같은 모델로 다시 읽어도 두 오류가 남았다. 선택한 글줄을 정밀 한국어 모델로 다시 인식한 비교 화면에서는 각각 ‘편지를 씀니다’, ‘항구에 달습니다’로 결과가 달라졌다. 원본 사진의 정답은 ‘편지를 씁니다’, ‘항구에 닿습니다’이며 두 후보 모두 오자가 남았다. 검수 사진과 두 비교 화면은 로컬 `output/label-photo-retry-20261220/best-model/`에 있다.
- 웹 일반 인식은 빠른 모델을 쓰며, 글줄 재인식 때만 별도 캐시에 약 11 MiB의 정밀 한국어 모델을 불러온다. 모델의 출처와 특성은 [Tesseract 언어 모델 문서](https://tesseract-ocr.github.io/tessdoc/Data-Files)를 참고했다. Node의 OCR 연결 검사 5개, Flutter 정적 분석 및 대상 회귀 검사 12개는 통과했다. 회귀 검사에는 좁은 표지, 어절 줄바꿈, 사진 후보 비교와 원본 보존을 포함한다. 실제 폰트를 로드한 표지 검사 2개, 페이지 원근 보정 2개, 후보를 직접 고쳐 저장하는 검사 1개를 추가로 다시 통과했다. 전체 로컬 검사는 메모리 부족으로 427개 통과 시 중단했고 배포 CI에서 전체 검사를 이어 확인한다.
- 비교 화면에서는 두 인식 결과를 대조하고, 직접 고쳐 확정할 수 있게 했다. 사용자가 확정할 때만 문자를 바꾸고 원본 사진과 좌표를 보존한다. 위 사진의 두 오류는 실측한 사례다. 전체 도서 사진에서의 문자 오류율, iOS·Android 실제 기기 인식 결과와 재인식 시간은 추가 확인이 필요하다.

## 2026-12-20 · 창가 책상 필사 중심 A안

- 기존 150×75cm 책상과 Meshy 모델을 사용해 중앙 노트를 넓히고 차 도구, 읽던 책, 펜통, 스탠드, 화병을 다시 배치했다. 320×690와 390×844에서 노트가 화면 폭 60% 이상을 차지하고 실제 메시의 책·노트·차 세트·펜통과 선택한 펜·조명·화병이 화면 경계 안에 들어오는지, 누를 수 있는 소품을 실제 표면에서 찾아 고를 수 있는지 검사했다.
- [승인 시안](../output/cafe-desk-layout-concepts-20261220/desk-layout-A-B.png)과 [실제 Flutter 모델 렌더링](../output/cafe-desk-layout-concepts-20261220/desk-ivory.png)을 대조했다. Dart 포맷, Flutter 정적 분석, 실제 메시 및 소품 배치 검사 14개와 차·책·필사 복귀 검사 39개가 통과했다. 로컬 웹 빌드에도 성공했다. 실기기 검수와 공개 웹 반영은 별도로 기록한다.
- 로컬 웹 Chrome 320×690와 390×844에서 정원·노트·차 세트·원문 책·스탠드·화병·필기구를 실제 렌더링하고, 다관 상세와 펜통 선택, 볼펜을 고른 뒤 같은 책상으로 복귀하는 동작을 확인했다. 공개 웹 390×844에서는 최초 차가운 시작이 글꼴과 앱 자산 로딩 중 120초 검사 제한에 걸려 재시도했고, 카페와 차 상세, 펜 선택 및 복귀가 완료됐으며 런타임 오류는 없었다. [공개 책상](../output/cafe-desk-layout-concepts-20261220/public-390-retry/01-window-desk.png) · [작은 화면 로컬 검수](../output/cafe-desk-layout-concepts-20261220/local-browser-320/01-window-desk.png) · [검사 결과](../output/cafe-desk-layout-concepts-20261220/verification.json). 설치 앱 실기기 조작은 이번 변경에서 확인하지 않았다.
- 공개 소스 `f4faf63d`의 [Pages 전체 검사 및 배포](https://github.com/namsoon00/writing-human/actions/runs/50605995038)가 성공했다. Flutter 741개, 카페 Chrome 263개, 음성 검사 6개가 통과했고 Flutter 및 Chrome에서 기존 조건부 검사 각 1개를 건너뛰었다. 공개 앱 번들의 실제 응답 SHA-256은 `bb384fd4c26b8bbef0b5dbfeb4a50997a14b685b90d18d52124e69ada5c0a057`이다.

## 2026-12-20 · 사진 속 인쇄된 글·손글씨, 문제·풀이 고르기

- Dart 포맷과 Flutter 정적 분석이 통과했다. 원문 담기·사진 줄 위치·문자 배치·원문 읽기 검사 99개가 통과했다. 마지막에 사진 위 글줄을 실제 터치하는 검사를 보강하고 세 가지 신규 검사도 다시 통과했다.
- 알고 있는 OCR 좌표와 실제 색·명암 픽셀을 가진 합성 사진으로 두 종류의 떨어진 손글씨, 연필 풀이, 인쇄된 해설 표제를 검사했다. 사진 글줄을 직접 추가하고 선택 필터를 바꾸며, 선택 결과를 수정한 뒤 빈 필사 쪽을 여는 동작을 확인했다. 서로 떨어진 좌표와 원본 사진 바이트는 저장 후 보존된다.
- 기존 기기 내 OCR 위에 글줄의 이미지 특징과 문항 구조를 이용한 분류를 더했다. 위 검사는 실제 한국어 손글씨 사진의 OCR 또는 분류 정확도를 측정한 것이 아니다. iOS·Android 실기기의 사진 인식 품질, 검은 펜으로 겹쳐 쓴 글 및 복잡한 수식은 아직 검증하지 않았다.
- 로컬 Chrome의 실제 Tesseract OCR에 나눔명조와 나눔손글씨 펜체로 그린 시험용 사진을 전달했다. 네 줄 모두 읽었지만 일부 문자 누락·오인식을 확인했다. 해당 OCR 결과와 분류를 연결한 별도 임시 검사는 실행 시간 제한으로 완료하지 못했다. 분류 및 선택의 검증 근거는 위의 합성 픽셀·좌표 검사와 위젯 검사다.
- 공개 코드 `b8b5d1af`의 [GitHub Pages 검사 및 배포](https://github.com/namsoon00/writing-human/actions/runs/50605832964)가 성공했다. 전체 Flutter 검사 및 Chrome 검사 여섯 묶음과 로컬 웹 빌드가 통과했다. 공개 앱 스크립트 `3e460035ab648a43`의 실제 응답과 로컬 빌드의 SHA-256이 일치한다.

## 2026-12-20 · 좁은 책장의 작품 둘러보기

- 320×690 책장 일반 화면·빈 검색 결과·문장 검색 결과에서 ‘작품 둘러보기’의 어절이 잘리지 않도록 했다.
  320×640·시스템 글씨 160%에서 가운데 스크롤 화살표와 하단 버튼의 누름 영역이 겹치지 않고,
  마지막 선반에서 화살표가 사라져도 버튼의 위치가 유지되는 것을 위젯 검사로 확인했다.
- 변경 파일의 Dart 포맷과 Flutter 정적 분석이 통과했다. 책장 검사 및 원문 추천·책장 검색 검사 총 31개가 통과했다.
  실제 Chrome 320×690에서 합성 책이 있는 책장과 검색 결과 유무 두 상태 모두 한 줄로 표시된 화면을 확인했다.
  iOS·Android 설치 앱은 이번 변경에서 확인하지 않았다.
- 최종 소스의 전체 Flutter 검사 738개 통과, 기존 조건부 검사 1개 건너뜀. 최초 두 Pages 실행에서는 카페 Chrome 검사 네 묶음의 연결이 종료됐고, 다음 실행에서는 카페 복귀 검사 19개가 통과했지만 종료 상태가 실패였다. Chrome 검사 묶음을 독립 실행 환경으로 나눈 뒤 최종 Flutter·Chrome 전체 검사 및 배포가 성공했다.
- 공개 웹의 320×690·390×844 Chrome에서 일반 책장, 검색 결과 없음·있음 상태의 버튼이 한 줄로 온전히 표시됐다. 검색 중 버튼을 눌러 작품 목록이 열렸고 접근성 이름은 ‘작품 둘러보기’, 누름 영역 높이는 48px였다. 공개 번들 `3384e26a3b17c940`, 소스 `a780dc27`. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50600797283) · [320px 화면](../output/bookshelf-footer-20261220/public-320/03-found-phrase.png) · [390px 화면](../output/bookshelf-footer-20261220/public-390/03-found-phrase.png)


## 2026-12-20 · 기울어진 사진의 줄바꿈

- 첨부 화면의 책 사진 부분을 로컬 macOS Vision으로 읽으니 기울기에 따라 인접 활자 줄의 사각형이 겹치고 아래쪽의 왼쪽 여백도 조금씩 이동했다. 동일한 좌표 조건의 합성 산문 검사에서 이전 코드가 문장에 줄바꿈을 남기는 오류를 재현했다.
- 단어 좌표로 기울기를 추정하여 같은 가로 위치에서 줄 간격을 비교했다. 사소한 여백 이동과 새 문단의 들여쓰기를 구분했다. 줄 끝으로 나뉜 문장 끝 어미와 일부 한국어 표현도 처리했다. 동일한 첨부 화면에서 뽑은 Vision 결과로 ‘건넨다.’, ‘오늘 당신의’가 이어지는 것을 로컬에서 확인했다. 화면에 덮인 글씨의 OCR 오인식은 남았다. 원본 사진 파일과 사용자 본문은 검증 저장소에 포함하지 않는다.
- 합성 단위 검사는 인쇄 줄 보기, 읽기용 본문, 구절 선택의 오프셋 왕복, 실제 문단 및 독립 낱말을 대조한다. 수정된 앱의 실기기 조작은 미검수다.
- 공개 수정 전 Chrome의 합성 OCR 입력에서도 같은 줄바꿈 오류와 저장 문자열을 확인했다. Dart 포맷, 정적 분석, 원문·사진 필사 관련 검사 84건 및 최종 줄바꿈 단위 검사 11건을 통과했다. [수정 전 웹 기록](../output/photo-layout-repair-20261220/baseline/browser-result.json)
- 최종 로컬 검사에서 첨부 이미지의 ‘아무 데나’, ‘건넨다.’, ‘오늘 당신의’가 모두 이어졌고 원래 줄바꿈 보기의 위치도 확인했다. `e07fb5cf`에 사진 변경을 적용한 전체 Flutter 검사 737건 통과, 1건 건너뜀을 확인했다. [전체 검사 로그](../output/photo-layout-repair-20261220/flutter-test.log)
- 원격 반영 `0ae9b42b`와 같은 소스의 로컬 웹 빌드 `3a3409b6e24744e3`에서 Chrome 390×844에 합성 사진과 시험용 OCR 좌표를 넣었다. 전체 구절 선택·필사 시작·재실행 뒤 문단 경계, 사진 해시와 저장 문자열을 대조했다. [로컬 웹 결과](../output/photo-layout-repair-20261220/local/browser-result.json)
- 통합 커밋 `2653945e`의 Pages 실행 두 번 모두 정적 분석과 전체 Flutter 검사(재시도 738건 통과, 1건 건너뜀)를 통과했다. Chrome 카페 검사에서 229건 통과·1건 건너뜀 후 4개 파일의 브라우저 연결이 종료되어 배포가 건너뛰어졌다. 재시도에서도 동일한 위치에서 연결이 종료되었다. [Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/50594298682)
- 긴 Chrome 실행에서 파일 로딩 실패가 반복되어 `84f32a2b`에서 기존 검사 파일 31개를 같은 순서로 세 번의 독립 Chrome 실행에 나누었다. 모든 검사 파일, Flutter 검사 및 배포 조건을 유지했다. [분리한 Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/50598885936)
- 분리한 실행은 Flutter 738건과 첫 Chrome 묶음 210건을 통과했고 각 1건 건너뛰었다. 카페 사용 흐름 19건도 통과했지만 Chrome 프로세스 종료 코드 1로 배포가 건너뛰어졌다. 마지막 책 검색 검사만 로컬 Chrome에서 단독 실행해 종료 코드 0을 확인했다. 이후 원격의 `a780dc27`에서 Chrome 그룹이 독립된 서버로 분리되었고 모든 검사 통과가 배포 조건으로 유지되었다. [독립 실행](https://github.com/namsoon00/writing-human/actions/runs/50600797283)
- 최종 Pages 커밋 `a780dc27`의 Flutter 검사 738건 통과·1건 건너뜀, 내레이션 6건 및 Chrome 6개 독립 작업 통과, 배포 성공을 확인했다. 공개 주소에서 부트스트랩 `6afb1a0435854f24`와 본문 번들 `3384e26a3b17c940`의 SHA-256 앞 16자리 일치를 확인했다. Chrome 390×844로 시험용 OCR 좌표와 합성 사진을 실제 공개 앱에 넣어 구절 선택·필사 시작·재실행 뒤 저장 본문과 문단·원본 사진 SHA-256을 대조했고 런타임 오류는 없었다. 첨부 이미지의 실제 OCR은 위 macOS Vision 검사 범위이며 iPhone 실기기는 미검수다. [공개 웹 검증 결과](../output/photo-layout-repair-20261220/browser-result.json)

## 2026-12-20 · 차 우리기 상세 화면

- 창가 다관과 찻잔을 누르는 실제 좌표에서 전체 화면으로 들어가 차 설명과 세트의 가까운 시점을 확인했다. 찻잎 선택, 물 붓기, 우리기, 따르기, 마시기, 비우기, 같은 찻잎으로 다시 우린 뒤 책상으로 복귀했다. 잔과 다관의 저장된 양, 기존 카메라와 기록을 대조했다.
- 390×844 및 320×690 위젯 검사에서 차 상세 조작과 책상 하단 버튼의 위치를 확인했다. 펜 가까이 보기의 겹친 터치 영역이 다른 펜을 고르는 문제도 표면 선택으로 연이어 검사했다. 차 동작·아이템·Meshy 모델 관련 검사 31개와 실제 모델 합성 화면 캡처, 창가 전체 동선 검사가 통과했다. 정적 분석과 Dart 포맷을 통과했다.
- [차 상세 로컬 렌더링](../output/cafe-tea-detail-20261220/tea-detail.png)은 앱과 같은 테마·모델을 사용한 Flutter 합성 검수 화면이다. 실기기 및 공개 웹 배포 확인은 별도로 기록한다.
- 최종 공개 배포 `a780dc27`의 [GitHub Pages 검사](https://github.com/namsoon00/writing-human/actions/runs/50600797283)가 성공했다. Chrome 검사 연결 종료 문제를 재현한 뒤 31개 검사 파일의 범위를 보존하면서 여섯 독립 실행으로 나눴다. Chrome 검사 263개가 통과했고 기존 건너뛰기 1개가 유지됐다. 전체 Flutter 검사와 공개 웹 빌드가 통과했다. 공개 번들 SHA-256은 `3384e26a3b17c9401c20632dab261e00223576bca87f469fa71b33145fc31f71`이다.
- 실제 공개 Chrome 390×844에서 다관을 눌러 상세 화면을 열고 호지차 선택, 물 붓기, 우리기 대기, 찻잔에 따르기, 한 모금 마시기, 책상 복귀 후 찻잔으로 다시 열기를 확인했다. 재진입 시 잔 2모금과 다관 3모금이 저장된 그대로 복원됐고 브라우저 오류가 없었다. [공개 웹 차 상세](../output/cafe-tea-detail-20261220/public-browser/01-tea-detail.png), [물 붓기](../output/cafe-tea-detail-20261220/public-browser/03-pour-water-motion.png), [검사 근거](../output/cafe-tea-detail-20261220/public-browser/browser-result.json). iOS·Android 실기기 설치 및 조작은 이번 변경에서 검수하지 않았다.

## 2026-12-20 · 작품 초성 검색, 책 삭제와 쪽 옮기기, 짧은 시

- Dart 포맷과 Flutter 정적 분석이 통과했다. 작품 검색·전문·책장·쪽 이동·SQLite·동기화 검사 146개 및 Node 동기화 서버 검사 16개가 통과했다.
- 작품 제목·작가의 한글 초성, 혼합 입력과 검색 제안, 책장에 꽂은 작품 검색을 확인했다.
- 하나의 글에 여러 쪽이 있을 때 선택한 쪽만 다른 책으로 옮기는 동작과 최근 본문 수정 순서의 목적지 목록을 확인했다. 기존 책은 저장된 기록 날짜와 책 순서를 사용한다. 커서만 이동하면 순서가 바뀌지 않는다.
- 만든 책의 삭제 확인·취소·저장 실패·복원 및 SQLite 다시 열기, 백업 ID 충돌, 동시 편집과 삭제 병합을 검사했다. 책과 함께 삭제한 쪽은 복원되며 먼저 개별 삭제한 쪽은 휴지통에 남는다.
- 한 쪽에 들어오는 시와 삽화가 읽는 면 가운데에 배치되는 것을 위젯 검사로 확인했다. iPhone·Android 실기기는 이번 변경에서 직접 확인하지 않았다.
- 공개 코드 `e07fb5cf`의 [GitHub Pages 검사 및 배포](https://github.com/namsoon00/writing-human/actions/runs/50593480666)가 성공했다. 전체 Flutter 및 Chrome 검사, 로컬 웹 빌드가 통과했다. 공개 앱 스크립트 `526bc2934a31a22d`의 실제 응답과 로컬 빌드의 SHA-256이 일치한다.

## 2026-12-18 · 사진 원문의 기본 줄바꿈 정리

- Dart 포맷과 Flutter 정적 분석을 통과했다. 원문·사진 필사 및 줄 잇기 검사
  85개를 통과했다. 신뢰도가 낮은 줄, 짧은 마지막 줄, OCR이 여러 구간으로
  나눈 산문, 문단 들여쓰기와 시의 행을 확인했다. 사진 배치 보기와 읽기용 본문에서
  같은 문자 범위와 사진 행이 연결되고, 고른 구절과 이전 필사 본문을 보존했다.
- 로컬과 공개 웹의 Chrome 390×844·320×640에서 제작한 시험용 사진을 직접
  인식했다. ‘짧’과 ‘음에’, ‘핵’과 ‘심을’이 기본 본문에서 이어졌고 다음 문단은
  구분됐다. 원래 줄바꿈을 열어 인식 문자 자체가 동일한지 대조했다. 읽기용 본문으로
  돌아와 필사를 시작하고 새로고침한 뒤 고른 글, 사진 참조와 빈 필사 쪽을 확인했다.
  iOS·Android 실기기는 검수하지 않았다.
- GitHub Pages 전체 Flutter·Chrome 검사와 배포가 성공했다. 공개 커밋은
  `61af9cee`, 앱 번들은 `97f02c6c995842ba`이다. 로컬과 공개 앱
  번들의 SHA-256 버전을 대조했다.
  [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/50258993789)

## 2026-12-18 · 작품 추천 서가와 집중 읽기

- 책장에서 여는 작품 화면에 최근 읽은 책 한 행, 주간 추천 표지 세 권, 제목·작가 목록을 연결했다. 전문은 본문·삽화와 쪽수를 먼저 펼치고 도구를 열어도 쪽과 글자 위치를 유지한다.
- Dart 포맷과 Flutter 정적 분석이 통과했다. 작품 전문·책장·추천·삽화 검사 70개가 통과했다. 임시 로컬 디스크의 책갈피로 최근 작품과 판본별 글자 크기가 복원되는지 검사했으며, 작품을 열어도 기존 필사 쪽 수가 달라지지 않았다.
- 로컬 웹 빌드 성공 후 Chrome 390×844에서 추천 서가, 〈님의 침묵〉의 두 쪽과 삽화, 읽던 작품 복귀를 확인했다. 읽기 도구를 열고 다시 접은 뒤 캡처의 SHA-256과 쪽수가 일치했다. 작은 폭에서 갈래 버튼을 한 줄에 표시하도록 간격을 조정하고, 재진입·작품 순서·카페 읽기 집중 검사 3개를 통과했다.
- 직접 확인한 〈진달래꽃〉과 〈서시〉의 공통 내장 전문에도 기존 작품 삽화를 마지막 연에 연결했다. 내장 전문·좁은 작품 화면·카페 읽기 집중 검사 4개가 통과했다.
- 이전 코드의 로컬 전체 Flutter 검사 실행은 273개 통과 후 보완된 버전의 GitHub 검증으로 전환했다. iPhone·Android 실기기와 실제 독자 관찰은 이번 변경에서 아직 확인하지 않았다.
- 최종 코드 `4dc02f7c`의 [GitHub Pages 검사 및 배포](https://github.com/namsoon00/writing-human/actions/runs/50248825614)가 성공했다. 전체 Flutter·Chrome 검사와 웹 빌드가 통과했다. 공개 앱 스크립트 `0a625ced9aff2e62`의 실제 SHA-256 값과 로컬 웹 빌드가 일치하며 추천 선반과 이어 읽기 코드가 포함돼 있다. 동일한 로컬 빌드의 390×844 Chrome 화면에서 〈진달래꽃〉 전문과 진달래 삽화가 한 쪽에 함께 표시되는 것을 확인했다.

## 2026-12-18 · 창가 책상 승인 모델 연결

- 승인된 책상·차 도구·펜통·필기구와 노트 파생 모델을 기존 장면에 연결했다. 장면의 전체 메시 묶음은 96종이며 메시 1,074,266바이트, WebP 729,558바이트다.
- 320×690, 390×844 화면에서 차 도구와 직접 고르는 펜을 검사했다. 기본 배치 충돌, 차를 들었을 때 남는 받침, 모델 재질 좌표, 선택 상태의 JSON 왕복을 검사한 집중 검사 4개가 통과했다. 초기 검사에서 발견한 찻잔·다관 간격과 작은 화면의 펜 선택을 수정했다.
- 최종 Dart 포맷, Flutter 정적 분석, 집중 검사 4개와 실제 모델 Canvas 캡처 1개가 통과했다. 로컬 전체 검사에서는 179개가 진행됐으며, GitHub 전체 Flutter 검사 성공 후 중복 실행을 중단하고 실제 웹 검수로 전환했다.
- 공개 배포 소스는 `44b08b38`, [GitHub Pages 검사 및 배포](https://github.com/namsoon00/writing-human/actions/runs/50215550327)는 Flutter·Chrome 검사를 포함해 성공했다. 공개 앱 스크립트 `7bbb8a6d389be65e`, 모델 메시 `bf02c470eaa1c879`, 아틀라스 `89c493a2268d12d6`의 SHA-256을 로컬 빌드와 대조했다.
- 실제 Chrome 390×844에서 청자 차 세트와 원목 펜통을 고르고, 꽂힌 육각 볼펜을 선택한 뒤 새로고침해 세 선택값이 복원되는 것을 확인했다. 로컬 웹에서 호지차를 우리고 같은 잔에 따라 마신 뒤 남은 양이 유지되는 것도 검사했다. 실행 오류는 없었다. 공개 320×690 화면에서는 모델이 로드된 책상을 확인했다. 좁은 화면의 재질 변경과 재입장까지는 브라우저 자동화로 완료 확인하지 못했다. 첫 진입 시 네트워크에서 모델 자산을 불러오는 동안 간략한 장면이 잠시 표시된다.
- iPhone 16e 시뮬레이터에 공개 소스와 동일한 빌드를 설치하고 앱 첫 화면까지 확인했다. Android 릴리스 APK(207.6MB)를 같은 소스에서 빌드했다. 두 설치형 자산의 모델 메시와 아틀라스 SHA-256은 웹 및 원본 묶음과 일치했다. 실기기가 연결되어 있지 않아 Android 설치와 iPhone·Android 실기기 카페 조작 및 프레임 간격은 확인하지 않았다.
- [공개 복원 화면](../output/cafe-desk-refresh-20261218/public-browser-390/06-restored-desk.png) · [실제 물 붓기](../output/cafe-desk-refresh-20261218/local-tea/04-kettle-pour.png) · [검증 기록](../output/cafe-desk-refresh-20261218/verification.json)

## 2026-12-18 · 쪽 목록의 현재 위치와 쪽 옮기기

- 26쪽이 있는 노트에서 24쪽을 펼친 채 하단 쪽수를 눌러 현재 쪽이 바로 보이는지 확인했다.
- 쪽 메뉴에서 두 번째 쪽 하나만 다른 책으로 옮겼다. 책 선택 취소와 저장 실패·재시도, 원문 및 필기 흔적,
  커서, 이전 책과 옮긴 책의 마지막 쪽 위치를 확인했다.
- 새 책으로 옮긴 쪽을 SQLite를 다시 열어 확인했다. 이전 기록의 휴지통 쪽과 옮긴 쪽의 원문·선택·
  스크롤이 보존됐다. 다른 기기의 본문·커서 변경과 소속 기록 이동이 인접해도 같은 쪽으로 병합했다.
- Dart 포맷과 Flutter 정적 분석, 이번 변경의 위젯·SQLite·동기화 검사 4개가 통과했다.
  iPhone·Android 실기기는 확인하지 않았다.
- 현재 쪽이 이미 보이는 짧은 목록은 스크롤하지 않도록 조정했다. 전체 로컬 검사에서 717개
  통과, 1개 건너뜀, 해당 작은 화면 검사 1개 실패를 확인했다. 수정 후 현재 위치·쪽 이동·
  작은 화면 검사 3개와 정적 분석을 다시 통과했다. 최종 커밋의 GitHub Actions 전체 Flutter
  검사도 통과했다.
- 데미안 판본을 포함한 웹 빌드 `c3034de2`를 로컬 브라우저에서 열었다.
  26쪽 노트의 24쪽으로 목록이 열렸고, 24쪽 메뉴에서 다른 책을 선택해 해당 글을 옮겼다.
  새로고침 후 옮긴 책의 2쪽에서 같은 본문을 확인했다.
- 기존 소유자 전용 Sites 미리보기에 같은 빌드를 배포했다. 배포 스크립트의 SHA-256을
  빌드 결과와 대조했으며 값은 `4eb061f1be0e1c16`으로 시작한다.
  [비공개 미리보기](https://writing-human.giving-box-8515.chatgpt.site/)
- GitHub Pages에서 최종 코드 `cf17cf7d`의 전체 Flutter 검사, Chrome 회귀 검사와 배포가
  통과했다. 공개 주소의 번들 `f9ced4e2bf6e5fdd`를 실제 응답과 SHA-256으로 대조하고
  ‘이 쪽 옮기기’가 포함된 것을 확인했다.
  [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50192175346)


## 2026-12-18 · 저장된 원본 사진의 선택 띠 기울기

- 사용자가 제공한 화면 안의 사진 부분을 대상으로 선택 범위의 기울기를 비교했다.
  변경 전의 보정 각도는 0도, 수정 뒤에는 -4도였다. 원본 사진의 선택 영역 내부를
  먼저 측정해 주변 경계의 영향을 줄였다.
- 저장된 원본의 글줄 위치와 기존 범위가 함께 있을 때 글줄 위치를 사용하고, 다시
  선택하기 화면에서도 기존 구절의 띠를 적용한다. 사진 범위 형식과 보관 파일은 유지한다.
- Dart 포맷, Flutter 정적 분석, 각도·사진 처리 검사 7개와 사진 선택·저장 후 다시 열기
  검사 4개를 통과했다.
- 로컬 전체 Flutter 검사 714개가 통과했고 1개는 기존 조건으로 건너뛰었다.
- 로컬과 공개 Chrome 390×844에서 저장한 합성 원문을 다시 펼쳤다. 글줄 좌표를 보관한
  기록과 이전 형식의 기록을 각각 시험했다. 9도 기울어진 사진에 그린 선택 띠의 위아래는
  약 8.7~9.1도로 측정됐다. 같은 쪽, 저장 범위, 원본 파일 해시가 유지됐다.
- 배포 소스는 `cd780e06`이고 공개 번들 `f419db9a2e49b05a`는 같은 로컬 릴리스
  파일의 SHA-256과 일치했다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/50189393785)
- iOS 26.2 시뮬레이터용 같은 소스의 검수 앱을 빌드·설치했다. 첫 화면의 접근성 계층 요청이
  오래 응답하지 않아 원본 사진 화면까지 직접 조작하는 검수는 중단했다.


## 2026-12-18 · 창가 소품과 실내·정원 Meshy 모델

- Meshy GLB 68종을 묶었다. 계절을 바꿔 실내와 뜰을 만들고, 실제로 그리는 면과 애니메이션이 모든 모델을 쓰는지 아틀라스 좌표로 검사했다.
- 저사양 장면에서 반복해서 쓰는 책·방석·정원등·판석·연못 돌을 경량 메시로 바꿨다. 담장의 바깥쪽과 연못 돌의 물 아래 면을 줄였다. 최적화하기 전 약 4만 3천 면의 실내와 약 5만 면의 뜰을 각각 3만 5천 면 미만으로 줄였다. 런타임 자산은 메시 533,208바이트와 WebP 아틀라스 529,584바이트를 합쳐 1,062,792바이트다.
- Flutter에서 폭 320·390 모바일 화면의 일반·근접 시점에서 펜통에 꽂힌 펜을 개별적으로 고를 수 있는지 검사했다. 잔을 들 때 받침은 책상에 남고, 컵과 차는 함께 움직였다. 창가 책상, 펜통, 맑은 날과 겨울의 정원을 Canvas로 렌더링해 실루엣과 배치를 확인했다.
- 로컬 Flutter 전체 테스트는 712개를 통과했고 웹 전용 검사 1개를 건너뛰었다. 로컬 320×690 및 390×844 Chrome에서 Meshy 아틀라스를 WebGL에 올린 뒤 펜통의 육각 볼펜과 근접 시점의 매끄러운 볼펜을 차례로 골랐다. 호지차를 우려 따르고, 잔을 비워 다시 따르는 동안 JavaScript 실행 오류가 없었다.
- [모델 배포](https://github.com/namsoon00/writing-human/actions/runs/50148569808) 뒤 공개 메시와 아틀라스 바이트를 대조했다. 390×844에서 펜 선택과 차 동작을 확인했다. 320×690에서 차가 이미 우러났는데도 안내가 간헐적으로 남는 경우를 발견했다. 타이머가 벽시계 기준 시각보다 먼저 실행되었을 때 다시 확인하도록 바꿨다. 브라우저의 시계를 차가 다 우러나기 직전으로 잠시 고정하자 기존 버전에서 같은 문제가 재현됐다. 수정한 로컬 버전은 시계를 복원한 뒤 따르기 버튼을 표시했고, 잔을 비운 다음 다시 채웠다. 관련 Flutter 테스트는 38개를 통과했다.
- [차 안내 수정 배포](https://github.com/namsoon00/writing-human/actions/runs/50154334236)의 Flutter·Chrome 검사를 통과했다. 공개 앱 스크립트 `2a3eb5d942d7736d`와 두 모델 파일의 SHA-256을 비교했다. 공개 390×844에서도 펜을 고르고 차를 비운 뒤 다시 따랐다. 공개 320×690에서는 시계를 완료 시각 300ms 전으로 잠시 멈췄다가 복원해 따르기 버튼과 두 번째 찻잔을 확인했다. 두 화면에서 WebGL에 아틀라스가 올라갔고 JavaScript 실행 오류가 없었다.
- 같은 공개 커밋의 iPhone 16e 시뮬레이터용 앱을 설치하고 실행했다. 같은 커밋으로 Android APK를 만들었다. 설치된 시뮬레이터 앱과 APK에 들어 있는 두 모델 파일은 공개 웹과 SHA-256이 일치했다. 설치 앱의 카페 동선과 실기기 프레임 시간은 미검증이다.

## 2026-12-18 · 필사 카페 Meshy 모델 적용

- Meshy Pro에서 만든 18개 GLB를 내려받아 카페의 책상·가구·건물·뜰에 연결했다. 가구 및 석재의 실제 메시를 원근 시점에서 확인했다.
- 양쪽 방에서 18개 모델이 등장하고, 낮은 그래픽 설정에서 뜰의 면 수가 기존 검증 기준인 3만 5천 면 안에 들어가는지 Flutter에서 확인했다. 창가에서 320×690 및 390×844의 일반·근접 시점을 투영해 꽂힌 펜 다섯 자루의 몸통이 각각 기존 펜 ID로 선택되는지 검사했다.
- 런타임 자산은 메시 179,824바이트, WebP 색 아틀라스 168,026바이트로 합계 347,850바이트다. Dart 포맷과 Flutter 정적 분석을 통과했다.
- 로컬 웹 공개용 빌드에서 Meshy 가구가 흰색으로 보였다. WebGL에 색 아틀라스를 등록하고 아틀라스 가장자리는 반복 샘플링하지 않도록 설정했다. Canvas와 WebGL 모두 동일한 텍스처를 받는다. 펜통 가까이 보기와 책상이 같은 원목색 아틀라스를 쓴다.
- 창가 스탠드와 천장 펜던트의 직접광을 낮췄다. 상판은 Meshy 원본의 원목 색과 나뭇결을 쓰고, 노트 종이와 뜰 조명은 기존 설정에 따른다.
- ADB에 연결된 Android 기기가 없었고 기존 iPhone은 설치 가능한 상태로 연결되어 있지 않았다.

## 2026-12-17 · 《작은 아씨들》 9장 〈메그, 허영의 시장에 가다〉

- 한국어판 9장 150문단과 앱 영어판 143문단을 각 저본과 대조했다.
  이전 한국어판 아홉 버전에서 9장의 문단 시작과 끝 300곳씩 복원을 검사했다.
  앞선 여덟 장은 장마다 대표 위치 한 곳의 복원을 확인했다.
- Dart 포맷과 Flutter 정적 분석, 작품 읽기·삽화 검사 48개를 통과했다.
  작업 커밋의 전체 Flutter 검사는 711개를 통과했다. 로컬 VM에서 웹 전용 검사 1개를 건너뛰었다.
- 로컬과 공개 Chrome의 390×844, 320×640 화면에서 목차로 9장을 열었다.
  이전 판본의 책갈피로 읽던 위치를 열어 한 쪽 넘긴 뒤 새로고침해 같은 쪽으로 돌아왔다.
  두 필사 구절에서 한국어판과 영어판 9장 전문을 열었다. 두 판본 모두
  메그가 꽃을 나눈 뒤 치장하는 장면의 삽화가 28번째 문단 뒤에 나타났다.
  [한국어판 삽화](../output/little-women-chapter-9-20261217/public-390/02a-roses-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-9-20261217/public-roses/04a-english-roses-illustration.png) ·
  [책갈피 복원](../output/little-women-chapter-9-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [필사 구절](../output/little-women-chapter-9-20261217/public-home/02-reviewed-passage.png)
- 구현은 `e5dc8e94`, 공개 배포는 `e5dc8e94`,
  실제 열린 앱 번들은 `4a052b81c7f9dc7d`이다. 공개 한국어판·영어판·
  삽화의 SHA-256은 로컬 자산과 일치했다.
  공개 앱 번들의 SHA-256도 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 Flutter·Chrome 검사와 배포가 성공했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/50067593604)
- iOS·Android 실기기와 독립 번역 감수는 이번에 확인하지 않았다.
  작품의 머리시와 1~9장까지 교정했다.

## 2026-12-17 · 펜통에 꽂힌 펜 바로 고르기

- 320×690과 390×844에서 실제 펜 몸통이 앉은 시점과 가까이 보기에서 각각 선택되는지 검사했다. 펜은 두 시점에서 동일한 3D 위치와 펜통의 자식 ID를 쓴다.
- Flutter 위젯 검사에서 책상에서 꽂힌 볼펜을 바로 고르고, 펜통을 가까이 봤다가 취소하거나 다른 펜을 고른 뒤 쓰던 쪽으로 이어지는 흐름을 확인했다.
- Dart 포맷과 Flutter 정적 분석을 통과했다. 로컬 전체 Flutter VM 검사는 711개를 통과했고 브라우저 전용 1개를 건너뛰었다.
- [GitHub Actions](https://github.com/namsoon00/writing-human/actions/runs/50064627053)에서 최종 변경의 VM·Chrome 검사와 Pages 배포를 확인했다. 공개 웹 빌드 `dbcdd1c4ec229c6b`를 Chrome의 320×690·390×844 터치 뷰포트에서 열어 책상에서 펜 몸통 선택, 가까이 보기에서 같은 펜통의 펜 선택, 책상 복귀 및 필기구 저장을 확인했다. 두 실행 모두 런타임 오류가 없었다.
- iOS·Android 실기기 성능 측정은 이번 검증에 포함하지 않았다.

## 2026-12-17 · 《작은 아씨들》 8장 〈조, 아폴리온을 만나다〉

- 한국어판 8장 94문단과 앱 영어판 91문단을 각 저본과 대조했다.
  이전 한국어판 여덟 버전에서 8장 문단 시작과 끝 188곳씩의 복원을 검사했다.
  앞선 일곱 장은 장마다 대표 위치 한 곳의 복원을 확인했다.
- Dart 포맷과 Flutter 정적 분석, 작품 읽기·삽화 검사 48개를 통과했다.
  작업 커밋의 전체 Flutter 검사는 711개를 통과했다. 로컬 VM에서 1개를 건너뛰었다.
- 로컬과 공개 Chrome의 390×844, 320×640 화면에서 목차로 8장을 열었다.
  이전 판본의 책갈피를 불러와 한 쪽 넘긴 뒤 새로고침해 같은 쪽으로 돌아왔다.
  두 필사 구절에서 한국어판과 영어판 8장 전문을 열었다. 두 판본 모두
  에이미가 조에게 두 팔을 내미는 마지막 문단 뒤에 삽화가 나타났다.
  [한국어판 삽화](../output/little-women-chapter-8-20261217/public-390/02a-reconciliation-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-8-20261217/public-sunset/04a-english-reconciliation-illustration.png) ·
  [책갈피 복원](../output/little-women-chapter-8-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [필사 구절](../output/little-women-chapter-8-20261217/public-patience/02-reviewed-passage.png)
- 구현은 `3df388ab`, 공개 배포는 `3df388ab`,
  실제 열린 앱 번들은 `e35ca3532096b16f`이다. 공개 한국어판·영어판·
  삽화의 SHA-256이 로컬 자산과 일치했다.
  공개 앱 번들의 SHA-256도 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 Flutter·Chrome 검사와 배포가 성공했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/50034871700)
- iOS·Android 실기기와 독립 번역 감수는 이번에 확인하지 않았다.
  작품의 머리시와 1~8장까지 교정했다.

## 2026-12-17 · 《작은 아씨들》 7장 〈에이미의 굴욕의 골짜기〉

- 한국어판 7장 61문단과 앱 영어판 59문단을 각 저본과 대조했다.
  이전 한국어판 일곱 버전에서 7장 문단 시작과 끝 122곳씩의 복원을 검사했다.
  앞선 여섯 장은 장마다 대표 위치 한 곳의 복원을 확인했다.
- Dart 포맷과 Flutter 정적 분석, 작품 읽기·삽화 검사 48개를 통과했다.
  작업 커밋의 전체 Flutter 검사는 710개를 통과했다. 로컬 VM에서 1개를 건너뛰었다.
- 로컬과 공개 Chrome의 390×844, 320×640 화면에서 목차로 7장을 열었다.
  이전 판본의 책갈피를 불러와 한 쪽 넘긴 뒤 새로고침해 같은 쪽으로 돌아왔다.
  두 필사 구절에서 한국어판과 영어판 7장 전문을 열었다. 두 판본 모두
  에이미가 교실에서 라임 꾸러미를 보이는 16번째 문단 뒤에 삽화가 나타났다.
  [한국어판 삽화](../output/little-women-chapter-7-20261217/public-390/02a-lime-parcel-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-7-20261217/public-lime/04a-english-lime-parcel-illustration.png) ·
  [책갈피 복원](../output/little-women-chapter-7-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [필사 구절](../output/little-women-chapter-7-20261217/public-modesty/02-reviewed-passage.png)
- 구현은 `190f574f`, 공개 배포는 `190f574f`,
  실제 열린 앱 번들은 `23e837d37314c259`이다. 공개 한국어판·영어판·
  삽화의 SHA-256이 로컬 자산과 일치했다.
  공개 앱 번들의 SHA-256도 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 Flutter·Chrome 검사와 배포가 성공했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/50029270540)
- iOS·Android 실기기와 독립 번역 감수는 이번에 확인하지 않았다.
  작품의 머리시와 1~7장까지 교정했다.

## 2026-12-17 · 펜통에서 3D 필기구 고르기

- 320×690과 390×844에서 펜통과 여섯 필기구의 실제 메시를 터치 위치에 투영하고, 각 위치가 맞는 물건을 고르는지 검사했다.
- Flutter 위젯 검사에서 펜통을 열고 뒤로 가면 기존 펜과 착석 시점이 남으며, 매끄러운 볼펜을 고르면 같은 시점으로 돌아오고 다음 입력의 잉크 범위에 그 펜이 저장되는지 확인했다. 이전 공간의 볼펜 선택값도 복원했다.
- Dart 포맷과 Flutter 정적 분석을 확인했다. 로컬 전체 Flutter 검사에서 711개가 통과했고 VM에서 웹 전용 검사 1개를 건너뛰었다.
- 배포 소스 `73f75439`의 GitHub Pages 검사와 게시를 완료했다. 공개 번들 `ed3c6a587fafc78a`를 320×690과 390×844 터치 Chrome에서 열어 펜통 진입, 여섯 3D 펜 표시, 취소와 펜 선택 뒤 같은 자리 복귀를 확인했다. 별도의 390×844 로컬 Chrome에서는 브라우저 뒤로가기로 취소했다. iOS·Android 실기기에서의 속도는 이번 검사 범위에 포함하지 않았다. [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/50032588375)

## 2026-12-17 · 《작은 아씨들》 6장 〈베스, 아름다운 궁전을 찾다〉

- 한국어판 6장 47문단과 앱 영어판 44문단을 각 저본과 대조했다.
  이전 한국어판 여섯 버전에서 6장 문단 시작과 끝 94곳씩을 새 위치로 복원했다.
  앞선 다섯 장은 장마다 대표 위치 한 곳의 복원을 검사했다.
- Dart 포맷과 Flutter 정적 분석, 작품 읽기·삽화 검사 48개를 통과했다.
  작업 커밋의 전체 Flutter 검사는 710개를 통과했다. 웹 전용 검사 1개는 로컬 VM 실행에서 건너뛰었다.
- 로컬과 공개 Chrome의 390×844, 320×640 화면에서 목차로 6장을 열었다.
  이전 판본의 책갈피를 복원한 뒤 한 쪽 넘겨 새로고침하고 그 쪽으로 돌아왔다.
  두 필사 구절에서 한국어판과 영어판 6장 전문을 열었다. 두 판본 모두
  베스가 처음 피아노를 치는 17번째 문단 뒤에 삽화가 나타났다.
  [한국어판 삽화](../output/little-women-chapter-6-20261217/public-390/02a-first-notes-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-6-20261217/public-piano/04a-english-first-notes-illustration.png) ·
  [책갈피 복원](../output/little-women-chapter-6-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [필사 구절](../output/little-women-chapter-6-20261217/public-courage/02-reviewed-passage.png)
- 구현은 `83beb37c`, 공개 배포는 `83beb37c`,
  실제 열린 앱 번들은 `99683bf8b7df9e7b`이다. 공개 한국어판·영어판·
  삽화의 SHA-256이 로컬 자산과 일치했다.
  공개 앱 번들의 SHA-256도 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 Flutter·Chrome 검사와 배포가 성공했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/49998003076)
- iOS·Android 실기기와 독립 번역 감수는 이번에 확인하지 않았다.
  작품의 머리시와 1~6장까지 교정했다.

## 2026-12-17 · 《작은 아씨들》 5장 〈이웃이 되어〉

- 한국어판 5장 131문단과 앱 영어판 135문단을 각각 원문 판본과 대조했다.
  이전 한국어판 다섯 버전에서 문단 시작과 끝 262곳씩을 같은 문단의
  위치로 옮겨 확인했다. 앞선 네 장은 장마다 책갈피 한 곳을 골라 각 판본에서 복원했다.
- Dart 포맷과 Flutter 정적 분석, 작품 읽기·삽화 검사 48개를 통과했다.
  작업 커밋의 전체 Flutter 검사는 710개를 통과했다. 1개는 건너뛰었다.
- 로컬·공개 Chrome 390×844와 320×640에서 목차로 5장을 열었다.
  이전 판본의 책갈피를 복원하고 한 쪽 넘긴 뒤 새로고침해 넘긴 쪽으로
  돌아왔다. 두 구절로 양쪽 판본의 5장 전문을 열었다. 열린 창 삽화는
  한국어판 13번째 문단과 영어판 14번째 문단 뒤에 나타났다.
  [한국어판 삽화](../output/little-women-chapter-5-20261217/public-390/02a-open-window-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-5-20261217/public-table/04a-english-open-window-illustration.png) ·
  [책갈피 복원](../output/little-women-chapter-5-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [필사 구절](../output/little-women-chapter-5-20261217/public-neighbor/02-reviewed-passage.png)
- 구현은 `a11098df`, 공개 배포는 `a11098df`,
  실제 열린 앱 번들은 `d5d4d7f79fb56a15`이다. 공개 한국어판·영어판·
  삽화의 SHA-256이 로컬 자산과 일치했다.
  공개 앱 번들의 SHA-256도 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 Flutter·Chrome 검사와 배포가 성공했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/49992068994)
- iOS·Android 실기기와 독립 번역 감수는 이번에 확인하지 않았다.
  《작은 아씨들》은 머리시와 1~5장까지 교정했다.

## 2026-12-17 · 양옆의 책과 가운데 필기구, 차를 다시 우리기

- 승인한 C안으로 창가 책상의 표지 두 권을 떨어뜨리고, 만년필·볼펜·연필의 모양을 가운데 받침에 펼쳤다. 원문은 책상 메뉴에서 열고 노트 위에 종이 띠를 두지 않는다. 겹치지 않는 두 책과 세 필기구, 다구 네 개를 320px와 390px에서 개별 선택했다.
- 다관의 뚜껑을 옆에 놓고, 주둥이에서 이어진 물줄기가 수면에 닿아 물결이 벌어지는 것을 확인했다. 잔을 비울 때 받침과 뚜껑은 남고 잔만 기울었다. 잔 비우기 뒤 남은 차를 따르고, 다관이 비면 같은 찻잎에 물을 부어 다시 우렸다. 재진입에서 잔량·우림·읽던 책·고른 펜을 확인했다.
- 관련 Flutter 묶음 53개와 320px의 차·필사 버튼을 포함한 후속 경로 3개가 통과했다. 로컬 최신 320×690 Canvas 및 390×844 WebGL 화면에서 전체 동선을 터치로 확인했고 브라우저 실행 오류는 없었다. iOS·Android 실기기 조작 검수는 남아 있다.
- [공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49986904262)의 커밋은 `e1dcc1a1`, 스크립트 버전은 `23ea5a06cc2213b2`이다. Flutter 테스트 710개 통과·1개 건너뜀, Chrome 내레이션 6개와 카페·화면 검사 263개 통과를 확인했다. 같은 스크립트를 내려받은 공개 웹의 390×844 Chrome 터치 환경에서 책 두 권과 필기구를 고르고, 찻잎을 우리고 잔을 비워 다시 따르고, 두 번째 우림 상태로 재접속했다. 브라우저 실행 오류는 없었다.

## 2026-12-17 · 《작은 아씨들》 4장 〈짐〉

- 한국어판 4장 67문단을 영어 원문과 대조했다. 앱 영어판의 70문단도
  출처와 대조했다. 이전 한국어판 네 버전에서 문단 시작과 끝 134곳씩을
  같은 문단의 위치로 옮겨 확인했다. 예전 문장으로 담은 모자 구절이
  지금도 같은 장면 설명을 찾는지 검사했다.
- Dart 포맷과 Flutter 정적 분석, 작품 읽기·삽화 검사 48개를 통과했다.
  작업 커밋의 전체 Flutter 검사는 710개를 통과했고 1개를 건너뛰었다.
  배포에 들어간 커밋에서도 정적 분석과 작품 검사 48개를 다시 확인했다.
- 로컬·공개 Chrome 390×844와 320×640에서 목차로 4장을 열었다.
  이전 판본의 책갈피를 복원하고 한 쪽 넘긴 뒤 새로고침해 같은 쪽으로
  돌아오는 것을 확인했다. 두 필사 구절이 양쪽 판본의 4장으로 이어졌고,
  삽화는 한국어판 18번째 문단과 영어판 21번째 문단 직후에 나타났다.
  [한국어판 삽화](../output/little-women-chapter-4-20261217/public-390/02a-winter-path-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-4-20261217/public-hat/04a-english-winter-path-illustration.png) ·
  [책갈피 복원](../output/little-women-chapter-4-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [필사 구절](../output/little-women-chapter-4-20261217/public-window/02-reviewed-passage.png)
- 구현은 `9f1734ce`, 공개 배포는 `e1dcc1a1`,
  실제 열린 앱 번들은 `23ea5a06cc2213b2`이다. 공개 한국어판·영어판·
  삽화의 SHA-256이 로컬 자산과 일치했다.
  공개 앱 번들의 SHA-256도 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 Flutter·Chrome 검사와 배포가 성공했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/49986904262)
- iOS·Android 실기기와 독립 번역 감수는 이번에 확인하지 않았다.
  《작은 아씨들》은 머리시와 1~4장까지 교정했다.

## 2026-12-17 · 《작은 아씨들》 3장 〈로런스가의 소년〉

- 한국어판 3장 129문단을 영어 원문과 대조했다. 앱 영어판은 124문단이다.
  이전 한국어판 세 버전에서 문단 시작과 끝 258곳씩을 같은 문단의
  위치로 옮겨 확인했다.
- Dart 포맷과 Flutter 정적 분석, 작품 읽기·삽화 검사 48개를 통과했다.
  전체 Flutter 검사는 708개를 통과했고 1개를 건너뛰었다. 앞 장의
  구절을 포함한 필사 구절 여덟 편을 검증했다.
- 로컬·공개 Chrome 390×844와 320×640에서 목차로 3장을 열었다.
  옛 책갈피에서 한 쪽 더 넘기고 새로고침해 넘긴 쪽이 다시 열리는 것을
  확인했다. 두 필사 구절은 각 판본의 3장으로 이어졌다. 양쪽 판본의
  39번째 문단 뒤에서 삽화를, 한국어판 마지막 쪽에서 맺음 문장을 확인했다.
  좁은 화면에서 발견한 삽화 바깥 얼룩을 지운 뒤 두 판본에서 다시 열었다.
  [한국어판 삽화](../output/little-women-chapter-3-20261217/public-390/02a-curtain-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-3-20261217/public-names/04a-english-curtain-illustration.png) ·
  [책갈피 복원](../output/little-women-chapter-3-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [필사 구절](../output/little-women-chapter-3-20261217/public-dance/02-reviewed-passage.png)
- 구현은 `67bafc36`, 삽화 투명도 수정은 `326f1a65`, 공개 배포는 `1e709c61`이며
  실제 열린 앱 번들은 `1f8e81fe72d72ca1`이다.
  공개 한국어판·영어판·삽화의 SHA-256이 로컬 자산과 일치했다.
  공개 앱 번들의 SHA-256도 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 Flutter·Chrome 검사와 배포가 성공했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/49982063788)
- iOS·Android 실기기와 독립 번역 감수는 이번에 확인하지 않았다.
  《작은 아씨들》은 머리시와 1~3장을 교정했다.

## 2026-12-17 · 《데미안》 비공개 웹 미리보기와 설치형 판본

- 검토한 판본 ZIP에서 머리말과 1–8장, 삽화 5장을 묶었다. 모바일 위젯 검사에서
  iOS·Android 조건 각각으로 책장 → 작품 둘러보기 → 《데미안》을 열고, 목차의 마지막 장에서
  작품 검색으로 돌아왔다. 웹 릴리스 빌드도 자산 6개 해시가 같았다.
- 로컬에서 웹 릴리스 빌드를 열어 데미안 검색, 머리말 읽기, 목차 아홉 항목과 마지막 장 본문을
  확인했다. Chrome 위젯 테스트는 시간 초과해 실행 중인 릴리스 빌드에서 이 동선을 확인했다.
  작품 카드의 접근성 이름에는 이전 ‘외부 판본 안내’ 문구가 붙지만, 선택하면 한국어 본문이 열린다.
- 위에서 확인한 빌드를 소유자 전용 Sites에 배포했다. 로그인하지 않은 요청은 첫 화면과
  판본 파일 모두 401을 받았고, 공개 GitHub Pages의 판본 파일은 404였다.
  배포 주소의 로그인 화면을 확인했으며 본문 동선 검증은 로컬에서 했다.
  [소유자 전용 미리보기](https://writing-human.giving-box-8515.chatgpt.site/)
- iOS 26.2의 iPhone 16e 시뮬레이터에 미리보기와 같은 앱 소스를 빌드해 설치·실행했다.
  실제 설치 경로의 자산 6개 해시는 판본과 일치했다.
- 아이폰용 개발 서명과 Android APK 서명을 확인했다. 사이트, iOS 시뮬레이터, 아이폰용 앱,
  Android APK 네 빌드의 소스는 `290dfb96`이다. 본문과 삽화 6개 해시가 모두 일치했다.
  Android 10 x86_64 에뮬레이터에 설치하고 앱 프로세스가 시작된 뒤 설치된 APK 해시를
  대조했다. 첫 화면을 기다리는 명령은 시간 초과했다. 연결된 iPhone·Android 실기기가
  없어 실제 기기 설치와 실행은 확인하지 못했다.
- Dart 포맷, Flutter 정적 분석, Worker 테스트 16개와 빌드 도구 테스트 8개를 통과했다.
  전체 Flutter 검사는 707개 통과, 1개 건너뜀, 1개 실패였다. 실패한 카페 복귀 검사는
  작업 중 `main`에 반영된 테스트 수정 `cb43fa74`를 적용해 단독으로 다시 실행했고 통과했다.

## 2026-12-17 · 한 자리에서 읽고 쓰는 창가 책상

- 승인한 눕혀 포개기 시안과 전후 캡처를 대조했다. 왼쪽 다구, 가운데 책 두 권과 원문 쪽지, 앞쪽 노트, 오른쪽 펜 안내가 같은 앉은 시점으로 보이게 했다. 책 표지와 책등의 실제 메시를 각각 누른다. 화면 폭 대비 아래 책의 가로 비율을 320px와 390px에서 확인했다.
- 책상 상단 ‘책 고르기’는 추천 서가를 연다. 책등을 한 번 누르면 작품을 읽는다. 책상 메뉴에 작품 검색·담은 원문·쓰는 책 고르기를 둔다. 읽은 뒤 책상으로 돌아가며, 예전 뜰 방문에 저장한 노트도 창가에서 같은 쪽으로 열었다.
- Flutter 위젯에서 작은 화면의 다구와 책, 원문·노트의 복귀, 책 선택 및 필사 흐름을 확인했다. iOS와 Android 실기기 조작은 검수 범위에 포함되지 않았다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49976988423)에서 Dart 포맷과 Flutter 정적 분석이 통과했다. Flutter 테스트 708개 통과·1개 건너뜀, Chrome 내레이션 테스트 6개와 카페·화면 검사 261개가 통과했다. 로컬 전체 실행에서 남은 두 검사는 이전 다구 거리와 보행 메뉴를 기대한 검사였으며 새 배치와 물건을 직접 누르는 동선으로 갱신해 다시 통과했다.
- 공개 커밋 `cb43fa74`, 스크립트 버전 `10e7e340a716b995`를 확인했다. 동일 스크립트의 로컬 Chrome 320×690 Canvas와 390×844 WebGL, 공개 Chrome 390×844에서 터치로 위 책, 아래 책등, 원문 쪽지와 추천 서가의 다른 작품을 열었다. 같은 책상으로 돌아왔고 새로고침 뒤 읽던 책을 다시 열었다. 세 검사에서 브라우저 실행 오류는 없었다.

## 2026-12-17 · 《작은 아씨들》 2장 〈즐거운 크리스마스〉

- 한국어 2장의 산문 74문단과 두 노래를 영어 원문과 대조했다. 두 노래의
  여덟 행·여섯 행을 유지했다. 이전 두 한국어 판본에서 2장의 문단 시작과
  끝 152곳을 검사해 같은 위치를 가리키는지 확인했다.
- Dart 포맷과 Flutter 정적 분석, 작품 읽기 검사 39개를 통과했다. 전체 Flutter
  검사는 707개 통과, 1개 건너뜀으로 마쳤다.
- 로컬·공개 Chrome에서 폭 390px과 320px으로 목차에서 2장을 열고,
  옛 판본의 책갈피에서 한 쪽 더 넘긴 뒤 새로고침해 같은 쪽으로 복귀했다.
  두 필사 구절에서 양쪽 판본의 2장으로 이동했고, 두 판본 모두 넷째 문단
  직후에 새벽 삽화가 보였다. 2장의 마지막 문장까지 확인했다.
  [한국어판 삽화](../output/little-women-chapter-2-20261217/public-390/02a-dawn-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-2-20261217/public-dawn/04a-english-dawn-illustration.png) ·
  [320px 책갈피 복원](../output/little-women-chapter-2-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [필사 구절](../output/little-women-chapter-2-20261217/public-parcels/02-reviewed-passage.png)
- 구현은 `c4e39fcd`, 공개 배포는 `c4e39fcd`, 실제 열린 앱 번들은 `f3ee487c0a5662f1`이다.
  공개 한국어판·영어판·삽화의 SHA-256을 로컬 자산과 대조했다.
  공개 앱 번들의 SHA-256도 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 Flutter·Chrome 검사와 배포가 성공했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/49974456676)
- iOS·Android 실기기와 독립 번역 감수는 이번에 확인하지 않았다.
  번역 교정은 머리시와 1·2장까지 마쳤다.

## 2026-12-17 · 창가 책상에 포개 놓은 책 두 권

- 아래는 읽던 책이나 원문 찾기, 위는 오늘 펼칠 책으로 눕혀 포갰다. Flutter에서 320×690·390×844 창가 시점으로 위 책 표지와 아래 책등에 닿은 광선이 서로 다른 책 ID를 고르는 것을 확인했다. 윗책을 직접 옮긴 뒤 공간 데이터를 다시 읽으면 지정한 자리에 상판 높이로 놓이는 것을 확인했다.
- 실제 화면을 누르는 Flutter 동선 검사에서 위 책을 열어 구절을 펼치고, 돌아와 아래 책등을 눌러 같은 작품을 다시 열었다. 책을 읽고 돌아올 때 같은 책상 시점과 원고 수를 확인했다. 카메라·재질·카페 동선 등 45개와, 메시 삼각형을 각각 판정하도록 수정 후 다시 실행한 포개기 검사 1개가 통과했다.
- 로컬 Chrome 320×690 Canvas와 390×844 WebGL에서 두 책에 직접 터치했다. 읽기에서 돌아온 뒤 새로고침해 읽던 책이 아래에 복원됐다.
- 전체 빌드를 막았던 SQLite 버전 13 검수 파일에는 후속 판본에서 추가한 책별 쓰기 도구 열이 남아 있었다. 검수 파일을 구버전 구조에 맞춘 뒤 쓰던 글과 제목·느낀 점의 실제 파일 마이그레이션 검사를 다시 통과했다. 수정한 검수 파일로 배포 검사를 다시 실행했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49958603406)에서 Dart 포맷과 Flutter 정적 분석을 통과했다. Flutter 테스트 707개 통과·1개 건너뜀, Chrome 내레이션 테스트 6개와 화면·카페 테스트 260개 통과를 확인했다.
- 공개 웹의 배포 커밋은 `e0ff34a5`이며 스크립트 버전은 `981579536fe87a30`이다. 390×844 Chrome 터치 환경에서 위 표지와 아래 책등을 각각 눌러 열고, 책상으로 돌아온 뒤 새로고침해 읽던 책을 복원했다. 브라우저 실행 오류는 없었다.
- iOS와 Android 실기기 조작 검수는 남아 있다.

## 2026-12-17 · 《작은 아씨들》 머리시와 1장 〈순례자 놀이〉

- 머리시 12행과 한국어판 1장 99문단을 영어 원문과 대조했다. 앱 영어판 1장은
  94문단 그대로이고, 두 판본 전체는 각각 48개 항목과 47장이다.
  기존 판본의 문단 시작과 끝 102개 지점에서 같은 읽기 위치로 옮겨지는지
  검사했다. 2장 이후에는 글자 위치가 그대로 이어진다.
- Dart 포맷과 Flutter 정적 분석, 관련 검사 48개를 통과했다. 전체 Flutter
  검사는 707개를 통과했고 1개를 건너뛰었다. SQLite 버전 기대값, 버전 13
  검사 파일의 필드 구성, 카페 글꼴 기대값을 맞췄다. 실제 SQLite 검사 파일을
  열었고, iOS·Android 위젯 변형에서 나눔명조 선택과 이어쓰기를 확인했다.
- 로컬과 공개 Chrome에서 두 필사 구절을 찾아 1장 전문과 영어판으로 이동했다.
  390×844와 320×640에서는 예전 판본의 책갈피를 읽고, 한 쪽을 더 넘긴 뒤
  새로고침해 그 쪽이 다시 열리는 것을 확인했다. 1장 끝 문장까지 확인했다.
  난롯가 삽화는 한국어판 여섯째 문단과 영어판 다섯째 문단 바로 뒤에 표시됐다.
  [한국어판 삽화](../output/little-women-chapter-1-20261217/public-390/02a-hearth-illustration.png) ·
  [영어판 삽화](../output/little-women-chapter-1-20261217/public-presents/04a-english-hearth-illustration.png) ·
  [베스의 대사가 있는 필사 구절](../output/little-women-chapter-1-20261217/public-presents/02b-beth-at-the-end-of-the-excerpt.png) ·
  [320px 책갈피 복원](../output/little-women-chapter-1-20261217/public-320/04-earlier-bookmark-restored.png)
- 구현은 `c2c77f58`, 공개 배포는 `e0ff34a5`, 실제 열린 앱 번들은
  `981579536fe87a30`이다. 공개 앱 번들과 한국어판 `4069171d0e320b40`, 영어판,
  삽화 `4b1e0532fcd28b0f`의 SHA-256이 같은 커밋의 로컬 빌드와 일치했다.
  GitHub Pages의 전체 Flutter 검사와 Chrome 검사도 통과했다. [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/49958603406)
- 이번에는 iOS·Android 실기기와 독립 번역 감수를 검증하지 않았다.
  《작은 아씨들》 2장 이후의 원문 대조는 다음 작업으로 남겼다.

## 2026-12-17 · 사진 원문 확인의 본문 스크롤

- Dart 포맷과 Flutter 정적 분석을 통과했다. 원문·사진 필사 검사 86개를 통과하고,
  제목 간격 조정 뒤에는 폭 320px에서 제목 한 줄, 고정 조작부, 떨어진 문장 사이의
  선택 범위와 저장 결과를 다시 검사했다. 기존 필사 쪽의 본문과 선택은 유지됐다.
- 로컬과 공개 웹의 Chrome 390×844·320×640에서 시험 사진을 인식해 긴 초안을
  만들었다. 본문 가운데를 위로 쓸어 올려 위·아래 버튼의 좌표를 대조했다.
  필사하기로 펼친 빈 쪽, 고른 글과 사진은 새로고침 뒤에도 유지됐다.
  iOS·Android 실기기는 이번에 검수하지 않았다.
- GitHub Pages 전체 Flutter·Chrome 검사와 배포에 성공했다. 공개 커밋은
  `af6079d2`, 앱 번들은 `7fa1ddd415ac3812`이다.
  공개 부트스트랩과 앱 번들의 SHA-256을 대조했다.
  [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49953647739)

## 2026-12-17 · 기울어진 책 사진의 글줄 선택

- Dart 포맷, Flutter 정적 분석, 사진·원문 검사 79개를 통과했다. 이미지의
  원근 변환을 넣은 위젯 검사에서 인접 줄의 수평 경계 안에 떨어지는 지점을
  눌러도 실제로 누른 글줄이 선택됐다. 반대 방향의 기울기와 들여쓴 첫 줄,
  손잡이 이동, 다시 읽을 때 선택 바깥의 픽셀이 제외되는 동작을 검사했다.
- 로컬 Chrome 390×844와 320×690에서 합성 책 사진을 올려 실제 글자 인식을
  실행했다. 320px은 앱을 연 뒤 화면 폭을 줄였다. 오른쪽에서 첫 줄과 마지막 줄을
  누르고 끝 손잡이를 위로 움직인 뒤 고른 두 줄만 필사에 담았다. 새로고침해
  같은 원문과 필사 쪽이 열렸고 저장된 원본 파일은 업로드 파일과 일치했다.
  시험 문장의 ‘씁니다’는 ‘쓰다’로 인식됐다.
- iOS·Android 실기기와 모바일 Safari는 이번 검수 범위에 포함되지 않았다.
- 공개 Chrome 390×844에서 사진을 다시 올려 같은 두 줄을 골라 담았다. 끝 손잡이를
  움직이자 앞 줄로 이동했고, 새로고침 뒤에도 같은 필사 쪽과 원문이 열렸다. 원본
  파일의 SHA-256을 업로드 파일과 대조했다. 배포 환경의 전체 Flutter·Chrome 검사와
  GitHub Pages 배포가 통과했다. 구현은 `eac8dc8d`, 배포는 `af6079d2`, 공개 앱
  번들은 `7fa1ddd415ac3812`다. [배포 결과](https://github.com/namsoon00/writing-human/actions/runs/49953647739)

## 2026-12-17 · 책별 쓰기 도구와 쪽 넘김

- 합성 기록 두 권으로 확인했다. SQLite 18에서 19로 올리면 기존 책은 서재 값을 따르고,
  바꾼 항목은 책에 저장됐다. 기존 문장과 휴지통의 잉크, 새로 덧붙인 글자의 잉크를
  각각 대조했다. 저장소를 닫아 다시 열고 백업을 읽은 뒤 책 설정과 글을 확인했다.
- 한 책에서 서로 다른 설정을 바꾼 두 동기화 사본을 항목별로 병합했다.
  동기화 서버의 저장 형식 검사는 15개가 통과했다.
- 모바일 폭 Chrome에서 넘기던 글이 쪽이 열릴 때 위로 4px 이동했다. 데스크톱의
  기본 입력칸 밀도에서 생긴 여백 차이를 없앴다. 328px에서 나눔고딕 27로 쓴
  한글·영문·기호를 검사했다. iOS·macOS 설정의 Flutter 검사에서 드러난 쪽과
  편집기의 화면 좌표가 일치했고 저장된 선택 영역이 유지됐다.
- 도구 화면에서 다른 책을 열면 기본 크기, 같은 책을 열면 고른 크기가 표시됐다.
  책을 기본값으로 되돌릴 수 있었고, 확대 제스처 이후와 앱을 다시 열었을 때도
  본문과 커서가 유지됐다. Dart 포맷 및 Flutter 정적 분석을 통과했다.
- 배포 전 전체 검사에서 SQLite 4·13 검수 데이터와 카페 글꼴의 기대값을 현재
  동작으로 맞췄다. 카페의 원문 복귀·커서·한글 조합 검사는 iOS·Android 설정의
  Flutter와 Chrome에서 통과했다. 버전 4·13에서 업그레이드한 SQLite 파일도 다시 열었다.
- 공개 Chrome 390×844에서 한 책의 잉크·글꼴·크기 27을 바꾸고 다른 책의 기본 크기
  20을 확인했다. 다시 열기와 기본값 복원을 확인했고, 이미 쓴 글의 잉크와 선택 범위가
  보존됐다. 쪽을 끌어 열어 둔 화면과 전환 뒤의 같은 구간에서 여섯 줄의 어두운 글자
  픽셀 4,558개가 같은 위치였다.
- 배포 커밋은 `e0ff34a5`, 공개 앱 번들의 SHA-256 앞 16자리는 `981579536fe87a30`이다.
  GitHub Pages의 전체 Flutter 검사 707개, Chrome 검사 260개, 웹 낭독 검사 6개를
  통과했고 Flutter 검사 1개는 건너뛰었다. [공개 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49958603406)
- iOS·Android 실기기 조작은 별도 검수 범위다.

## 2026-12-17 · 창가 책상 정리와 도자기 펜꽂이

- 책상 위 두 권, 원문 쪽지와 노트, 다구 받침, 펜꽂이를 실제 창가 시점의 320×690·390×844 Flutter 화면에서 확인했다. 두 자루가 작은 화면 안에 각각 보이도록 펜꽂이 위치와 구도를 조정했다.
- 창가에서 추천 책을 열어 구절을 펼치고, 같은 책상으로 돌아와 왼쪽의 읽던 책을 다시 여는 동작을 검사했다. 추천 서가에서 책을 읽고 돌아왔을 때에도 시선을 유지한다. 책을 읽는 것만으로 필사 기록을 생성하지 않았다.
- 꽂힌 볼펜·연필을 선택하면 노트 옆 펜이 교체되고 기존 펜은 같은 칸에 들어갔다. 공간 데이터의 왕복에서 펜 종류와 꽂는 순서를 확인했다. 잉크와 작성 기록은 별도로 유지됐다. 펜꽂이 몸체의 시필, 찻잔의 사용, 공간 배치·저장 복귀도 검사했다.
- 로컬 Chrome 320×690 Canvas와 390×844 WebGL에서 실제 터치 입력으로 펜 두 종류를 연달아 교체했다. 오른쪽 책을 읽고 자리로 돌아온 뒤 새로고침해 노트 옆 펜과 읽던 책이 복원되는 것을 검사했다.
- 배포 전 전체 검사에서 펜꽂이의 조작 판정과 차 받침의 메시 소속 문제가 드러났다. 펜꽂이의 조작 기준을 몸체 안에 두고, 차 받침을 상판과 분리된 메시로 등록했다. 카메라와 목재·도자기 재질 회귀 검사 17개가 통과했다.
- Dart 포맷, 정적 분석과 로컬 Flutter 60개를 통과했다. GitHub Pages에서 Flutter 696개, Chrome 259개, 웹 낭독 6개가 통과했고 Flutter 1개는 기존 실행 조건으로 건너뛰었다. 구현 커밋은 `48b2868d`, 공개 배포 커밋은 `8b010f8f`, 공개 앱 번들의 SHA-256 앞 16자리는 `5f3dbc7ec012a8cb`다. 공개 Chrome 390×844에서 터치로 볼펜과 연필을 교체하고 책을 열었다. 새로고침 뒤에도 연필과 읽던 책이 같은 자리에 있었다. [배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49947247275)
- iOS와 Android 실기기 조작 검수는 남아 있다.

## 2026-12-17 · 전문 쪽수와 책장 끝 스크롤

- 쓰는 책을 마지막 선반에서 길게 눌러 첫 선반 앞에 놓고 배치를 되돌렸다.
  가장자리에서 프레임을 진행하는 동안 저장하지 않으며, 옮긴 뒤에도 활성 쪽과 글·커서가 유지됐다.
- 작품 순서 목록의 아래쪽 항목을 ‘맨 앞으로’ 보내고 스크롤 중간 위치와 도착 위치를 확인했다.
  ‘완료’를 누르기 전에는 배열을 저장하지 않았다.
- 《데미안》 한국어 전문을 포함한 비공개 판본의 iOS·Android 조건 위젯 검사에서
  머리말을 열고 목차에서 마지막 장으로 이동했다. 일반 판본의 출처 안내도 확인했다.
- 로컬 Chrome과 공개 웹의 390×844·320×690에서 여러 선반을 지나 실험용 책을
  맨 앞에 놓았다. 손이 제목 영역에 있는 동안 위로 움직였고, 놓기 전까지는 저장하지 않았다.
  두 크기 모두 아이콘이 없는 쪽수로 목차를 열고 같은 쪽으로 돌아왔다.
- Dart 포맷·Flutter 정적 분석과 전문·책장 위젯 검사 55개를 통과했다.
  공개 배포 `af6079d2`는 Flutter 701개 통과·1개 건너뜀, Chrome 259개·낭독 6개 통과다.
  실제 공개 부트스트랩과 앱 번들의 해시를 대조했다. 앱 번들은 `7fa1ddd415ac3812`다.
  공개 배포에서 데미안 국내 판본 전용 파일 주소는 404를 반환했다.
  [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49953647739)
- `8b010f8f`의 완역 수록 iOS 시뮬레이터 앱을 설치하고 실행했다. 설치된 번들의
  전문·삽화 6개 파일 지문과 소스 번호를 대조했다. iPhone 16 Pro는 연결 불가 상태여서
  실기기 설치와 실행은 확인하지 못했다.
  공개 배포 `af6079d2`와 같은 소스로 완역 포함 개발 서명본을 만들고, 판본 읽기 검사
  2개와 본체·공유 확장 서명, 6개 번들 자산 및 iPhone 16 Pro 프로비저닝을 확인했다.
  설치본은 비공개 폴더 `output/demian-ko-20261209/native-edition/iphone-reader-af6079d2-20261217/`에 두었다.


## 2026-12-17 · 짧은 화면의 글 보존과 사진 인식

- 로컬 릴리스 Chrome 320×360과 320×640에서 일반 종이의 세로 터치를 확인했다. 320×360에서 기존 합성 본문 1,641자를 스크롤해도 범위 선택이 생기지 않았다. 입력 중에는 커서에 새 글자 3개가 추가됐고, 읽고 있던 글은 스크롤만 했다가 종이를 눌러 쓰기 시작했다. 새로고침 뒤 쪽과 1,644자 본문이 복원됐다. Chrome 위젯 검사에서는 세로 스크롤 뒤에도 길게 눌러 글을 선택할 수 있었다.
- 고정 사진의 실제 웹 OCR에서 ‘여덟 번째’와 ‘아홉 번째’를 확인했다. 자동 보정은 OCR 결과의 독립된 순서 표현에 적용한다. 원본 사진의 식별자, 구절과 필사 쪽을 재실행 뒤 대조했다. 단위 검사에서 원본 좌표·인식 신뢰도와 직접 들어온 문장이 유지되는지 확인했다.
- Dart 포맷, Flutter 정적 분석, 원문·책 장식·쪽 이동 Flutter 검사 44개와 Chrome 이동 검사 6개가 통과했다. 320px 장식 목록에서 ‘포도’와 ‘올리브’가 각각 한 줄에 표시되는 기존 검사도 통과했다. iOS·Android 실기기와 모바일 Safari는 별도 검수 범위다.

- 소스 `8973870a`의 로컬 전체 Flutter 검사 696개가 통과했다. 웹 전용 검사는 기본 실행에서 건너뛰고 Chrome에서 통과했다. GitHub의 Flutter·Chrome 검사와 Pages 배포가 성공했다. 공개 번들 `877d939bd89f47d2`가 로컬 릴리스의 SHA-256과 일치했다. [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49942369703)
- 공개 Chrome 320×360에서 읽다가 스크롤하면 본문과 커서가 유지됐고, 입력 중에 스크롤하면 세 글자가 기존 1,641자를 건드리지 않고 추가됐다. 새로고침과 가로로 쪽을 넘겼다 돌아오는 경우에도 쓴 글이 남았다. 공개 Chrome 390×844에서 실제 사진의 교정된 인식 결과와 원본 사진 식별자, 다시 열린 필사 쪽을 확인했다.

## 2026-12-16 · 창가 다구 배치와 우리기 동작

- Dart 포맷과 Flutter 정적 분석을 통과했다. 카페 동작·물건·조작·복귀 검사 53개가 통과했다. 기본 배치와 한 줄 책갈피 배치에서 찻잔 왼쪽의 주전자, 다관과 화병의 간격, 기존에 저장한 물건 배치의 복원을 확인했다.
- 390×844의 Flutter 캡처에서 찻잎을 담고 물을 부어 우린 뒤 잔에 따르는 순서를 확인했다. 동작 동안 시선이 다구 가까이 향하고 책상 구도로 돌아온다. 우리기 경과에 따라 물빛과 찻잎 모양이 달라지는지 별도로 검사했다.
- 로컬 릴리스 빌드 `44f3e99477db4167`의 Chrome 320×690 Canvas와 390×844 WebGL에서 터치로 차를 우리고 따라 마셨다. 두 화면 모두 새로고침 후 다관 3모금과 찻잔 2모금을 복원했다. 루이보스를 우린 390×844의 WebGL에서는 물빛이 밝은 색에서 적갈색으로 바뀌고 김이 오르는 화면을 확보했다.
- 차가 우러나는 동안 창가 원문을 펼치고 같은 책상으로 복귀했다. 원문을 읽기 전후 우리는 시각과 다관의 6모금이 유지됐고, 같은 자리에서 잔에 따를 수 있었다.
- 추천 서가 직접 꽂기 테스트와 가구 배치 테스트가 이전 조작 위치와 기본 좌표를 참조해 빌드를 막았다. 두 검사를 새 위치에 맞춘 뒤 해당 책장 검사 1개와 카페 배치·동작 검사 23개를 다시 통과했다.
- GitHub Pages에서 Flutter 695개, Chrome 258개, 웹 낭독 6개가 통과했다. 배포 커밋은 `f65c4fbe`이고 공개 앱 번들 `44f3e99477db4167`은 로컬 빌드와 일치했다. 공개 Chrome 390×844에서 루이보스를 담고 물을 붓고 우려 같은 잔에 따랐다. 한 모금 마신 뒤 새로고침해 다관 3모금과 잔 2모금을 복원했다. [배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49806433095)
- 구현 커밋은 `09e59cc2`다. Android와 iOS 실기기 조작은 이번 검수 범위에 포함되지 않았다.

## 2026-12-16 · 작품을 선반에서 옮기기와 되돌리기

- Dart 포맷과 Flutter 정적 분석을 통과했다. 책장·이동·검색·저장 검사 49개가
  통과했다. 작품을 다른 선반에서 맨 앞으로 옮기고 되돌리거나, 그대로 두고
  앱을 다시 열었다. 내 책장과 작품 책장의 안내가 5초 뒤 사라지는지 확인했다.
- 로컬 및 공개 웹의 Chrome 390×844·320×690에서 임시 기록과 터치 입력으로 내 책장과
  작품 책장의 책을 옮겼다. 두 책장에서 안내가 사라지고, 안내가 있는 동안에는
  실제로 되돌릴 수 있었다. 짧게 눌러 노트를 열었으며, 새로고침 뒤에도 작품
  순서와 기존 본문·쪽 ID가 유지됐다. iOS·Android 실기기는 검수하지 않았다.
- GitHub Pages에서 전체 Flutter·Chrome 검사와 배포가 성공했다. 기능 배포 커밋은
  `918f15f0`이고 공개 부트스트랩과 앱 번들의 SHA-256을 대조했다.
  공개 앱 번들은 `d7c2dd4efd0c170b`다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49799990447)

## 2026-12-16 · 작품 읽기의 쪽수와 책장

- Dart 포맷과 Flutter 정적 분석, 전문·책장·삽화 Flutter 검사 64개를 통과했다.
  320px와 390px에서 쪽수로 목차를 열고 장 또는 쪽 번호를 선택했다. 뒤로 갔을 때 같은 쪽과
  도구 상태가 이어졌다. 도구를 접거나 책을 꽂아도 본문의 위치와 쪽 경계가 유지됐다.
  판본별 책갈피와 책장에서 빼기, 카페의 전문 읽기와 구절 긋기도 검사했다.
- 이동·원문 담기·카페 복귀 검사 87개와 카페 책장에서 작품을 꽂고 구절을 가져오는
  Flutter·Chrome 검사, 창가 찻잔의 기준 위치를 사용한 가구 이동 검사를 통과했다.
- 공개 웹의 390×844·320×690 Chrome에서 《비밀의 화원》을 열었다. 도구를 접은 채
  목차를 열고, 화면 뒤로가기와 브라우저 뒤로가기로 읽던 쪽에 복귀했다. 다음 장을 골라
  책장에 꽂은 뒤 새로고침하고 같은 장의 첫 쪽에서 이어 읽었다. 기존 필사 원고와 활성 쪽을 보존했다.
- 소스 `f65c4fbe`의 Flutter 695개·Chrome 258개·낭독 6개 검사와 GitHub Pages 배포가
  성공했다. 공개 부트스트랩과 앱 번들의 해시를 각각 확인했다. 앱 번들은
  `44f3e99477db4167`이다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49806433095)
- 설치형 iOS·Android 실기기 동작은 이번 검수 범위에 포함되지 않았다.

## 2026-12-16 · 책장 자리와 작품 순서

- Dart 포맷과 Flutter 정적 분석을 통과했다. 책장·검색·이동·저장 검사 48개, 놓을 자리 표시를 다듬은 뒤 재실행한 검사 3개가 통과했다. 짧게 누르기와 스크롤, 길게 누르고 움직이지 않기, 가장자리 스크롤 중 입력 취소, 다른 선반에 놓기와 되돌리기, 저장 실패 뒤 재시도를 검사했다.
- 로컬과 공개 웹의 390×844, 320×690 Chrome에서 시험용 책을 실제 터치로 옮기고 되돌렸다. 짧게 눌러 기존 노트를 열었으며 본문과 쪽 ID를 보존했다. 작품을 골라 맨 앞으로 보낸 뒤 새로고침해 같은 배열을 확인했고, 작품 순서 화면에서 손잡이를 끌어 다른 위치에 놓고 저장했다.
- 실제 SQLite 파일을 닫고 다시 열어 작품 순서와 기존 본문·쪽·커서·스크롤을 확인했다. JSON과 로컬 백업 복원, 계정 동기화 시 기기의 작품 순서 보존을 검사했다. 실기기 터치와 화면 읽기는 이번 검수 범위에 포함되지 않았다.
- GitHub Pages의 전체 Flutter·Chrome 검사와 배포가 성공했다. 기능 커밋은 `0bf8ba20`, 놓을 자리 표시를 다듬은 공개 배포 커밋은 `11ce76af`다. 공개 부트스트랩과 앱 번들의 SHA-256을 대조했다. 공개 앱 번들은 `e887dffba79a6575`다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49779715696)

## 2026-12-16 · 창가 책상의 차 우리기

- 창가에서 찻잎을 고르고, 주전자로 다관에 물을 붓고 우린 다음, 같은 받침에
  둔 잔에 따라 마시는 경로를 검사했다. 차 열두 종류의 산지, 향과 맛, 만드는 법,
  실제 온도와 시간, 카페인 정보를 담았다. 집에서 우리는 기준의
  [근거](architecture.md#콤팩트한-필사-카페와-읽기-자리)를 확인했다.
- Flutter 테스트에서 320×690과 390×844의 창가 시점으로 다관·주전자·찻잔을
  누를 수 있음을 확인했다. 애니메이션 중간 프레임에서 주둥이가 화면 안에
  남고 물줄기가 잔 가운데에 닿는지 캡처했다. 잔은 마시기 시작 후 4.55초와
  5.50초에 받침 위에 있고 6.1초 동작을 마치면 원래 위치에 닿았다.
  이는 Flutter 테스트에서 시간을 직접 진행한 결과다.
- 로컬 Chrome 390×844와 320×690 Canvas 경로에서 빈 잔, 찻잎 선택,
  다관에 6모금, 찻잔에 3모금, 한 모금을 마신 뒤 잔에 2모금과 다관에 3모금이 남는 순서를 검사했다.
  새로고침하고 다시 창가에 들어와 호지차와 두 용기의 양을 확인했다.
  이후에 적용한 화면 가장자리와 동작 속도 조정은 별도의 Flutter 프레임 검사로 확인했다.
- 최종 Dart 포맷과 정적 분석을 통과했다. 카페 동선, 차 모델, 원문 해설과 삽화
  Flutter 검사 54개가 통과했다. 초반 전체 로컬 실행 중 원문 소스와 빌드 자산이
  함께 바뀌어 실패한 항목은 소스를 고정하고 관련 파일을 다시 검사해 통과했다.
- Android 설치 파일은 `c0a5d564`를 담고 있으며 APK에 기록된 버전과
  해시 및 서명을 확인했다. Android와 iOS 실기기에서 설치하고 조작하는 검사는 남아 있다.
- [GitHub Pages 검사](https://github.com/namsoon00/writing-human/actions/runs/49774482585)에서
  Flutter 691개, Chrome 257개, 낭독 6개가 통과했다. 공개 주소의 번들 해시는
  `c29f6966b3e3fbec`이고 Android 설치 파일과 배포 원본은 모두 `c0a5d564`다.
  공개 Chrome 390×844에서 호지차를 우리고 따라 마신 뒤 다시 들어왔을 때
  다관 3모금, 잔 2모금이 복원됐다. WebGL에서 물 붓기와 차 따르기,
  한 모금 마시고 잔을 받침에 놓는 동안 기구의 위치가 바뀌는 프레임을 확인했다.

## 2026-12-16 · 필사 구절의 상황과 여운

- 기존 번역 발췌 52개와 대표 시 19편에 구절의 상황이나 읽으며 느낄 수 있는 점을 작성했다. 한국 소설 발췌에는 기존에 준비한 상황을 사용한다. 대표 세계문학 전체 대목과 대표 시를 순회해 설명이 연결되는지 검증했다. 저장된 〈푸른 카벙클〉 구절의 본문과 출처를 사용해 설명과 삽화가 함께 나오는지 확인했다.
- 시의 설명에는 앱이 참조하는 본문과 [문학광장의 〈유언〉](https://munjang.or.kr/board.es?act=view&bid=0005&list_no=108890&mid=a21400000000), [국사편찬위원회의 〈인형의 집〉](https://contents.history.go.kr/front/hm/view.do?levelId=hm_137_0040), [한국민족문화대백과사전의 〈알 수 없어요〉](https://encykorea.aks.ac.kr/Article/E0035136)와 [〈절정〉](https://encykorea.aks.ac.kr/Article/E0049814)을 참고했다.
- Dart 포맷 검사, Flutter 정적 분석, 상황과 삽화 검사 20개가 통과했다. 전체 Flutter 검사는 GitHub 실행에 맡기고 중복 실행한 로컬 검사를 중단했다. 로컬 Chrome 390×700과 320×700에서 합성 기록으로 같은 필사 쪽을 재현했다. 좁은 화면에서는 설명 칸을 스크롤해 마지막 문장까지 읽을 수 있었다. 두 화면 모두 본문과 커서를 유지했다.
- [GitHub Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/49770021644)의 Flutter 689개, 웹 음성 검사 6개, Chrome 검사 255개가 통과했다. [공개 웹](https://namsoon00.github.io/writing-human/)의 배포 `98614ca0`과 앱 파일 SHA-256 앞 16자리 `47a55138d24e6ae7`을 확인했다. 공개 빌드에서도 같은 대목의 설명과 저장된 입력을 Chrome 390×700에서 대조했다. iOS·Android 실기기 검사는 진행하지 않았다.

## 2026-12-16 · 창가의 한 줄 책갈피

- `495f99c8`의 Dart 포맷, Flutter 정적 분석과 전체 테스트 687개를 통과했다. 로컬 Pages 릴리스 빌드의 앱 실행 파일 SHA-256 앞 16자리는 `5362fea40e3daee8`이다.
- 새로운 Chrome 프로필 320×640과 390×844에서 오늘의 원문을 직접 골라 창가에 남겼다. 새로고침 후 책장을 통해 카페에 재입장하고 쪽지를 열었다. ‘한 단어를 오래 바라보니 하루가 조금 넓어졌다.’에만 밑줄이 표시됐다. 뒤로 가면 같은 자리로 돌아왔고 필사 쪽 수는 0개였다.
- 같은 문장이 두 번 나오는 320×640 Flutter 검수에서 두 번째 문장의 위치로 이동하고 그 범위에만 밑줄을 표시했다. 다른 원문을 고르면 바로 펼쳐 읽을 수 있었고, 저장한 창가 쪽지와 기존 액자 문장을 각각 대조했다.
- [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49766867688)가 성공했고, 공개 실행 파일의 SHA-256은 로컬 파일과 일치했다. [공개 웹](https://namsoon00.github.io/writing-human/)의 새 Chrome 프로필 320×640과 390×844에서 문장 선택·저장·새로고침·재입장·원문 밑줄·같은 자리 복귀를 다시 확인했다. 화면과 결과는 `output/cafe-window-bookmark-20261216/`에 보관했다. iOS·Android 실기기 검수는 남아 있다.

## 2026-12-17 · 《나는 고양이로소이다》 11장과 전권 이름·말투 검수

- 아오조라 문고의 후리가나와 편집 주석을 제외하고 외자를 유니코드로
  읽으면, 일본어 11장 전체 2,245문단이 앱 원문과 각각 일치한다. 이 중
  마지막 668문단을 한국어로 교정했다. 두 판본의 열넷째 문단 뒤에 바둑
  삽화를 두었다. [열한째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-11장)
- 구샤미, 메이테이, 간게쓰 등 반복 명칭 12개의 일본어 표기와 한국어
  대응 문단을 검사했다. 각 장의 고양이 서술과 주요 대사를 골라 말투를
  비교했다. 6장 13문단과 9장·10장 각 한 문단을 교정하고, 기존 일본어
  전문 파일이 바뀌지 않았음을 확인했다.
  [전권 이름과 말투](catalog-translation-review.md#나는-고양이로소이다-전권-이름과-말투)
- 실제 Dart 책갈피 변환에서 직전 판본의 2,245개 문단 시작과 11개 장 끝이
  개정판의 같은 위치에 대응했다. 마지막 장은 판본 1–11의 669개 위치를
  모두 확인했다. 편집판을 기본으로 내보내도 기존 판본별 책갈피 키와 삽화
  좌표가 유지된다.
- 변경 커밋 `21e56756`의 Dart 포맷, Flutter 정적 분석, 관련 테스트 47개,
  전체 테스트 696개(건너뜀 1개), 로컬 웹 릴리스 빌드를 확인했다. 로컬 Chrome
  390×844·320×640에서 한국어판 11장의 삽화, 새로고침 뒤 책갈피와 마지막
  문단을 확인했다. 390×844에서 새 필사 구절 두 편을 통해 양쪽 판본의
  11장을 열고 일본어판 삽화도 확인했다.
- [GitHub Pages 검사와 배포](https://github.com/namsoon00/writing-human/actions/runs/49950477518)가 성공했다.
  교정본을 포함한 배포 커밋은 `4166fd79`이다. 같은 커밋으로
  다시 빌드한 앱 실행 파일 `09e968a36ec1f7fc`, 한국어 본문
  `80d02cc9075f9145`, 삽화 `97befa574175d185`가 공개 파일과
  일치했다. 일본어판도 로컬 파일과 일치했다.
- 공개 Chrome 390×844·320×640에서 목차, 한국어판 삽화, 구판 책갈피
  복원, 다음 쪽, 새로고침과 마지막 문단을 확인했다. 390×844 첫 검사에서
  새 쪽이 보이기 전에 본문을 읽었으므로, 화면과 저장 위치가 함께 바뀔
  때까지 기다려 다시 검사했다. 새 필사 구절 두 편은 양쪽 판본의 11장을
  열었고 일본어판 바둑 삽화도 확인했다.
- 화면 기록 · [한국어판 삽화](../output/i-am-a-cat-chapter-11-20261217/public-390/02a-go-illustration.png) ·
  [일본어판 삽화](../output/i-am-a-cat-chapter-11-20261217/public-palace/04a-japanese-go-illustration.png) ·
  [320px 책갈피 복원](../output/i-am-a-cat-chapter-11-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [마지막 문단](../output/i-am-a-cat-chapter-11-20261217/public-390/06-last-paragraph.png) ·
  [필사 구절](../output/i-am-a-cat-chapter-11-20261217/public-sound/02-reviewed-passage.png)
- iOS·Android 실기기와 독립 번역 감수는 이번 검수 범위에 포함되지 않았다.

## 2026-12-17 · 《나는 고양이로소이다》 10장 교정본과 아침 삽화

- 아오조라 문고와 앱 일본어판 10장의 418문단이 후리가나·외자·공백을 정리한
  뒤 모두 일치했다. 한국어 10장 418문단을 교정하고 두 구절을 골랐다.
  양쪽 판본의 여덟째 문단 바로 뒤에 구샤미 부부의 아침 삽화를 배치했다.
  [열째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-10장)
- 실제 Dart 책갈피 변환으로 판본 1–10의 418개 문단 시작과 장 끝이 판본
  11의 같은 문자 위치로 옮겨지는지 확인했다. 11장 위치에도 같은 검사를
  적용했다. 변경 전후의 한국어 파일을 비교해 10장만 바뀐 것을 확인했다.
- Dart 포맷, Flutter 정적 분석, 관련 테스트 47개, 전체 테스트 695개와
  로컬 웹 릴리스 빌드를 통과했다. Chrome 320×640·390×844에서 하단
  쪽수로 목차를 열어 10장과 삽화를 확인했다. 구판 책갈피를 복원한 뒤
  한 쪽을 넘기고 새로고침했을 때 그 쪽으로 돌아왔다. 390×844에서 두 필사
  구절을 통해 한국어판과 일본어판 10장을 열고 일본어판 삽화도 확인했다.
- [GitHub Pages 검사와 배포](https://github.com/namsoon00/writing-human/actions/runs/49925231814)가 성공했다.
  배포 커밋은 `75501372`이다. 앱 실행 파일 `8769f21683c2aa7d`,
  한국어 본문 `7c5cbc436198a90b`, 삽화 `af3c474000d63981`의
  SHA-256이 로컬 릴리스 빌드와 일치했다. 일본어 본문도 로컬 파일과 일치했다.
- 공개 Chrome 320×640·390×844에서 목차, 한국어판 10장 삽화, 구판
  책갈피 복원, 한 쪽 넘긴 뒤 새로고침을 확인했다. 390×844에서 ‘기대를
  확인하는 일’과 ‘한밤의 산책’을 열어 한국어판과 일본어판 10장에 이르는
  경로를 검사했고, 일본어판의 아침 삽화도 확인했다.
- 화면 기록 · [한국어판](../output/i-am-a-cat-chapter-10-20261217/public-390/02a-morning-illustration.png) ·
  [320px 책갈피 복원](../output/i-am-a-cat-chapter-10-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [일본어판](../output/i-am-a-cat-chapter-10-20261217/public-hope/04a-japanese-morning-illustration.png) ·
  [필사 구절](../output/i-am-a-cat-chapter-10-20261217/public-night/02-reviewed-passage.png)
- iOS·Android 실기기와 독립 번역 감수는 이번 검수 범위에 포함되지 않았다.

## 2026-12-17 · 《나는 고양이로소이다》 9장 교정본과 서재 거울 삽화

- 아오조라 문고와 앱 일본어 9장의 230개 항목을 대조했다. 한국어 9장을
  교정하고 필사 구절 두 편을 본문에서 골랐다. 두 판본의 열두째 문단 뒤에
  서재 거울 삽화를 배치했다.
  [아홉째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-9장)
- 아오조라 HTML에서 오른쪽에 따로 놓인 편지의 기관·서명 세 행(23·24·30)을
  분리하고 후리가나, 외자와 공백을 정리하자 230개 항목이 모두 일치했다.
  한국어 9장만 바뀌었음을 확인했다. 실제 Dart 책갈피 변환에서 판본 1–9의
  230개 시작 위치와 장 끝이 판본 10의 같은 위치로 복원됐다.
- Dart 포맷, Flutter 정적 분석, 관련 검사 47개, 전체 검사 695개와 로컬
  웹 릴리스 빌드를 통과했다. 로컬 Chrome 320×640·390×844에서 목차로
  9장을 열어 한국어판 삽화와 책갈피 복원을 확인했다. 390×844에서 필사
  구절 두 편을 통해 두 판본의 9장으로 들어가고 일본어판 삽화를 확인했다.
- [GitHub Pages 검사와 배포](https://github.com/namsoon00/writing-human/actions/runs/49913559765)를
  통과했다. 배포 커밋은 `364f8e9d`다. 공개 앱 실행 파일
  `2965f0badb340a6a`, 본문 `e059cf766ab7ccce`, 삽화
  `82043803a17636a1`의 SHA-256이 로컬 릴리스 빌드와 일치했다.
- 공개 Chrome 320×640·390×844에서 하단 쪽수로 목차를 열어 9장과 삽화를
  확인했다. 구판 책갈피를 복원한 뒤 한 쪽 넘기고 새로고침했을 때 읽던
  위치가 유지됐다. 390×844에서 새 필사 구절로 한국어판과 일본어판 9장을
  열었고, 일본어판에 배치된 삽화를 확인했다.
- 화면 기록 · [한국어판](../output/i-am-a-cat-chapter-9-20261217/public-390/02a-study-mirror-illustration.png) ·
  [320px 책갈피 복원](../output/i-am-a-cat-chapter-9-20261217/public-320/04-earlier-bookmark-restored.png) ·
  [일본어판](../output/i-am-a-cat-chapter-9-20261217/public-distance/04a-japanese-study-mirror-illustration.png) ·
  [필사 구절](../output/i-am-a-cat-chapter-9-20261217/public-argument/02-reviewed-passage.png)
- iPhone 실기기 표시와 독립 번역 감수는 미검증이다.

## 2026-12-16 · 《나는 고양이로소이다》 8장 교정본과 대나무 울타리 삽화

- 후리가나와 공백을 정리한 아오조라 문고 8장 183문단이 앱 일본어 본문과
  일치했다. 한국어 8장을 교정하고 필사 구절 두 편을 본문에서 골랐다.
  한국어판과 일본어판의 아홉째 문단 뒤에 같은 삽화를 배치했다.
  [여덟째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-8장)
- 사용자가 짚은 학생의 다리 자세는 아래 가로대를 딛는 발과 위로 드는
  발이 구분되도록 그림에서 다시 잡았다. 자산은 새 경로로 등록했다.
- 실제 Dart 책갈피 변환에서 판본 1–8의 183문단 시작과 장 끝이 판본 9의
  같은 위치로 복원되는 것을 확인했다. 다른 장과 일본어 파일도 대조했다.
- Dart 포맷, Flutter 정적 분석, 관련 검사 47개, 전체 검사 694개와 로컬 웹
  릴리스 빌드를 통과했다. 로컬 Chrome 320×640·390×844에서 8장으로 이동해 수정 삽화,
  구판 책갈피 복원과 새로고침 후의 위치를 확인했다. 390×844에서 필사
  구절 두 편이 양쪽 판본의 8장으로 이어지고 일본어판에서 같은 그림을 보았다.
- 배포 대기 중 목차를 하단 쪽수에서 여는 변경과 카페 기본 배치 검사를
  포함한 통합본 `f65c4fbe`에서도 관련 Flutter 검사 45개를 통과했다.
  320×640·390×844 Chrome에서 하단 쪽수로 목차를 열어 8장을 읽었고, 두
  크기 모두 총 쪽수가 보였다. 두 필사 구절과 양쪽 판본의 삽화도 다시 확인했다.
- [GitHub Pages 검사와 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49806433095)를
  통과했다. 본문 편집 커밋은 `75d51b2f`, 삽화 수정은 `cb6d5d49`,
  두 변경을 담은 배포는 `f65c4fbe`다. 공개 앱 실행 파일
  `44f3e99477db4167`, 한국어 본문 `79060d6a8aaabb15`, 교체 삽화
  `68b3126aed86476d`의 SHA-256이 통합본 빌드와 일치했다.
- 공개 Chrome 320×640·390×844에서 하단 쪽수로 목차를 열어 8장과 수정
  삽화를 확인했다. 구판 책갈피를 복원하고 한 쪽 넘긴 뒤 새로고침해 같은
  위치가 열리는 것을 확인했다. 390×844에서 두 필사 구절의 전문 열기와
  일본어판의 수정 삽화도 확인했다.
- 화면 기록 · [390px 수정 삽화](../output/i-am-a-cat-chapter-8-20261216/public-390/02a-bamboo-fence-illustration.png) ·
  [320px 수정 삽화](../output/i-am-a-cat-chapter-8-20261216/public-320/02a-bamboo-fence-illustration.png) ·
  [일본어판 수정 삽화](../output/i-am-a-cat-chapter-8-20261216/public-boredom/04a-japanese-bamboo-fence-illustration.png) ·
  [필사 구절](../output/i-am-a-cat-chapter-8-20261216/public-bread/02-reviewed-passage.png)
- iOS 실기기 표시와 독립 번역 감수는 미검증이다.

## 2026-12-16 · 《나는 고양이로소이다》 7장 교정본과 목욕탕 삽화

- 아오조라 문고와 앱의 일본어 7장 59문단을 대조했다. 한국어 7장과
  필사 구절 두 편을 교정 본문에 맞췄고, 양쪽 판본의 셋째 문단 뒤에
  고양이의 시선에서 본 목욕탕 창 삽화를 배치했다.
  [일곱째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-7장)
- 정리한 아오조라 문고 원문 59문단은 앱 일본어 7장과 일치했다. 한국어는
  7장만 바뀌었고 일본어 파일은 이전 커밋과 같다. 실제 Dart 책갈피 변환에서
  판본 1–7의 59문단 시작과 장 끝을 판본 8의 같은 위치에 대응시켰다.
- Dart 포맷, Flutter 정적 분석, 관련 검사 47개, 전체 검사 691개와 로컬
  웹 릴리스 빌드를 통과했다. 로컬 Chrome 320×640과 390×844에서 목차로 7장을 열고
  한국어판 삽화, 구판 책갈피와 새로고침 후 위치를 확인했다. 390×844에서
  새 필사 구절 두 편이 두 판본의 7장으로 이어지고 일본어판에도 같은 삽화가
  나오는 것을 확인했다.
- [GitHub Pages의 Flutter·Chrome 검사와 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49774482585)를
  통과했다. 편집 커밋은 `5be37b9d`, 7장 변경을 포함한 배포 커밋은
  `c0a5d564`다. 공개 한국어 본문 `7253e14ace6d7a52`와 삽화
  `7cc8698218cff424`의 SHA-256이 작업 파일과 일치했다. 검수한 브라우저는 배포된 앱 실행 파일
  `c29f6966b3e3fbec`를 불러왔다.
- 공개 Chrome 320×640·390×844에서 목차 이동, 한국어판 삽화, 구판 책갈피
  복원과 다음 쪽을 넘긴 뒤 새로고침했을 때의 위치 보존을 확인했다. 390×844의
  원문 탐색에서 두 필사 구절로 양쪽 판본의 7장을 열고 일본어판 삽화를 확인했다.
- 320px에서 긴 장의 총 쪽수 표시 일부가 말줄임표로 보인다. 독립 감수와 iOS
  실기기 표시 및 배포는 미검증이다.
- 화면 기록 · [390px 한국어판 삽화](../output/i-am-a-cat-chapter-7-20261216/public-final-390/02a-bathhouse-illustration.png) ·
  [320px 책갈피 복원](../output/i-am-a-cat-chapter-7-20261216/public-final-320/04-earlier-bookmark-restored.png) ·
  [390px 일본어판 삽화](../output/i-am-a-cat-chapter-7-20261216/public-art-window/04a-japanese-bathhouse-illustration.png) ·
  [두 번째 필사 구절](../output/i-am-a-cat-chapter-7-20261216/public-class/02-reviewed-passage.png)

## 2026-12-16 · 《나는 고양이로소이다》 6장 교정본과 파나마모자 삽화

- 아오조라 문고와 앱의 일본어 6장 48개 항목을 대조했다. 헌사 두 행과
  시 네 행을 분리하고 외자·후리가나·공백을 정리한 뒤, 차이는 9·15항의
  아오조라 편집자 주석 두 건이었다. 한국어 6장, 필사 구절 두 편과 여덟째
  문단 뒤의 삽화를 반영했다. 다른 장과 일본어 파일은 이전 커밋과 대조했다.
  [여섯째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-6장)
- 실제 Dart 책갈피 변환 코드에서 판본 1–6의 6장 48개 항목의 시작과 장 끝이
  판본 7의 같은 위치로 복원되는지 확인했다.
- 변경한 Dart 파일 여섯 개의 포맷, Flutter 정적 분석, 관련 검사 55개와 전체 검사
  686개, 로컬 웹 릴리스 빌드를 통과했다. Chrome 320×640·390×844에서 6장
  목차 이동, 한국어판 삽화, 구판 책갈피 복원과 새로고침을 확인했다. 390×844에서는
  새 필사 구절 두 편으로 양쪽 판본의 6장을 열고 일본어판 삽화도 확인했다.
- [GitHub Pages의 Flutter·Chrome 검사와 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49763493188)를
  통과했다. 배포 커밋은 `d94d735a`이다. 앱 실행 파일
  `5cbad12cdd0a2747`, 한국어 본문 `2a504acd37a295d6`, 삽화
  `5ad973d0042e3d60`의 SHA-256이 로컬 빌드와 일치했다.
- 공개 Chrome 320×640·390×844에서 6장 목차 이동, 여덟째 문단 뒤의 삽화 및
  구판 책갈피 복원 후 한 쪽을 넘겨 새로고침했을 때의 위치 보존을 확인했다.
  390×844에서 두 필사 구절의 양쪽 판본 연결과 일본어판의 삽화를 확인했다.
  첫 ‘스스로 피워 놓은 불’ 검사에서 ‘원문 담기’ 클릭 뒤 작품 탐색이 열리지
  않아 화면이 뜰 때까지 기다린 뒤 새 프로필에서 다시 확인했다. 320px의 긴
  쪽수는 말줄임으로 표시됐다. 화면과 검사 결과는
  `output/i-am-a-cat-chapter-6-20261216/`에 있다. iOS·Android 실기기 검사와
  독립 번역 감수는 남아 있다.

## 2026-12-16 · 필사 카페 정기 점검 시작

- 한국 시간 월요일 오전 10시에 등록한 이 Mac의 자동화는 착석·원문 읽기·첫 줄·저장·복귀를 매번 확인한다. 최근 변경과 지난 검수 기록에 따라 다른 기능 한 가지를 깊게 살핀다.
- `f696a5af`에서 카페 관련 Dart 파일 81개의 포맷 검사와 Flutter 정적 분석을 통과했다. macOS에서 카페 자동 테스트 262개가 통과했고, Chrome에서 저장소와 WebGL 테스트 2개가 통과했다. WebGL은 SwiftShader 소프트웨어 렌더러를 사용했다.
- 이번 자동 테스트 범위에서 새 버그가 재현되지 않았다. 공개 앱 조작과 iOS·Android 실기기는 이번 실행에서 검수하지 않았다. 지원 범위 내 저사양 기기의 이동 반응·프레임 시간·발열과 실제 한글 조합을 이후 설치형 검수에서 확인한다. [카페 방향 전환 검증](#2026-12-16--카페-방향-전환)

## 2026-12-16 · 《나는 고양이로소이다》 5장 교정본과 봄밤 삽화

- 아오조라 문고와 앱의 일본어 5장을 대조했다. 외자·후리가나·공백을 정리한
  뒤 차이는 205문단의 저본 후리가나에 관한 편집자 주석 한 건이었다. 한국어
  5장 215문단, 필사 구절 두 편, 일곱째 문단 뒤의 삽화를 반영했다. 나머지 장과
  일본어 본문 파일은 이전 커밋과 대조했다.
  [다섯째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-5장)
- 실제 Dart 책갈피 변환 코드에서 판본 1–5의 5장 215문단 시작과 장 끝을
  판본 6의 같은 위치로 복원할 수 있는지 확인했다.
- 변경한 Dart 파일 여섯 개의 포맷, Flutter 정적 분석, 관련 검사 55개와 전체 검사
  686개, 로컬 웹 릴리스 빌드를 통과했다. Chrome 320×640·390×844에서 5장
  목차 이동, 한국어판 삽화, 구판 책갈피 복원과 새로고침을 확인했다. 390×844에서는
  새 필사 구절 두 편으로 양쪽 판본의 5장을 열고 일본어판 삽화도 확인했다.
- [GitHub Pages의 Flutter·Chrome 검사와 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49755762801)가
  성공했다. 배포 커밋은 `f696a5af`이다. 앱 실행 파일
  `781085b1a62f3d35`, 한국어 본문 `2d3c81f0937cc462`, 삽화
  `8d9fdf0923d6bd8f`의 SHA-256이 로컬 빌드와 일치했다.
- 공개 Chrome 320×640·390×844에서 5장 목차 이동, 일곱째 문단 뒤의
  삽화, 구판 책갈피에 이어 한 쪽을 넘긴 뒤 새로고침했을 때의 위치 보존을
  확인했다. 새 필사 구절 두 편은 양쪽 판본의 5장으로 이어졌고 일본어판
  삽화도 확인했다. 320px에서 긴 쪽수에는 말줄임이 표시됐다. 화면과 증거는
  `output/i-am-a-cat-chapter-5-20261216/`에 있다. iOS·Android 실기기 검사와
  독립 번역 감수는 남아 있다.

## 2026-12-16 · 일반 노트의 커서와 밑글씨

- `14af2ecd`에서 키보드를 닫으면 마지막 텍스트 필사 구간의 본문 끝과 직접 지정한 원문 위치를 기준으로 밑글씨를 그린다. 키보드를 열면 쓰는 줄 아래에 커서 기준 원문을 표시한다. 사진을 보며 쓰기, 참고용 원문과 카페의 기존 표시 방식은 유지했다.
- 변경된 Dart 파일의 포맷 검사, Flutter 정적 분석, 로컬 Flutter 전체 686개, 로컬 Chrome 이동 검사 10개가 통과했다. 중간 커서, 양방향 범위 선택, 쪽을 넘겼다가 복귀, 수동 원문 위치, 한글 조합과 키보드 전환을 확인했다. Chrome에서 iOS 대상 설정으로 초점을 유지한 채 화면 높이를 줄였다가 늘려도 하단 원문이 밑글씨로 돌아왔다.
- [GitHub Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/49735826246)의 Flutter 686개, 웹 음성 검사 6개와 Chrome 검사 254개가 통과했다. [공개 웹](https://namsoon00.github.io/writing-human/)에서 성공한 배포와 실행 파일의 SHA-256 앞 16자리 `ff21e29d6603ac7f`를 확인했다.
- 임시 Chrome 프로필에 ‘진달래꽃’ 예시를 넣고 로컬 320×640(역방향 선택)과 공개 웹 390×670(중간 커서)에서 확인했다. 첫 줄로 커서를 옮긴 뒤 화면 높이를 290 줄이면 원문 세 줄이 하단에 보였다. 높이를 복원하면 ‘아름따다 가실 길에’ 뒤부터 옅은 원문이 이어졌고, 마지막 연까지 스크롤해도 본문과 커서가 유지됐다. 화면 크기로 키보드를 모의했다. iOS·Android 실기기 및 실제 키보드 검사는 진행하지 않았다.

## 2026-12-16 · 《나는 고양이로소이다》 4장 교정본과 정원 삽화

- 아오조라 문고와 앱의 일본어 4장을 대조했다. 외자·후리가나·공백을 정리한 뒤
  차이는 162문단의 저본 편집자 주석 한 건이었다. 한국어 4장 208문단을 교정하고
  필사 구절 두 편과 여섯째 문단 뒤의 삽화를 연결했다. 다른 한국어 장과 일본어
  본문 파일을 이전 커밋과 대조했다.
  [넷째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-4장)
- Dart의 실제 책갈피 변환 코드에서 판본 1–4의 4장 208문단 시작과 장 끝을
  판본 5의 같은 위치로 복원할 수 있는지 확인했다.
- 변경한 Dart 파일 여섯 개의 포맷, Flutter 정적 분석, 관련 검사 55개와 전체 검사
  685개, 로컬 웹 릴리스 빌드를 통과했다. Chrome 320×640·390×844에서 목차의
  4장 이동, 한국어판 삽화, 구판 책갈피 복원과 새로고침을 확인했다. 390×844에서
  새 필사 구절 두 편으로 양쪽 판본의 4장을 열고 일본어판 삽화도 확인했다.
- [GitHub Pages의 Flutter·Chrome 검사와 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49734285242)가
  성공했다. 배포 커밋은 `f8603000`이다. 앱 실행 파일
  `3f767560fcc55fc3`, 한국어 본문 `61305ad91e699df1`, 삽화
  `4f95c2debe23e6f7`의 SHA-256이 로컬 빌드와 일치했다.
- 공개 Chrome 320×640·390×844에서 4장 목차 이동, 여섯째 문단 뒤의 삽화,
  예전 책갈피에 이어 한 쪽을 넘기고 새로고침했을 때의 위치 보존을 확인했다.
  새 필사 구절 두 편은 양쪽 판본의 4장으로 이어졌고 일본어판 삽화도 표시됐다.
  320px에서는 하단의 긴 쪽수 표시에 말줄임이 보였다. 기록과 화면은
  `output/i-am-a-cat-chapter-4-20261216/`에 있다. iOS·Android 실기기 검사와
  독립 번역 감수는 남아 있다.

## 2026-12-16 · 《나는 고양이로소이다》 3장 교정본과 기비당고 삽화

- 아오조라 문고 일본어 3장과 앱의 일본어판 31문단을 대조했다. 외자·후리가나·공백을
  정리한 뒤 차이는 31문단에 들어 있는 아오조라 편집자 주석 한 건이었다. 한국어판
  3장 31문단을 교정하고 두 필사 구절을 추가했다. 한국어판 다른 장과 일본어 본문 파일을
  이전 커밋과 대조했다. [셋째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-3장)
- 실제 책갈피 변환 코드에서 판본 1·2·3의 3장 31문단 시작과 장 끝이 판본 4의
  같은 위치에 대응했다. 양쪽 판본에서 삽화가 첫 문단에 연결되고 두 발췌가 3장으로
  이어지는지 테스트했다. 변경 Dart 파일 여섯 개의 포맷과 Flutter 정적 분석을
  통과했고 전문·삽화·오늘의 필사 테스트 55개가 통과했다.
- 로컬 전체 Flutter 테스트 685개와 웹 릴리스 빌드가 통과했다. Chrome 320×640 및
  390×844에서 3장 목차 이동, 삽화가 있는 쪽, 구판 책갈피 복원과 이후 새로고침을
  확인했다. 390×844에서 새 필사 구절 두 편의 양쪽 판본 연결과 일본어판 삽화를
  확인했다.

- [GitHub Pages Flutter·Chrome 검사와 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49715138428)를
  통과했다. 배포 커밋은 `cb9dfb63`이다. 앱 실행 파일
  `3b6036a3b4cb6714`, 한국어 본문 `9e16bc5112b5bacb`와 삽화
  `d6ac8603c5faa904`의 SHA-256이 로컬 빌드와 일치했다.
- 공개 Chrome 320×640·390×844에서 목차로 3장을 열어 첫 문단 끝에 삽화가
  표시되는 것을 확인했다. 구판 책갈피로 돌아가 한 쪽을 넘기고 새로고침해도 새 위치가
  열렸다. 390×844에서 두 필사 구절의 한국어판·일본어판 연결과 일본어판의 삽화
  배치도 확인했다. 검증 기록과 화면은 `output/i-am-a-cat-chapter-3-20261216/`에
  있다. iOS·Android 실기기 검사와 독립 번역 감수는 남아 있다.

## 2026-12-16 · 읽는 책과 쓰는 책, 내 책장에서 원문 담기

- 구현은 `f7cf2c47`, 이동·저장 검사 보완은 `64c43bc3`, 전문을 바로 열 때의 복귀 수정은 `85298361`이다. [첫 실행](https://github.com/namsoon00/writing-human/actions/runs/49696443654)에서 이전 문구나 같은 이름의 다른 버튼을 찾던 6건이 실패했다. 목차와 오늘의 필사 메뉴를 구분하도록 검사와 캡처 도구를 고쳤다. [다음 실행](https://github.com/namsoon00/writing-human/actions/runs/49696715865)에서 전체 검사와 배포가 성공했다.
- 전문으로 바로 들어갈 때 초기화 중에 상위 경로를 조회하는 문제를 위젯 검사로 재현했다. 읽기 화면이 같은 경로를 쓰도록 고치고 ‘행복한 왕자’를 불러오는 중 한 번 뒤로 가면 이전 화면이 열리는지 검사했다. 포맷 검사와 Flutter 정적 분석을 통과했다. 수정 전 컴파일 결과를 사용한 동시 실행은 중단하고 테스트 캐시를 분리했다. 최종 코드에서 로컬 `flutter test --no-pub --concurrency=4` 685개가 모두 통과했다.
- 책장 검색의 읽는 책·쓰는 책 구분, 작품을 꽂거나 뺄 때의 표지 갱신과 쪽 보존, 추천 작품 위치, 원문 사진에 자동 해설과 삽화가 붙지 않는 조건을 확인했다. SQLite 저장·재열기 검사는 로컬 파일을 사용했다.
- 로컬 Chrome 320×640과 공개 Chrome 390×844에서 임시 프로필과 합성 자료를 썼다. 담은 원문에서 한 줄 구절과 작품명·작가를 확인하고 더 보기에서 판본·주소를 확인했다. 원문 담기에서 책장에 꽂은 ‘진달래꽃’을 연 뒤 돌아와 작품 둘러보기의 추천을 확인했다. 읽기 전후 글·쪽, 선택 위치 1–2, 담은 원문 한 건이 유지됐다. iOS·Android 실기기와 실제 독자 대상 검사는 진행하지 않았다.
- `85298361`의 대기 작업이 후속 커밋으로 교체됐다. 해당 변경을 포함한 [최종 Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/49698417851)에서 Flutter 685개, Chrome 음성 검사 6개와 Chrome 화면·카페 검사 253개가 통과했다. [공개 미리보기](https://namsoon00.github.io/writing-human/)에서 성공한 배포 `7dd6144b`와 실행 파일의 SHA-256 앞 16자리 `4dbaaba7e85de077`을 확인했다.

## 2026-12-16 · 《나는 고양이로소이다》 2장 교정본

- 아오조라 문고 일본어 2장과 앱 일본어판은 외자·후리가나·공백을 정리하면
  152문단이 모두 일치했다. 한국어 2장 152문단을 교정하고 두 필사 구절을
  추가했다. [둘째 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-2장)
- Dart의 실제 책갈피 변환 코드로 구판 1·2의 2장 152문단 시작과 장 끝이
  판본 3의 같은 위치에 대응하는지 확인했다. 한국어 1장과 3–11장, 일본어 본문
  파일은 이전 커밋과 대조해 동일함을 확인했다.
- 편집 브랜치에서 변경한 Dart 파일 다섯 개의 포맷과 Flutter 정적 분석,
  전문·삽화·오늘의 필사 테스트 55개를 확인했다.
- 통합 소스 `7dd6144b`의 Flutter 정적 분석, 전문·삽화·오늘의 필사·원문 담기
  테스트 125개와 전체 Flutter 테스트 685개가 통과했다. 로컬 릴리스 Chrome
  390×844·320×640에서 목차로 2장을 열고, 읽던 쪽으로 복귀한 뒤 다음 쪽을
  새로고침해도 같은 쪽이 열리는지 확인했다. 390×844에서 두 필사 구절을 한국어판
  2장과 일본어판 같은 장에서 열었다.
- [GitHub Pages의 Flutter·Chrome 검사와 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49698417851)가
  성공했다. 공개 소스는 `7dd6144b`이며, 앱 실행 파일 `4dbaaba7e85de077`과 한국어
  본문 파일 `4b0773570b076c8e`의 SHA-256이 로컬 검증본과 일치했다.
- 공개 Chrome 390×844·320×640에서 책장의 작품 둘러보기를 통해 2장 본문과 판본
  설명을 확인했다. 구판 2에 저장한 책갈피를 복원하고 한 쪽을 넘긴 상태에서
  새로고침해 같은 쪽이 열리는지 확인했다. 390×844에서 ‘고양이의 일기’와 ‘미케코에게
  가는 길’을 열어 한국어판 및 일본어판 2장에 연결되는지 확인했다.
- 공개 웹 화면과 테스트 기록은 `output/i-am-a-cat-chapter-2-20261216/`에 있다.
  iOS·Android 실기기 검증과 독립 번역 감수는 남아 있다.

## 2026-12-16 · 내 글을 이어 쓴 쪽의 필사 완료 도장

- Dart 포맷 검사와 Flutter 정적 분석, 필사 흐름과 원문 처리 검사 78개를 통과했다. 빈 줄을 두고 내 문장을 쓰면 필사 완료 도장이 원문 끝에 남고, 바로 이어 쓰면 마지막 줄 아래에 두 도장이 나란히 표시되는 것을 확인했다. 내 문장을 지운 뒤에는 필사 완료 도장만 남았다.
- 로컬과 공개 웹의 320×640 및 390×844 Chrome에서 시험용 글을 입력했다. 이어 쓴 뒤에도 필사 완료 도장의 좌표가 같고, 내 문장 도장은 해당 문장의 마지막 줄 아래에 놓였다. 커서를 옮기고 새로고침해도 두 도장과 쓴 글이 유지됐다. 이전 방식으로 저장된 기록을 다시 열어 두 도장이 함께 보이는 것도 확인했다. 모바일 크기 Chrome에서 확인했으며 모바일 실기기 검수는 이번 범위에 포함되지 않았다.
- 첫 Pages 실행에서 Chrome 연결이 끊겨 시작되지 못한 카페 검사 4개 파일을 로컬 Chrome에서 다시 실행했다. 검사 33개가 모두 통과했다. [첫 배포 실행](https://github.com/namsoon00/writing-human/actions/runs/49685816831)
- 후속 GitHub Pages 실행에서 전체 Flutter 및 Chrome 검사와 배포를 마쳤다. 도장 적용 커밋은 `d594364d`이며 공개 배포 커밋은 `e027b3ce`다. 공개 부트스트랩과 번들의 SHA-256을 대조했다. 공개 앱 번들은 `105fa8445497db0f`다. [성공한 배포 실행](https://github.com/namsoon00/writing-human/actions/runs/49688671564)

## 2026-12-16 · 기울어진 원본 사진의 영역 표시와 양끝 손잡이

- Dart 포맷과 Flutter 정적 분석을 통과했다. 원문 등록·사진 필사의 Flutter 검사 75개를 통과했다. 직접 그린 영역의 모서리와 인식 줄의 양끝을 움직여 범위를 바꾸고, 기존 사진·본문·커서를 보존하는 경로를 포함했다.
- 로컬과 공개 Chrome의 320×690·390×780 화면에서 시험용 OCR 줄을 사용했다. 첫 줄과 마지막 줄을 누른 뒤 손잡이 중심에서 벗어난 곳을 잡아 범위를 앞뒤로 한 줄씩 넓혔다. 다시 읽고 저장한 뒤 전체 사진에서 옅은 면과 테두리를 확인했다. 저장한 파일의 SHA-256은 가져온 원본과 같았다. iPhone·Android 실기기 조작 검수는 남아 있다.
- 첨부 사진을 로컬에서 확인해 선택한 글줄의 기울기 약 3.5°를 얻었고, 옅은 영역이 해당 방향을 따르는 것을 Chrome에서 확인했다. 일부러 7° 기울인 시험 사진에서는 로컬과 공개 웹 모두 글자 인식에 보정본을 전달했다. 이 검사는 OCR 입력 경로를 확인한다. 첨부 사진을 로컬 웹 OCR로도 읽어 14줄을 얻었다. 문자 정확도는 따로 측정하지 않았다.
- 배포 서버의 Flutter·Chrome 검사를 통과했다. 공개 배포는 `d5715a3`이며 번들 `3cc81f2b4824d6e6`의 SHA-256을 대조했다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49682408057)

## 2026-12-16 · 《나는 고양이로소이다》 1장 교정본

- 아오조라 문고와 앱의 일본어 1장 33문단을 대조했다. 후리가나·공백을
  걷어 내고 29문단의 그림 문자(譃)를 복원하자 두 본문이 일치했다. 그
  33문단을 한국어 초벌과 처음부터 끝까지 대조해 32문단을 교정했다.
  [첫 장 원문 대조](catalog-translation-review.md#나는-고양이로소이다-1장)
- 실제 Dart 책갈피 변환으로 1장 33문단의 시작과 장 끝이 새 판본의 같은
  위치에 대응하는지 확인했다. 한국어 2–11장과 일본어 파일은 이전 커밋과
  대조했다.
- 변경한 Dart 파일 네 개의 포맷과 Flutter 정적 분석, `git diff --check`를
  통과했다. 전문·삽화·오늘의 필사 테스트 55개와 소스 `12a06308`의 전체 Flutter
  테스트 681개가 통과했다.
- 로컬 릴리스 Chrome 390×844·320×640에서 목차로 1장을 열어 교정 본문과
  판본 설명을 확인했다. 교정 전 책갈피로 돌아온 뒤 다음 쪽을 읽고 새로고침해
  그 쪽이 다시 열리는지 확인했다. 390×844에서는 두 필사 구절을 열어 한국어판
  1장과 일본어판의 같은 장이 이어지는지 확인했다.
- [첫 Pages 검사](https://github.com/namsoon00/writing-human/actions/runs/49685816831)에서
  카페 관련 Chrome 테스트 파일 네 개를 불러오는 중 연결이 닫혀 배포가 건너뛰어졌다.
  같은 파일 네 개를 해당 소스의 로컬 Chrome에서 다시 실행해 테스트 33개가 통과했다.
- 교정본을 포함한 후속 소스 `e027b3ce`에서
  [GitHub Pages의 Flutter·Chrome 검사와 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/49688671564)가
  성공했다. 공개 한국어 파일 `03fdbc84bed3820e`는 교정본과 SHA-256이 일치했다.
  공개 실행 파일 `105fa8445497db0f`는 공개 로더에 표시된 버전과 일치했다.
- 공개 Chrome 390×844·320×640에서 목차, 1장 본문, 판본 설명, 교정 전 책갈피,
  다음 쪽을 읽고 새로고침한 뒤의 복원을 확인했다. 390×844에서는 두 필사 구절에서
  한국어판 1장과 일본어판의 같은 장을 열었다.
- 공개 웹 화면과 테스트 기록은 `output/i-am-a-cat-chapter-1-20261216/`에 있다.
  iOS·Android 실기기 검증과 독립 번역 감수는 남아 있다.

## 2026-12-16 · 카페 방향 전환

- 긴 터치에서 손가락과 조이스틱 중심 사이가 계속 벌어졌다. 150 논리 픽셀을
  위로 민 다음 오른쪽과 아래로 각 40만큼 꺾는 입력으로 다음 프레임의 옆 이동을
  확인한다. 짧은 터치와 중앙 복귀, 취소, 두 손 입력과 다른 손을 남긴 채 멈추는
  동작도 함께 검사한다.
- 진행 방향이 바뀐 직후부터 이동 방향과 시점, 몸의 회전을 따로 확인한다.
  장애물이 없는 평지에서 초당 30·60·120회 간격을 넣고, 목표 방향과 시점의
  차이가 5도 안에 드는 시간을 비교한다. 60회 기준 회전식으로 계산한 시간은
  직각 전환에서 0.68초에서 0.22초, 뒤로 돌 때 1.07초에서 0.38초가 됐다.
  휴대전화 화면에 실제로 표시되기까지의 지연은 이 계산에 포함되지 않는다.
- 이전의 좌우 75도 제한을 넘어 화면을 끌었을 때 직진 경로를 유지하고, 다음
  조작을 시작하면 보던 쪽으로 전진하는지 확인한다. 문 양쪽 남녀 캐릭터의 얼굴과
  머리카락을 1,440가지 시점에서 비교했다. 최소 카메라 깊이는 0.590m였다.
  시야를 넓히면서 물건 가운데를 눌러도 선택되지 않던 경우를 재현해, 양쪽
  삼각형 경계의 오차를 보정했다.
- 변경된 Dart 파일 여섯 개의 포맷과 Flutter 정적 분석을 확인했다. 조이스틱,
  시점, 동작과 렌더링 캐시 관련 Flutter 검사 62개가 통과했다. 연결된 Android
  실기기가 없어 기기에서의 실제 지연 시간은 확인하지 못했다.
- 첫 수정의 로컬 전체 Flutter 검사 680개가 통과했다. Android 10 에뮬레이터에서
  두 손을 쓰면 4.37m 직진하며 약 111도 둘러봤고, 손을 떼면 멈췄다. 그러나 느린
  스와이프는 화면 갱신 기록이 있어도 저장 위치와 각도가 그대로인 경우가 있었다.
  움직이지 않은 표본을 이동 성능 수치에서 제외했다.
- 빈 곳에 손을 대고 5 논리 픽셀만 민 다음 600ms 뒤에 더 밀면 조이스틱이
  나오지 않는 것을 Flutter에서 재현했다. 길게 누르기가 실제 선택 대상 없이
  입력을 가져가던 경로를 수정했다. 수정 후 같은 입력과 늦게 시작한 시선 끌기,
  물건 길게 누르기와 탭 구분을 포함한 조이스틱 검사 24개와 정적 분석이 통과했다.
- Android 10 에뮬레이터 두 코어, 2GB, 720×1440, 화면 배율 2에서 이전 APK
  `5ab28f7b`와 수정 APK `e027b3ce`를 차례로 설치하고 기기 안의 파일 해시를
  대조했다. 일반 스와이프 명령은 보행 대신 위아래 시점만 바뀐 경우가 있어
  가상 멀티터치 장치에 손가락 좌표를 직접 보냈다. 뜰의 같은 지점에서 5 논리
  픽셀을 밀고 0.8초 기다렸다가 전진했을 때 이전에는 제자리였고 수정 후 3.50m
  움직였다. 두 손 조작은 3.77m 직진과 111도 회전이 함께 됐다. 왼손을 뗀 뒤
  오른손만 둔 상태와 양손을 모두 뗀 상태에서 저장한 위치는 같았다.
- 같은 장치에서 위로 150 논리 픽셀을 밀고 2.5초 뒤 오른쪽과 아래로 40씩
  꺾어 2.5초 유지했다. 이전에는 몸과 시점이 약 20도, 수정 후에는 90도 돌았다.
  이때 화면 표시 간격의 중앙값과 95백분위는 이전 32구간에서 194·251ms,
  수정 후 37구간에서 153·218ms였다. 두 버전 모두 모든 구간이 50ms를 넘었다.
  경로가 달라지는 단일 비교이며 소프트웨어 렌더링을 썼다. 이 결과로 저사양
  실기기에서의 프레임 개선이나 끊김 해소를 판단할 수 없다.
- 로컬 Chrome의 조이스틱·가림·캐시·분위기·계절 검사 57개가 통과했다.
  [배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49688671564)에서
  포맷, 정적 분석, Flutter 683개, Chrome 253개와 낭독 6개가 통과했다.
  공개 웹의 스크립트 해시 `105fa8445497db0f`를 대조하고 배포 원본과 설치한
  Android APK에 기록한 커밋이 모두 `e027b3ce`임을 확인했다.
- 공개 주소의 390×844 Chrome에서 뜰에 진입해 기본 경로와 Canvas 강제 경로를
  검사했다. 두 경로 모두 이동 중 시선 약 97도, 이동 손을 뗀 뒤 정지, 빈 곳을
  끌어 제자리에서 약 72도 회전을 확인했다. 최초 책장 진입은 대기 시간이 지나
  재시도했다. Canvas에서 ‘금붕어 연못’ 버튼 위에서 시작한 제자리 회전은
  작동하지 않았다. 물건 버튼은 별도로 탭을 받으므로 화면을 끌 때는 빈 곳을 썼다.

## 2026-12-16 · 〈구릿빛 너도밤나무〉 교정본

- 영어 211문단과 한국어 214개 항목을 처음부터 끝까지 대조해 한국어 203문단을
  교정했다. 필사 구절 세 개를 추가하고 한국어와 영어 두 판본의 같은 편에 연결했다.
  [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-열두째-편-구릿빛-너도밤나무)
- 직전 한국어판에서 214개 항목의 시작과 장 끝이 새 판본의 같은 위치로 옮겨지는지
  Dart의 실제 책갈피 변환 코드로 검사했다. 앞서 교정한 한국어 열한 편과 영어 원문
  자산은 이전 커밋과 대조해 동일함을 확인했다.
- 변경한 Dart 파일 여섯 개의 포맷과 Flutter 정적 분석, `git diff --check`를
  통과했다. 전문·삽화·오늘의 필사 테스트 54개와 소스 `5d1b9829`의 전체 Flutter
  테스트 676개가 통과했다.
- 로컬 릴리스 Chrome 390×844·320×640에서 목차로 열두째 편을 열고 교정 문장과
  판본 설명을 읽었다. 직전 판본의 책갈피를 복원하고 다음 쪽으로 넘어간 뒤
  새로고침해 같은 쪽이 다시 열리는지 확인했다. 390×844에서 새 구절 세 개를
  모두 열어 한국어 본문과 영어 원문의 같은 편으로 이어지는지 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49678789812)의
  전체 Flutter·Chrome 검사와 공개 배포가 성공했다. 공개 소스는 `5d1b9829`이며 앱
  실행 파일 `edbabb6928316180`과 한국어 본문 파일 `19c158a0650e7ce7`의 SHA-256이
  로컬 검증본과 일치했다.
- 공개 Chrome 390×844·320×640에서 목차, 교정 본문, 판본 설명과 이전 책갈피를
  확인했다. 다음 쪽으로 넘어가 새로고침하면 같은 쪽이 다시 열렸다. 390×844에서
  세 필사 구절이 두 판본의 같은 편으로 이어졌다. 자동 입력 응답이 지연된 두 구절은
  Chrome 세션을 하나씩 열어 다시 검사해 통과했다.
- 공개 웹 실행 화면과 테스트 기록은 `output/holmes-copper-beeches-20261216/`에
  있다. iOS·Android 실기기 검증과 독립 번역 감수는 남아 있다.

## 2026-12-16 · 〈녹주석 보관〉 교정본

- 영어와 한국어 각 222문단을 처음부터 끝까지 대조해 한국어 213문단을
  교정했다. 새 필사 구절 세 개를 두 판본의 같은 편에 연결했다.
  [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-열한째-편-녹주석-보관)
- 문단 시작 222곳과 장 끝의 이전 위치가 새 판본의 각 위치로 대응하는지
  검사했다. 영어 자산과 앞 열 편 및 마지막 편의 한국어를 이전 파일과 대조했다.
- Dart 포맷 검사와 Flutter 정적 분석, `git diff --check`를 통과했다.
  전문·삽화·오늘의 필사 테스트 54개가 통과했다.
- 소스 `5b5b10c0`의 전체 Flutter 테스트 676개가 통과했다. 로컬 릴리스 Chrome
  390×844·320×640에서 목차로 열한째 편을 열고 본문과 판본 설명을 확인했다.
  직전 판본의 합성 책갈피를 복원하고 다음 쪽으로 넘어가 새로고침했을 때 같은
  쪽이 열렸다. 390×844에서는 새 구절 세 개에서 한국어판과 영어판의 같은 편으로
  이동했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49670844703)의
  전체 Flutter·Chrome 검사와 공개 배포가 성공했다. 공개 소스 `5b5b10c0`, 실행 파일
  `9293dce4018cdf77`, 한국어 파일 `36a023ad984d7f2b`를 확인하고 두 파일의 SHA-256을
  로컬 릴리스와 대조했다.
- 공개 Chrome 390×844·320×640에서 열한째 편과 판본 설명, 이전 책갈피를 열었다.
  다음 쪽으로 넘어가 새로고침한 뒤에도 읽던 쪽이 다시 열렸다. 390×844에서 세
  필사 구절 모두 한국어 전문과 영어 원문의 열한째 편으로 연결됐다.
- 공개 웹 실행 화면과 테스트 기록은 `output/holmes-beryl-coronet-20261216/`에
  있다. iOS·Android 실기기와 독립 번역 감수는 미검증이다.

## 2026-12-16 · 〈귀족 독신자의 모험〉 교정본

- 영어 226문단과 한국어 228개 항목을 처음부터 끝까지 대조해 한국어 204문단을
  교정했다. 세 필사 구절을 새로 골라 두 판본의 같은 편에 연결했다.
  [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-열째-편-귀족-독신자의-모험)
- 열째 편의 이전 228개 항목 시작과 장 끝에서 문자 위치가 새 판본에 대응하는지
  확인했다. 한국어의 나머지 열한 편과 영어 자산을 이전 판본과 대조했다.
- Dart 포맷 검사와 Flutter 정적 분석, `git diff --check`를 통과했다.
  전문·삽화·오늘의 필사 테스트 54개가 통과했다.
- 소스 `eb1a79c7`의 전체 Flutter 테스트 676개가 통과했다. 로컬 릴리스 Chrome
  390×844·320×640에서 목차로 열째 편에 진입하고 교정 본문과 판본 설명을 확인했다.
  직전 판본의 합성 책갈피를 복원한 뒤 다음 쪽으로 넘어가 새로고침해 그 쪽이
  다시 열리는지 확인했다. 390×844에서 새 필사 구절 세 개로 한국어판과 영어판의
  같은 편을 열었다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49659412937)의
  전체 Flutter·Chrome 검사와 공개 배포가 성공했다. 공개 소스 `eb1a79c7`, 실행 파일
  `b7547122333937d3`과 한국어 파일 `132ceaf9b6171a5f`를 확인하고 두 파일의
  SHA-256을 로컬 릴리스와 대조했다.
- 공개 Chrome 390×844·320×640에서 교정 본문, 판본 설명, 이전 책갈피의 읽던 대목과
  새로고침으로 복원한 다음 쪽을 확인했다. 390×844에서 세 필사 구절을 열어 한국어판과
  영어판의 같은 편으로 이어지는 것을 확인했다.
- 공개 웹 실행 화면과 테스트 기록은 `output/holmes-noble-bachelor-20261216/`에
  있다. iOS·Android 실기기 검증과 독립 번역 감수는 남아 있다.

## 2026-12-16 · 〈기술자의 엄지손가락〉 교정본

- 영어와 한국어 각 176문단을 처음부터 끝까지 대조해 한국어 160문단을 교정했다.
  본문에서 골라 낸 필사 구절 세 개가 한국어판과 영어판의 같은 편으로 연결된다.
  [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-아홉째-편-기술자의-엄지손가락)
- 이전 판본과 영어 자산 및 한국어 나머지 열한 편을 대조했다. 아홉째 편의
  문단 시작 문자 위치 176개와 장 끝이 본문 개정 9→10에서 각각 새 위치로
  옮겨지는지 검사했다.
- 변경한 Dart 파일의 포맷 검사, Flutter 정적 분석, `git diff --check`를 통과했다.
  전문·삽화·오늘의 필사 테스트 54개가 통과했다.
- 소스 `dfdc27ec`의 전체 Flutter 테스트 676개가 통과했다. 로컬 릴리스 Chrome
  390×844·320×640에서 목차를 열어 아홉째 편 본문과 판본 설명을 확인했다.
  직전 판본의 합성 책갈피를 복원하고 다음 쪽으로 넘어간 뒤, 새로고침해 그 쪽을
  확인했다. 390×844에서는 새 필사 구절 세 개에서 한국어 전문과 영어 원문의
  같은 편이 열렸다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49648009320)의
  전체 Flutter·Chrome 검사와 배포가 성공했다. 공개 소스 `dfdc27ec`, 실행 파일
  `17fdb106fef7c7a2`, 한국어 파일 `0915b606e3c18130`을 확인했다. 실행 파일과
  한국어 파일의 SHA-256은 로컬 릴리스와 일치했다.
- 공개 Chrome 390×844·320×640에서 교정 본문과 판본 설명을 열고 이전 책갈피가
  복원되는지, 다음 쪽으로 이동한 뒤 새로고침해 같은 쪽이 열리는지 확인했다.
  390×844에서는 세 새 필사 구절에서 한국어판과 영어판의 같은 편으로 이동했다.
- 공개 웹 실행 화면과 검증 결과는 `output/holmes-engineers-thumb-20261216/`에
  있다. iOS·Android 실기기와 독립 번역 감수는 미검증이다.

## 2026-12-15 · 〈얼룩무늬 띠의 모험〉 교정본

- 영어 251문단과 한국어 254개 항목을 처음부터 끝까지 대조하고 한국어 134문단을
  교정했다. ‘사건의 단서’를 교정하고 필사 구절 두 개를 더했다.
  [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-여덟째-편-얼룩무늬-띠의-모험)
- 한국어 일곱째 편까지와 아홉째 편부터의 문단 배열, 영어 원문 파일을 이전 판본과
  대조했다. 여덟째 편의 각 문단 시작 문자 위치 254개가 본문 개정 7→8→9에서
  같은 문단으로 옮겨지는 것을 확인했다. Dart 포맷 검사, Flutter 정적 분석,
  `git diff --check`를 통과했다.
- 전문·삽화·오늘의 필사 테스트 54개가 통과했다. 두 판본에서 발췌와 연결되는 편,
  ‘사건의 단서’의 삽화, 개정 전 책갈피가 가리키던 문단을 확인했다.
- 소스 `98188676`의 전체 Flutter 테스트 676개가 통과했다. 로컬 릴리스 Chrome
  390×844·320×640에서 목차로 여덟째 편에 진입해 본문과 판본 설명을 확인했다.
  직전 판본의 합성 책갈피를 복원한 뒤 다음 쪽으로 이동하고 새로고침해 같은 쪽을
  확인했다. 로컬 390×844에서 발췌 세 개를 각각 골라 한국어 전문과 영어판의 같은 편이
  열리는 경로를 재현했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49552878574)의
  전체 Flutter·Chrome 검사와 배포가 성공했다. 공개 소스 `98188676`, 실행 파일
  `a0e3fdd43ebc333b`, 한국어 파일 `85309a10109805ad`를 확인하고 실행 파일과
  한국어 파일의 SHA-256을 로컬 릴리스와 대조했다.
- 공개 Chrome 390×844·320×640에서 교정 본문, 판본 설명, 이전 책갈피를 열었다.
  다음 쪽으로 이동한 뒤 새로고침해 같은 쪽을 확인했다. 390×844에서 세 발췌가
  한국어 전문과 영어 원문의 같은 편으로 이어졌다. 첫 ‘같은 것을 보고도’ 검사에서
  실행 스크립트가 이미 열린 검색 결과를 다시 누르려다 멈춰, 별도 Chrome 프로필에서
  같은 경로를 다시 검증했다.
- 실제 화면과 검사 결과는 `output/holmes-speckled-band-20261215/`에 있다.
  iOS·Android 실기기와 독립 번역 감수는 미검증이다.

## 2026-12-15 · 〈푸른 카벙클의 모험〉 교정본

- 영어와 한국어 각 214문단을 대조하고 한국어 104문단을 교정했다. 기존 ‘낡은 모자’
  발췌를 교정하고 두 구절을 추가했다. [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-일곱째-편-푸른-카벙클의-모험)
- Dart 포맷 검사, `flutter analyze --no-pub`, `git diff --check`를 통과했다. 전문·삽화·
  오늘의 필사 테스트 54개를 통과했다. 구매·판매 가격과 장부 쪽수, 기존의 대표 삽화,
  새 발췌 세 개에서 한국어와 영어의 같은 편이 열리는지, 직전 판본의 읽던 위치를
  복원하는지 확인했다.
- 소스 `19642b2d`의 전체 Flutter 테스트 676개를 통과했다. 개정 전 일곱째 편의
  문단 시작 문자 위치 214개가 개정판의 같은 문단 시작으로 옮겨지는 것도 확인했다.
  먼저 교정한 여섯 편, 다음 다섯 편, 영어 자산을 이전 파일과 대조했다.
- 로컬 릴리스 Chrome 390×844·320×640에서 책장과 목차로 일곱째 편을 열었다.
  직전 판본의 합성 책갈피로 읽던 곳을 복원하고, 다음 쪽으로 넘어간 뒤 새로고침해
  그 쪽이 열리는 것을 확인했다. 390×844에서는 ‘낡은 모자’ 필사 구절에서 전문을
  열고 영어판으로 바꿔도 같은 편으로 이어졌다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49512914777)의
  전체 Flutter·Chrome 검사와 공개 배포가 성공했다. 공개 소스는 `19642b2d`이며
  실행 파일 `6aac0fac3834f152`와 한국어 파일 `d7f89783b03ce064`를 해시로 대조했다.
  공개 Chrome 390×844·320×640에서 교정 본문과 이전 책갈피 복원을 확인했다.
  390×844에서 ‘낡은 모자’ 발췌가 한국어 전문과 영어 원문의 같은 편으로 연결됐다.
- 실행 화면과 검증 결과는 `output/holmes-blue-carbuncle-20261215/`에 있다.
  iOS·Android 실기기 실행은 미검증이다.

## 2026-12-15 · 필사 노트의 낙관

- Dart 포맷 검사와 Flutter 정적 분석을 통과했다. 원문·필사·편집기·이동·저장 검사 115개가 통과했다. 최종 변경 위에서 필사 완료, 좁은 화면의 원문 표시, SQLite 첫 필사 쪽 복원 검사 3개를 다시 통과했다. 한글 조합 중 완료 보류, SQLite 재개방, 백업 복원과 동기화를 확인했다.
- 시안에서 고른 대로 마지막 글줄 아래, 쓰는 폭 오른편에 16×20 논리 픽셀 도장 하나를 표시한다. 로컬과 공개 웹의 320×640 및 390×844 Chrome에서 시험용 글을 직접 입력해 ‘첫 필사’, ‘필사 완료’, ‘내 문장’ 표시를 확인했다. 마지막 문장이 늘어날 때 도장이 내려갔고, 커서를 옮기거나 페이지를 새로고침해도 도장 위치와 저장 본문이 유지됐다. 웹 확인은 모바일 크기 Chrome으로 진행했다. iOS Safari와 Android 실기기 검수는 이번 범위에 포함되지 않았다.
- GitHub Pages의 전체 Flutter·Chrome 검사와 배포가 성공했다. 적용 커밋은 `2cecc108`, 공개 배포 커밋은 `ceb7dde5`다. 공개 부트스트랩과 앱 번들의 SHA-256을 대조했다. 공개 앱 번들은 `cd5d070b9ce0f442`다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49503797026)

## 2026-12-15 · 〈입술 비뚤어진 사나이〉 교정본

- 영어 원문 222문단과 한국어 223문단을 대조하고 한국어 89문단을 교정했다. 필사
  구절 세 개를 추가하고 두 판본에서 여섯 번째 편으로 연결했다.
  [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-여섯째-편-입술-비뚤어진-사나이)
- Dart 포맷 검사, `flutter analyze --no-pub`, `git diff --check`를 통과했다.
  전문·삽화·오늘의 필사 테스트 54개를 통과했다.
- 이번에 손본 다섯 편의 이전 문단 시작 문자 위치 971개를 새 본문의 문단 시작과
  대조했다. 《셜록 홈즈의 모험》 영어 자산과 나머지 일곱 편의 한국어 본문을
  해시와 문단 배열로 대조했다.
- 최신 소스 `ceb7dde5`에서 전체 Flutter 테스트 676개를 통과했다. 로컬 릴리스의
  Chrome 390×844·320×640에서 이번에 교정한 다섯 편과 판본 설명을 열었다. 이전
  판본의 합성 책갈피로 돌아간 뒤 다음 쪽으로 이동하고 새로고침해 같은 쪽을 확인했다.
  Chrome 390×844에서 21개 구절 목록의 교정된 ‘기이한 공고’를 열고 ‘작품 전체 보기’와
  영어판 전환으로 같은 편에 들어가는 것도 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49503797026)의
  전체 Flutter·Chrome 검사와 공개 배포가 통과했다. 공개 웹에서 소스 `ceb7dde5`,
  실행 파일 `cd5d070b9ce0f442`, 한국어 파일 `c29219521519a14c`를 해시로 대조했다.
  공개 Chrome 390×844·320×640에서 이번에 교정한 다섯 편을 열고 판본 설명,
  책갈피 이동, 새로고침 후의 같은 쪽을 확인했다. 390×844에서 교정된 ‘기이한 공고’를
  선택해 한국어 전문으로 이동한 뒤 영어로 전환해 같은 편에서 열리는 것도 확인했다.
- 실행 화면과 검증 결과는 `output/holmes-following-20261215/`에 있다. 이번 교정본은
  iOS·Android 실기기에서 설치·실행 확인을 하지 않았다.

## 2026-12-15 · 〈다섯 개의 오렌지 씨앗〉 교정본

- 영어 178문단과 한국어 179개 항목을 처음부터 끝까지 대조하고 한국어 81문단을
  교정했다. 필사 구절 세 개를 추가했다. [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-다섯째-편-다섯-개의-오렌지-씨앗)
- 변경 Dart 파일 포맷 검사, `flutter analyze --no-pub`, `git diff --check`를
  통과했다. 전문·삽화·오늘의 필사 테스트 54개를 통과했다. 발췌에서 한국어판과
  영어판의 해당 편이 열리고, 새 판본이 읽던 문단의 책갈피를 복원하는 것을 확인했다.

- 최종 한국어 파일에서 이번에 손본 네 편의 이전 문단 시작 문자 위치 748개가
  개정판의 같은 문단 시작으로 이동하는 것을 검사했다. 영어 자산과 나머지 여덟
  편의 한국어 본문은 이전 파일과 대조했다.
- 로컬 릴리스 Chrome 390×844 및 320×640에서 목차로 네 편을 열어 교정한 본문과
  판본 설명을 확인했다. 각 편의 이전 책갈피를 주입해 읽던 쪽을 열고 다음 쪽으로
  넘어가 새로고침한 뒤 같은 쪽을 확인했다. 해상도에 따라 쪽수가 달라져도 각 판본과
  읽던 대목은 이어졌다. 390×844에서 원문 찾기의 ‘기이한 공고’를 열고 작품 전체
  보기와 영어판 전환으로 같은 편에 들어가는 것도 확인했다. 해당 리비전의 전체
  Flutter 테스트 676개를 통과했다.

## 2026-12-15 · 〈보스콤 계곡의 미스터리〉 교정본

- 영어 원문과 한국어 각 215문단을 대조해 한국어 115문단을 교정했다. 필사 구절
  세 개를 추가하고 두 판본에서 네 번째 편으로 연결했다. [원문 대조 기록](catalog-translation-review.md#셜록-홈즈의-모험-넷째-편-보스콤-계곡의-미스터리)
- 변경 Dart 파일 포맷 검사, `flutter analyze --no-pub`, `git diff --check`를
  통과했다. 전문·삽화·오늘의 필사 관련 테스트 세 파일 54개를 통과했다.
  한국어 본문을 바꾼 앞선 두 편의 책갈피와 직전 판본에 저장한 네 번째 편의
  책갈피가 같은 문단에 복원되고 필사 구절이 두 판본의 같은 편으로 열리는 것을 확인했다.

## 2026-12-15 · 셜록 홈즈 둘째·셋째 편 교정본

- 〈붉은 머리 연맹〉과 〈신원 확인 사건〉의 전문을 대조하고 한국어 81문단을 교정했다.
  각 이야기에서 필사 구절 세 개를 골랐다. 〈붉은 머리 연맹〉의 기존 공고 발췌
  한 개를 교체하고 다섯 개를 추가했다. [판본과 대조 범위](catalog-translation-review.md#셜록-홈즈의-모험-둘째셋째-편-붉은-머리-연맹과-신원-확인-사건)
- 변경 Dart 파일 일곱 개의 포맷 검사, `flutter analyze --no-pub`,
  `git diff --check`를 통과했다. 전문·삽화·오늘의 필사 관련 테스트 세 파일
  54개를 통과했다. 발췌에서 한국어판과 영어판의 해당 편이 열리는지, 직전
  판본의 책갈피가 두 편에서 같은 문단을 가리키는지, 기존 공고의 삽화가
  교정본에서도 연결되는지 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49500048591)의
  전체 Flutter·Chrome 검사와 공개 배포가 통과했다. 공개 Chrome 390×844에서 소스
  `244c3c21`, 실행 파일 버전 `a5d7fdd67bfdd901`, 한국어 파일 지문 `1db83e2f26e2ecd8`을
  확인하고 둘째·셋째 편의 본문과 책갈피를 검수했다.

## 2026-12-15 · 사진 원문 밑줄 선택과 원본 사진 표시

- Flutter 정적 분석과 Dart 포맷 검사를 통과했다. 원문 등록·사진 필사·카페 이동의 로컬 Flutter 테스트 90개가 통과했다. 글줄을 바로 긋기, 글을 위아래로 훑기, 문단을 가로질러 탭으로 고르기, 양끝으로 글자 위치 맞추기, 고른 사진 줄 재인식과 저장된 전체 사진의 밑줄 위치를 검사했다.
- 모바일 크기 Chrome에서 시험용 OCR 줄을 사용해 기존 글에서 사진을 가져오고, 한 줄을 쓱 긋고 두 번 눌러 세 문장을 골랐다. 로컬과 공개 390×780 화면에서 고른 구절, 기존 글과 커서, 원본에 그어진 세 줄을 확인했다. 보관된 사진 파일은 올린 파일과 SHA-256이 같았다. 로컬과 공개 320×690에서는 원본 사진에서 두 줄을 눌러 해당 범위 재인식과 저장을 확인했다. iPhone·Android 실기기에서의 조작과 문자 인식 정확도는 이번 검수 범위에 포함하지 않았다.
- 배포를 막은 카페 검사에서 직접 하늘을 볼 때 시선이 올라가는지를 검사하도록 기대값을 고쳤다. 해당 검사 묶음은 로컬 Flutter와 Chrome에서 통과했다.
- 배포 서버의 전체 Flutter·Chrome 검사를 통과했다. 공개 배포는 `5ab28f7`이며 번들 `53299f323008f7fa`의 SHA-256을 대조했다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49492373695)

## 2026-12-15 · 〈보헤미아 스캔들〉 교정본

- 한국어 첫 편의 36문단을 교정했다. 한국어 장과 문단 개수, 삽화 위치를 유지하고,
  나머지 한국어 열한 편과 영어 자산의 변경 여부를 확인했다. 첫 편 263문단의 이전
  시작 오프셋이 새 본문의 각 문단 시작에 대응하는 것을 검사했다.
- 전문·삽화·필사 관련 Flutter 테스트 53개에 원문 대조 범위와 출처, 선택한 네 구절의
  본문 대응, 이전 책갈피의 이동을 포함했다. Dart 포맷과 Flutter 정적 분석을 통과했다.
  별도의 작품 둘러보기 위젯 검사에서 ‘가설과 사실’과 ‘창가의 왓슨’을 선택해 각 구절과
  필사 동작이 표시되는 것도 확인했다.
- 로컬 릴리스 Chrome의 390×844와 320×640에서 책장 → 작품 보기 → 《셜록 홈즈의 모험》을
  열었다. 교정한 첫 문단과 읽기 도구의 판본 설명을 확인했다. 합성 이전 책갈피를 넣고 다시
  열자 III절 같은 대목이 보였다. 다음 쪽으로 이동한 뒤에는 기존 책갈피가 보존되고 새
  위치가 기록됐으며 새로고침 후에 같은 본문이 복원됐다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49492373695)의
  전체 Flutter와 Chrome 검사 및 배포가 통과했다. 소스 `5ab28f7b`의 공개 실행 파일
  `53299f323008f7fa`와 교정 자산 `ee919891cd4649fe`를 해시로 대조했다. 공개
  Chrome 390×844·320×640에서 본문과 교정 크레디트, 이전 책갈피, 새 쪽의 재열기를 확인했다.
- 검증 결과와 화면은 `output/bohemia-edition-20261215/`에 뒀다. iOS·Android 실기기는 미검증이다.

## 2026-12-15 · 조이스틱과 시선 반응

- 조이스틱을 일정 시간 잡고 있을 때 239ms와 241ms의 화면 간격에서
  이동 거리가 갑자기 달라지던 경계를 확인했다. 두 손으로 걷고 시선을
  돌려도 처음의 이동 방향은 유지한다. 가까운 가구와 뜰의 열린 통로에서
  카메라가 장애물을 피하며 움직이는지도 대조한다.
- 화면 오른쪽의 짧은 끌기도 탭과 구분한다. 정지할 때 시선이 뒤로 되돌아가지
  않으며, 건물이나 가구의 높이를 확인할 수 있게 위쪽을 바라보는 각도를 늘린다.
- 비스듬히 보는 시점에서 문턱을 지날 때 카메라를 올리는 구간을 조정했다.
  좌우로 시선을 돌린 상태에서 실내와 뜰을 각각 왕복했을 때 문턱 직전과
  직후의 카메라 위치, 시선 각도, 아바타의 이동 거리를 대조한다.
- 이전판에서 239ms와 241ms를 각각 네 번 반복하자 보행 거리는
  43.4cm와 14.4cm였다. 수정판에서는 두 경우의 거리가 0.6cm 이내로
  일치했다. 같은 이동 방향을 잡은 채 카메라를 돌리는 각도는 약 9.6도에서
  74.5도로 넓어졌다. 문턱을 네 번 걸어서 넘긴 비교에서 카메라
  이동량의 최대값은 9.9cm에서 3.3cm, 시점 방향의 변화는 3.85도에서
  0.34도로 줄었다. 남녀 아바타의 머리를 문 근처 시점 480개에서 대조했고,
  얼굴과 머리카락이 모두 카메라의 근거리 절단면 앞에 남았다.
- Mac의 390×844 네이티브 Canvas에서 두 버전을 같은 카메라 궤적으로
  각각 두 번 그렸다. 동작별 첫 4프레임을 제외한 12프레임에서 그리기
  스레드 CPU 시간을 비교했다. 시선 회전의 중앙값은 황토길 83.3~87.6ms에서
  73.6~78.7ms, 출입구 86.3~94.0ms에서 80.7~81.4ms, 카페 안쪽
  146.1~149.5ms에서 126.5~129.6ms로 줄었다. 같은 궤적의 표시 면 수는
  같았다. 출입구 보행 시간은 반복마다 달랐다.
- Dart 포맷, Flutter 정적 분석과 전체 Flutter 검사 674개가 통과했다.
- Android 10 x86_64 에뮬레이터에서 2코어, 2GiB, 720×1440 해상도와
  소프트웨어 그래픽을 사용했다. 두 APK를 같은 기기에 번갈아 설치해 해시를
  대조했다. 입력 뒤 저장된 위치와 방향이 실제로 달라진 표본만 표시 간격
  비교에 썼다. 같은 회전 입력에서 저장된 각도 차이는 이전판 0.396라디안,
  수정판 0.632라디안이었다. 돌아간 각도가 달라 실제 그리기 부담은 동일하지
  않았다. 저사양 Android 실기기는 연결되지 않았다.

  | 동작 | 이전판 중앙값 / 95백분위 | 수정판 중앙값 / 95백분위 |
  | --- | --- | --- |
  | 황토길 조이스틱 보행 | 206/320ms, 186/380ms | 182/385ms, 239/386ms |
  | 출입구 앞 시선 회전 | 396/934ms, 437/897ms | 478/897ms, 501/913ms |

  새 APK에서 두 손가락으로 황토길을 2.62m 직진하며 시선을 약 31도
  돌렸다. 이동하던 손가락만 떼고 시선을 조작하던 손가락을 화면에 댄 상태,
  이어 두 손가락을 모두 뗀 상태에서 추가 이동이 없었다.
- [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49492373695)의
  Flutter 검사 674개, Chrome 회귀 검사 248개와 음성 검사 6개를 통과했다.
  공개 번들 `53299f323008f7fa`와 그 SHA-256을 대조했다. 공개 웹의
  390×844 Chrome에서 Canvas와 WebGL 경로로 각각 뜰을 열어 조이스틱
  보행과 손을 뗀 뒤 정지, 제자리에서 넓게 시선을 돌리는 동작을 확인했다.
  공개 소스 `5ab28f7b`는 Android 에뮬레이터에 설치한 APK의 소스와 같다.
  측정 및 화면 원본은 `output/cafe-control-20261215/`에 남겼다.

## 2026-12-15 · 뜰과 출입구의 렌더링

- 저사양 Canvas의 고정 꼭짓점을 화면 좌표에서 재사용하고, 화면에 작게 들어오는
  꽃과 나무 카드는 같은 수채화 그림을 더 적은 폴리곤에 입힌다. 가까운 카드와
  먼 카드의 위치·색·텍스처 범위를 각각 확인한다.
- 뜰에서 먼 실내를 통로로 볼 때 가구와 조명의 위치는 유지하고 상판, 종이,
  장식의 세분화를 줄인다. 출입구 가까이와 실내에서는 일반 메시를 사용한다.
  기존 방 배치 및 선택, 보행 경로를 두고 렌더러에서 연결 공간의 표현만 고른다.
- 390×844의 네이티브 Canvas를 같은 카메라와 재질로 그렸다. 먼 출입구
  너머에 잡힌 실내 면은 9,440개에서 8,158개로 줄었다. 가까운 출입구는
  양쪽 모두 7,572면이며 PNG의 RGB 픽셀이 같았다. 연못과 황토길의 뜰
  장면도 비교했다.
- Mac에서 390×844 Canvas를 이전판·수정판·수정판·이전판 순서로 재생했다.
  동작별 16프레임 중 처음 4프레임을 예열로 제외했다. 황토길 보행의 그리기
  스레드 CPU 중앙값은 이전판 93.8~125.6ms에서 수정판 70.3~76.0ms,
  출입구에서 시선을 돌릴 때 연결 실내를 그린 시간 중앙값은
  55.5~59.2ms에서 39.1~51.1ms였다. 뜰에서 시선만 돌리는 경우의
  전체 CPU 값은 반복에 따라 엇갈렸다.
- Dart 포맷과 Flutter 정적 분석, 전체 Flutter 검사 671개가 통과했다.
  통로·조이스틱·렌더링을 대상으로 한 로컬 검사 38개도 통과했다.
- Android 10 x86_64 에뮬레이터에서 2코어, 2GiB, 720×1440 해상도와
  소프트웨어 그래픽을 사용했다. 같은 황토길 위치에서 4.5초 동안 조이스틱을
  밀었을 때 실제로 이동한 거리를 저장된 위치로 확인했다. 이전판에서는
  2.04m와 2.93m, 수정판에서는 2.98m와 1.62m였다. 표시 간격의 중앙값과
  95백분위는 이전판 219/369ms 및 183/335ms, 수정판 185/298ms 및
  272/388ms로 회차에 따라 차이가 엇갈렸다.
- 출입구에서 같은 위치와 입력을 사용해 시선을 양쪽 APK에서 각각 0.474라디안
  돌렸다. 이때 표시 간격의 중앙값과 95백분위는 이전판 400/815ms에서
  수정판 406/786ms였다. 입력을 보냈어도 시선이 움직이지 않은 회차는
  이 수치에 넣지 않았다. 모든 유효 표본은 50ms를 넘겼다. Android 실기기가
  연결되지 않아 저사양 휴대폰의 실제 끊김은 확인하지 못했다.
- [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49484936130)의
  전체 Flutter 검사 671개, Chrome 회귀 검사 247개, 음성 검사 6개를 통과했다.
  공개 스크립트 `aff0118bbace2265`의 해시를 받아 대조했다. 공개 웹의
  390×844 Chrome에서 뜰을 불러와 조이스틱 보행·손을 뗀 뒤 정지·독립 시선
  회전을 Canvas와 WebGL 경로에서 확인했다. 설치하고 실행한 Android APK에
  기록된 소스 번호 `2534b783`은 공개 배포와 일치했고 설치 파일 해시도 대조했다.
  검수 원본은 `output/cafe-scene-detail-20261215/`에 남겼다.

## 2026-12-15 · 뜰의 보행과 시점 회전

- Flutter 네이티브 Canvas의 모바일 메시로 황토길, 연못 옆, 카페 출입구와
  실내의 네 위치에서 보행과 시점 회전을 분리했다. Mac에서 동작별 16프레임을
  같은 카메라 입력으로 그린 뒤 예열 4프레임을 제외했다. Dart VM의 CPU 표본에서
  시야 안의 면을 가려내고 분할하는 작업을 확인했다.
- 보행 프레임의 표시 면 수를 바꾸지 않고 공간 묶음의 경계 상자와 시야 판정을
  재사용한다. 정적 공간의 경계 밖에 있는 움직이는 면이 회전 뒤에도 보이는지
  렌더링 검사로 확인했다. 뜰에서 서서 시점을 돌릴 때는 보행과 같은 경량 아바타
  메시를 쓰고 손을 떼면 상세 메시로 돌아온다.
- 에뮬레이터와 빌드를 멈춘 뒤 Mac에서 다시 측정한 CPU 시간 중앙값은
  황토길·연못·출입구에서 보행 각각 약 29%, 19%, 29%, 시점 회전 각각
  약 48%, 49%, 39% 줄었다. 앞선 반복에서는 일부 보행 구간의 결과가 엇갈렸다.
  네 위치의 보행 프레임에서 이전판과 수정판의 가시 면 수는 모두 같았다.
  원본과 비교값은 `output/cafe-android-yard-20261215/`에 남겼다.
- Dart 포맷과 Flutter 정적 분석, 로컬 Flutter 검사 668개를 통과했다.
- Android 10 x86_64 에뮬레이터(2코어, 2GiB, 720×1440, 소프트웨어 그래픽)에
  이전 앱과 수정 릴리스 APK를 설치했다. 수정 앱의 설치 해시를 대조한 뒤
  같은 황토길 위치를 복원했다. 수정판에서 조이스틱을 밀고 유지하면 약 1.9m
  이동했으며 오른쪽 드래그 중에는 위치를 유지하면서 시선만 바뀌었다. 저장된
  좌표와 스크린샷으로 두 동작을 각각 확인했다. 움직이기 전 황토길 장면을 같은
  화면 영역(720×920)으로 잘라 비교했을 때 RGB 픽셀이 이전판과 같았다.
- 로컬 빌드·검사가 끝난 뒤 수정판 → 이전판 → 수정판 순서로 앱을 교체했다.
  같은 황토길 위치에서 제스처를 실행하고 Android SurfaceFlinger의
  실제 표시 시각 차이를 계산했다. 각 값은 이전판 1회, 수정판 2회의 중앙값과
  95백분위다. 표시 간격의 모든 표본은 50ms를 넘겼다. 연결된 Android 실기기가
  없어 실제 휴대폰의 화면 간격과 입력 반응 시간은 미검증이다.
  [Android 프레임 시각 형식](https://android.googlesource.com/platform/frameworks/native/+/refs/heads/main/services/surfaceflinger/FrameTracker.cpp)

  | 제스처 | 이전 중앙값 / 95백분위 | 수정 중앙값 / 95백분위 | 표본 수(이전 / 수정) |
  | --- | --- | --- | --- |
  | 조이스틱 보행 | 199 / 386ms | 200 / 316ms, 200 / 331ms | 24 / 25·23 |
  | 시선 회전 | 307 / 365ms | 201 / 329ms, 201 / 251ms | 10 / 16·16 |

- [최종 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49464990231)에서
  Flutter 검사 668개, Chrome 회귀 244개와 별도의 음성 검사 6개를 통과했다.
  공개 소스 `f20fad50`의 번들 `e5b717f1dbed880a`을 받아 해시를 확인했다.
  Android 에뮬레이터에 설치하고 실행한 APK의 소스 번호는 공개 배포와 일치한다.

## 2026-12-15 · iPhone 16 Pro의 《데미안》 완역 판본

- 사용자가 iPhone 16 Pro에서 작품을 누른 화면에는 ‘한국어판 소개’와 ‘독일어 원문 읽기’가 표시됐다.
  일반 iOS 빌드가 여는 판본 안내와 일치했다. 일반 빌드와 국내 완역 빌드는 앱 이름과 버전
  표시가 같을 수 있어, 설치에 쓰는 파일에서 수록 자산을 확인해야 한다.
- 최신 성공한 Pages의 소스 `d624aa5b`에 비공개 완역 ZIP을 적용해 iPhone용 개발 서명 앱을 만들었다.
  iOS·Android 조건의 Flutter 위젯 검사에서 머리말을 열고 목차에서 마지막 장으로 이동했다.
  앱의 소스 번호와 본문·삽화 5개 해시를 대조했다. 본체와 공유 확장의 서명 및 iPhone 16 Pro의
  프로비저닝을 확인했다. 설치 파일과 빌드 로그는 비공개 `output/demian-ko-20261209/native-edition/`에 뒀다.
- 확인하는 동안 대상 iPhone 16 Pro는 CoreDevice에서 연결 불가 상태였다. 이 기기에 업데이트를
  설치하거나 실행하지 못했다. 설치 가능한 상태가 되면 기존 앱을 제거하지 않고 같은 번들 식별자로
  업데이트하고, 작품 목록에서 한국어 본문이 열리는지 실제 화면까지 확인한다.

## 2026-12-15 · 필사 완료와 다음 줄, 책 장식 목록

- 공개 웹의 격리된 Chrome 390×844에서 카페 서가의 〈진달래꽃〉을 펼쳤다.
  첫 줄을 저장한 뒤 책장으로 나갔다가 카페에서 같은 쪽을 열어 둘째 줄을
  저장했다. 하단 안내 맨 위에 방금 옮겨 쓴 둘째 줄이 다시 보이는 것을 확인했다.
  이전 검수에서는 〈청포도〉의 ‘청포(靑袍)를’에서 괄호 속 한자만 생략하면
  원문 끝까지 입력해도 완료가 나타나지 않았다.
- 원문의 괄호 속 한자 병기는 보존하고 필사 비교에서 선택으로 처리한다.
  비교 검사로 같은 글의 한자 포함·생략 입력과 끝까지 쓰지 않은 입력을 구분하고,
  저장된 원문 위치와 이어 적은 글의 경계도 대조한다. 필사 안내는 확정된
  입력에서 다음 글자가 있는 실제 줄을 찾아 표시한다.
- 320×640의 책 꾸미기에서 색 이름이 나뉘던 목록을 항목 단위로 줄바꿈한다.
  위젯 검사에서 천 책갈피의 ‘포도’와 압화의 ‘올리브’가 각각 한 줄에 들어가고
  목록에서 상세로 들어갔다 돌아올 수 있는지 확인한다.
- Dart 포맷, 정적 분석과 전체 Flutter 검사 667개가 통과했다. 새 로컬
  번들 `323931a7ec6216bc`의 Chrome 390×844에서 〈진달래꽃〉 둘째 줄을
  입력하자 안내가 셋째 줄부터 보였다. ‘영변(寧邊)’과 ‘약산(藥山)’의
  괄호를 생략해 마지막 줄까지 입력했더니 같은 쪽에서 ‘내 글 쓰기’가 열렸다.
  본문과 연결된 원문을 브라우저 저장값과 대조했다. 320×640에서는 책갈피
  상세를 보고 돌아왔을 때 ‘포도’와 ‘올리브’가 각각 한 줄 안에 보였다.
  화면 기록은 `output/cafe-daily-qa/2026-12-15/`에 남겼다.
- [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49436875832)의
  Flutter·Chrome 검사가 통과했다. 공개 번들 `c42f6d93f0dfcc59`의 SHA-256
  앞 16자와 실제로 실행한 스크립트가 일치했다. 격리된 Chrome 390×844에서
  〈청포도〉의 첫 줄을 저장했을 때 안내가 둘째 줄을 보여 줬다. 책장에 다녀와
  같은 쪽을 열고 ‘청포를’로 옮긴 뒤 끝까지 썼을 때 ‘내 글 쓰기’가 나타났다.
  필사 전후에 연결된 원문에는 ‘청포(靑袍)’가 남았고 실행 오류는 없었다.
  같은 공개 번들의 320×640에서 책갈피 상세에서 돌아왔을 때 ‘포도’와
  ‘올리브’가 각각 한 줄에 표시되는 것도 확인했다.
- 12월 14일의 밑글씨 다음 줄 배치는 최신 웹과 로컬 수정판에서 이미 재확인했다.
  원문 위치를 직접 고른 직후와 재실행 뒤에 같은 본문·쪽·커서·원문 위치가 유지됐다.
  이 변경의 iPhone·Android 실기기와 실제 두벌식 자판은 별도 검증 범위다.

## 2026-12-15 · 뜰의 카메라가 아바타에 겹치는 시점

- 뜰의 가구, 나무, 기둥 주변에서 서 있을 수 있는 위치를 잡고 그 자리에서
  시선 방향과 기울기를 바꿨다. 기존 버전에서는 가까운 장애물 때문에 카메라가
  붙으면 머리 중심이 화면의 근거리 절단면 뒤에 놓이는 경우를 재현했다.
  수정판은 장애물을 피한 위치에서 카메라를 위로 올려 같은 대상을 바라본다.
- 실제 뜰의 세 위치에서 남성·여성의 정지·보행 메시를 사용해 머리 표면 전체가
  절단면보다 화면 안쪽에 놓이는지 검사했다. 최초 검사와 카메라 좌표 탐색은
  `output/cafe-native-performance-20261215/`에 남겼다.
- 수정판의 정적 분석과 뜰·카페 카메라, 보행 관련 Flutter 검사 66개를 통과했다.
  Android 10 에뮬레이터에서 동일한 저장 위치를 불러와 이전판의 화면 왜곡을
  재현했다. 수정판에서는 머리 안쪽이 보이거나 가구가 비틀려 보이던 현상이
  사라졌다. 시선을 돌린 뒤 길로 걸어 나오면 평소의 뒤쪽 위 구도로 돌아왔다.
  설치 APK 해시는 로컬 APK와 같았다.
- iPhone 17 Pro 시뮬레이터(iOS 26.2)에 수정 빌드를 설치했다. 같은 뜰
  위치를 복원하고 오른쪽 드래그로 시선을 돌리는 XCTest가 통과했다.
- 최종 커밋으로 Dart 포맷, Flutter 정적 분석과 로컬 전체 Flutter 검사
  665개를 통과했다. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49426072838)에서도
  같은 Flutter 검사와 Chrome 회귀 검사 243개, 별도의 음성 검사 6개를
  통과했다. 공개 주소에서 소스 `d624aa5b`의 번들 `704db9dddeeb9288`의
  해시를 확인했다. Android 테스트 APK와 iPhone 시뮬레이터 설치판의 소스가
  이 배포와 일치하며 두 설치판의 실행을 확인했다.

## 2026-12-15 · 설치형 앱의 카페 렌더링

- 앱용 Canvas에서 같은 재질의 면을 이어 그릴 때 꼭짓점을 공유하도록 바꿨다.
  작은 테스트 장면에서 한 묶음을 넘는 면이 끝까지 보이는지 확인하고, 색과
  투명도, 재질 변경, 아바타와 벽이 서로 가리는 순서도 대조했다.
- 축소된 모바일 메시를 쓰는 Flutter Canvas에서 같은 이동·회전 경로를
  재생했다. 실내와 뜰에서 연결 공간까지 그렸으며 수정 전후의 프레임별
  표시 면 수와 CPU 측정 원본은 `output/cafe-native-performance-20261215/`에 남겼다.
- Mac의 Flutter 네이티브 테스트에서 수정 전·후·후·전 순으로 재생하고 구간별
  예열 이후 11프레임을 비교했다. 면 제출 시간의 중앙값은 실내 52.9·64.1ms에서
  32.2·32.8ms, 뜰 79.0·77.9ms에서 44.3·56.3ms로 줄었다. 전체 그리기 스레드
  CPU 시간은 실내에서 두 번 모두 줄었고, 뜰에서는 한 번 줄고 한 번 늘었다.
  이 수치는 동일한 Canvas 장면의 CPU 작업이며 실제 기기의 화면 표시 간격은
  별도로 검증한다.
- iOS·Android 공통 Dart 포맷과 Flutter 정적 분석, 전체 Flutter 검사 664개를
  통과했다. 별도로 수정판의 가림, 조명과 보행 관련 검사 38개를 실행했다.
- Android 10 x86_64 에뮬레이터에 네이티브 릴리스 APK를 설치했다. 책장에서
  카페에 입장한 뒤 창가 책상, 조이스틱 보행, 오른쪽 드래그로 시선 돌리기,
  공간 안내를 열어 고요한 뜰로 이동하고 황토길을 걷는 모습을 확인했다.
  이전판과 수정판에서 창가 책상 중앙 영역의 RGB 픽셀이 같았다.
- [성능 변경 배포](https://github.com/namsoon00/writing-human/actions/runs/49422103285)의
  공개 소스 `a6c2edb`와 번들 `a426b4227d422e62`의 해시를 확인했다.
  저사양 Android 실기기와 iPhone 실기기의 화면 표시 간격은 미검증이다.

## 2026-12-15 · 카페 통로와 보행 렌더링

- 소파 두 개를 독서 자리 안쪽으로 물렸다. 중앙 책상 의자까지 포함한 간격과 통로의 서로 다른 보행선을 검사했다. 기존 출입구와 양쪽 자리의 접근 경로도 확인했다.
- 걸을 때도 같은 관절과 발 디딤을 사용한다. 걸을 때 작은 메시의 실루엣과 손·발을 확인했고, 같은 방향으로 카메라가 이동해도 조명 후광 버퍼가 유지되는지 검사했다.
- Chrome 390×844에서 같은 보행·시선 입력으로 기존 공개본과 로컬 최종 빌드를 번갈아 두 번 비교했다. 프레임 간격 중앙값은 17.9·18.0ms에서 16.8·16.1ms, 장면 구성 중앙값은 7.4ms에서 5.8·5.7ms, 프레임당 GPU 전송량 중앙값은 1,218,816바이트에서 880,128바이트로 줄었다. 다른 검사와 동시에 실행했던 첫 비교에서는 프레임 간격이 54.35ms에서 34.05ms로 줄었다. 비교 조건과 원본 로그는 `output/cafe-aisle-performance-20261215/`에 남겼다.
- 로컬 최종 빌드에서 조이스틱으로 새 통로를 1.15m 직진하는 동안 옆 방향의 위치가 유지됐다. 둘러보기 중 시선을 돌리고 걷기, 손을 뗀 뒤 정지, 카페 소품 접근도 확인했다. 정적 분석과 Dart 포맷, 로컬 전체 Flutter 검사 663개를 통과했다.
- [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49394043968)에서 Flutter 663개, Chrome 회귀 241개와 별도의 음성 검사 6개를 통과했다. 공개 소스 `d45eae4`의 앱 번들 `f06124c9e563ed52`를 받아 로컬 빌드의 SHA-256과 맞췄다. 공개 Chrome 390×844에서 조이스틱으로 같은 통로를 약 1.05m 곧게 걸었고 시선을 돌리는 별도 경로에서 성능을 다시 측정했다. Chrome 1000×720에서 공개 배치도 확인했다. Android 실기기는 연결되지 않았고 iPhone은 연결할 수 없는 상태여서 실기기 성능은 미검수다.

## 2026-12-14 · 읽기 도구에서만 목차 열기

- 로컬 릴리스 빌드의 Chrome 390×844와 320×640에서 《알프스 소녀 하이디》를
  열었다. 읽기 도구를 펼쳤을 때와 접었을 때 모두 하단에는 쪽수 표시가 남고 본문
  위치는 같았다. 오른쪽 위 ‘읽기 도구’에서 ‘목차’를 열고 뒤로 가면 도구로 돌아왔다.
- 두 화면 모두 목차에서 3쪽을 입력해 전문으로 이동했다. 새로고침한 뒤 같은 책을
  열어 같은 본문과 쪽수, 브라우저에 저장된 책갈피를 확인했다.
- Dart 포맷, Flutter 정적 분석, 전문·책장·카페 연동 검사 67개를 통과했다.
  국내 설치형 판본의 《데미안》 번들로 목차에서 마지막 장을 여는 iOS·Android
  위젯 검사 2개도 통과했다. 실기기 설치와 실행은 미검증이다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49217063332)의
  Flutter 전체 검사, Chrome 회귀 검사, 배포가 통과했다. `4628d9b`의 공개 번들
  `180fbd1a565ab7d8`을 해시로 대조했다. 공개 Chrome 390×844와 320×640에서
  같은 목차·복귀·쪽 이동·새로고침 흐름을 실행했다. 공개 자산 목록과 전용 파일의 HTTP
  404를 확인했다.
- 릴리스 화면과 브라우저 기록은 로컬 `output/reader-quiet-contents-20261214/`에 뒀다.

## 2026-12-14 · 전문 본문 여백과 목차에서 쪽 이동

- 문단을 먼저 보여 주도록 ‘책장에 꽂기’를 읽기 도구에 모았다. 로컬 Chrome 390×844와
  320×640에서 《알프스 소녀 하이디》를 열었고, 두 화면 모두 이전 검수와 비교해 본문
  시작점이 48 논리 픽셀 위로 이동했다. 제목 아래 여백과 하단의 장별 쪽수는 유지됐다.
- 두 화면 모두 하단 ‘목차’에서 3쪽을 입력해 이동했다. 목차에 장 목록이 나타나고
  읽던 장에 현재 쪽과 전체 쪽수가 표시되는 것을 확인했다. 이동 뒤 새로고침해서 같은
  책을 열자 3쪽의 본문과 실제 브라우저 책갈피가 복원됐다.
- Dart 포맷, Flutter 정적 분석, 전문·책장·카페 연동 검사 67개를 통과했다. 범위를
  벗어난 번호와 입력 도중 뒤로 가기는 읽던 곳에 머물렀고, 올바른 번호만 책갈피에
  반영됐다. 《데미안》 완역을 넣은 iOS·Android 위젯 검사 2개도 통과했다.
  웹 화면은 로컬 `output/reader-contents-jump-20261214/`에 보관한다.
- `2a927ea` 국내 설치형 iPhone 앱과 Android 테스트 APK를 만들었다. 두 패키지의
  서명 및 《데미안》 본문·삽화 해시를 확인했다. 비공개 iOS 위젯 실행에서 본문,
  목차와 번호를 입력해 2쪽으로 이동하는 화면을 검수했다. 실기기 실행은 미검증이다.
- [공개 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49212430193)에서
  Flutter 661개와 Chrome 회귀 239개를 통과했다. 공개 번들 `c01d037a72feef06`의
  해시를 대조했다. 실제 공개 Chrome 390×844·320×640에서도 읽기 도구에 ‘책장에 꽂기’가
  표시되고, 목차에서 3쪽으로 이동한 뒤 새로고침해도 본문·쪽수·책갈피가 유지됐다.
  공개 자산 목록과 실제 전용 파일 주소의 404를 통해 《데미안》 완역의 공개 제외를 확인했다.

## 2026-12-14 · 카페 원문에서 기존 노트로 이어 쓰기

- 기획자는 읽던 원문의 대목과 노트의 입력 위치를 각각 판정했다. 디자이너와 실사용자 관점은 노트에 돌아온 직후와 종이를 눌러 자판을 연 뒤를 구분했다. 개발자는 기존 글과 쪽의 식별자, 확정한 본문과 커서, 연결 원문, 글과 쪽 개수를 대조했다.
- iOS·Android 플랫폼을 각각 적용한 Flutter 위젯 검수에서 기존 카페 노트의 중간에 커서를 둔 채 안내 원문을 펼쳤다. 원문을 400px까지 읽고 앱의 일시정지·복귀를 모의한 뒤 같은 작품과 스크롤 위치가 남았다. ‘필사 노트’로 돌아오자 같은 본문과 중간 커서가 복원됐고 키보드는 닫혀 있었다. 테스트가 저장된 좌표를 눌러 모의 한글 조합을 시작하고 ‘정말 ’을 확정하자 같은 글과 쪽에 저장됐다. 글과 쪽 수 및 연결 원문을 대조했다. [카페 검수](../test/cafe_homecoming_flow_test.dart)
- 연결된 iOS·Android 실기기는 없었다. 설치형 앱에서 실제 앱 전환기와 두벌식 자판을 쓴 복귀는 미검증이다. 실기기에서는 원문 제목과 읽던 문단, 키보드가 열렸을 때 보이는 커서, 확정한 글자의 삽입 위치를 화면에서 차례로 비교하고, 다시 열어 기존 쪽에 저장됐는지 확인한다. 이 위젯 검사에서는 테스트가 입력 위치를 지정했다.
- `9162ca7`을 기준으로 Dart 포맷, `flutter analyze`, 카페 복귀·원문 위치·첫 필사 SQLite 관련 Flutter 검사 11개를 통과했다. 첫 필사의 SQLite 재열기는 별도 기존 검사에서 확인했다.

## 2026-12-14 · 카페 시선과 가구 가장자리 이동

- 화면을 옆으로 끌면서 조이스틱을 계속 누르면 카메라만 돌아가고 걷는 방향은 유지됐다. 가구의 양쪽 끝을 스치는 경우에는 충돌 여유 폭 안에서 옆으로 비켜 전진했다. 정면으로 가로막힌 경우와 손을 뗀 뒤에는 멈췄다.
- 가구 옆을 지날 때 카메라의 높이와 거리는 바뀌고 수평 방향은 유지됐다. 뜰 문턱을 지나는 양방향 이동과 기존 후방 시점을 함께 확인했다.
- 초기 변경에서 액자가 화면 밖으로 밀리고 뜰로 오가는 시점이 낮아지는 경우를 찾았다. 아바타 가까이의 물건은 카메라 거리에 서서히 반영하고, 문턱의 카메라에는 양쪽 방의 실제 충돌 경계를 사용해 수정했다. 카페 동작 관련 테스트 76개를 다시 통과했다.
- 로컬 Chrome 390×844에서 실제 중앙 책상의 모서리로 전진했다. 인물이 옆으로 약 5.5cm 비킨 뒤 40cm 전진했고 시선의 수평 방향이 유지됐다. 두 번째 손가락으로 시선을 돌려도 이동 중 옆 방향 위치는 바뀌지 않았다. 두 조작 모두 손을 떼면 멈췄다. WebGL을 끈 Canvas 경로에서도 같은 책상 모서리를 지나갔다.
- 노트 복귀 테스트가 모바일 크롬의 쓰기 헤더에서 노트 선택을 바로 누르던 과정을 고쳤다. 키보드를 닫는 조작을 거친 뒤 기존 글, 커서와 원문 문단을 유지하는 시나리오를 iOS·Android 설정의 Flutter 및 Chrome에서 각각 통과했다.
- Dart 포맷과 Flutter 정적 분석을 확인했다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49208595467)에서 Flutter 660개, Chrome 회귀 239개와 웹 음성 검사 6개를 통과했다. 공개 소스 `870832a`의 앱 번들 `86e7eda4955791e6`을 로컬 빌드의 SHA-256과 대조했다. 공개 주소의 Chrome 390×844에서 실제 책상 옆으로 약 5.2cm 비켜 48cm 전진했고, 수평 시선이 유지됐다. 두 손가락으로 걸으며 시선을 바꿔도 이동선은 유지됐다. 공개 화면과 입력 기록은 `output/cafe-steering-camera-20261214/`에 보관했다. iPhone과 Android 실기기 조작은 미검수다.

## 2026-12-14 · 책을 펼쳤을 때의 제목과 장별 쪽수

- Dart 포맷과 Flutter 정적 분석, 전문·작품 서가·원문 담기·카페 연동 검사
  139개를 통과했다. 짧은 화면에서 큰 글로 한 쪽 안을 세로로 밀면 다른 장으로
  이동하지 않는 검사도 통과했다.
- 로컬 Chrome 390×844와 320×640에서 《알프스 소녀 하이디》를 열었다. 책 제목과
  장 이름, 읽기 도구가 먼저 보였다. 도구 영역과 본문 사이 16 논리 픽셀을 확인했다.
  도구를 접어도 2쪽의 본문과 배치, 목차로 가는 쪽수가 유지됐다. 목차에서
  돌아오고 브라우저를 새로고침한 뒤 같은 전문을 열어 같은 본문과 실제 브라우저
  책갈피를 대조했다. 390×844에서는 세로로 다음 장 1쪽에 갔다가 앞 장의 2쪽으로 돌아왔다.
- 《데미안》 비공개 판본을 넣어 iOS·Android 조건의 전문 위젯 검사 2개를 통과했다.
  iOS 크기의 위젯에서 책 제목, ‘머리말’, ‘1 / 5쪽’이 보이는 첫 화면과 도구를
  접은 화면을 확인했다. 공개 웹 화면은 로컬 `output/catalog-reading-entry-20261214/`에,
  《데미안》 화면은 비공개 판본 폴더에 보관한다.
- `6239155`의 국내 설치형 앱을 iOS 26.4 시뮬레이터에 설치해 실행했고, Android 테스트
  APK의 서명을 검증했다. 두 설치 패키지에서 《데미안》 본문과 삽화 5장의 해시를 대조했다.
  로컬 공개 웹 자산 목록에서는 전용 판본이 빠진 것을 확인했다.
- 네이티브 책갈피를 임시 디렉터리의 실제 JSON 파일에 저장했다. 전문 위젯을
  새로 만든 뒤 같은 파일에서 2쪽과 본문을 복원했다. iPhone용 개발 서명 검사를
  통과했고, 서명 앱과 시뮬레이터·Android 앱의 완역 자산 해시가 일치했다.
- 처음 공개 배포는 카페 이동·가구 검사 5건에서 멈췄다. 카페 통로 수정이 들어간
  `6d736da`에서 해당 검사 42개를 로컬에서 통과했다. [배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49195925970)에서
  Flutter 656개와 Chrome 회귀 236개를 통과했다.
- 실제 공개 번들 `2db9c3e6785f3ae2`의 해시를 대조했다. 공개 Chrome 390×844·320×640에서
  제목과 여백, 도구를 접고 목차에서 돌아온 뒤의 본문, 새로고침 뒤 2쪽 복원을 확인했다.
  390×844에서 다음 장으로 세로 스와이프했다가 돌아와 2쪽을 다시 확인했다. 공개 자산 목록에서
  《데미안》 전용 본문 경로가 없고 직접 주소는 404를 반환했다.

## 2026-12-14 · 중앙 필사 책상 통로와 빈 쪽 넘김

- 큰 책상을 실내 중심 쪽으로 옮긴 뒤 앞뒤 네 의자, 독서 의자 두 개와 오른쪽 창가의 접근 경로를 확인했다. 독서 자리와 중앙 책상 사이, 뜰 입구 앞의 보행 구역을 각각 확인했다.
- 빈 쪽에서 화살표로 이전 빈 쪽을 열고, 터치 스와이프로 다시 넘어간 뒤 첫 입력 없이 빈 쪽을 추가했다. 넘기는 가장자리만 움직이고 책상·제본과 하단 조작부의 위치는 유지됐다. 기존 글, 쪽 순서, 원문과 커서, 한글 조합 중 조작 보호도 확인했다.
- 초기 자동 검사에서 이동 기준과 가구 회전 검사가 실패했다. 실내의 뜰 보행선과 기본 도착 시점을 옮긴 뒤, 책상을 옮기고 돌려도 보행선과 첫 방문 위치를 확보하는지 재검사했다. 기존 노트의 빈 쪽에 스크롤 값이 남아 있는 경우와 빠르게 두 번 눌러 한 쪽만 추가되는 경우도 확인했다.
- Dart 포맷, Flutter 정적 분석과 로컬 전체 Flutter 테스트 656개를 통과했다. 로컬 Chrome 390×844에서 이전 화살표, 터치 스와이프, 한 쪽 추가를 재현했다. 전환 중 픽셀 변화는 내지의 접힘에만 있었고, 책상과 제목·하단 영역은 그대로였다. Chrome 1000×720에서 소파와 중앙 책상, 오른쪽 1인석 배치를 확인했다.
- [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49195925970)는 Flutter 656개, Chrome 회귀 236개와 별도의 웹 음성 검사 6개를 통과했다. 배포 소스 `6d736da`의 공개 앱 번들 `2db9c3e6785f3ae2`를 받아 로컬 빌드의 SHA-256과 대조했다. 공개 주소의 Chrome 390×844에서 빈 쪽 넘김과 기록 보존을, 1000×720에서 카페 가구 배치를 다시 확인했다. 캡처는 `output/cafe-clearance-turn-20261214/`에 있다. iPhone과 Android 실기기에서는 확인하지 않았다.

## 2026-12-14 · 사진 원문 줄 잇기와 구절 선택

- OCR의 행 위치와 문단을 사용해 지면 끝에 접힌 산문 줄을 먼저 이었다. 시의 짧은 행, 들여쓴 새 문단, 좌표가 없는 줄을 보존했다. 사진 속 줄바꿈을 보고 돌아와도 같은 문장 범위와 사진 행이 이어졌다.
- 원하는 문장을 한 번 눌러 선택했다. 손잡이의 수직 이동을 본문 스크롤보다 먼저 받아, 다른 문단으로 넓히고 반대쪽을 좁히고 취소하는 동작을 검사했다. 직접 길게 눌러 여러 줄을 고르는 동작도 재검사했다. 글 고치기에서 한글 조합을 마친 뒤 저장할 수 있었다.
- 원문 등록 위젯 검사 67개와 줄바꿈 단위 검사 2개를 통과했다. Dart 포맷과 Flutter 정적 분석을 확인했다. 로컬 전체 Flutter 테스트 654개를 통과했다. 공개 소스 `6edeae2`의 번들 `cf94e1389e0cbe1c`의 SHA-256을 대조했다. 로컬·공개 Chrome 390×720과 320×720에서 시험용 인식 결과를 사용해 한 번 눌러 문장 고르기, 다음 문단까지 넓히기, 화면 아래에 손잡이를 두고 처음에는 보이지 않던 줄까지 고르기를 조작했다. 고른 사진 행의 좌표와 원본 파일의 SHA-256을 대조했고, 새로고침 뒤 원문과 기존 본문을 다시 확인했다. iPhone과 Android 실기기 조작은 확인하지 않았다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49185715837)

## 2026-12-14 · 쓰기 도구의 위아래 책 꾸미기

- Dart 포맷 검사와 Flutter 정적 분석, 쓰기 도구·동선·원문 레이아웃 테스트 30개를 통과했다. 이어진 소스에서 첫 화면·카페 카메라 테스트 14개를 추가로 확인했다. 320×640과 390×844에서 상단 오른쪽과 설정 맨 아래 버튼의 48px 누름 영역을 확인했다. 시스템 글씨 160%의 좁은 화면에서는 상단 버튼이 제목 아래 오른쪽에 나타났다. 책 없는 글에서는 두 버튼을 숨겼다.
- 두 버튼이 같은 책의 꾸미기를 열었다. 버튼과 왼쪽 가장자리 스와이프로 돌아왔을 때 도구 선택과 설정 위치를 지켰다. 다시 쓰던 쪽으로 돌아와 본문, 선택 영역과 입력 컨트롤러를 대조했다. 책의 내지를 바꾸면 현재 책에만 적용됐다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49185154580)의 전체 Flutter 및 Chrome 회귀 검사를 통과했다. 배포 소스 `e411253`와 공개 번들 `e61dcc17894d2810`의 SHA-256을 대조했다. 공개 Chrome 320×640·390×844에서 두 버튼을 눌러 열고 설정 목록과 원래 글·커서로 돌아가는 것을 확인했다. 화면은 로컬 `output/book-appearance-tool-entries-20261214/`에 있다. 모바일 Safari와 iOS·Android 실기기는 미검수다.

## 2026-12-14 · 추천 서가 표지와 보행 시점, 오른쪽 창가

- 추천 서가 17권의 천 표지에 원래 천 색과 동일한 재질 색이 들어가는지 검사했다. 제목은 각 책에 대응하고 세 가지 표지색이 구분된다. 나의 책장에 꽂힌 책등의 다섯 색도 텍스처 적용 전후에 유지되는지 검사했다.
- 옆으로 걸을 때와 멈췄을 때에 카메라가 뒤쪽 위에 있는지 확인했다. 벽 모서리에서는 시점을 올려 캐릭터가 계속 보이는지 확인했다. 뜰 문턱을 양방향으로 넘는 동작과 긴 보폭 뒤에 두 발이 바닥에 내려오는 자세를 각각 검사했다.
- 중앙 테이블의 네 자리, 독서 의자 두 곳, 오른쪽 창가 1인석의 접근 경로와 뜰 통로를 확인했다. 오른쪽 창가에 앉으면 창을 보는 1인칭 시점으로 전환된다.
- Dart 포맷과 Flutter 분석에 이상이 없었다. 같은 소스에서 전체 Flutter 테스트 651개와 변경을 직접 확인하는 Chrome 테스트 9개를 통과했다. 390×844 Chrome에서 천 질감 전송이 완료된 뒤 두 책장의 색, 왼쪽 아래 조이스틱으로 걷고 멈추는 자세, 1인석의 착석과 일어서기를 확인했다. WebGL을 끈 Canvas 대체 경로에서도 ‘나의 책장’의 책등 색을 확인했다.
- [GitHub Pages 자동 검사](https://github.com/namsoon00/writing-human/actions/runs/49185154580)에서 Flutter 651개와 Chrome 회귀 235개를 통과했다. 공개 소스 `e411253`의 앱 번들 `e61dcc17894d2810`과 렌더러를 공개 주소에서 받아 각각 로컬 실행 파일의 해시와 대조했다.
- 실제 공개 주소의 모바일 크기 Chrome에서 같은 판의 두 책장, 조이스틱에서 손을 뗀 뒤의 선 자세, 오른쪽 1인석에 앉고 일어나기를 확인했다. 증빙은 로컬 `output/cafe-books-follow-20261214/`에 보관했다. 설치형 iOS·Android 실기기 실행은 이번 확인 범위에 포함하지 않았다.

## 2026-12-13 · 중앙 필사 테이블과 저녁 조명

- 중앙 필사 테이블의 네 의자와 독서 의자 두 개에 서 있는 자리에서 접근할 수 있음을 확인했다. 테이블 옆 통로와 뜰 출입구를 걸을 수 있었고, 조이스틱을 놓을 때 다른 손가락의 터치가 바닥 이동으로 들어가지 않았다.
- 저장한 소품을 따라 책상을 옮기고 돌린 뒤 착석 경로와 종이 위치를 확인했다. 이전 독서 의자 방문의 복원, 원문 읽고 책상에 펼치기, 필기구 고르기, 차 우리기 후 복귀를 기존 흐름으로 검사했다. 노트의 책갈피가 책등 아래로 나오고 펴는 중에도 연결되는지 확인했다.
- Dart 포맷, Flutter 정적 분석, 전체 Flutter 테스트 649개, 웹 렌더러 JavaScript 문법 검사와 로컬 Pages 빌드를 통과했다.
- 저녁으로 맞춘 로컬 Pages 빌드의 WebGL2 Chrome 320×672와 390×844에서 중앙 책상의 트레이를 직접 누르고, 독서 의자에서 고른 원문을 책상에 펼친 뒤 차를 가져왔다. 390×844에서 뜰을 걸어 왕복했고 WebGL2를 끈 Canvas 대체 경로에서도 저녁 책상과 둘러보기 화면이 그려졌다. 1100×740에서는 테이블, 독서 자리, 뜰 쪽 길이 한 화면에 보이는 것을 확인했다.
- [GitHub Pages 배포 자동 검사](https://github.com/namsoon00/writing-human/actions/runs/49115200253)에서 Flutter 649개, Chrome 회귀 233개를 통과했다. 공개 소스 `8a58999`의 앱 번들 `c9f4722f50a59348`과 렌더러 `a29b5b6d1b6278dc`를 공개 응답으로 받고 각각 로컬 빌드의 해시와 대조했다.
- 공개 주소의 저녁 화면을 다시 열었다. 1100×740에서 테이블·독서 의자·뜰 쪽 통로를 봤고, 390×844에서 필기구 선택·독서·구절 옮기기·차 우리기·뜰 왕복을 실행했다. 브라우저 예외는 없었다.
- 화면과 실행 결과는 로컬 `output/cafe-central-room-20261213/`에 보관했다. 설치형 iOS·Android 실기기는 확인 범위에 포함하지 않았다.

## 2026-12-13 · 《데미안》 국내 설치형 앱 판본

- 머리말과 1–8장의 독일어 원문 단위 780개를 순서대로 한국어에 연결했다. 기존 대조본 315개를
  이어받아 남은 465개를 원문에서 교열했다. 같은 화자의 인용이 다음 문단으로 이어지는 곳을
  보존했다. 삽화 5장의 위치와 파일 해시를 검증했다.
- 비공개 실물 판본 ZIP으로 iOS·Android 플랫폼 위젯 검사를 통과했다. 책장 → 작품 보기 →
  《데미안》에서 한국어 첫 부분을 열고 목차에서 마지막 장으로 이동한 뒤, 작품 목록의 검색어로 돌아왔다.
  일반 빌드의 민음사·구텐베르크 판본 안내 검사와 Dart 포맷·Flutter 정적 분석을 통과했다.
- 로컬 공개 웹 빌드의 자산 목록·디렉터리·컴파일된 JavaScript에 완역 본문이 들어가지 않는 것을
  확인했다. 설치형 자산 경로를 둔 임시 폴더에서 두 웹 빌드 진입점이 모두 중단되는 검사도 통과했다.
  비공개 판본과 빌드 증빙은 로컬 `output/demian-ko-20261209/native-edition/`에 보관한다.
- iOS 26.4 시뮬레이터에 `3756914` 빌드를 설치·실행했다. 설치된 앱의 전문과 삽화 자산
  6개를 판본 해시와 확인했다. 같은 소스로 Android 테스트 APK를 만들고 패키지의 6개 자산을
  확인했다. `a7d9011` iPhone용 앱은 개발 서명과 프로비저닝 유효기간 검사까지 통과했다.
- 로컬 화면 증빙에는 iOS 시뮬레이터에서 실행한 첫 화면과 같은 비공개 판본으로 렌더링한
  전문·목차 위젯 화면이 있다. iPhone·Android 실기기 실행과 스토어 제출은 이 검증에 포함하지 않았다.
- [이번 배포 자동 검사](https://github.com/namsoon00/writing-human/actions/runs/49112215289)에서
  Flutter 649개와 Chrome 회귀 233개를 통과했다. 공개 소스 `a7d9011`의 번들
  `57f7395fdb7ae3eb`과 실제 공개 응답의 해시를 대조했다. 공개 자산 목록에서 전용 판본 경로가
  없었고 전용 파일 주소는 404를 반환했다. 아홉 묶음의 본문 일부가 공개 실행 파일에 없는 것도 확인했다.

## 2026-12-13 · 기본 화면에서 낭독 숨기기

- 기본 빌드에서 쪽 목록의 ‘이 쪽 낭독’과 책 상세의 ‘책 낭독’을 숨겼다. 기본 빌드의 쪽 목록과 책 상세를 여는 위젯 검사 2개에서 두 버튼이 보이지 않는 것을 확인했다. 책에 넣기와 꾸미기 동작도 확인했다.
- Dart 포맷과 Flutter 정적 분석을 통과했다. 전체 Flutter 검사와 Chrome 회귀 검사는 GitHub Pages 배포에서 통과했다. 중복 로컬 전체 검사는 배포 검사 완료 뒤 종료했다. 로컬과 공개 Chrome 390×844에서 쪽 목록을 연 뒤 2쪽으로 이동했다. 320×844에서 책 상세를 연 뒤 책 꾸미기로 이동했다. 두 화면에서 낭독 버튼과 음성 모델 다운로드 요청이 없었고, 준비한 기존 본문이 두 경로에서 보존됐다. 공개 소스 `ba1b863`의 번들 `a025888fe7054eca`의 SHA-256을 대조했다. 설치형 실기기는 별도로 확인하지 않았다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49110868410)

## 2026-12-13 · 입력할 때 쓴 펜과 잉크의 보존

- Dart 포맷 검사와 Flutter 정적 분석, 쓰기 도구·저장·동선·글꼴·동기화·펜 효과 테스트 60개를 통과했다. 실제 로컬 SQLite 파일에 서로 다른 펜 구간을 쓰고 다시 읽었다. 같은 글자 사이 삽입·삭제와 이모지 교체, 모의 한글 조합, 첫 글의 기존 잉크와 커서, 백업 및 병합의 구간 보존을 확인했다. SQLite 4와 13의 이전 파일을 열어 본문을 보존하는 검사와 로컬 전체 Flutter 테스트 649개를 통과했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49108789503)에서 전체 Flutter와 Chrome 회귀 검사를 통과했다. 배포 소스 `8c61f3f`의 공개 번들 `4aea2e975b0a5537`과 실제 응답의 SHA-256을 대조했다.
- 공개 Chrome 320×640·390×844에서 기존 블루 볼펜 문장에 브라운 젤펜으로 글자를 끼워 넣고, 한 글자를 지웠다가 다시 썼다. 만년필을 고른 뒤에도 앞뒤 볼펜 획과 가운데 젤펜 획이 각자의 색으로 보였다. 새로고침 뒤 본문, 구간별 펜과 잉크, 커서, 다음에 쓸 펜을 대조했다. 화면과 확인 결과는 로컬 `output/pen-per-character-20261213/`에 있다. 모바일 Safari와 iOS·Android 실기기, 원격 계정 간 동기화는 미검수다.

## 2026-12-13 · 창가 필사 책상과 독서 의자

- 실내 필사 책상이 하나이고 중앙에서 뜰로 걷는 길을 쓸 수 있는지 확인했다. 추천 서가 옆 독서 의자 앞에서 앉고 일어나며 이전 공용 의자의 저장 방문은 독서 의자의 위치와 방향으로 복원된다. 책을 열어 구절을 창가에 펼쳐도 필사 기록을 만들지 않았다.
- 390×844 Flutter 위젯 화면에서 실제 트레이 면을 눌러 필기구 선택을 열었다. 볼펜 종류와 글씨 색을 각각 바꾸고, 시험지에 선을 그었다 지웠으며, 돌아온 창가에서 고른 펜을 확인했다. 같은 흐름에서 차를 따라 놓고 마신 뒤 원문을 골랐다.
- 로컬 WebGL2 Chrome 390×844와 320×672에서 트레이에 손을 대 필기구 선택을 열었다. 독서 의자에서 〈서시〉를 열고 고른 구절을 창가에 펼쳤으며, 차를 우리고 창가로 돌아왔다. 화면은 로컬 `output/cafe-reading-chair-20261213/`에 보관했다.
- 관련 Flutter 검사 12개와 Chrome 검사 2개를 통과했다. 의자 꾸미기 조작과 안내의 창가 접근 지점을 다듬은 뒤 가구 배치와 착석 관련 검사 6개를 다시 통과했다. 저사양용 독서 의자의 면 수를 줄인 뒤 통행, 물건 선택, 배치 관련 검사 4개와 재료를 입힌 트레이 캡처를 통과했다. iOS·Android 설치 앱의 실기기 화면은 이번 검사 범위에 포함하지 않았다.
- 최종 소스에서 Dart 포맷·정적 분석, Flutter 검사 649개, 관련 Chrome 검사 5개를 통과했다. [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49108789503)에서 전체 Flutter·Chrome 검사와 웹 빌드가 통과했다. 배포 소스 `8c61f3f`의 공개 번들 `4aea2e975b0a5537`은 로컬 SHA-256과 일치했다. 공개 WebGL2 Chrome 390×844와 320×672에서 트레이 터치, 독서 의자, 구절을 펼치고 차를 가져와 창가로 돌아오는 흐름을 확인했다. 두 검사에서 JavaScript 실행 오류는 없었다.

## 2026-12-13 · 쓰기 도구의 펜 다섯 가지

- 육각 볼펜·매끄러운 볼펜·젤펜·만년필·옅은 볼펜의 몸체와 견본을 대조했다. 320px에서도 다섯 선택 버튼의 높이가 48px이고 같은 잉크 색에서 서로 다른 획으로 표시됐다.
- Dart 포맷 검사와 Flutter 정적 분석, 쓰기 도구·저장·동선·글꼴·동기화 관련 Flutter 테스트 56개를 통과했다. 이전 설정을 읽으면 기본 육각 볼펜이 적용됐다. 로컬 SQLite 파일을 다시 열어 펜 종류와 색이 각각 보존되는지 확인했다. 도구에서 쓰던 쪽으로 복귀할 때 본문과 커서가 유지됐고 한글 조합 입력을 위젯에서 검사했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49103812685)에서 전체 Flutter 및 Chrome 회귀 검사를 통과했다. 배포 소스 `fbb38f3`의 공개 번들 `05cd5d32d2b236e6`과 실제 응답의 SHA-256을 대조했다.
- 공개 Chrome 320×640과 390×844에서 다섯 가지를 차례로 골랐다. 글자 크기와 기존 잉크 색, 본문과 커서가 유지됐다. 390px에서는 같은 본문의 젤펜 획이 기본 볼펜과 다르게 렌더링된 것을 화면으로 대조했다. 젤펜을 고른 뒤 이어 쓴 글과 펜 설정이 새로고침 뒤에도 남았다. 공개 화면과 번들 검증 결과는 로컬 `output/house-writing-pens-20261213/`에 있다. 모바일 Safari, iOS·Android 실기기, 실제 계정의 기기 간 동기화는 미검수다.

## 2026-12-13 · 도구를 펼쳐도 같은 자리에 있는 전문

- 보기 상태와 도구 표시 상태에서 책장·카페 전문의 본문 높이와 쪽 경계를 공유한다. 도구만 상하단에 겹쳐 표시하고 다시 숨긴다. 구절 긋기를 시작하면 하단 도구가 접히고 구절을 고르면 선택 조작이 나타난다.
- Flutter 전문·책장·삽화 검사 56개와 포맷·정적 분석을 통과했다. 두 번째 쪽에서 도구를 펼쳐도 글자와 문단의 좌표, 저장된 책갈피를 유지했다. 390×668의 상·하단 안전 영역 안에서 도구를 열고 닫아도 쪽 번호와 글자 위치가 같았고, 마지막 줄을 끌어 구절로 고를 수 있었다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49105008114)에서 Flutter 검사 647개와 Chrome 회귀 검사 232개를 통과했다. 공개 번들 `cf7bb359654cb03d`의 Chrome 390×700·320×640에서 〈향수〉를 열었다. 도구를 켜고 끄는 동안 가운데 본문 영역이 픽셀 단위로 일치했고 도구를 닫으면 같은 화면이 나왔다. 근거는 `output/stable-reading-tools-20261213/public/`과 `public-small/`에 있다. iOS·Android 화면은 이번에 확인하지 않았다.

## 2026-12-13 · 사진에서 문단·문장 고르기

- 원문 확인에서 문단을 눌러 고르고 안의 문장을 또 눌러 그 문장만 남겼다. 소수점과 닫는 인용부호가 있는 문장, 범위 양끝을 끌어 한쪽만 조정하는 동작, 다른 문단까지 늘리기, 취소 뒤 이전 범위 유지를 위젯에서 확인했다. 첫 글자를 잠깐 누른 채 끄는 동작, 화면 가장자리 자동 스크롤, 글을 고친 뒤 저장을 다시 검사했다.
- 로컬 Chrome 390×720에서 밑칠의 끝을 화면 하단에 두었다. 처음에는 여섯 번째 줄까지 보였고, 자동 스크롤 뒤 일곱 번째 줄 아래의 대목도 고를 수 있었다.
- 사용자가 올린 기울고 휜 책 사진을 공개 Chrome의 사진 고르기로 읽었다. 공개 웹과 동일한 1800×2400 입력 바이트를 iOS 26.2 시뮬레이터의 별도 시험 앱에서 제품과 같은 Apple Vision 설정으로 읽고 대조했다. 웹에서는 마지막 문단이 낱줄과 잘못된 글자로 갈라졌다. iOS Vision은 본문의 마지막 문장까지 이어 읽었고 첫 문단의 책 제목 일부와 휜 가장자리 글자는 잘못 읽었다. 웹의 ‘보정해 다시 읽기’는 중간 문장 일부를 더 읽었지만 마지막 문장은 여전히 갈라졌다. 이 비교의 사진은 저장소에 두지 않았다. 설치형 앱 전체와 iOS 실기기, Android ML Kit의 인식 결과는 이 비교에서 확인하지 않았다.
- Dart 포맷·Flutter 정적 분석과 사진 관련 위젯 검사 5개를 통과했다. 삽화가 없는 시도 기본 책등을 사용하는 작품 서가에서 등록된 그림의 자산만 확인하도록 테스트를 고쳤다. 작품 서가 검사를 재실행해 통과했다. 사진 선택과 서가 검사 수정 소스인 `5edd141`에서 로컬 전체 Flutter 테스트 645개를 통과했다. 공개 소스 `673ce4d`의 번들 `425965387892caa2`과 SHA-256을 대조했다. 공개 Chrome 320×720·390×720에서 시험용 인식 결과로 문단에서 문장 고르기와 밑칠을 다음 문단으로 늘리기를 조작했다. 네 경우 모두 필사 본문은 비었고 새로고침 뒤 고른 원문이 유지됐다. 화면은 로컬 `output/photo-sentence-range-20261213/`에 보관했다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49088079449)

## 2026-12-13 · 전문 읽기 화면의 위아래 본문

- 책장과 카페의 전문에서 도구가 숨겨지면 위·아래 빈 공간에 본문을 펼치도록 했다. 도구 표시 상태를 바꾸면 장과 글자 위치를 바탕으로 쪽을 다시 나눈다.
- 작품 전문 Flutter 검사 33개를 통과했다. 일반 읽기에서 도구를 열어도 기존 책갈피와 읽던 글자가 보존되는지 확인했다. 카페 전문 390×668에서 기기 상·하단 안전 영역을 지키면서 본문이 위·아래로 늘고 더 많은 글자가 표시됐다. 구절 긋기, 삽화, 판본 전환, 다시 열기를 기존 경로로 검사했다.
- 로컬 Chrome 390×700에서 책장 → 작품 보기 → 시 → 〈향수〉로 전문을 열었다. 도구를 숨긴 상태로 더 많은 시구가 보였고, 도구를 열었다 닫으면 처음 읽던 화면으로 돌아왔다. 전문을 읽는 동안 필사 쪽은 만들어지지 않았다. 두 화면은 로컬 `output/full-height-reader-20261213/local/`에 보관했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49088079449)에서 포맷·정적 분석, Flutter 검사 645개와 Chrome 회귀 검사 232개를 통과했다. 공개 Chrome 390×700, 번들 `425965387892caa2`에서 〈향수〉를 열고 도구를 모두 숨겼을 때 더 많은 시구가 보이며 같은 자리로 돌아오는 것을 확인했다. 320×640도 로컬 Chrome에서 확인했다. 공개 화면은 `output/full-height-reader-20261213/public/`에 있다. iOS·Android 실기기 화면은 이번 범위에 포함하지 않았다.

## 2026-12-13 · 필사용 한국 현대시 일곱 편

- 현대시 네 편의 작품 항목을 새로 등록했다. 〈가는 길〉을 대표 서가에 올리고, 〈빼앗긴 들에도 봄은 오는가〉·〈나룻배와 행인〉과 함께 기존 작품 번호로 열도록 했다. 일곱 편의 전문을 앱에 담았다.
- [작품별 판본 기록](catalog-translation-review.md#2026-12-13--필사용-한국-현대시-일곱-편)에 원문 출처와 행·연 범위를 기록했다. Flutter 정적 분석을 통과했다. iOS·Android 실기기 조작은 이번 검증 범위에 포함하지 않았다.
- 위젯에서 시 7편을 제목으로 찾고, 네 연으로 된 〈인형의 가〉를 원문 사이트 요청 없이 필사 쪽에 붙이는 흐름을 통과했다. 작품별 전문과 연·행 수, 원문 링크도 대조했다. 새 시를 작품 목록에 넣을 때 기존 추천 카드에서 삽화가 빠지는 것을 발견해, 추천 목록은 삽화가 있는 작품에서 고르도록 고쳤다. 해당 회귀 검사도 재실행해 통과했다.
- 로컬 Chrome 390×844에서 책장의 시 필터로 7편을 찾아 각각 본문을 열었다. 〈인형의 가〉의 행과 절 사이 여백을 화면에서 확인했다. 열람하는 동안 새 필사 쪽은 생기지 않았다. 작은 화면의 원문 추천 카드 검사도 수정 뒤 재실행해 통과했다. 화면은 로컬 `output/modern-poems-20261213/local/`에 보관했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49088079449) 뒤 공개 Chrome 390×844에서 한국 현대시 7편을 검색해 본문을 열었다. 작품을 보기만 했을 때 새 필사 쪽이 생기지 않았다. 공개 화면과 확인 결과는 `output/modern-poems-20261213/public/`에 있다.

## 2026-12-13 · 첫 줄에서 이어 쓰기까지

- `0cf44ca`의 빈 첫 종이를 골랐다. 일곱 역할이 가설을 세우고 기존 검사를 검토한 뒤, 결과를 다시 보고 역할별 기준을 다듬었다. 기존 첫 한글 입력 검사는 메모리에서 본문과 쪽의 복원을 확인했다. 일반 편집기의 디스크 검사는 별도로 있었고, 예시에서 책 없이 시작해 중간 커서에서 입력을 잇는 조합을 새 검사에 담았다.
- Flutter 위젯 390×844와 임시 SQLite 파일을 사용했다. ‘예시로 필사해 보기’를 누른 직후 입력은 비어 있었고 기록은 없었다. 직접 글을 넣은 뒤 커서만 문장 중간으로 옮겨 저장했다. 편집기와 SQLite 연결을 닫았다 열어 같은 한 쪽, 입력한 글, 안내 원문·출처와 중간 커서를 확인했다. 좌표 탭 없이 편집기에 초점을 주어 ‘천천히 ’를 넣고 같은 기록과 쪽에 다시 저장했다. 기존 첫 입력 검사와 새 검사가 각각 통과했다. [추가한 검사](../test/data/first_example_disk_test.dart)
- 이 결과로 실사용자 관점은 첫 행동과 기능 성공을 구분했고, 기획자는 쪽 복귀와 이어 입력을 별개로 판정했다. 디자이너는 터치로 편집을 열었을 때 입력 지점이 보이는지를 다음 검수에 남겼다. 개발자는 중간 삽입을 확인 항목에 넣었다. 작가는 예시·본문·출처가 붙은 원문의 역할이 저장 뒤에도 이어지는지 봤고, 마케터는 이어 쓰는 장면을 소개 후보로 남겼다. [역할별 판단 이력](personas/README.md#역할-명단)
- 설치형 앱의 프로세스 종료, 터치로 복귀한 화면에서의 커서 가시성, 실제 한글 자판, 처음 보는 사람이 안내 없이 고른 동작은 미검증이다. [첫 사용자 실험 계획](usability/2026-12-mobile-first-use-plan.md)
- `0cf44ca` 기준 정적 분석은 통과했다. 전체 `flutter test`는 카페 등 다른 흐름을 포함해 442개가 통과한 뒤 수동으로 중단했다. 중단 시 진행 중이던 테스트까지 전체 통과로 집계하지 않는다.
- `2db3b04`를 반영한 뒤 `flutter analyze`와 변경한 Dart 파일의 포맷 검사를 다시 통과했다. 첫 필사 관련 기존·신규 테스트 두 개는 `2db3b04`와 `3c37fc9`를 반영한 각각의 작업본에서 통과했다.

## 2026-12-13 · 작은 필사 카페와 읽기 자리

- 실내 7.8×5.6m에서 읽기 자리의 두 의자 옆 접근과 4.2m 뜰 개구부의 중앙 통로를 검사했다. 테이블 상판과 하이라이트가 있는 대상은 실제 화면에서 선택 가능한 위치로 대조했다. 이전에 저장된 좌석 ID는 읽고 옮길 수 있게 했다.
- 추천 책을 읽고 고른 구절을 창가에 펼쳤을 때 기존 필사 기록·쪽이 유지되는지, 차를 고르고 잔에 따라 창가로 돌아오는지 위젯 검사로 확인했다. 390×844의 기기 크기에서 펜과 잉크를 고르고 시험지에 선을 그은 뒤 지웠다. 필사 기록 수는 그대로였다.
- 로컬 Chrome 390×844의 WebGL2 화면에서 작은 읽기 자리 → 추천 서가 → 전문 → 같은 읽기 자리, 차 선반 → 창가, 창가 펜 → 시험지 진입을 터치로 확인했다. 차의 온도 기호가 기본 글꼴에서 네모로 보이는 문제를 찾아 한글로 표시했다. 실제 화면은 로컬 `output/cafe-compact-interior-20261213/`에 보관한다.
- 새로 추가한 Chrome 위젯 검사에서 추천 책 전문을 불러오는 과정이 테스트 환경에 묶였다. 날짜와 짧은 내장 작품을 고정한 실제 카페 화면에서 상판 책을 바로 열고, 고른 구절만 창가에 놓는지 확인하도록 바꿨다. Chrome과 Flutter 위젯 검사에서 각각 통과했다. 로컬 웹 빌드에서는 실제 추천 책 《오만과 편견》과 오늘의 책 《작은 아씨들》을 열고, 별도로 고른 《서시》 구절을 창가에 펼쳤다.
- 전체 Dart 포맷 검사와 Flutter 정적 분석을 통과했다. iOS·Android 설치형 앱의 실제 기기 반응 시간과 판매 모델의 실물 필기 감각은 이번 검사 범위에 포함하지 않았다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49088079449)에서 Flutter 테스트 645건, 웹 음성 테스트 6건, Chrome 테스트 232건을 통과했다. 배포 소스는 `673ce4dd2736b7fe096984a3b7cc1137ba8c98a2`이고 공개 번들 `425965387892caa2`의 SHA-256을 대조했다.
- 공개 Chrome의 390×844와 320×672에서 같은 번들을 열었다. 두 폭에서 읽기 자리의 전문, 차를 따라 창가로 돌아가기, 펜 시험지 진입을 확인했다. 390px에서 고른 구절을 창가에 펼쳤고, 320px에서 전문을 닫아 같은 읽기 자리로 돌아왔다. 두 검사 모두 WebGL2로 렌더링했다.

## 2026-12-13 · 사진에서 글을 한 번에 끌어 고르기

- 사진에서 인식한 글을 잠깐 누른 채 문단을 넘어 끌고 손을 뗄 때 범위를 확정한다. 짧게 쓸어 올리면 읽는 화면이 스크롤되고, 선택 중에 가장자리에 머물면 글이 손가락 아래로 스크롤된다. 정방향·역방향, 이모지 글자 경계, 선택 취소, 가장자리에서 손을 뗀 뒤 스크롤 정지를 위젯으로 확인했다.
- 로컬 Chrome 320×640, 390×844에서 사진을 올리고 한 번의 터치 드래그로 세 줄에 걸친 글을 골랐다. 390×640에서는 16줄의 검수용 사진 첫 줄에서 시작해 자동 스크롤로 마지막 줄 일부까지 골랐다. 터치를 유지하는 동안에는 종이 위에 밑칠만 보였고, 손을 떼자 하단의 필사하기가 활성화됐다. 첫 웹 검사에서는 접근성용 요소가 터치를 받아 길게 눌러도 구절이 잡히지 않았다. 구절을 고르는 종이에 물리 입력을 연결하고 접근성 트리의 글과 범위 조절 동작을 유지했다.
- 세 로컬 Chrome 검사에서 고른 구절만 저장됐고 필사 본문은 비어 있었다. 새로고침 후 쪽과 원문이 유지됐으며 사진 식별자는 올린 원본의 SHA-256과 일치했다. 화면은 로컬 `output/photo-swipe-20261213/`에 보관했다. iOS·Android 실기기와 화면 읽기 프로그램의 조작은 이번 검증 범위 밖이다.
- `577c007`에서 Dart 포맷 검사와 Flutter 정적 분석을 통과했다. 로컬 전체 검사에서 634개가 통과했고, 시간 초과한 카페 수채화 검사 1개는 단독 재실행에서 통과했다. 접근성용 문단 선택과 시작·끝 이동도 위젯에서 확인했다. GitHub Pages 배포 검사도 통과했다. 공개 번들 `e4876b4ba2060a1a`의 SHA-256을 확인하고, 공개 Chrome에서 320×640·390×844 여러 줄 선택과 390×640의 가장자리 스크롤을 재현했다. 세 경로에서 필사 본문이 비어 있었고, 새로고침 후 선택한 원문과 원본 사진 식별자가 유지됐다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/49080345449)

## 2026-12-13 · 개발자 페르소나의 모듈 설계와 저사양 기기 기준

- 사용자가 요청한 아이템·기능별 모듈화, 응집성, 확장성, 저사양 휴대폰에서의 동작을
  개발자 프로필에 반영했다. [개발자 판단 기준](personas/developer.md#현재-판단-기준)
- `577c007` 앱 소스에서 관련 Dart 파일 포맷, Flutter 정적 분석, 카페 원문 위치 복원
  자동 테스트 1개를 통과했다. 별도 원문·쪽 이동·책장 회귀 묶음은 오래 걸려 중단했다.
  이번 변경은 문서이며 저사양 실기기에서 성능을 측정한 결과는 없다.

## 2026-12-13 · 종교·철학 서가와 한국어 전문 복구

- 작품 8종을 서가에 추가하고 기존 원어판 4종에 한국어판을 연결했다. 로컬 Chrome 390×844에서 시편·불경 등으로 12종을 검색해 작품별 한국어판의 첫 장을 열고, 열람만 했을 때 필사 쪽이 생기지 않는 것을 확인했다. 화면과 결과는 로컬 `output/restored-works-20261213/`에 있다.
- 내장 성경의 장·절 행 수는 1,189·31,103이다. 《난중일기》는 전서본의 연도별 제목 및 문단 수와 대조해 7년 1,594문단을 확인했다. 번역의 출처와 직접 옮긴 범위는 [작품 번역 검토](catalog-translation-review.md)에 기록했다. 《맹자》 한국어 전문은 보류했다. 정적 분석과 Dart 포맷 검사를 통과했다. iOS·Android 실기기와 번역의 외부 전문가 감수는 이번 확인 범위에 포함하지 않았다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49082121920)가 성공했다. 공개 번들 `bb5db3e5ceded2de`에서 12종을 찾아 첫 장을 열고, 열람만으로 새 필사 쪽이 생기지 않는 것을 확인했다. 공개 《법구경》·《성경》·《난중일기》 한국어 파일의 SHA-256을 소스와 대조했다. 화면과 확인 결과는 로컬 `output/restored-works-20261213/public/`에 있다.

## 2026-12-13 · 카페 좌석의 왼쪽 상단 메뉴

- 첨부 화면에 보이는 ‘담아 둔 원문’과 ‘일어나기’를 카페 제목 아래 8px 간격의 한 종이 바탕에 두었다. 쓰는 쪽·책장·목차·쪽 목록에는 이전 메뉴 스타일을 복원했다.
- 320×672·글씨 160%에서 안쪽 자리 메뉴가 제목 바탕의 왼쪽에 정렬되고 버튼마다 48px 이상 누를 수 있음을 확인했다. 원문 버튼은 현재 좌석을 전달하고, 일어나면 좌석 메뉴가 사라진다. 창가 서가, 첫 화면의 내 원문 필사, 책장 오른쪽 새 책을 포함해 관련 위젯 검사 4건과 Dart 포맷·Flutter 정적 분석을 통과했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49078889747)에서 Flutter 테스트 633건과 Chrome 테스트 229건을 통과했다. 공개 `f0ca447` 번들 `e42d442d20c94c9a`의 SHA-256을 로컬 빌드와 대조했다. 공개 Chrome의 320×672·390×760에서 안쪽 자리에 앉아 메뉴 간격과 눌림 영역을 확인했다. 원문 목록을 닫으면 같은 자리에 돌아왔고, 일어나면 좌석 메뉴가 숨겨졌다. 실기기와 모바일 Safari는 미검수다.

## 2026-12-13 · 사진에서 고른 구절로 필사

- 사진의 OCR 결과에서 문단을 눌러 고르고, 양끝 손잡이로 글자 범위를 줄이는 동작을 검사했다. 편집에서 글을 고친 뒤 종료 버튼을 따로 거치지 않고 고른 구절만 담았다. 빈 필사 쪽, 이전 쪽의 본문과 커서, 원본 사진 파일과 구절의 사진 좌표를 위젯 검사로 대조했다.
- 모바일 크기의 로컬 Chrome 320×640과 390×844에서 합성 한글 사진을 파일 선택기로 올렸다. 원문 목록과 첫 종이의 ‘내 원문으로 필사’ 두 경로를 확인했다. 390px에서 문단을 고른 뒤 손잡이로 끝을 줄여 필사했고, 새로고침 뒤 활성 쪽·구절이 유지됐다. 브라우저 IndexedDB의 원본 사진 SHA-256은 올린 파일과 같았다. 화면 근거는 로컬 `output/photo-excerpt-flow-20261213/`에 보관한다.
- 한 문단 사진은 별도 선택 없이 ‘필사하기’가 활성화됐다. 설치형 앱의 카메라·앨범 권한과 iOS·Android 실기기 조작은 이번 검증 범위에 포함하지 않았다.
- `b5338fd`에서 Dart 포맷 검사와 Flutter 정적 분석, 원문·책장 테스트 66개, 전체 Flutter 테스트 632개가 통과했다. 직전 통합 배포에서 어긋난 빈 책장 ‘새 책’ 버튼의 오른쪽 정렬은 같은 릴리스에 반영된 책장 변경으로 복구됐다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49065812859)에서 전체 검사와 배포를 통과했다. 공개 소스 `b5338fd`와 번들 `a72ef5474a4226ca`의 SHA-256을 확인했다. 공개 Chrome 390×844에서는 첫 종이에서 사진을 골라 문단을 누르고 터치로 끝 손잡이를 좁혔다. 320×640에서는 원문 목록에서 사진을 담아 문단을 바로 골랐다. 두 환경에서 선택한 구절만 저장되고 필사 본문은 비어 있었다. 새로고침 뒤 쪽과 원문이 같았고 IndexedDB 원본 사진은 입력 파일과 같은 SHA-256이었다.

## 2026-12-13 · 첫 화면과 카페 서가의 진입, 상단 메뉴

- 첫 종이에서 ‘내 원문으로 필사’로 붙여넣기·사진 고르기를 열었다. 위젯 검사에서 사진 선택 취소와 뒤로 가기는 빈 첫 종이를 유지했고, 붙여넣고 ‘필사하기’를 누르면 책 없이 저장된 원문과 빈 필사 쪽을 열고 입력 초점을 받았다.
- 창가에서 ‘담아 둔 원문’, ‘노트 고르기’, ‘카페 서가’의 순서와 좌우 배치를 확인했다. 320×672와 시스템 글씨 160%에서 각 누름 영역이 48px 높이 이상이고 새 서가 조작이 한 번 실행되는지 검사했다. 쓰는 쪽 헤더와 책장·목차·쪽 목록에도 종이 메뉴 바탕과 그룹을 사용했다.
- 첫 배포 검사의 책장 테스트에서 ‘새 책’이 오른쪽 끝에서 안쪽으로 이동한 것을 확인했다. 그룹을 책장 폭에 맞추고 320px·160%에서 오른쪽 여백 20px과 48px 누름 높이를 복원했다.
- Dart 포맷 검사와 Flutter 정적 분석을 통과했다. 사진 권한·카메라·실제 키보드와 실기기 접근성은 이번 위젯 검사 범위에 포함되지 않는다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/49065812859)에서 Flutter 테스트 632건과 Chrome 테스트 228건을 통과했다. 공개 `b5338fd` 번들 `a72ef5474a4226ca`의 SHA-256은 로컬 빌드와 일치했다. 공개 Chrome 390×844에서 원문 담기를 열고 취소한 뒤 다시 들어가 책 없이 필사를 시작했다. 쪽 목록 메뉴에서 돌아와 같은 쪽을 확인했다. 320×672에서는 책장 양쪽의 메뉴와 창가 상단 세 메뉴의 누름 영역을 확인했다. 서가에서 작품 목록을 열고 닫아 새 글 없이 같은 창가로 돌아왔다.

## 2026-12-11 · 모바일 첫 사용 실험 자료와 예행 점검

- 두 단락의 한글 원문 사진, T2 예비 글과 T3·T4 당일용 백업을 만드는 도구를 준비했다. 앱의 백업 읽기와 복원 경로를 거쳐 로컬 SQLite에 저장하고 다시 열었다. 책 없는 예비 글, ‘저녁 노트’의 활성 글과 커서, ‘정원 노트’의 오늘의 필사 목적지에 같은 자료가 남았다. 두 날짜의 백업을 생성해 날짜별 원문 식별자도 확인했다. [세션 준비 안내](usability/session-setup.md)
- `5d9124c` 소스의 iPhone 17 Pro 시뮬레이터(iOS 26.2) 빌드를 별도 테스트 기기에 설치했다. 새 설치에서 첫 종이의 예시와 시작 동작이 보였고 책·글·쪽은 각각 0건이었다. 표준 테스트 DB를 시뮬레이터에 준비해 재실행한 뒤, ‘저녁 노트’의 본문과 원문이 화면에 보였고 활성 쪽, 두 쪽의 본문·커서·원문 ID가 SQLite에 그대로 남았다. 실험용 사진을 시뮬레이터 사진 앱에 추가했고, macOS Vision에서 샘플 네 줄을 읽었다. 시뮬레이터의 직접 조작과 앱의 사진 가져오기·OCR 동선은 미검수다. 화면과 SQLite 대조 값은 로컬 `output/mobile-first-use-rehearsal-20261211/`에 보관했다.
- 같은 소스로 Android 디버그 APK를 빌드했다. 연결된 Android 실기기가 없었고, 기존 에뮬레이터는 32비트 x86 이미지여서 설치·실행을 확인하지 못했다. 연결된 iPhone에는 기존 앱이 설치되어 있었다. 개인 기록을 사용하지 않고 별도 시뮬레이터에서 점검했다.
- Dart 포맷, Flutter 정적 분석, 백업·원문·오늘의 필사와 임시 SQLite 자료 검증 테스트 23개가 통과했다. 참가자 관찰과 양쪽 모바일 실기기 점검은 미실시다. [실험 결과 집계표](usability/2026-12-mobile-first-use-results.md)

## 2026-12-11 · 첫 사용자 모바일 사용성 실험 준비

- 처음 온 독자 5명을 관찰하기 위한 실험 계획, 과제 카드, 기록지, 결과 집계 양식을 만들었다. 첫 종이의 예시와 실제 입력, 원문·사진에서 같은 쪽으로 복귀하는 조건, 책장의 두 목적지를 제품·이동 기준과 대조했다.
  [실험 계획](usability/2026-12-mobile-first-use-plan.md) · [참여자 과제 카드](usability/participant-tasks.md) · [관찰 기록지](usability/observation-template.md)
- 새 문서 네 개, 상대 링크 23개, 표 열 수, 과제 카드의 조작 단서 제외, 계획과 집계표의 합격 수치를 점검했다. 문서 변경의 기준 소스는 `8aca915`다.
- `dart format --output=none --set-exit-if-changed lib test`에서 314개 파일에 변경이 없었다. `flutter analyze --no-pub`와 `flutter test --no-pub --concurrency=3 --reporter expanded`를 실행해 분석 오류 없이 전체 테스트 626개가 통과했다.
- 실제 독자 관찰과 iOS·Android 실기기 실험은 미실시다. 웹 출시 검수는 실험 범위에 포함하지 않았다.
  [결과 집계 양식](usability/2026-12-mobile-first-use-results.md)

## 2026-12-10 · 브랜드 판단을 다시 쓰는 사례 목록

- 원본 사진과 쓰던 줄, 읽은 뒤 복귀, 첫 사용의 예시 필사를 초기 사례로 연결했다.
  각 사례에서 주담당, 역할의 판단, 기존에 검수한 범위, 남은 확인을 읽을 수 있게 했다.
  공통 기준·프로필·검증 기록과 연결된 링크를 두 작업본에서 대조했다.
  [판단 기록과 사례](personas/README.md#판단-기록과-사례)
- 시작할 때 관련 사례를 읽고, 다음에 같은 판단을 적용한 결과를 기존 이력과 일일 리포트로
  이어 가도록 작업 규칙을 갱신했다. 기기 간 복원과 실제 첫 사용 관찰은 다음 확인으로 남겼다.
- 관련 Dart 파일 포맷, Flutter 정적 분석, 원문·쪽 이동·책장 Flutter 테스트 58개를 통과했다.

## 2026-12-10 · 사용자의 질문을 브랜드 기준에 반영

- 이 대화에서 사용자가 짚은 여섯 방향을 공통 브랜드 문서에 기록하고, 일곱 역할의
  실제 판단 기준과 연결했다. 직접 정한 방향, 질문에서 읽어 낸 해석, 화면 단위
  선택을 다루는 방식을 정했다. [브랜드를 세우는 판단](brand-personas.md#브랜드를-세우는-판단)
- 역할별 기준, 입사 양식, 작업 규칙, 기존 일일 리포트 설명에 이어지는 링크를 확인했다.
  첫 사용자의 반응은 이후에 관찰할 항목으로 남겼다.
- 관련 Dart 파일 포맷 확인, Flutter 정적 분석, 원문·쪽 이동·책장 Flutter 테스트 58개를 통과했다.

## 2026-12-10 · 페르소나의 원칙과 마음가짐

- 공통 브랜드 문서에 함께 품는 마음을 두고, 활동 역할 7개의 프로필에 고유한 원칙·생각·마음가짐을
  마련했다. 입사 양식과 작업 규칙을 연결하고, 다음 요청에서 적용한 결과를 같은 판단 이력에
  남기도록 했다. [다듬는 방법](personas/README.md#원칙과-마음가짐-다듬기)
- 사용자가 원본 사진에 추억이 담긴다고 한 요청을 개발자의 판단 이력에 연결했다. 설치형 앱의
  기기 간 복원은 다음 적용 과제로 남겼다. 프로필의 항목, 사례 링크, 일일 리포트 연결을
  대조했다. [개발자 사례](personas/developer.md#사진과-함께-남기는-기억)
- 관련 Dart 파일 포맷, Flutter 정적 분석, 원문·쪽 이동·책장 테스트 58개가 통과했다.

## 2026-12-09 · 작품 서가의 《데미안》과 한국어 전문 범위

- 변경 전 공개 목록의 세계문학·고전은 30편이다. 24편에 한국어 전문이 있고,
  《돈키호테》·《장자》·《맹자》·《오디세이아》·《난중일기》 5편은 원어 전문과
  한국어 발췌를 제공한다. 〈어린 왕자〉는 외부 판본을 안내한다. 《데미안》은 작품
  목록에 없었다. 추가 후 31편이며 외부 판본 안내는 두 작품이다.
- 《데미안》을 제목과 작가명으로 찾고 판본 안내를 연 뒤 검색어를 복원했다.
  민음사 한국어판 소개와 프로젝트 구텐베르크 독일어판을 각각 외부 브라우저로 연다.
  구텐베르크의 퍼블릭 도메인 표시는 미국 기준이며 앱과 공개 웹에는 전문 파일을 싣지
  않는다. 국내 출판 번역은 출판사 판본 소개로 연결한다.
  [민음사 한국어판](https://app.minumsa.com/books/9788937460449) ·
  [구텐베르크 독일어판](https://www.gutenberg.org/ebooks/41907) ·
  [독일 저작권법 §64](https://www.gesetze-im-internet.de/urhg/__64.html)
- Dart 포맷, Flutter 정적 분석, 책장·전문·삽화·오늘의 필사 테스트 58개를 통과했다.
  로컬과 공개 Chrome의 390×844 화면에서 ‘책장 → 작품 보기 → 데미안’을 열고
  외부 링크 두 개와 돌아온 검색 위치를 확인했다. 테스트 쪽의 본문과 커서를 유지했다.
  네이티브 실기기와 시뮬레이터는 이번 변경에서 조작하지 않았다.
  [검색 화면](../output/demian-works-catalog-20261209/public-390/01-demian-search.png) ·
  [판본 안내](../output/demian-works-catalog-20261209/public-390/02-demian-editions.png) ·
  [브라우저 결과](../output/demian-works-catalog-20261209/public-390/catalog-evidence.json)
- 기본 이미지 생성 도구로 책등 삽화를 만들고 448×299 투명 WebP로 저장했다.
  [책등 삽화](../assets/images/world-shelf-demian.webp)
- GitHub의 전체 Flutter 테스트와 Chrome 검사를 통과했다. 공개 소스 `309e32f`를 확인하고 공개 JavaScript와 삽화 해시를 대조했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48290886447) ·
  [공개 번들 해시](../output/demian-works-catalog-20261209/published-bundle.json)

```text
Use case: illustration-story. Create an original 3:2 landscape watercolor vignette for the tiny book-spine artwork of Hermann Hesse’s Demian in a paper-textured reading app. A single brown sparrowhawk with partly opened wings rises from a pale broken eggshell, with a small soft wash of muted olive and warm gray behind it. One clear centered silhouette that remains readable at thumbnail size. Antique watercolor on paper, small areas of dry brush and softly feathered irregular outer edges fading into genuine transparency, ample transparent margin. Warm sepia, faded olive and ivory. No lettering, typography, signatures, borders or existing book-cover design.
```

## 2026-12-09 · 카페 의자 착석

- 카페 책상에 앉을 때 좌판 앞으로 옆걸음하는 동안 책상을 향하고 그대로 자세를 낮춘다.
  앉고 일어날 때 책상 의자의 추종 카메라 회전을 줄였다. 착석 뒤에는 책상을 1인칭으로 본다.
- Dart 포맷과 Flutter 정적 분석을 통과했다. 카페 보행, 물건, 재방문, 공간과 뜰 테스트
  53개를 통과했다. 창가·안쪽·큰 책상에서 마지막 옆걸음과 착석 중 몸의 방향을 확인했다.
- 조이콘을 밀 때 뒤에서 조금 더 높게 보는 구도는 뜰의 같은 위치와 방향에서 비교 시안으로 검토했다.
  [조이콘 이동 구도 비교](../output/cafe-chair-and-camera-20261209/joystick-camera-comparison.png)
- 로컬 웹과 공개 Chrome의 모바일 뷰포트에서 창가 의자에서 일어난 뒤 다시 앉았다.
  390×844에서는 공간 안내의 ‘창가에서 쓰기’를 골랐고, 320×640에서는 ‘창가 자리 의자’를 직접 눌렀다.
  창가에서 1인칭으로 전환하기 직전, 기존 웹의 카메라는 착석 방향과 약 24도 차이가 났다.
  공개 수정 빌드는 두 동선 모두 1인칭으로 전환하기 전 마지막 1초 동안 같은 방향을 유지했다.
  두 경로에서 1인칭 노트가 보였고 브라우저 런타임 예외는 없었다. iOS와 Android 실기기는 미검증이다.
  [카메라 방향 대조](../output/cafe-chair-and-camera-20261209/published/seating-motion.json) ·
  [공개 착석 화면](../output/cafe-chair-and-camera-20261209/published/direct-320/03-reseated-first-person.png)
- 변경 `df07593`을 포함한 `309e32f`의 전체 Flutter 테스트와 Chrome 검사를 통과했다.
  GitHub Pages 배포 뒤 공개 로더와 앱 번들 해시를 확인하고 실제 브라우저가 받은 버전을 대조했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/48290886447) ·
  [공개 번들 해시](../output/cafe-chair-and-camera-20261209/published/published-bundle.json)

## 2026-12-09 · 책장 하단의 아래 화살표

[GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/48290886447)에서 전체 Flutter 테스트, Chrome 검사, 빌드와 게시를 통과했다. 공개 번들 `e33554f47bb052e7`의 SHA-256을 대조했다. 합성 기록을 넣은 별도 Chrome 프로필에서 320×640 긴 책장의 누름 영역과 같은 줄 정렬, 화살표로 끝까지 이동·숨김, 위로 밀어 다시 표시, ‘작품 보기’ 위치와 쓰던 글·커서 보존을 확인했다. 390×844의 짧은 책장에서는 화살표가 없었다. 근거는 로컬 `output/bookshelf-scroll-20261209/`의 `public-verified-320`과 `public-short-390`에 남겼다.

Dart 포맷, Flutter 정적 분석과 책장·오늘의 필사 테스트 21개를 통과했다. 320px·160% 글씨의 위젯 검사에서 화살표가 최소 48px의 독립된 누름 영역을 가지며 ‘작품 보기’와 같은 줄에 놓이는지 확인했다. 화살표를 눌러 내려가기, 마지막 선반에서 숨기기, 위로 스크롤하면 다시 표시하기, 검색과 크기 변경, 본문·커서 보존을 검사했다. 실기기와 처음 쓰는 사람의 발견 가능성은 미확인이다.


## 2026-12-09 · 쓰기 도구에서 현재 책 꾸미기

- 책에 담긴 글의 쓰기 도구에서 문장 견본과 도구 설정 사이에 ‘책 꾸미기’를 표시한다.
  현재 책의 꾸미기를 열고, 뒤로 가면 보던 쓰기 도구로 돌아온다. 한 번 더 뒤로 가면
  쓰던 쪽, 본문, 커서와 선택한 도구가 유지된다. 책에 담기 전의 글에서는 항목을 숨긴다.
- Dart 포맷과 Flutter 정적 분석을 통과했다. 이동·쓰기 도구 테스트 15개와
  진입 테스트 7개에서 현재 책의 내지 저장, 다른 책 보존, 쓰던 쪽과 선택 영역 복귀,
  낱장의 꾸미기 항목 숨김을 확인했다.
- 로컬 및 공개 Chrome 390×844·320×640에서 테스트용 책 두 권으로 실제 화면을 조작했다.
  ‘책 꾸미기’로 저녁 노트의 내지만 바꾸고, 상단 뒤로로 쓰기 도구에 돌아온 뒤
  왼쪽 가장자리 스와이프로 같은 쪽을 열었다. 저장된 본문과 커서는 유지됐다.
  공개 Chrome 320×640에서 책에 담기 전 글은 쓰기 도구에 꾸미기 항목이 없었다.
  [공개 쓰기 도구](../output/writing-tools-book-entry-20261209/public-390/01-writing-tools.png) ·
  [공개 책 꾸미기](../output/writing-tools-book-entry-20261209/public-320/02-book-appearance.png) ·
  [공개 조작 결과](../output/writing-tools-book-entry-20261209/public-browser-summary.json)
- iOS 26.4.1의 iPhone 17 Pro 시뮬레이터에서 공개 소스 빌드 `0ddcdc9`를
  설치하고 XCUITest로 같은 동선을 조작했다. SQLite에서 현재 책의 내지만 바뀌고 두 쪽의
  본문·커서와 활성 쪽이 유지됐음을 읽어 확인했다. 검수용 시뮬레이터는 종료 상태를
  확인한 뒤 정리했다. iOS 실기기, 모바일 Safari, Android에서는 조작하지 않았다.
  [iOS 화면](../output/writing-tools-book-entry-20261209/ios-published/captures/01-writing-tools.png) ·
  [저장 검수](../output/writing-tools-book-entry-20261209/ios-published/interaction.json) ·
  [시뮬레이터 종료](../output/writing-tools-book-entry-20261209/ios-published/simulator-state.json)
- GitHub의 전체 Flutter 테스트와 Chrome 검사, Pages 빌드·배포를 통과했다.
  공개 스크립트 해시와 실제 브라우저가 받은 스크립트를 대조했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48283387958) ·
  [공개 번들 해시](../output/writing-tools-book-entry-20261209/published-bundle.json)

## 《피노키오의 모험》 전문 교체 · 2026-12-09

- 구텐베르크의 베므포라드 1902년판과 앱 원어판의 장·본문을 대조했다.
  한국어 1,749문단을 이탈리아어 원문으로 문장마다 확인하고, 제목 36개와
  본문 1,746문단을 교체했다. 33장 포스터는 양쪽 판본에 복원했다.
  [대조 기록](catalog-translation-review.md#피노키오의-모험-서른여섯-장-전문-교체--2026-12-09)
- Dart 포맷, Flutter 정적 분석, 전문·삽화·원문 테스트 41개와 전체 Flutter
  테스트 626개를 통과했다. 원어판과 한국어판의 기존 책갈피, 묘비의
  줄바꿈, 포스터의 양쪽 문구를 검사했다. 내보낸 판본 목록으로 기본
  한국어판과 삽화 위치, 두 본문 지문을 확인했다. 독립 감수와 iOS·Android
  설치는 미검증이다.
- GitHub `d719a15`에서 Chrome 검사와 Pages 배포를 통과했다. 공개 번들
  `0bb6efca591e1f52`에서 《피노키오의 모험》의 두 판본을 포함한 누적
  변경 JSON 23개가 저장소와 SHA-256으로 일치했다.
  [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/48310126067)

## 《80일간의 세계 일주》 전문 교정 · 2026-12-09

- 프랑스어 구텐베르크판과 앱 원어판의 37장 본문을 낱말 순서로
  대조했다. 한국어 1,651문단은 문장마다 읽고 1,647문단을 교정했다.
  [대조 기록](catalog-translation-review.md#80일간의-세계-일주-서른일곱-장-전문-교정--2026-12-09)
- Dart 포맷, Flutter 정적 분석, 전문·삽화·원문 테스트 40개와 전체 Flutter
  테스트 625개를 통과했다. 한국어 책갈피 두 곳의 문단 시작 위치와 CC BY
  크레디트를 검사했다. 판본 목록 내보내기에서 기본 한국어판, 삽화 위치,
  본문 지문을 확인했다. 독립 감수와 iOS·Android 설치는 미검증이다.
- GitHub `6224207`에서 Chrome 검사와 Pages 배포를 통과했다. 공개 번들
  `8160a4ba91506a86`에서 이 한국어판을 포함한 누적 변경 JSON 21개가
  저장소와 SHA-256으로 일치했다.
  [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/48305530530)

## 《알프스 소녀 하이디》 전문 교체 · 2026-12-09

- 두 구텐베르크 독일어판과 앱의 23장 본문이 낱말 순서까지 일치했다.
  기존 한국어 1,541문단을 원어로 대조해 1·2부를 다시 옮겼다.
  [대조 기록](catalog-translation-review.md#알프스-소녀-하이디-12부-전문-교체--2026-12-09)
- Dart 포맷, Flutter 정적 분석과 전문·원문·삽화 관련 테스트 40개를
  통과했다. 두 판본의 문단 수, 찬송의 줄바꿈, 기존 한국어 책갈피가
  같은 문단을 여는지 검사했다. 판본 목록
  내보내기에서 번역 표기와 본문 지문을 확인했다. 독립 감수와 iOS·Android
  설치는 미검증이다.
- GitHub `a4330c8`와 일치하는 트리에서 Flutter 테스트 624개를 통과했다.
  공개 번들 `80510eddb26204db`의 《하이디》 교정본을 포함한 누적 변경 JSON
  20개가 저장소와 SHA-256으로 일치했다.
  [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/48296363117)

## 《빨간 머리 앤》 전문 대조 · 2026-12-09

- 한국어 제공처가 연결한 영어판의 서른여덟 장을 처음부터 끝까지 대조해
  한국어 1,802문단 중 535개와 제목 네 개를 고쳤다. 기존 영어판과의 대사
  차이도 확인했다. [대조 기록](catalog-translation-review.md#빨간-머리-앤-서른여덟-장-전문-대조--2026-12-09)
- Dart 포맷, `flutter analyze --no-pub`와 전문·삽화·진입 테스트 43개를
  통과했다. CC BY 크레디트, 15장의 칠판 문구, 책갈피가 15장의 같은
  문단 시작으로 돌아오는지 확인했다. 판본 목록 내보내기도 확인했다.
  독립 감수와 iOS·Android 설치는 미검증이다.
- GitHub `6d0960c`와 일치하는 작업 트리에서 Flutter 테스트 620개를 통과했다.
  이 변경을 포함한 GitHub `309e32f`의 공개 번들 `e33554f47bb052e7`에서
  《빨간 머리 앤》을 포함한 누적 변경 JSON 19개가 저장소와 SHA-256으로 일치했다.
  [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/48290886447)

## 《비밀의 화원》 전문 교체 · 2026-12-09

- 구텐베르크 1911년판에 맞춰 두 편지의 인사와 서명을 복원했다.
  영어 27개 장의 낱말 순서가 출처와 일치했다. 한국어판도 스물일곱 장,
  2,130문단을 원문과 대조했다. [대조 기록](catalog-translation-review.md#비밀의-화원-스물일곱-장-전문-교체--2026-12-09)
- Dart 포맷과 `flutter analyze --no-pub`를 통과했다. 전문·삽화·판본 전환을
  확인하는 테스트 35개가 통과했다. 한국어 읽기 도구의 ‘한국어 번역’ 표기와
  영어 전환, 양쪽 판본에서 편지 다음 문단으로 돌아가는 기존 책갈피를 확인했다.
  판본 목록을 내보내 두 본문 파일과 삽화 위치를 확인했다.
  독립 감수와 iOS·Android 설치는 미검증이다.
- GitHub `37efebd`와 일치하는 작업 트리에서 Flutter 테스트 619개를 통과했다.
  공개 번들 `475f23243abc2d20`에서 양쪽 판본을 포함한 누적 변경 JSON 18개가
  저장소와 SHA-256으로 일치했다.
  [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/48283953592)

## 열세 번째·열네 번째 교정본 공개 웹 확인 · 2026-12-09

- 열세 편 배포의 공개 번들은 `958871d423e7ea24`였다. 공개 본문 JSON 15개가
  GitHub `e1adad5`의 파일과 SHA-256으로 일치했다.
  [열세 편 배포](https://github.com/namsoon00/writing-human/actions/runs/48272490178)
- 《보물섬》을 포함한 열네 편 배포의 공개 번들은 `57b7fd1fda138bbb`였다.
  공개 본문 JSON 16개가 GitHub `cebb5c8`의 파일과 SHA-256으로 일치했다.
  이 커밋의 Flutter 테스트 616개와 Pages 빌드·배포가 통과했다.
  [열네 편 배포](https://github.com/namsoon00/writing-human/actions/runs/48274945769)

## 《보물섬》 전문 대조 · 2026-12-09

- Dart 포맷과 `flutter analyze --no-pub`를 통과했다. 전문 읽기 테스트
  `flutter test --no-pub test/catalog_full_work_test.dart`의 25개 검사가 통과했다.
- 머리시, 헌사, 서른네 장과 각주를 포함하는 37개 단위, 1,401문단을 확인했다.
  항해용 사분의와 마지막 장까지 반복되는 8레알 은화, 한국어 책갈피가 같은
  문단을 여는 동작, CC BY 4.0 출처와 판본 지문을 확인했다.
  독립 감수와 iOS·Android 설치는 미검증이다. [대조 기록](catalog-translation-review.md)

## 첫 11편 공개 웹 확인 · 2026-12-09

- [열한 편을 포함한 배포](https://github.com/namsoon00/writing-human/actions/runs/48266469227)의
  공개 번들은 `a81a33514bab8252`였다. 공개 본문 JSON 13개의 SHA-256이
  《이상한 나라의 앨리스》와 《크리스마스 캐럴》 교정을 담은 GitHub
  `4f84c4d`의 파일 해시와 각각 일치했다.

## 《오즈의 마법사》 전문 대조 · 2026-12-09

- Dart 포맷과 `flutter analyze --no-pub`를 통과했다. 전문 읽기 테스트
  `flutter test --no-pub test/catalog_full_work_test.dart`의 24개 검사가 통과했다.
- 한국어 서문과 24장 1,109문단, 11·12·21장의 교정 구절과 마지막 문단을
  확인했다. 에메랄드 시의 같은 문단으로 돌아가는 기존 책갈피와 CC BY 4.0
  출처를 확인했다. 영어판은 본문과 책갈피 버전을 유지했다.
- `dart run tool/export_catalog_editions.dart`로 판본 지문을 확인했다.
  독립 감수와 iOS·Android 설치는 미검증이다.
  [원문 및 대조 기록](catalog-translation-review.md#오즈의-마법사-서문과-스물네-장-교정--2026-12-09)

## 《키다리 아저씨》 전문 교체 · 2026-12-09

- Dart 포맷과 `flutter analyze --no-pub`, `flutter test --no-pub test/catalog_full_work_test.dart`
  23개를 통과했다. 두 판본의 89개 읽기 단위를 끝까지 열어 각 장 문단 수를
  확인했다. 네잎클로버와 마지막 편지의 복원된 대사를 검사했다.
- 한국어판을 교체하기 전에 마지막 편지의 중간에 저장한 책갈피가 교체 후 같은
  문단을 여는지 확인했다. 영어판의 기존 책갈피 키를 유지했고 두 판본을 구분한다.
  `dart run tool/export_catalog_editions.dart`로 두 판본의 지문을 확인했다.
  독립 감수와 iOS·Android 설치는 미검증이다.
  [원문 및 대조 기록](catalog-translation-review.md#키다리-아저씨-첫-장면과-편지-전문-교체--2026-12-09)

## 첫 9편 공개 웹 확인 · 2026-12-09

- [아홉 편을 포함한 배포](https://github.com/namsoon00/writing-human/actions/runs/48264381345)의
  공개 번들은 `376ceb040abc160b`였다. 《은하철도의 밤》과 《변신》을 포함한
  변경 본문 JSON 10개의 SHA-256이 GitHub `3191b18`의 파일 해시와 각각 일치했다.

## 《크리스마스 캐럴》 전문 대조 · 2026-12-09

- Dart 포맷과 `flutter analyze --no-pub`를 통과했다. 전문 읽기 테스트
  `flutter test --no-pub test/catalog_full_work_test.dart`의 22개 검사가 통과했다.
  1악장의 두 판본에서 소년이 부르는 노래와 한국어판 5악장 712문단을 확인했다.
- 영어는 복원한 노래 다음, 한국어는 4악장의 교정 문단 다음에 저장했던 예전
  책갈피가 같은 문단을 다시 여는지 확인했다. 두 판본의 출처와 읽기 위치도 구분했다.
- `dart run tool/export_catalog_editions.dart`로 두 판본의 지문을 재생성했다.
  독립 감수와 iOS·Android 설치는 미검증이다. [대조 범위와 교정 내용](catalog-translation-review.md)

## 《이상한 나라의 앨리스》 전문 대조 · 2026-12-09

- Dart 포맷과 `flutter analyze --no-pub`를 통과했다.
  `flutter test --no-pub test/catalog_full_work_test.dart`에서 21개 테스트가
  통과했다. 머리시와 12장 798문단, CC BY 4.0 출처, 한국어 책갈피가 장 안의 같은
  문단을 여는 동작을 확인했다. 영어 원문과 한국어판의 책갈피는 따로 저장된다.
- `dart run tool/export_catalog_editions.dart`로 새 한국어판의 파일 지문을
  확인했다. 독립 감수와 iOS·Android 설치는 미검증이다.
  [대조 범위와 교정 내용](catalog-translation-review.md)

## 첫 7편 공개 웹 확인 · 2026-12-09

- [첫 6편 배포](https://github.com/namsoon00/writing-human/actions/runs/48258798603)의
  공개 번들은 `6b4e6305790feae4`였다. 공개 한국어 JSON 여섯 개의 SHA-256이
  GitHub `f5956cb`의 파일 해시와 각각 일치했다.
- [《눈의 여왕》 배포](https://github.com/namsoon00/writing-human/actions/runs/48260260720)의
  공개 번들은 `1e9e613d1efd2d1b`였다. 공개 한국어와 덴마크어 JSON 각각의
  SHA-256이 GitHub `a4cab07`의 파일 해시와 일치했다.

## 《변신》 전문 교체 · 2026-12-09

- Dart 포맷과 `flutter analyze --no-pub`,
  `flutter test --no-pub test/catalog_full_work_test.dart` 20개를 통과했다.
  세 장의 97개 문단, 첫 장의 시각과 마지막 장의 기존 책갈피 위치를 확인했다.
  `dart run tool/export_catalog_editions.dart`로 새 판본의 지문을 생성했다.
- 독일어 원어 파일의 낱말 순서를 출처 판본 본문과 대조했다. 한국어는 첫 문장부터
  끝까지 직접 대조해 다시 옮겼다. [검토 결과와 교정 사항](catalog-translation-review.md)
- 여기까지는 로컬 검사이며 독립 감수와 기기 설치는 진행하지 않았다.

## 《은하철도의 밤》 전문 교체 · 2026-12-09

- 변경한 Dart 세 파일의 포맷, `flutter analyze --no-pub`,
  `flutter test --no-pub test/catalog_full_work_test.dart` 19개를 통과했다.
  아홉 장의 449개 문단, 원고의 공백 표시, 마지막 장의 구조 장면과 과거 책갈피의
  대응 문단을 확인했다. `dart run tool/export_catalog_editions.dart`로
  새 한국어판의 지문을 생성했다.
- 원어 파일을 아오조라 문고의 비교 대상 판본과 확인했다. 독음과 외자 주석을
  제외한 본문을 1장 첫 문장부터 9장 끝까지 대조했다. 전체 검토 범위와 판본
  지문은 [번역 검토](catalog-translation-review.md)에 있다.
- 여기까지는 로컬 검사이며 독립 감수와 기기 설치는 진행하지 않았다.

## 《눈의 여왕》 전문과 찬송 복원 · 2026-12-09

- Dart 포맷, `flutter analyze --no-pub`,
  `flutter test --no-pub test/catalog_full_work_test.dart` 18개를 통과했다.
  두 판본에서 찬송이 2번째 이야기 한 곳, 7번째 이야기 두 곳에 나오고 줄바꿈이
  보존되는 것을 확인했다. 덴마크어판 7번째 이야기의 기존 책갈피가 두 찬송 뒤에
  있던 같은 문단을 열었으며 한국어판의 책갈피와도 분리됐다.
- 덴마크어 출처 판본과 앱의 원어 파일을 비교해 새로 복원한 찬송 세 곳 외에는
  낱말의 순서가 같음을 확인했다. `dart run tool/export_catalog_editions.dart`로
  두 판본의 파일 지문을 재생성했다. [대조 기록과 판본 지문](catalog-translation-review.md)
- 여기까지는 로컬 검사이며 독립 감수와 기기 설치 검증은 진행하지 않았다.

## 한국어 전문 6편 교정과 이전 책갈피 · 2026-12-09

- 변경한 Dart 8개 파일의 포맷, `flutter analyze --no-pub`,
  `flutter test --no-pub test/catalog_full_work_test.dart` 17개를 통과했다.
  기존 책갈피로 교정된 《고향》의 같은 문장과 재번역한 《사람은 무엇으로 사는가》의
  같은 문단을 열었다. 새 위치가 생기면 한 번 더 환산하지 않는다.
- 전문 5편의 14개 문단을 손봤고, 《사람은 무엇으로 사는가》는 러시아어 원문과
  기존 번역 262문단을 대조해 모두 다시 옮겼다. 장·문단·삽화 순서와 원어 파일을
  유지했다. `dart run tool/export_catalog_editions.dart`로 목록을 재생성했다.
  [검토 범위와 판본 지문](catalog-translation-review.md)
- 여기까지는 로컬에서 실행한 검사다. iPhone·Android 설치와 전문의 독립 감수는
  이 검증에서 다루지 않았다.

## 내장 판본 구조와 작품 번역 대조 · 2026-12-09

- Dart 포맷, Flutter 정적 분석, 전문·삽화·추천 관련 기존 검사 및 추가 검사 26개를
  통과했다. 다른 파일 공급 함수에서 돈키호테 2부가 먼저 돌아와도 1부부터 읽힌다.
  한 권 분량이 잘못된 JSON이면 부분적으로 열린 전문을 반환하지 않는다. 이전 구절도
  당시 출처와 문장에 따라 같은 장면을 찾는다.
- 배포용 목록을 두 번 생성해 같은 바이트가 나오는지 확인했다. 29개 작품의 53개 판본이
  전문 파일 54개와 장면 삽화 56개를 참조했다. 24개 번역판의 기본 판본은 실제 작품
  서가와 맞췄다. 이 목록은 초기 앱의 설치 자산과 별도다.
- 고전의 40구절을 원문 위치별로 대조해 13곳을 교정했다. 기존 한국어 전문 24편의
  원어 87,442개·한국어 110,111개 문장 구간이 각각 대조표에 한 번씩 들어갔다.
  검토 신호와 확인 사례, 판본 차이와 독립 감수 범위는
  [작품 번역 검토](catalog-translation-review.md)에 남겼다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48246078649)의
  공개 커밋 `cd0f6bb`과 실행 번들 `39f379b213c5a524`의 해시를 확인했다.
  공개 전문 54개·삽화 56개를 내보낸 목록의 파일 해시와 대조했다. 390×844 Chrome에서
  《돈키호테》 두 권과 목차를 열고, 교정한 《난중일기》 대목을 출처와 함께 저장한 뒤
  쓰던 글을 확인했다. iOS·Android 실기기는 미검수다. 문장 대조표와 공개 화면 캡처는
  `output/catalog-editions-20261209`에 보관한다.

## 작품 자산과 번역 대조 · 2026-12-09

- 저장소 `e546430`에서 `assets/full_works/`의 전문 JSON 54개는 총 22,054,428바이트다.
  gzip으로 각각 압축한 합계는 7,501,830바이트다. `pubspec.yaml`은 현재 전문 폴더를
  통째로 번들한다. iOS·Android 정식 빌드의 다운로드 크기와 설치 후 용량은 미측정이다.
- 고전 다섯 편의 한국어 필사 구절 40개를 표기한 원어 판본과 1차로 대조했다.
  《난중일기》 1592년 정월 초하루의 ‘조카 봉, 돈, 회’는 아들 회를 조카로 잘못 옮겼다.
  《오디세이아》 1권 1–5행으로 표기한 대목은 자신이 살아남고 동료를 귀향시키려
  애쓰는 5행의 뜻이 빠졌다. 공개 웹 번들 `1be1bf28f1f074c3`에서 두 문구의
  현재 표기를 확인했다.
- 기존 전문은 《비밀의 화원》 자동 번역판 일부를 대조했다. 2장의 바질 대사에서
  돌아갈 때를 주말로 특정하는 말과 아이들이 기뻐한다는 말이 빠졌다. 공개 한국어
  JSON이 저장소와 같은 내용임을 해시로 확인했다. 전체 전문과 외부 번역의 품질
  또는 이용 조건을 판본마다 확정하는 검수는 이번 범위 밖이었다.
- Dart 포맷, Flutter 정적 분석, 전문과 삽화 관련 기존 검사 20개를 통과했다.
  기존 검사는 작품 열기, 출처 표기, 삽화 연결을 확인한다. 위 번역 오류는 원문
  대조로 발견했다. 이번 기록은 조사와 판단만 추가한다.

## 2026-12-09 · 원문 책 삽화와 최근에 꽂은 책

- Dart 포맷과 Flutter 정적 분석, 책장·전문·SQLite·동기화 관련 테스트
  60개를 통과했다. 기존 자동 책등 배치에는 최신순을 적용하고, 직접 정리한
  선반 배치를 사용했다. 새로 꽂은 순서와 기존 필사 기록을 같은 파일에서 대조했다.
- [GitHub Pages 배포 48221724110](https://github.com/namsoon00/writing-human/actions/runs/48221724110)의
  전체 Flutter 테스트와 Chrome 회귀 검사·빌드·게시가 통과했다. 배포 소스
  `acd1a4f`의 공개 번들 `ef5dc6958aacbab2`과 실제 실행 스크립트의 SHA-256을 대조했다.
- 공개 Chrome 320×640·390×844에서 기본 배치에 있던 ‘마지막 잎새’와
  ‘행복한 왕자’가 최근 순으로 표지 삽화와 함께 보였다. ‘보물섬’을 꽂아
  첫 칸에서 표지 삽화를 확인하고, 책장 정리에서 책등으로 바꾼 뒤에도
  책등의 돛단배가 표시됐다. 새로고침 뒤 순서·책등·쓰던 글의 커서를 확인했다.
  [390px 결과](../output/recent-source-book-art-20261209/public-390/result.json) ·
  [320px 결과](../output/recent-source-book-art-20261209/public-320/result.json)
- iOS·Android 실기기와 모바일 Safari는 이번에 실행하지 않았다.

## 2026-12-09 · 요청의 주담당과 페르소나 운영

- 쓰는 인간 관련 요청에 주담당을 두는 원칙을 작업 규칙에 연결했다. 역할 명단과 일곱
  요청 예시를 대조하고, 직접 지정·후속 요청·복합 요청의 기준과 문서 링크를 확인했다.
  [요청을 맡고 답하기](personas/README.md#요청을-맡고-답하기)
- 페르소나 운영 담당의 첫 과업으로 역할과 요청 예시를 점검하고, 일일 리포트가 다룰
  변경과 근거 및 확인 과제를 정했다. [운영 담당](personas/manager.md)
- 관련 Dart 파일 포맷 확인, Flutter 정적 분석, 원문·쪽 이동·책장 테스트 56개를 통과했다.

## 2026-12-09 · 페르소나 팀과 새 역할 입사

- 기존 다섯 관점과 작가의 프로필을 만들고, 작업 전 역할 기준과 작업 뒤 새 판단을
  찾아갈 수 있도록 저장소 작업 규칙에 연결했다. [페르소나 팀](personas/README.md)
- 프로필 6개, 명단과 문서 링크 42개를 확인했다. 예시 역할을 입사 양식에서 시작해
  첫 과업과 판단 기록을 채운 뒤 시험 적용·활동·보관이 어떻게 이어지는지 문서상에서
  검수했다. 추가 역할의 실제 업무 결과는 이 검수에 포함하지 않았다.
- 관련 Dart 파일 포맷 확인, Flutter 정적 분석, 원문·쪽 이동·책장 테스트 56개를 통과했다.

## 2026-12-09 · 내 책장에 원문 책 꽂기

- Dart 포맷·Flutter 정적 분석과 관련 테스트 72개, 카페에서 ‘서시’를 꽂고
  구절을 담는 추가 검사를 통과했다. 실제 테스트 SQLite 파일을 닫고 다시 열어
  작품 선택·판본·선반 배치를 확인했다. 백업 병합과 계정 동기화 중 기기 선반의
  보존을 검사했고 원문 책을 뺀 뒤 기존 구절과 필사 쪽은 그대로였다.
- 로컬 Chrome에서 쓰기 실패를 한 번 재현했다. 성공으로 표시되지 않았고 같은
  읽기 화면에서 다시 눌렀을 때 한 권만 꽂혔다.
- [GitHub Pages 배포 48217107143](https://github.com/namsoon00/writing-human/actions/runs/48217107143)의
  전체 Flutter 테스트와 Chrome 회귀 검사, 빌드와 게시를 통과했다. 공개
  소스 `5051027`, 공개 실행 번들 `765d7ef6144c6c03`의 실제 SHA-256을 대조했다.
- 공개 Chrome의 390×844·320×640 터치 화면에서 ‘행복한 왕자’를 기존 노트 옆에
  꽂고 책장 정리에서 순서를 바꿨다. 새로고침 뒤 작가로 검색해 영어 원문
  2쪽을 열었다. 선반에서 빼고 기존 글의 본문·커서와 담아 둔 구절을 대조했다.
  [390px](../output/source-books-in-shelf-20261209/public-390/result.json) ·
  [320px](../output/source-books-in-shelf-20261209/public-320/result.json)
- 공개 카페의 ‘오늘의 한 권’에서 ‘서시’를 꽂고 ‘작품 보기’에서 같은 작품을
  열어 한 권으로 표시되는 것을 확인했다.
  [카페와 작품 확인](../output/source-books-in-shelf-20261209/public-cafe/result.json)
- iPhone·Android 실기기와 모바일 Safari는 이번 검수에서 실행하지 않았다.
  원문 책 선반은 기기 저장과 파일 백업을 사용한다.

## 2026-12-09 · 브랜드 페르소나 정리

- 문장을 옮겨 쓴 뒤 다시 펼치는 독서가를 우선 검토 대상으로 잡았다. 직접 쓴 글로
  시작하는 경우도 함께 담고, 기록 보존·첫 줄·내 책 순서로 제품 판단 기준을 정리했다.
  앱 문구, 콘텐츠의 목소리, 다섯 역할의 첫 질문과 실제 독자 관찰 방법을 연결했다.
  [브랜드 페르소나](brand-personas.md#먼저-생각할-독자)
- 문서 링크와 변경 범위를 확인했다. 관련 Dart 파일 포맷 확인, Flutter 정적 분석,
  원문·쪽 이동·책장 Flutter 테스트 56개를 통과했다. 이 검사들은 기존 기능 동작의
  근거다. 이번 작업에서 새 첫 사용 관찰이나 실제 독자 인터뷰는 진행하지 않았다.

## 원어 전문과 한국어 필사 · 고전 다섯 편 · 2026-12-09

- Dart 포맷과 Flutter 정적 분석, 전문·추천·삽화 회귀 검사 23개를 통과했다.
  《돈키호테》는 각 부 머리말과 1부 52장·2부 74장, 《장자》 33편, 《맹자》
  7편의 상·하, 《오디세이아》 24권, 《난중일기》 1592–1598년의 전서본을
  판본별 마지막 장까지 읽는 검사에 포함했다. 한국어 구절 각 8개(총 40개)의
  구절별 출처와 작품 삽화를 확인했다. 판본 본문에 필요한 글자를 번들 글꼴과 대조했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48212850574)에서
  공개 커밋 `a9cd774`과 브라우저 실행 번들 `3256177c63d064ee`의 해시를 확인했다.
  공개 전문 파일 6개, 삽화 5개, 글꼴 3개의 해시가 저장소와 일치했다.
- 공개 웹 390×844 Chrome에서 ‘작품 보기’로 다섯 작품의 원어 첫 장과 목차를 열었다.
  ‘원문 담기 → 작품 둘러보기’에서 《난중일기》 두 번째 대목을 골라 ‘원문만 담기’를
  눌렀다. 한국어 본문과 출처 날짜가 기존 노트에 저장됐고, 쓰던 글과 쪽 수가 유지됐다.
  iOS와 Android 실기기는 미검수다. 검증 캡처는 `output/five-classics-20261209`에 보관한다.

## 2026-12-09 · 책장 첫 선반의 표지와 오늘의 필사 구분

- ‘오늘의 필사’ 옆 표지 위에는 열어 둔 쪽이 담긴 책이면 ‘쓰던 책’, 그 밖의
  표지는 ‘내 책’으로 표시한다. 옆 쪽지에는 ‘이어 쓸 곳’이 보인다. 큰 표지의
  책을 열고 쪽지의 ‘이어서 쓰기’로 구절을 쓰던 다른 책에 들어가는 동선을 확인했다.
- Dart 포맷과 Flutter 정적 분석을 통과했다. 책장·오늘의 필사 테스트 19개,
  Chrome에서 표지 표시를 검사하는 테스트 2개가 통과했다. 320px에서 큰 글씨로
  책을 바꾸고 책에 담기 전 글로 돌아왔을 때도 표지의 표시가 실제 상태와 맞았다.
- 320×640·390×844의 공개 Chrome에서 ‘쓰던 책’으로 가리킨 저녁 노트의
  표지를 눌러 기존 쪽을 열었다. ‘이어 쓸 곳’이 정원 노트인 쪽지에서는
  ‘이어서 쓰기’로 정원 노트의 기존 쪽을 열었다. 본문은 보존됐다. 책에 담기
  전의 글에서는 마지막 표지가 ‘내 책’으로 보이고 글은 같은 상태를 유지했다.
  [320px 화면](../output/first-shelf-label-20261209/public-320/02-opened-B.png) ·
  [책에 담기 전의 글](../output/first-shelf-label-20261209/public-bookless-390/04-bookless.png)
- iOS 26.2의 별도 iPhone 17 Pro 시뮬레이터에서 표지 표시 변경이 들어간
  `09068cf` 빌드로 같은 동선을 확인했다. SQLite의 세 쪽 본문과 커서가
  유지됐고 마지막 활성 쪽은 정원 노트였다. 공개 배포와 같은 `a0c9e28`
  빌드도 설치하고 실행했다. 해당 빌드의 화면 조작 검수는 XCTest가
  접근성 초기화에서 멈춰 마치지 못했다. 두 빌드의 책장 코드가 같음을
  확인했으며, 별도 검수 기기를 종료하고 정리했다.
  [iOS 화면](../output/first-shelf-label-20261209/ios/02-opened-B.png) ·
  [iOS 결과](../output/first-shelf-label-20261209/ios-result.json) ·
  [종료 확인](../output/first-shelf-label-20261209/ios-simulator-state.json) ·
  [최종 빌드의 종료 확인](../output/first-shelf-label-20261209/integrated-native/ios-simulator-state.json)
- 공개 Pages 배포는 `a0c9e28`의 빌드와 배포 단계 성공 및 공개
  JavaScript 버전 `8ccc796cb396d760`에서 확인했다. iOS 실기기·모바일
  Safari와 Android의 조작은 이번 검수 범위에 포함하지 않았다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48209725550) ·
  [공개 번들 해시](../output/first-shelf-label-20261209/published-bundle.json)

## 카페의 먼 목적지까지 걷기 · 2026-12-09

- 10m 직선 보행의 이동 시간을 기본 15.5~16.5초와 가속 10.4~11.8초 범위에서
  확인했다. 가까운 3m 걸음, 황토길 산책, 걷는 중 가까운 곳으로 목적지를 바꿨을 때도
  각각 검사했다. 입구와 모퉁이에서 감속하고 마지막에 완전히 멈추는지 확인했다.
- 가속 구간에서 보폭과 발의 위상이 함께 바뀌고, 디딘 신발의 위치가 유지되는지
  검사했다. Dart 포맷, Flutter 정적 분석과 카페 보행·발동작 테스트를 실행했다.
- 390×810 Chrome WebGL에서 뜰 입구부터 공간 안내의 ‘명상 자리’를 선택해 ‘일어나기’가
  표시될 때까지 쟀다. 수정 전 웹에서는 21.291초, 수정 후 로컬 웹에서는 15.696초가
  걸렸다. 로컬에서 입구를 통해 카페를 나갔다가 돌아오는 동작도 확인했다.
  [수정 전](../output/cafe-destination-pace-20261209/before-verified/browser-result.json) ·
  [로컬 수정 후](../output/cafe-destination-pace-20261209/after-verified/browser-result.json) ·
  [양방향 이동](../output/cafe-destination-pace-20261209/crossing/browser-result.json)
- `f084993`의 전체 Flutter 테스트와 배포 전 Chrome 검사가 통과했다. 공개 번들
  `cef7b5c7676aab45`에서 같은 명상 자리 이동은 15.741초가 걸렸다. 공개 웹에서
  양방향 입구 이동과 도착을 휴대폰 크기의 Chrome으로 확인했다.
  [공개 배포](https://github.com/namsoon00/writing-human/actions/runs/48245521221) ·
  [공개 이동 시간](../output/cafe-destination-pace-20261209/published/target/browser-result.json) ·
  [공개 양방향 이동](../output/cafe-destination-pace-20261209/published/crossing/browser-result.json)

## 카페와 뜰의 열린 베란다 · 2026-12-09

- 사용자가 선택한 시안의 처마 끝과 석재 끝을 같은 위치에 맞췄다. 원목 보와 기둥,
  실내의 모카색 바닥, 처마 아래의 회갈색 석재로 입구가 읽히는지 확인했다. 두 공간에
  걸친 석재의 높이와 질감 방향, 중앙과 양쪽의 걸을 수 있는 구간을 검사했다.
- 이전에 다듬은 입구 조명은 실내 바닥과 석재, 뜰 바닥에 함께 적용된다. 꽃의 기본
  위치와 꾸미기에서 저장한 상대 좌표는 같은 기준점을 쓴다. Dart 포맷, Flutter 정적
  분석과 연결 공간, 보행, 조명 관련 테스트를 실행했다.
- 로컬 웹 번들 `1be1bf28f1f074c3`을 390×810 Chrome에서 열었다. WebGL로 낮과
  밤의 양쪽 시점과 안내를 눌렀을 때의 양방향 이동을 확인했다. Canvas에서도 낮의
  양쪽 시점을 확인했다.
  [카페 안쪽](../output/cafe-open-veranda-20261209/publication-day/05-from-inside-at-an-angle.png) ·
  [뜰 쪽](../output/cafe-open-veranda-20261209/publication-day/06-eave-from-the-garden.png) ·
  [Canvas](../output/cafe-open-veranda-20261209/publication-canvas/04-from-the-garden.png)
- `b0121b8`의 전체 Flutter 테스트와 배포 전 Chrome 검사가 통과했다. 공개 번들
  `1be1bf28f1f074c3`을 390×810 Chrome에서 열어 낮과 밤의 양쪽 시점과 안내를
  눌렀을 때의 양방향 이동을 확인했다. 검수는 브라우저에서 진행했다.
  [공개 배포](https://github.com/namsoon00/writing-human/actions/runs/48239476497) ·
  [카페에서 본 뜰](../output/cafe-open-veranda-20261209/published/day/05-from-inside-at-an-angle.png) ·
  [뜰에서 본 카페](../output/cafe-open-veranda-20261209/published/day/06-eave-from-the-garden.png) ·
  [양방향 이동](../output/cafe-open-veranda-20261209/published/crossing/browser-result.json)

## 카페와 뜰 사이의 빛 · 2026-12-09

- 입구의 낮 조도를 완만하게 이었다. 입구의 석판과 옆 자갈, 실내 쪽 석재에
  같은 위치 기준의 조명을 적용했다. 낮에는 안쪽으로 반사광이 닿고, 밤에는
  따뜻한 빛이 뜰 쪽으로 옅어진다. 포맷, 정적 분석과 관련 테스트 47개를 통과했다.
- 390×810 Chrome WebGL에서 낮의 같은 뜰 시점을 비교했다. 석판과 옆 자갈의
  밝기 표본 차이는 8비트 화면 기준 14.01에서 4.86으로 줄었다.
  [수정 전](../output/cafe-light-transition-20261209/before-day/04-from-the-garden.png) ·
  [로컬 수정 후](../output/cafe-light-transition-20261209/final-day/04-from-the-garden.png) ·
  [표본 위치와 밝기](../output/cafe-light-transition-20261209/render-comparison.json)
- 로컬 Chrome에서 WebGL을 끈 상태로도 입구 양쪽을 열었다. 낮의 같은 표본에서
  밝기 차이는 47.74에서 34.10으로 줄었다. 이 방식에서 문 아래로 보이는 얇은
  가로줄은 수정 전·후 모두 나타났다.
  [Canvas 수정 전](../output/cafe-light-transition-20261209/before-canvas/04-from-the-garden.png) ·
  [Canvas 수정 후](../output/cafe-light-transition-20261209/final-canvas/04-from-the-garden.png)
- `cc7c498`의 전체 Flutter 테스트와 배포 전 Chrome 검사가 통과했다. 공개 웹에서
  앱 번들 `f80d6af1a468a6ac`와 조명 셰이더 `4cc5c1817f4316cb`를 확인했다.
  390×810 Chrome WebGL에서 양쪽 방향의 낮·밤 장면과 카페에서 뜰로 나갔다가
  들어오는 안내 이동을 확인했다. 공개 검수는 브라우저에서 진행했다.
  [공개 배포](https://github.com/namsoon00/writing-human/actions/runs/48232796227) ·
  [낮 화면](../output/cafe-light-transition-20261209/published/day/04-from-the-garden.png) ·
  [밤 화면](../output/cafe-light-transition-20261209/published/night/01-cafe-before-door.png) ·
  [양방향 이동](../output/cafe-light-transition-20261209/published/crossing/browser-result.json)

## 카페와 뜰 사이의 석재 통로 · 2026-12-09

- Dart 포맷, Flutter 정적 분석, 관련 검사 28개를 통과했다. 카페와 뜰의
  돌 바닥이 같은 단면에서 높이·색·재질 방향으로 만나는지 확인했다.
- 문 앞의 기존 단은 제거했다. 눌러 걸을 수 있는 바닥과 조이스틱으로 문턱을
  오가는 동작을 확인했다. 낮과 밤의 통로 조명 값을 양쪽 방에서 대조했다.
- 뜰 돌길과 석판이 만나는 곳에서 조명을 섞도록 다듬은 뒤 관련 검사 65개와
  정적 분석이 통과했다. 로컬 Chrome WebGL의 390×810 화면에서 낮과 밤,
  카페와 뜰에서 보는 방향을 각각 확인했다. 입구의 동작을 눌러 양쪽 방향으로
  걸어 가는 것도 확인했다.
- 돌길 끝의 두 꼭짓점을 석판과 같은 위치에 맞춘 뒤 포맷, 정적 분석과
  연결 공간 검사 5개가 통과했다. 브라우저의 낮·밤 화면에서 뜰 쪽에서
  바라본 돌길 끝까지 다시 확인했다.
- `952d89e`의 전체 Flutter 테스트와 Chrome 검사가 통과했다. 공개 Pages의
  번들 `88527ef2d5c5e6fb`를 390×810 Chrome WebGL에서 열어 낮과 밤에 카페와
  뜰 양쪽에서 석판과 돌길이 이어지는 모습을 확인했다. 낮 화면에서 ‘고요한 뜰’과
  ‘카페로’를 눌러 걸어 간 뒤 각 공간에 도착했는지 확인했다. 이번 공개 화면 검수는
  브라우저에서 진행했다.
  [공개 배포](https://github.com/namsoon00/writing-human/actions/runs/48217143712) ·
  [낮 화면](../output/cafe-veranda-20261209/published/day/03-from-the-garden.png) ·
  [밤 화면](../output/cafe-veranda-20261209/published/night/04-from-the-garden.png)

## 2026-12-09 · 책장 오늘의 필사의 목적지 표시

[배포 검사 48209725550](https://github.com/namsoon00/writing-human/actions/runs/48209725550)의 전체 Flutter 테스트와 Chrome 회귀 검사·빌드·게시가 통과했다. 공개 번들 `8ccc796cb396d760`의 SHA-256을 대조했다. 새 Chrome 프로필의 390×844에서 A 쪽 → 책장 → B를 읽기만 하기 → 책장 → C의 오늘 필사로 이어 쓰기를 실행했다. 별도 320×640 프로필은 책에 담기 전의 글에서 책장과 책 없는 오늘 필사로 복귀했다. 두 경우 모두 목적지와 기존 쪽·본문·커서가 유지됐고 새로고침 뒤 같은 쪽이 돌아왔다. 로컬 근거는 `output/shelf-destination-20261209/public-checked-390/`와 `public-checked-loose-320/`에 보관한다.

구현 전 두 상태의 생성 이미지 시안을 확인했다. 큰 표지의 기존 ‘쓰던 책 / 내 책’ 구분을 유지하고 오늘의 필사에 실제 이어 쓸 책 이름을 표시했다. 책 없는 기록은 ‘책에 담기 전의 글’로 안내한다. Dart 포맷과 Flutter 정적 분석, 관련 Flutter 테스트 19개를 통과했다. 좁은 320px·160% 글씨에서 다른 책을 살펴본 뒤 목적지 표시와 실제 쪽·본문·커서가 유지되는지 확인했다. 실기기와 처음 쓰는 사람의 발견 가능성은 미검증이다.

## 카페와 뜰의 공간 꾸미기 버튼 · 2026-12-09

- Dart 포맷과 Flutter 정적 분석이 통과했다. 기존 화면에서는 꾸미기 버튼이
  나침반보다 48px 아래에 있었다. 수정 뒤 320px·160% 글씨의 카페와 360px의
  뜰에서 두 버튼이 제목 줄의 오른쪽에 붙어 있는지 확인했다.
- 카페에서 꾸미기에 들어가 뒤로 돌아오는 흐름과 뜰의 물건 찾기·되돌리기·저장을
  검사했다. 창가 책상은 공간 안내를 통해 꾸미기에 들어간다.
- 의자 아이콘으로 바꾼 뒤 같은 320px 검사에서 아이콘과 ‘공간 꾸미기’
  이름, 가운데 제목과 버튼 위치를 확인했다.
- 안락의자 아이콘을 포함한 최종 소스의 전체 검사 587개가 통과했다.
  로컬 Chrome의 320px 화면에서 의자와 나침반의 누름 영역은 각각
  48×48px였다. 카페의 꾸미기 뒤로 가기와 뜰의 변경 취소 후 버튼 위치가
  같았다. 창가 책상의 공간 안내에서도 꾸미기를 찾았다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48143328835)가 통과했다.
  공개 소스 `ec0967f`과 실행 번들 `53fa499f67d32ba9`의 해시를 확인했다.
  공개 Chrome 320px 및 390px에서 카페와 뜰의 두 아이콘이 한 줄에 놓였고
  꾸미기를 열고 돌아와도 좌표가 같았다. 창가의 공간 안내에서도 꾸미기를
  찾았다. 휴대폰 실기기는 미검수다. 캡처는 `output/cafe-decorate-header-20261209`에
  보관한다.

## 2026-12-09 · 카페 노트의 쪽 넘김

- 카페 노트의 책상 사진과 표지, 겹친 내지의 단면을 넘김 레이어 아래에
  고정했다. 본문과 접힘의 시작·끝 위치를 사진의 내지 윤곽에 맞춘다.
  낱장은 종이 외곽의 크기를 쓴다.
- Dart 포맷과 Flutter 정적 분석, 전체 로컬 Flutter 테스트 587개와 카페 노트의 넘김 회귀 검사를
  통과했다. 로컬 Chrome에서도 카페 쪽 넘김과 책등 테스트 2개를 통과했다.
  스와이프 중 접힘의 실제 크기와 책상 레이어의 위치를 확인했다.
  스와이프 취소·이전·다음·빈 쪽 추가 뒤 쪽과 기록을 확인하고 한글 조합
  중에는 쪽 이동이 열리지 않는지 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48130194879)의
  전체 Flutter 테스트와 Chrome 회귀 검사를 통과했다. 공개 소스
  `acb2e98`의 실행 번들 `05e26386639099af`과 SHA-256을 대조했다.
- 공개 Chrome에서 390×780, 320×670 터치 화면을 모사했다. 스와이프와
  하단 화살표의 중간 프레임에서 종이 안의 접힘이 보이고 추적한 원목
  픽셀은 그대로였다. 이전 공개본에서는 같은 동작으로 접힘을 책상 위에
  그리는 현상을 재현했다. 두 쪽을 왕복한 뒤 본문이
  저장된 그대로인지 확인했다. 공개 WebKit의 390×780 터치 화면 모사에서도 화살표 넘김을 확인했다.
  iPhone과 Android 실기기에서는 검수하지 않았다.

## 카페 추천 서가의 책등 제목 · 2026-12-09

- Dart 포맷과 Flutter 정적 분석이 통과했다. 추천 서가 17권의 책등을
  390px 기본 글씨와 320px·200% 글씨로 확인했다. 제목의 글자 방향과
  단어 사이 분리, 마지막 줄까지 책등 테두리 안에 들어오는지 검사했다.
- 관련 검사 24개와 전체 검사 587개가 통과했다. 로컬 Chrome의 320px와
  390px에서 《이상한 나라의 앨리스》의 끝 글자까지 확인했다. 책등을 한
  번 눌러 전문을 펼치고, 추천 서가로 돌아온 뒤 마지막 선반까지 내렸다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48126421055)가 통과했다.
  공개 소스 `dae31f6`와 번들 `5f355fce8a501b5f`의 해시를 확인했다.
  공개 주소의 320px와 390px Chrome에서 제목, 전문 열기, 서가 복귀를
  확인했다. 휴대폰 실기기는 미검수다. 캡처는 `output/cafe-shelf-titles-20261209`
  에 보관한다.

## 2026-12-08 · 전문 읽기 화면

- 전문은 본문과 삽화부터 보여 준다. 종이를 누르면 상단에 돌아가기와
  읽기 도구, 하단에 쪽 넘김·목차·구절 긋기가 나타난다. 다시 누르면
  조작부가 접힌다. 읽기 도구에는 글자 크기, 판본과 출처를 모았다.
- Dart 포맷과 Flutter 정적 분석, 전문·책장·필사 카페·원문 담기·삽화
  관련 로컬 테스트 101개를 통과했다. 로컬 전체 Flutter 테스트 586개를 통과했다. 전문 테스트에서
  탭과 길게 누르기, 스와이프, 확대를 구분하고, 책갈피 복원과 구절
  긋기·담기 흐름을 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47995705411)의
  전체 Flutter 테스트와 Chrome 회귀 검사가 통과했다. 공개 소스
  `cc30392`의 실행 번들 `3aad7adf83092585`과 SHA-256을 대조했다.
- 공개 Chrome과 WebKit의 터치 화면 모사(390×844, 320×668)에서 「비밀의 화원」
  한 쪽을 열었다. 도구가 나타나도 본문과 삽화 영역에서 픽셀 변화가
  없었다. 읽기 도구와 목차를 왕복하고 도구를 접자 최초 화면과
  일치했다. 이 과정에서 저장한 책갈피 값이 유지되었다.
  iPhone과 Android 실기기에서는 이번 변경을 검수하지 않았다.

## 카페 조이스틱 보행과 늦은 프레임

- 180ms와 20ms가 번갈아 오는 1초 동안 기존 아바타는 0.286m, 40ms
  간격으로는 0.462m 이동했다. 변경 뒤 두 조작의 이동 거리 차이가 3mm
  안에 들었다. 1초간 프레임이 멎은 다음의 이동을 제한하고, 손을 떼면
  제자리에 멈추는 것을 같은 검사에서 확인했다.
- Dart 포맷, Flutter 정적 분석, 보행·뜰·아바타·WebGL 형상 관련 검사
  64개와 전체 검사 586개를 통과했다. 200ms 간격의 문턱 검사에서
  조이스틱을 놓지 않고 카페와 뜰을 양방향으로 건넜다.
- 남녀 두 캐릭터의 신발과 맨발을 섞은 48개 보행 자세에서 면 160,128개의
  수와 위치·표면 방향 합이 일치했다. 개발 머신에서 면 생성과 검산에 걸린
  시간의 중앙값은 648ms에서 500ms로 줄었다. 휴대폰 프레임 속도는
  측정하지 않았다. 기록은 `output/cafe-steering`에 보관한다.
- 개발 머신 Chrome에서 CPU 2배 감속 모사와 390×844 화면으로 산책로를
  버전마다 두 번 걸었다. 브라우저 프레임 간격의 중앙값은 기존 공개본
  67ms·83ms에서 로컬 변경본 50ms·50ms였다. 로컬 변경본은 320×640과
  CPU 4배 감속 모사에서도 조이스틱 이동·정지를 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47964935363)에서
  검사를 통과했다. 공개 소스 `7304c58`의 실행 번들 `cd618b11e83e919b`과
  해시를 확인했다. 공개 Chrome에서 산책로를 걸었고, CPU 2배 감속 모사에서
  손을 떼지 않고 문턱을 왕복했다. 두 조작 모두 손을 떼면 멈췄고 실행
  오류는 없었다.
- 같은 공개 소스로 Android 검수용 APK를 빌드하고 서명과 내장 소스
  리비전을 확인했다. 기기에 설치하거나 실기기에서 조작하지 않았다.

## 2026-12-08 · 쓰는 인간체 0.010

- 14·16·20px에서 ㅌ·ㄹ 받침과 겹받침을 0.009와 대조했다. 4,788자의
  자형을 조정했고 나머지 한글 6,384자의 윤곽과 기존 한글의 글자 폭·줄
  높이는 그대로다. 14px 픽셀 대조에서 ‘밑–밀’과 ‘밭–발’의 차이가
  커졌고, ‘끝–끌’의 차이는 작아졌다.
  [받침 렌더링 비교](../output/typeface-010-20261208/0.009-0.010-받침-비교.png) ·
  [비교 측정값](../output/typeface-010-20261208/비교-측정.json)
- 현대 한글 11,172자와 새 악센트 라틴 160자 각각에 대해 완성형·분해형
  조판을 검사했다. 일본어 번들 글꼴의 글자 목록을 내장 일본어 원문 두
  편의 전체 텍스트와 대조했다. Dart 포맷, Flutter 분석, 글꼴·전문 관련
  로컬 테스트 17개가 통과했다. GitHub Actions의 전체 Flutter 테스트와
  Chrome 회귀 검사도 통과했다.
- 공개 Pages 배포 소스 `11d43c5`의 번들 `231e482179a8db4c`과 실제
  실행 스크립트의 SHA-256을 대조했다. 공개 서버에서 받은 두 글꼴
  파일의 바이트와 글꼴 선언은 로컬 빌드와 일치했다.
  [배포 검사 47960691602](https://github.com/namsoon00/writing-human/actions/runs/47960691602)
- 외부 글꼴 서버를 차단한 공개 Chrome 390×844 필사 화면과 320×640
  원문 목록에서 한글·악센트 라틴·일본어를 확인했다.
  [공개 필사 화면](../output/typeface-010-20261208/공개-외부글꼴차단-필사.png) ·
  [공개 원문 목록](../output/typeface-010-20261208/공개-외부글꼴차단-원문목록.png)
- 같은 조건의 공개 Chrome 390×844에서 〈나는 고양이로소이다〉와
  〈은하철도의 밤〉의 전문을 열고 한국어판에서 일본어판으로 전환했다.
  [나는 고양이로소이다](../output/typeface-010-20261208/공개-외부글꼴차단-고양이.png) ·
  [은하철도의 밤](../output/typeface-010-20261208/공개-외부글꼴차단-은하철도.png)
- iOS·Android 실기기의 작은 글씨 판독성 및 표시 범위는 미검증이다.

## 2026-12-08 · 원문 목록의 출처와 필사 중 표시

- Dart 포맷, Flutter 정적 분석과 원문 연결·열기 테스트 80개를 통과했다.
  구두점을 덜 쓴 완료 원문, 본문 앞쪽으로 옮긴 커서, 같은 원문을 여러 쪽에
  이어 쓴 경우와 일부만 쓴 경우를 구분했다.
- [GitHub Pages 실행 47959509232](https://github.com/namsoon00/writing-human/actions/runs/47959509232)에서
  Flutter 검사 586개, 음성 처리 검사 6개, Chrome 검사 220개를
  통과한 뒤 게시했다. 공개 로더 및 앱 번들 `0f800e9570051737`의 SHA-256을 대조했다.
- 모바일 크기 Chrome(390×844, 320×700)에서 이전 공개판과 새 공개판을 비교했다.
  새 공개판은 완료한 원문에서 ‘쓰는 중’이 사라지고 미완료 원문에서만 보였다.
  ‘이 쪽에 남긴 출처’ 바로가기 없이 목록 행과 원문 상세에서 출처를 읽었고,
  이전 출처 값과 쓰던 위치도 저장 기록에서 확인했다.
  iPhone·Android 실기기는 미검수다. [공개 화면과 검수 자료](../output/original-list-status-20261208/)

## 카페 모바일 화면 부하 조절

- Dart 포맷, 정적 분석, 로컬 Flutter 검사 585개와 Chrome의 대상 검사
  15개가 통과했다. Flutter 테스트용 Chrome은 실제 WebGL 검사 1개를
  건너뛰어, 브라우저 검수에서 WebGL 화면을 따로 확인했다.
- 긴 보행 프레임이 쌓이면 장식을 줄이고 안정된 뒤 되돌리는 검사, 연결
  공간과 건너는 문턱의 시야 검사, 풀의 지역 분할 검사에 통과했다.
- 모바일 크기의 Chrome(390×844)에서 같은 뜰 산책로를 두 번씩 걸었다.
  WebGL에 제출한 정점 수의 중앙값은 이전 공개본의 371,034개에서 로컬
  변경본의 172,860개와 172,752개로 줄었다. 320×640 화면으로도 같은
  경로에서 이동하고 손을 떼면 멈추는 것을 확인했다.
- 같은 브라우저에서 걷기 시작한 뒤 CPU를 4배 저속으로 모사했다. 장식
  절약 상태가 켜지며 캔버스 폭이 448px에서 371px로 줄었다. 손을 뗀 뒤
  위치가 고정됐다. 이 수치는 브라우저 모사이며 휴대폰의 프레임 속도와
  발열은 측정하지 않았다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47955802084)의
  전체 Flutter·Chrome 검사와 웹 게시가 통과했다. 공개 커밋 `99fcd9f`의
  번들 `c9c8943f0fe392ec`에서 일반 보행과 CPU 제한 보행의 정점 수
  중앙값은 각각 171,366개였다. 두 조작 모두 손을 떼면 멈췄고 실행 오류는
  없었다. 캡처와 검수 기록은 `output/cafe-capacity`에 있다.

## 2026-12-08 · 사진 누락 백업 안내 개선

[배포 검사 47953185954](https://github.com/namsoon00/writing-human/actions/runs/47953185954)에서 전체 Flutter 테스트와 Chrome 회귀 검사·빌드·게시를 통과했다. 공개 번들 `49d391cf488efd16`의 SHA-256을 대조했다. 공개 Chrome 320×640에서 손상 사진 거부 → 누락 안내·취소 → 부분 복구 → 부분 내보내기 확인·취소·재시도 → 정상 백업의 사진 복구 → 기존 기기 사진 재사용을 확인했다. 1권·1편·1쪽과 본문·커서·범위가 남았고 원본 사진의 해시가 일치했다. 캡처와 저장 대조는 로컬 작업 폴더의 `output/photo-backup-fix-20261208/public-verified/`에 보관한다.

사진이 빠진 내보내기는 별도 확인·파일명과 결과 안내를 사용하고 전체 백업 시각을 갱신하지 않는다. 가져오기에서는 파일과 기기에 모두 없는 사진을 알린다. Dart 포맷, Flutter 정적 분석, 백업 관련 테스트 5개를 통과했다. 320px·1.6배 글씨의 위젯 검사에서 취소, 부분 내보내기, 온전한 파일의 재시도, 기기에 이미 있는 사진 재사용을 확인했다. 로컬 모바일 크기 Chrome 320×640에서 손상 파일 거부, 누락 안내, 취소, 부분 내보내기의 날짜 보존, 정상 파일의 사진 해시·커서·쪽 복원을 직접 확인했다. 설치형 실기기의 공유·파일 선택은 미검증이다.

## 2026-12-08 · 쓰는 쪽에서 사진 크게 보기

- 일반 종이와 카페 노트에서 본문 아래 사진을 누르면 전체 사진이나 골라 둔
  범위를 화면 가득 펼친다. 한글 조합이 끝나고 저장이 확인된 뒤 열고, 뒤로
  한 번에 같은 쪽과 선택 위치로 돌아온다. 입력 중에 열었을 때 입력을 잇는다.
- 공개 Chrome 320·390px에서 사진 전체와 골라 둔 범위를 기본 높이와 360px
  높이로 열었다. 여덟 번 모두 같은 쪽·본문·커서·사진 범위로 돌아왔고,
  입력 중에 열었던 네 번은 종이를 재탭하지 않고 문장 중간에 한글을 더 썼다.
  로컬 360px 높이에서 사진 전체의 실제 표시 크기는 46×72px에서 182×283px로
  커졌다.
  [로컬 브라우저 실측](../output/photo-zoom-20261208/photo-dimensions.json) ·
  [공개 브라우저 기록](../output/photo-zoom-20261208/public-browser-summary.json)
- 카페 노트의 로컬 Chrome 390px에서도 같은 사진을 열고 한 번 뒤로
  돌아왔다. 높이 360px에서 종이를 재탭하지 않고 중간에 입력했다.
  [카페 조작 기록](../output/photo-zoom-20261208/local-cafe-retry-390/interaction-evidence.json)
- iPhone 17 Pro·iOS 26.2 시뮬레이터에서 같은 코드를 별도 앱과 합성 사진으로
  검수했다. SQLite의 쪽·본문·커서 `[7,7]`·사진 범위가 확대 전후 같았다.
  처음에 자판이 닫혀 있으면 복귀 뒤에도 닫혀 있었고, 열려 있으면 돌아온 뒤
  실제 두벌식 자판으로 같은 위치에 ‘한글’을 더 써 커서가 `[10,10]`에 남았다.
  [시뮬레이터 검증](../output/photo-zoom-20261208/ios-result.json) ·
  [iOS 빌드 소스](../output/photo-zoom-20261208/ios-build-source.json)
- 같은 커밋으로 Android release APK를 빌드했다. 내장 소스 리비전과
  APK 서명을 검증했다. Android 기기에는 이 APK를 설치하지 않았다.
  [Android 빌드 검증](../output/photo-zoom-20261208/android-build-source.json)
- Dart 포맷·Flutter 정적 분석·관련 로컬 테스트 18개, 같은 커밋의 GitHub Actions
  전체 Flutter 테스트가 통과했다. 320px 위젯 검사에서 조합 중 진입을 차단하고
  왼쪽 가장자리로 같은 쪽에 복귀하는 동작을 확인했다.
  [배포 워크플로](https://github.com/namsoon00/writing-human/actions/runs/47945727525)
- 실제 휴대폰 Safari, 실기기 제스처와 화면 읽기 기능은 이번 검수 범위에
  포함하지 않았다.
- 공개 Pages의 배포 소스 `450f9a2`와 실제 실행 번들
  `d525dbbb5a34dfe6`을 확인했다. iOS 시뮬레이터와 Android APK의
  내장 소스 리비전이 공개 Pages와 일치했다.
  [공개 번들과 해시](../output/photo-zoom-20261208/published-bundle.json)

## 2026-12-08 · 실사용 검수 · 사진 범위 복귀와 참조 사진

- 공개 e338d56의 번들 cf698f2563812326을 해시로 확인하고 모바일 크기의
  Chrome 320×640·390×844로 조작했다. 360px 높이와 왼쪽 가장자리 스와이프를
  포함한 ‘계속 편집’ 다섯 번 모두 재탭 없이 원문에 입력했다.
- 공개 두 폭과 이날 새로 빌드한 로컬 390px에서 사진 범위를 두 번씩 취소했다.
  여섯 번 모두 같은 원문과 기존 쪽을 유지했다. 다시 선을 그어 선택하면 이전
  본문·커서를 보존하며 사진 범위와 새 쪽이 새로고침 뒤에도 돌아왔다.
- 640×1000px 합성 사진 전체의 편집 참조는 기본 화면에서 98×152px,
  높이 360px에서 46×72px이었다. 공개 네 차례 탭에서 확대가 열리지 않았고,
  높이 360px의 입력 초점은 두 번 모두 풀렸다. 원문 목록에서 사진을 연 뒤
  ‘이어서 쓰기’로 같은 쪽과 커서에 돌아왔다.
- 별도 iOS 26.2 시뮬레이터에서 실제 두벌식 본문 입력·중간 수정, 같은 쪽의
  SQLite 재실행 복원, 짧은 스와이프 뒤 쪽 넘김, 사진 범위 취소·적용 후 재실행을
  확인했다. 원문 작성의 첫 시도는 ‘한글’ 대신 ‘ㅎ’만 남았다. 자모 입력
  간격을 두고 재검수하자 ‘한글’이 완성됐고, ‘계속 편집’ 두 번 모두 원문
  칸을 다시 누르지 않고 이어 썼다.
  [보고서와 캡처](../output/user-review-20261208/README.md)

## 2026-12-08 · 일반 Flutter 실행에서 갤럭시 낭독 라이브러리 빌드

- `flutter run --release --no-resident`로 갤럭시 Z 플립3(SM-F711N)용 APK를
  빌드했다. APK 서명 검사를 통과했고, `arm64-v8a/libwriting_voice.so`가
  APK에 포함됐다. USB 설치 후 기기의 패키지 갱신 시각과 앱 프로세스를 확인했다.
- 수정한 빌드 훅의 Dart 포맷과 Flutter 정적 분석, 낭독 관련 Flutter 테스트
  14개, 공개 커밋 빌드 도구의 Python 테스트 8개를 통과했다.
- Mac의 메모리 부담으로 전체 Flutter 테스트를 중단했다. 갤럭시에서 낭독음을
  직접 듣거나 공개 웹과 화면을 비교하는 검수는 진행하지 않았다.

## 2026-12-08 · 황토길 보행과 카메라

- 황토길 가운데와 가장자리에서 앞뒤 양방향과 좌우 시선으로 걸을 수 있는
  위치 89,562개를 표본으로 삼았다. 약 2cm씩 이동할 때 카메라 위치가 한 번에
  바뀐 최대 거리는 2.28m에서 0.18m 미만으로 줄었다. 산책로 시작점에서는
  대기 구간 없이 첫걸음이 이어지고 카메라가 담장 밖으로 나가지 않았다.
- Dart 포맷, 정적 분석, 전체 Flutter 테스트 579개가 통과했다. Chrome에서는
  보행과 뜰 검사 28개와 신발 벤치 검사를 통과했다. 일반 보행과 뜰 산책의
  속도 상한을 유지하며 디디는 간격을 줄였고, 맨발과 신발에서 무릎 각도와
  바닥 접촉을 확인했다.
- 낮은 신발 벤치 위로 보는 기존 카메라 거리와 화각을 별도 회귀 검사로
  확인했다. 수평 여유는 유지하면서 장애물 위의 세로 여유를 별도로 적용했다.
- Android를 모사한 390×844 Chrome에서 같은 나무 옆을 두 번 걸었다. 프레임
  사이 카메라의 최대 위치 변화가 이전 공개본에서는 약 1.87m, 수정한 로컬
  빌드에서는 두 번 모두 0.05m 미만이었다.
- [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47931082855)의
  전체 검사와 게시가 통과했다. 공개 커밋 `e338d56`의 번들
  `cf698f2563812326`에서 같은 구간을 두 번 걸었고 최대 위치 변화는 각각
  4.3cm와 2.3cm였다. 손을 뗀 뒤 위치가 그대로였으며 브라우저 오류가 없었다.
  휴대폰 실기기 프레임 속도는 측정하지 않았다. 캡처와 측정값은
  `output/cafe-trail-20261208`에 있다.

## 2026-12-07 · 원문이 있는 종이 넘기기

- Dart 포맷과 Flutter 정적 분석을 통과했다. 이전 방식으로 원문을 연결한 쪽과
  원문 사본을 담은 쪽에서 가로 드래그, 취소, 양쪽 방향의 넘김을 검사했다.
  넘긴 뒤 본문·선택·저장한 스크롤과 연결 원문을 확인했다.
  중복 실행한 로컬 묶음 검사는 GitHub의 전체 Flutter 검사가 끝난 뒤 종료했다.
- [GitHub Pages 실행 47841348839](https://github.com/namsoon00/writing-human/actions/runs/47841348839)에서
  Flutter 검사 577개, 음성 처리 검사 6개, Chrome 검사 215개를
  통과한 뒤 게시했다. 공개 로더와 앱 번들 `cd754c3ad2b6414b`의 SHA-256을 대조했다.
- 모바일 크기(390×844) Chrome에서 터치를 모의했다. 이전 공개판은 원문 쪽으로
  끄는 동안 화면이 움직이지 않았다. 수정판은 원문 쪽을 들어갈 때와 빠져나올 때
  둘 다 종이 접힘이 보였고, 손을 뗐을 때 실제 쪽과 스크롤 위치가 복원됐다.
  브라우저에서 동작 줄이기를 켜면 접힘 없이 같은 쪽을 열었다.
  iPhone·Android 실기기는 미검수다. [공개 화면과 검수 자료](../output/original-page-turn-20261207/)

## 2026-12-07 · 원문 목록의 검색과 보기

- Dart 포맷과 Flutter 정적 분석을 통과했다. 원문 검색 및 목록 복귀, 원문 행과
  선택 표시, 밑칠한 필사 쪽 열기, 아직 안 쓴 원문과 참조용 원문을 검사한 Flutter
  테스트 4개를 통과했다. 위젯 테스트에서 320px와 글씨 1.6배로 누름 영역,
  검색어 유지, 번진 점과 보조 기술의 선택 상태를 확인했다.
- 390×844 및 320×640 Chrome의 별도 브라우저 프로필에 검수용 원문 네 건을 열었다.
  두 크기에서 전체 폭으로 검색하고 세 가지 보기를 한 줄에서 선택했다. 같은
  검색어가 보기 전환과 원문을 읽은 뒤 유지됐으며, 전체로 돌아가 검색어를 지우면
  네 원문이 다시 나타났다.
- [GitHub Pages 실행 47841348839](https://github.com/namsoon00/writing-human/actions/runs/47841348839)의
  전체 Flutter·Chrome 검사, 웹 빌드, 게시가 성공했다. 공개 앱 스크립트 버전
  `cd754c3ad2b6414b`와 SHA-256을 대조했다. 공개 주소의 390×844 및 320×640 Chrome에서
  터치로 검색을 시작해 세 보기를 바꾸고, 원문을 읽고 돌아와도 검색과 보기가 유지되는
  것을 다시 확인했다.
- iOS·Android 실기기 설치는 이번 검수에 포함하지 않았다.

## 2026-12-07 · 카페 책장, 빈 쪽과 모바일 화면

- 책장 윗칸에 오늘의 필사만 놓이던 배치에서 쓰던 책도 열 수 있고, 아래 선반의
  저장된 위치와 순서는 그대로인지 위젯 검사와 390×844 Chrome에서 확인했다.
- 카페의 내 책장에서 책을 한 번 눌러 필사 노트가 열렸다. 노트의 빈 쪽을 왕복하면서
  상단 복귀와 하단 원문 버튼의 화면 좌표가 같고, 이전 쪽 글이 돌아오는 것을
  확인했다. 추천서가에서 책을 열고 구절을 가져오는 위젯 검사도 통과했다.
- 뜰의 동일 경로에서 조이스틱으로 걸으며 ‘돌 쌓기’를 확인했다. 계속 걸으면
  글씨만 사라졌고 손을 떼면 이동이 멈췄다. 보행 회귀 검사에서 노출 상한
  1.1초와 물건을 직접 눌렀을 때만 실행되는 동작을 확인했다.
- Android 브라우저를 모사한 390×844 Chrome에서 WebGL이 그리는 화면 폭은
  507px에서 448px로 줄었다. 카메라와 아바타와 별개로 장식 버퍼를 재사용하는
  회귀 검사도 통과했다. 휴대폰 실기기의 프레임 속도는 측정하지 않았다.
- 로컬에서 포맷, 정적 분석, 전체 Flutter 테스트 577개와 Chrome의 카페 검사
  37개를 통과했다. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47841348839)의
  전체 검사와 웹 게시도 통과했다.
- 공개 커밋 `1b529fb`의 번들 `cd754c3ad2b6414b`를 Chrome 390×844에서 열어
  책장 윗칸의 책, 카페의 노트와 추천 책 열기, 빈 쪽 왕복을 다시 확인했다.
  뜰의 두 번의 보행에서 안내가 나타났다가 걸음을 멈추기 전에 사라졌고,
  조이스틱을 놓은 뒤 좌표가 바뀌지 않았다. 캡처와 조작 기록은
  `output/cafe-shelf-flow-20261207`에 있다.

## 2026-12-07 · 창가 책상 상단 버튼

- 창가 위젯 검사에서 폭 390px와 320px·160% 글씨로 가운데 제목, 원문과 노트
  묶음, 버튼의 최소 48px 눌림 영역을 확인했다. ‘공간 안내’ 첫 화면에서
  ‘공간 꾸미기’를 골라 기존 조작부가 열렸다.
- 로컬 릴리스 `09f38f3fdf312eee`를 Chrome 390×844와 320×672에서 열었다.
  ‘담아 둔 원문’과 ‘노트 고르기’가 각각 열린 뒤 카페로 돌아왔고, ‘공간 꾸미기’는
  공간 안내를 열자마자 보여 누를 수 있었다. 브라우저 실행 오류는 없었다.
- [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47825644891)는
  Dart 포맷, 정적 분석, 전체 Flutter 테스트와 Chrome 검사를 통과했다.
  공개 커밋 `bf37a28`의 번들 `09f38f3fdf312eee`를 같은 두 폭에서 열어
  원문·노트에서 카페로 복귀하고 공간 안내 첫 화면에서 꾸미기를 여는 것을 확인했다.
  캡처와 조작 기록은 `output/cafe-desk-header-20261207`에 있다.
  실제 휴대폰에서 이번 화면은 실행하지 않았다.

## 2026-12-07 · 깨끗한 main 작업 폴더에서 iPhone 빌드

- 공개 Pages 커밋 `88877ab88645206bdaf58581c5b19d974b5c7f3f`를 대상으로 빌드했다. 다른 작업 폴더의 CocoaPods 설치 잠금 파일이 일치할 때 ONNX Runtime을 찾고, 잠금 파일이 다르면 후보에서 제외하는 것을 확인했다.
- 설치된 ONNX Runtime을 사용해 CocoaPods를 4.2초에 마쳤고, Xcode에서 iPhone용 앱을 빌드했다. 앱의 소스 커밋과 코드 서명을 확인했다.
- 빌드에 사용한 Dart 훅의 포맷과 정적 분석, 낭독 관련 Flutter 테스트 14개를 확인했다. 전체 검사와 기기 화면 비교는 실행하지 않았다.
- 설치를 시도했을 때 Xcode 기기 목록에서 대상 iPhone을 사용할 수 없어 실기기 설치와 실행은 확인하지 못했다.

## 2026-12-07 · 걷는 중 행동 이름

- 걷는 동안 가까운 행동 하나를 아이보리 글씨로 표시한다. 걷기를 멈추고 나면
  기존 물건 테두리를 사용한다. 포인터는 글씨를 통과한다.
- 보행 위젯 검사에서 한 가지 행동 이름, 앞을 가렸을 때 표시 종료, 손을 뗀 뒤
  테두리 복귀, 짧은 드래그와 직접 탭을 함께 확인한다.
- 최종 로컬 릴리스 `ea034da0b96e64b3`를 Chrome 390×844에서 열었다. 같은 뜰
  경로 세 번 모두 ‘돌 쌓기’가 보였고, 조이스틱을 놓으면 이동이 멈추며 테두리가
  돌아왔다. 8px 드래그로는 행동이 열리지 않았고 직접 탭과 접근성 실행은 열렸다.
- [GitHub Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/47814912294)은
  전체 Flutter 테스트와 Chrome 검사를 통과했다. 공개 커밋 `5e1622a`의 번들
  `ea034da0b96e64b3`에서 행동 이름과 정지 테두리를 확인했다. 공개 주소에서도
  짧게 끌 때는 석탑 행동이 열리지 않았고, 직접 탭과 접근성 실행에는 열렸다.
- 공개 이전 버전과 최종 로컬 빌드에서 같은 경로의 프레임을 여러 번 비교했다.
  반복 실행 간 편차가 커 이 결과로 프레임 개선 폭을 판단하지 않았다.

## 2026-12-07 · 뜰의 두 벤치에서 앉고 일어나기

- 공개 웹의 세로 390×844 Chrome에서 예전 벤치 방문을 열어 재현했다. 등받이가
  몸을 가리고, 앞쪽으로 돌려 보아도 높은 좌판과 하부 목재가 다리를 가렸다.
- 두 벤치의 앉기와 일어나기, 예전 방문 위치 복원, 시선 회전 중 카메라와 양발이
  벤치 앞에 남는 조건을 뜰 회귀 검사에 추가했다. 이 검사는 로컬에서 통과했다.
- 최종 로컬 릴리스와 같은 번들의 공개 웹을 Chrome 390×844에서 열었다.
  두 벤치의 예전 방문과 회전한 방문에서 상체와 양발이 함께 보였고, 일어났을 때
  바닥의 새 위치가 저장됐다. 공개 캡처와 조작 결과는 작업 폴더
  `output/cafe-bench-20261207`에 보관했다.
- 포맷, 정적 분석, 전체 Flutter 테스트는 통과했다. 실제 휴대폰과 네이티브 앱에서의
  화면 검수는 미실행이다.

## 2026-12-07 · 보행 중 테두리와 탭 판정

- 이동 중 테두리를 작은 영역에 보관해 화면 위치와 크기를 옮기며, WebGL의 날씨와
  연못 등 장식 버퍼는 짧은 구간 동안 재사용한다. 아바타와 카메라는 매 프레임
  계속 갱신한다.
- 보행 중 대상 표시와 짧은 드래그에서 물건이 실행되지 않고, 같은 물건을 직접
  탭하면 동작하는지 위젯 검사로 확인한다. 이전 공개 웹에서는 석탑 위 가로 8px
  드래그가 ‘돌 하나 올리기’를 열었다. 최종 로컬 빌드에서는 같은 드래그로
  열리지 않고 물건을 직접 탭하거나 접근성 동작을 호출했을 때 열렸다.
- Dart 포맷과 Flutter 정적 분석, 전체 Flutter 테스트 572개, Chrome의 보행·
  GPU·카페 물건 테스트 34개를 통과했다.
- Metal을 사용하는 390×844 Chrome에서 같은 뜰 경로를 두 버전에서 각각
  여섯 번 걸었다. 앞뒤 순서를 바꿔 비교했고, 평균 프레임은 25.3에서 26.6fps,
  WebGL 프레임 준비 시간의 중앙값은 20.3ms에서 18.4ms로 바뀌었다.
  브라우저 프레임 간격 95번째 백분위수는 둘 다 약 50.1ms였다. 휴대폰 실기기
  성능은 측정하지 않았다.
- [최종 공개 배포](https://github.com/namsoon00/writing-human/actions/runs/47799860167)의
  전체 테스트, Chrome 장면 검사, 웹 빌드와 게시를 통과했다. 웹 빌드
  `a87d774f7d610002`에서 뜰을 걸을 때 석탑 테두리가 보였고 세 번 모두 조이스틱을
  놓으면 위치가 유지됐다. 같은 석탑 위를 8px 끌면 조작이 열리지 않았고, 현물
  탭과 접근성 동작은 각각 ‘돌 하나 올리기’를 열었다. JavaScript 예외는 없었다.

## 2026-12-07 · 걸으며 가까운 물건 찾기

- 조이스틱으로 걷는 중 시야 가까이 있는 물건 하나를 표시하고, 광선을 가로막는
  앞쪽 면이 나타나면 표시를 지운다. 걸음을 놓으면 위치가 유지되고 기존의
  정지 상태 테두리가 돌아오는지 위젯 검사에 포함했다.
- 이동 중에는 150ms마다 광선 한 개만 보내며 큰 색인을 처음 만들 때 작은 단위로
  나눈다. 이동용 테두리는 최대 16개 면의 꼭짓점 64개까지만 투영한다.
- Dart 포맷과 Flutter 정적 분석, 전체 Flutter 테스트 571개, Chrome 보행·GPU
  검사 24개를 통과했다.
- Metal을 사용하는 390×844 Chrome에서 같은 뜰 보행을 이전 공개 웹과 로컬
  수정본으로 각각 여섯 번 실행했다. 앞뒤 순서를 한 번 바꿨다. 수정본은 움직이는
  동안 석탑 테두리가 확인됐고 손을 뗀 뒤 위치가 유지됐다. 브라우저 애니메이션
  프레임 표본은 362개와 340개였다. 평균 초당 프레임은 25.4에서 23.9로 줄었고,
  95번째 백분위 프레임 간격은 두 버전 모두 약 50.1ms였다. 실기기 성능은
  측정하지 않았다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47788879099)의
  전체 테스트와 Chrome 장면 검사, 빌드 및 게시를 통과했다. 공개 웹 빌드
  `ef3e3ea5bc61e3ec`를 같은 크기의 Chrome에서 확인했다. 뜰을 걷는 동안
  작은 석탑의 아이보리 테두리를 캡처했고, 세 번의 보행 모두 손을 뗀 뒤
  기록한 위치가 유지됐다. JavaScript 예외는 없었다.

## 2026-12-07 · 조이스틱을 놓으면 정지

- 같은 이동 영역에 두 손가락이 닿은 상태로 첫 손가락을 떼면 기존 앱이
  계속 걷는 현상을 위젯 테스트와 공개 웹 `87cb1b34f10ab5d7`에서 재현했다.
  공개 웹에서는 두 번째 손가락을 화면에 둔 채 약 1.4초 간격으로 읽은 위치가
  약 1.2m 달랐다. 별도로 12px 밀었다 놓자 같은 공개 웹에서 바닥으로 이동하는
  경로가 시작되어 약 0.72m 이동했다.
- 조이스틱을 시작한 손가락만 추적하고 그 포인터의 들기 및 취소에 정지한다.
  같은 영역에 남은 손가락, 짧은 밀기, 늦은 바닥 탭을 회귀 검사에 포함한다.
- Dart 포맷과 Flutter 정적 분석, 전체 Flutter 테스트 569개, Chrome 조이스틱
  테스트 14개를 통과했다. 수정한 로컬 웹의 390×844 Chrome에서 포인터 들기,
  취소, 짧은 밀기 뒤에 기록한 위치가 유지됐다. 실기기는 검수하지 않았다.
- [공개 배포](https://github.com/namsoon00/writing-human/actions/runs/47778233029)의
  전체 테스트, Chrome 장면 검사, Flutter 빌드와 게시를 통과했다. 공개 웹 빌드
  `ce3c76f366ecb6c8`의 390×844 Chrome에서 터치 포인터를 보내 확인했다.
  이동 손가락을 떼거나 취소할 때 두 번째 손가락이 남아 있어도 이후 확인한
  위치가 모두 같았고, 두 번째 손가락을 뗀 뒤에도 유지됐다. 12px 밀고 놓은
  뒤에는 위치가 더 변하지 않았다. JavaScript 예외는 없었다.

## 2026-12-07 · 종이에 이어 쓰기

- Dart 포맷 확인, Flutter 정적 분석, 원문·쪽 이동·배치 Flutter 검사 51개를
  통과했다. 필사 뒤 줄을 바꿔 쓴 말이 본문에 저장되며, 이전에 따로 남긴
  생각은 글의 마지막 쪽에서 본문과 함께 끝까지 스크롤할 수 있었다.
- [GitHub Pages 실행 47766578092](https://github.com/namsoon00/writing-human/actions/runs/47766578092)에서
  Flutter 검사 565개, 음성 처리 검사 6개, Chrome 검사 206개를
  통과한 뒤 웹에 게시했다. 공개 로더와 앱 번들 `2ed1f3dc546e744d`의 SHA-256을 대조했다.
- 공개 웹을 모바일 크기 Chrome(390×844, 320×640)에서 열었다. 첫 쪽 본문에서
  줄을 바꾸어 입력하고 새로고침한 뒤 저장된 글을 확인했다. 쪽 목록에서 마지막 쪽을
  열자 이전 생각이 본문 아래에 보였고, 새 본문과 이전 생각이 각각 보존됐다.
  실제 휴대폰 키보드와 iPhone·Android 실기기는 미검수다.
  [화면과 검수 자료](../output/freeform-notebook-20261207/)

## 2026-12-07 · 테두리 표시와 조이스틱 재입력

- 걷다 잠깐 멈춘 뒤 다시 밀 때 장면의 테두리를 계산하느라 보행 입력이 밀리지
  않도록, 시점이 안정된 뒤 나누어 계산한다. 조이스틱과 시선 입력은 진행 중인
  계산을 취소한다.
- 새 회귀 검사는 미처 테두리가 나타나기 전에 엄지를 다시 올려 걷는 동안
  테두리가 표시되지 않고, 완전히 멈춘 뒤에 다시 나타나는지 확인한다.
- Dart 포맷과 Flutter 정적 분석, 최종 커밋에서 Flutter 전체 테스트 566개,
  Chrome 조이스틱·물건 검사 20개를 통과했다. 앞서 전체 검사를 실행하는 중
  원격의 필사 화면 변경이 들어오면서 이전 원문 검사가 섞였고, 바쁜 로컬 실행에서
  이미지 검사 한 개가 제한 시간을 넘었다. 두 파일의 개별 실행과 깨끗한 최종
  커밋의 전체 재검사는 통과했다.
- 로컬 웹 빌드를 390×844 Chrome Android 에뮬레이션에서 Metal로 그려 확인했다.
  일반 모션과 동작 줄이기 각각에서 터치를 유지한 채 문턱을 양방향으로 건넜고,
  약 0.33초와 0.28초 뒤 다시 터치해 걸었다. 실제 휴대폰에서 프레임 시간은
  측정하지 않았다.
- [공개 배포](https://github.com/namsoon00/writing-human/actions/runs/47766622336)의
  전체 테스트, Chrome 장면 검사, Flutter 빌드와 게시를 통과했다. 공개 웹 빌드
  `87cb1b34f10ab5d7`의 390×844 Chrome에서 일반 모션과 동작 줄이기 모두 브라우저
  터치 이벤트로 확인했다. 각 모드에서 한 손가락으로 중앙 통로를 왕복한 뒤
  약 0.17초 만에 다시 밀었고 카페 안쪽까지 걸었다. 포인터 취소와 JavaScript
  예외는 없었다.

## 2026-12-07 · 카페와 뜰의 물건 테두리

- 물건을 실제로 누르는 판정으로 테두리의 표시 위치를 확인한다. 창가의 큰 화분,
  작은 석탑과 돌 받침, 연못, 꾸미기에서 고르는 뜰의 책상을 회귀 검사에 넣었다.
- 시선을 돌리거나 이동하는 동안 표시를 숨기고, 멈추면 다시 계산한다. 꾸미기에서는
  배치와 가까이 보기 중에 숨긴다.
- Dart 포맷과 Flutter 정적 분석, 전체 Flutter 테스트 565개, Chrome 물건 조작 테스트
  9개를 통과했다. [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47759081970)에서
  전체 테스트와 Chrome 장면 검사, Flutter 빌드 및 게시를 통과했다. 실기기 프레임
  시간은 측정하지 않았다.
- 공개 [필사 카페](https://namsoon00.github.io/writing-human/)의 웹 빌드
  `3423438a4eb39561`을 390×844 Chrome의 Android 모드에서 열었다. WebGL2로 그린
  창가 화분을 눌러 ‘물 주기’, 석등 옆 석탑을 눌러 ‘돌 하나 올리기’가
  열리는 것을 확인했다. 이 흐름에서 JavaScript 예외는 발생하지 않았다.

## 2026-12-07 · 같은 종이에서 내 생각 쓰기

- Dart 포맷 확인, Flutter 정적 분석과 원문·쪽 이동·본문 배치 관련
  Flutter 테스트 51개를 통과했다. 본문과 ‘내 생각’의 스크롤을 한 곳에서
  다루고, 여백을 접으면 원래 본문 위치로 돌아오는지 검사했다. Flutter의
  입력 시험 환경에서 한글 조합·확정과 커서 위치를 확인했다.
- [GitHub Pages 실행 47752965132](https://github.com/namsoon00/writing-human/actions/runs/47752965132)에서
  Flutter 테스트 564개, 음성 처리 검사 6개와 Chrome 테스트 205개를 통과한 뒤
  웹에 게시했다. 공개 로더와 앱 번들 `0b551beb151547d3`의 SHA-256을
  대조하고 Chrome에서도 같은 번들이 로드되는지 확인했다.
- 모바일 크기 Chrome(390×844, 320×640)에서 편집 중 화면 높이를 각각
  490px와 455px로 줄였다. 노트 제목, 본문, ‘내 생각’ 입력 위치가 유지됐다.
  한글 조합을 취소했을 때 이전 글이 돌아왔고 확정한 글은 새로고침 뒤에도
  남았다. 본문은 그대로였다. [화면과 검수 자료](../output/inline-thought-paper-20261207/)
- 이번에는 시뮬레이터나 실물 iPhone·Android 앱을 설치하지 않았다.
  화면 높이와 한글 조합은 Chrome에서 모의했으며 실제 휴대폰 키보드는 미검수다.

## 2026-12-07 · 카페와 뜰 사이의 연속 보행

- 이전 공개 웹의 중앙 통로에서 조이스틱을 계속 밀었을 때 카페 쪽 x=-4.146, 뜰 쪽 z=2.743에서 각각 멈추는 현상을 재현했다.
- 직접 보행은 문턱을 가르는 지점과 양쪽의 가구 충돌을 검사한다. 전환 시 이동 방향과 디딘 발의 위치·각도를 같은 좌표로 옮긴다.
- 카메라가 비스듬히 열린 통로를 볼 때 별도 검사에서 문턱 1cm 이동에 관찰 위치가 0.8m 이상 바뀌는 경우를 찾았다. 양쪽 공간을 함께 검사하도록 수정하고 시선 네 방향과 통로 세 위치를 비교했다. 수정 후 문턱을 1cm 옮겨 디딜 때 카메라 이동은 모두 5cm 이내였다.
- Dart 포맷, Flutter 정적 분석, Chrome에서 조이스틱·카메라 테스트 17개, 벽 모서리 카메라 검사를 포함한 아바타 테스트 7개를 통과했다. 전체 Flutter 테스트는 최신 작품 표기 테스트를 반영한 커밋에서 563개 모두 통과했다. [배포 전 전체 테스트와 Chrome 검증](https://github.com/namsoon00/writing-human/actions/runs/47750222267)도 통과했다.
- 공개 [필사 카페](https://namsoon00.github.io/writing-human/)에서 390×844 크기의 Android 에뮬레이션 Chrome으로 확인했다. 공개 스크립트 버전은 `5204246a51c2483b`였다. 한 번의 연속 터치로 뜰에서 카페(x=-3.905)에 들어간 뒤 방향을 반대로 밀어 다시 뜰(z=2.695)까지 걸었다. 손을 뗀 뒤 위치가 유지됐고 JavaScript 예외는 기록되지 않았다. 실기기 프레임 시간은 측정하지 않았다.

## 2026-12-07 · 최신 main 실행 전 동기화

- 기존 작업 폴더를 `work/local-changes-20261207` 브랜치에 보관했다. 브랜치
  변경 앞뒤로 HEAD, 파일 상태 목록의 해시, 추적 파일 수정 내역의 해시가 일치했다.
  같은 Mac에 깨끗한 `writing_app-main` 작업 폴더를 만들고 원격 `main`을 열었다.
- 원래 개발 폴더에서 동기화 도구를 실행했다. 별도 `main`만 `32c5d58`에서
  `2f0614d`로 앞당긴 뒤 그 폴더에서 Flutter 3.41.2가 실행됐다. 테스트용 Git 저장소에서
  임시 파일 보존, 갈라진 커밋의 갱신 거부, 실행 중 중복 갱신 방지를 포함해 Python
  테스트 4개를 통과했다. [코드](https://github.com/namsoon00/writing-human/commit/2f0614da6bea0062fb7f9ff51af814851b4b6388)
- Dart 관련 파일 포맷 확인, Flutter 정적 분석, 원문·생각 동선 Flutter 테스트 9개를 통과했다.
  iPhone·Android 설치와 화면 비교는 미검수다.
  [동기화 기록](../output/sync-main-20261207/sync-live.log)

## 2026-12-07 · 카페에서 이동을 이어가기

- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47738551501) 후 390×844 Chrome에서 실제 로드한 번들 `10bef2b0567a2bcb`를 확인했다. 창가에서 일어나 왼손으로 걷고 오른손으로 시선을 돌린 뒤, 두 손을 떼면 저장 위치와 시선이 유지됐다. 브라우저 실행 오류는 없었다. 같은 경로의 헤드리스 WebGL 준비 시간 중앙값은 배포 전 16.75ms(16프레임), 배포 후 12.50ms(15프레임)였다. 별도 실행으로 표본이 적고 호스트 부하가 달라 기기 FPS로 환산하지 않는다.

- Dart 포맷과 Flutter 분석, 로컬 Flutter 테스트 558개, Chrome에서 실행한 조이스틱 테스트 5개가 통과했다. 이번 측정에 실제 iPhone과 Android 기기의 프레임 시간은 포함하지 않았다.

- 조이스틱을 같은 방향으로 1초 유지했을 때 프레임 간격 40ms와 120ms·80ms 교대로 진행한 이동 거리가 0.003m 이내로 일치하는지 검사했다.
- 가구에 대각선으로 닿으면 통과할 수 있는 축으로 걷고 정면에서 막힌 입력은 제자리에서 추가 화면 갱신을 요청하지 않는지 검사했다. 걸음을 멈추고 정착하면 가까운 물건 안내를 다시 표시한다.


## 2026-12-07 · 공개 웹과 검수 앱의 소스 고정

- iPhone·iOS 시뮬레이터·Android 검수 경로에서 실제 Pages 배포의 성공한 커밋을
  선택하고 앱 안의 커밋을 확인한다. 다른 커밋의 산출물, 설치 전 배포 변경, 설치 후
  배포 변경, 앱 시작 실패를 포함한 Python 테스트 8개를 통과했다.
- iOS 시뮬레이터 빌드의 Info.plist에서 시작 시점의 공개 소스 `73aed9da`를 확인했다.
  빌드가 끝날 때 새 배포가 성공해, 도구가 이전 빌드를 현재 공개 웹과 맞는 것으로
  보고하지 않았다.
  Android Release APK에는 그 빌드가 선택한 `0c99810e`이 들어 있었다.
  공개 주소의 로더와 앱 번들 해시 `0accabdb0041dfc4`를 대조할 때 Pages 소스는
  `0c99810e`였다. iPhone·Android 실기기 및 시뮬레이터 설치·실행은 미검수다.
- Dart 포맷 확인, Flutter 정적 분석과 원문·생각 동선 Flutter 테스트 9개를 통과했다.
  빌드 도구와 지침은 [GitHub main](https://github.com/namsoon00/writing-human/commit/697cc9f05112263b5a51171b67d1d52c5eb39741)에 반영했다.
  [빌드 확인 자료](../output/published-build-parity-20261207/build-proof.json)

## 2026-12-07 · 원문 ‘계속 편집’에서 입력 복귀

- Dart 포맷과 Flutter 정적 분석, 원문·내비게이션 관련 Flutter 테스트 26개를
  통과했다. 로컬 작업 폴더에서도 짧거나 긴 원문을 쓰다 닫기 확인을 취소하는
  테스트 두 개를 통과했다.
- [GitHub Pages 실행 47720805244](https://github.com/namsoon00/writing-human/actions/runs/47720805244)의
  전체 Flutter 테스트와 Chrome 검사, 웹 빌드와 게시를 통과했다. 공개 로더와
  앱 번들 0accabdb0041dfc4의 SHA-256을 대조했다.
- 공개 Chrome의 320×640·390×844와 각 폭의 높이 360px에서 ‘계속 편집’ 뒤
  선택한 글자 범위와 커서를 확인했다. 뒤로 버튼 네 번과 320px 왼쪽 가장자리
  스와이프 한 번에서 입력칸을 다시 누르지 않고 한글을 입력했다. 입력칸을
  벗어난 상태에서 확인창을 열면 닫은 뒤에도 입력 초점을 가져오지 않았다.
  원문만 담고 별도 쪽에서 필사한 뒤 기존 원문으로 돌아오는 흐름도 확인했다.
- iPhone 17 Pro 시뮬레이터(iOS 26.2)에서 두벌식으로 원문을 쓰고 두 번
  '계속 편집'을 눌렀다. 원문·커서와 자판이 돌아왔고 원문만 담기를 완료했다.
  모바일 Safari와 iPhone·Android 실기기는 미검수다.

## 일반 종이와 카페의 사진 필사 · 2026-12-07

[GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/47725338663)에서 포맷, 정적 분석, 전체 Flutter 테스트와 Chrome 회귀 검사, 빌드와 게시를 통과했다. 공개 앱 번들 `f85b4dd8a5f850ea`를 모바일 크기 Chrome의 일반 종이(390×844)와 카페(320×640)에서 직접 조작했다. 새 브라우저 프로필의 검수용 사진에서 일부를 골라 한글로 쓰고 새로고침한 뒤 글과 사진 범위가 유지되는지, 이전 쪽의 본문과 커서가 그대로인지 확인했다. 사진 원본은 해당 기기의 보관함에서 읽는다.

원문 목록 필터, 사진 범위 선택과 기존 OCR 경로의 회귀 검사를 추가했다. Dart 포맷과 Flutter 정적 분석을 확인했다. 원문 목록·사진 범위 취소·빈 OCR·일반/카페 편집기 관련 Flutter 검사 11개와 기존 본문을 유지하는 OCR 실패·취소 검사 1개가 통과했다. 휴대폰 카메라, 실물 한글 자판, OS 공유와 실기기 간 백업은 이 변경에서 검증하지 않았다.

## 2026-12-07 · 카페에서 두 손으로 걷고 둘러보기

- 로컬에서 최종 Flutter 테스트 554개와 Chrome의 조이스틱 테스트 3개를 통과했다. 첫 전체 검사에서는 이전 팔 흔들림 범위와 수채화 렌더 검사 시간 제한에 걸렸다. 시안에 맞는 팔 범위를 검사하고 전체를 다시 실행해 모두 통과했다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/47725338663) 후 390×844 Chrome에서 실제 공개 스크립트 `f85b4dd8a5f850ea`를 확인했다. 창가에서 일어나 합성 터치 입력으로 왼손 보행과 오른손 시선 전환을 함께 실행했다. 손을 놓은 뒤 원이 사라지고 저장된 위치와 시선이 변하지 않았으며 브라우저 실행 오류는 없었다.


- Dart 포맷과 Flutter 정적 분석을 통과했다. Flutter 위젯 테스트에서 왼손 드래그로 이동하는 동안 오른손으로 시선을 돌리고 왼손을 떼면 위치가 유지되는지 확인했다.
- 중심으로 복귀, 터치 취소, 화면을 덮었다가 복귀, 착석 중 드래그와 마우스 드래그도 검사했다. iPhone과 Android 실기기의 조작감은 이번 검사 범위에 포함하지 않았다.


## 2026-12-06 · 카페의 차분한 서가와 전체 화면 독서

- Dart 포맷, Flutter 정적 분석과 Flutter 전체 테스트 548개를 통과했다.
  처음 실행에서 카메라 반복 그리기 검사 하나가 제한 시간을 넘겼고, 단독 검사와
  전체 재실행에서 통과했다.
- 390×668에서 화면을 채운 종이에 본문 13줄 이상과 쪽 이동·구절 조작이 나왔다.
  출처 링크를 복사한 직후에도 구절을 고를 수 있고, 책상에 펼치기를 선택하면
  필사를 시작하기 전 실제 카페 자리로 돌아가는 것을 확인했다.
- [GitHub Pages 게시](https://github.com/namsoon00/writing-human/actions/runs/47624106339)의
  전체 Flutter 테스트·Chrome 검사·웹 빌드·배포를 통과했다. 공개 로더와 번들
  `a21bcf2a9a03c253`의 SHA-256을 대조했다.
- 공개 웹 Chrome 390×844에서 종이가 네 모서리까지 차고 쪽을 넘겼을 때 본문이
  바뀌는 것을 확인했다. 전문을 열기 전과 서가로 돌아온 뒤의 캡처는 픽셀 단위로
  같았다. 320×640에서 내 책장의 노트를 골라 펼쳤다. 모바일 Safari와
  iPhone·Android 설치 앱 실기기는 미검수다.

## 2026-12-06 · 카페 서가와 펼친 책

- Dart 포맷, Flutter 정적 분석과 로컬 Flutter 전체 테스트 548개를 통과했다.
  390×668에서 13줄 이상을 읽는지, 판본·출처를 카페에서 복사하고 구절을 고르는지,
  저장된 쪽과 고른 책을 그대로 펼치는지 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47611136220)의
  전체 Flutter 테스트, Chrome 검사, 웹 빌드와 게시를 통과했다. 공개 로더와 앱 번들
  `ccc1a22f624b47ee`의 SHA-256을 대조했다.
- 공개 웹의 390×844 Chrome에서 추천 서가의 책을 고르고 전문을 펼쳐 읽었다.
  전문을 열기 전과 돌아온 뒤의 서가 화면이 픽셀 단위로 동일했다. 320×640
  Chrome에서는 내 책장에서 노트를 골라 책상에 펼쳤고, 두 흐름 모두 읽기나 선반 선택만으로
  필사 쪽을 저장하지 않았다. 모바일 Safari와 iPhone·Android 실기기는 미검수다.

## 2026-12-06 · 위치를 직접 옮긴 뒤 밑글씨

- Dart 포맷, Flutter 정적 분석과 원문 관련 Flutter 테스트 60개를 통과했다.
  저장 실패 후 다시 시도하고 앱을 다시 열었을 때 같은 쪽·본문·커서·원문 위치가
  돌아왔다. 본문에 글자를 더 쓰면 밑글씨가 해당 입력부터 이어졌다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47587620979)에서 Flutter 전체 테스트,
  Chrome 검사, 웹 빌드와 게시를 통과했다. 공개 로더와 앱 번들
  `0a76005726cdf91b`의 SHA-256을 대조했다.
- 공개 웹의 320×640과 390×844 Chrome에서 원문 문장 중간을 직접 선택했다.
  밑글씨가 바로 다음 줄에서 시작했고, 문단 경계에서는 기존 간격을 유지했다.
  선택 취소를 세 번 반복한 뒤 적용했으며 같은 쪽·본문·커서·원문 위치가
  복원됐다. 390×844에서 이어 쓴 글자와 커서도 새로고침 후 확인했다.
- iPhone 17 Pro 시뮬레이터(iOS 26.2)에서 원문을 골라 돌아오고 재실행했다.
  밑글씨는 바로 다음 줄에서 시작했고, SQLite에서 같은 쪽·본문·커서·원문 위치를 확인했다.
  모바일 Safari와 iPhone·Android 실기기는 미검수다.

## 2026-12-05 · 새 쪽과 보관한 쪽을 지우는 흐름

- Dart 포맷, Flutter 정적 분석과 새 쪽 지우기 Flutter 테스트를 통과했다.
  새 쪽 상태에서 같은 책의 보관한 쪽을 휴지통으로 옮기고, 새 쪽 지우기 확인을 취소하면
  목록에 그대로 남는지 확인했다. 빈 책의 새 쪽을 지우면 표지로 돌아왔다.
- [GitHub Pages 실행 47449318519](https://github.com/namsoon00/writing-human/actions/runs/47449318519)에서
  Flutter 전체 테스트 542개, Chrome 테스트 192개, 웹 빌드와 게시를 완료했다.
  공개 앱 버전 `2866fbdceaaad1ef`의 로더와 앱 체크섬을 대조했다.
  공개 웹 Chrome의 390×844에서 새 쪽 목록에 보관한 두 쪽이 함께 나오고, 새 쪽을
  지우면 쓰던 쪽으로 돌아오는 것을 확인했다. 320×640에서는 유일한 저장 쪽을 휴지통에
  옮긴 뒤 새 쪽을 지우면 표지가 나왔다. 기존 본문·커서·휴지통 상태를 확인했다.
  iOS·Android 설치 앱 실기기는 미검수다.

## 2026-12-04 · 노트 첫 쪽을 휴지통으로 이동

- Dart 포맷, Flutter 정적 분석, 로컬 Flutter 전체 테스트 538개를 통과했다.
  쪽 목록·목차·책장·SQLite 테스트 59개는 별도로 실행했다.
  노트에서 한 쪽짜리 첫 글을 옮기면 다음 쪽과 그 글씨가 남고, 옮긴 글은 목차에서 숨었다.
  저장 실패 뒤 다시 시도할 때까지 원래 쪽이 남았다.
- SQLite를 닫고 다시 열어 마지막 쪽과 책 위치의 변경이 저장됐는지 확인했다.
  복원한 쪽은 원래 책과 글로 돌아왔고, 본문·커서·생각이 남았다.
- [GitHub Pages 실행 47338173799](https://github.com/namsoon00/writing-human/actions/runs/47338173799)의
  Flutter 전체 테스트 538개, Chrome 테스트 192개와 웹 빌드 및 배포를 통과했다.
  공개 앱 버전 `64d44326da6c5897`의 로더와 앱 체크섬을 대조했다. 390×844 Chrome에서
  책의 첫 쪽을 휴지통에 옮긴 뒤 다음 쪽을 열었다. 320×640에서는 책의 유일한 쪽을 옮긴 뒤
  같은 책의 빈 종이에 새 글을 입력했다. 두 경우 새로고침 뒤 저장된 쪽과 휴지통을 다시
  확인했다. iOS·Android 설치 앱 실기기는 미검수다.

## 2026-12-04 · 카페 뜰의 네 가지 소리

- Dart 포맷과 Flutter 정적 분석, 카페·뜰·보행 Flutter 테스트 28개와
  Chrome의 뜰·오디오 세션 검사 17개를 통과했다. 산책 중 발 접촉의 위상과
  황토·돌길 판정, 종 반복 입력, 연못 이탈 시 감쇠, 찻잔 접촉, 화면 이탈을 검사했다.
- 390×844 Chrome에서 카페 진입과 뜰 복원에 효과음 요청 및 재생이 없는 것을 확인했다.
  종, 잔 내려놓기, 연못 듣기, 황토길 산책에서 각각 WAV를 불러오고 Web Audio가
  재생했다. 한 번에 한 음원만 시작했으며, 물소리 끄기·공간 안내 열기·산책 멈추기에서
  재생을 끝냈다. 모의 브라우저 세션에서 재생 중 ambient와 중지 후 원래 값 복원을 확인했다.
- [GitHub Pages 실행 47257201411](https://github.com/namsoon00/writing-human/actions/runs/47257201411)의
  전체 Flutter·Chrome 검사, 웹 빌드, 게시가 성공했다. 공개 앱 스크립트
  `bd68e8ee8f242e8d`의 SHA-256과 활성 번들의 WAV 4개가 로컬 빌드 및 자산과
  일치했다. 공개 주소의 390×844 Chrome에서도 뜰의 무음 진입, 종·찻잔·연못·발소리의
  재생, 물소리와 산책 중지, 재생 채널 하나를 다시 확인했다.
- 실제 iPhone·Android 스피커의 체감 음량과 다른 앱의 음악, iPhone 무음 스위치는
  실기기에서 확인하지 않았다.

## 2026-12-04 · 첫 필사부터 내 책까지

- 320×640 Chrome의 빈 프로필에서 예시를 눌러 책 이름 없이 한 줄을 썼다.
  새로고침 뒤 글·쪽 ID와 커서를 대조하고, 책장을 열고 돌아와도 낱장으로
  남는 것을 확인했다. ‘내 책에 담기’로 지은 책의 목차에서 같은 쪽을 다시 열었다.
- 390×844 Chrome에서 작품 서가의 《진달래꽃》에 그은 구절을 새 종이에서
  바로 쓰고 김소월과 판본 출처를 확인했다. 같은 크기의 카페에서 책 없이 한 줄을
  쓴 뒤 새로고침하고 카페에 다시 들어가 자동으로 펼쳐진 쪽과 커서를 대조했다.
- Dart 포맷과 Flutter 정적 분석, 전체 Flutter 테스트 532개와 별도 Chrome의
  카페·화면 이동 테스트 17개가 통과했다. 기존 독립 기록을 ‘이전 필사’에서 찾는
  경로와 새 낱장을 유지하는 경로를
  각각 확인했다. 실제 임시 SQLite를 닫고 다시 열어 책 없는 카페 기록과 원문을
  확인했다. 설치형 실기기와 실제 첫 사용자의 관찰은 이번 검수 범위에 포함하지 않았다.
- 첫 [GitHub Pages 실행 47242646132](https://github.com/namsoon00/writing-human/actions/runs/47242646132)에서는
  빈 카페에서 책을 먼저 생성한다고 가정한 검사 세 건이 실패했다. 새 동작에 맞춰
  빈 노트를 탐색할 때 기록을 만들지 않는지, 쓴 뒤 실제 저장 파일에서 복원되는지를
  검사했다. 별도로 새 낱장이 과거 기록의 책장 이동에 포함되는 문제를 고친 뒤 카페
  자동 복귀를 회귀 검사에 추가했다.
- [SQLite 변경 검수 47246121050](https://github.com/namsoon00/writing-human/actions/runs/47246121050)에서
  확인한 구버전 검수 데이터와 버전 단언을 실제 스키마에 맞췄다. 버전 4·13의
  기존 글과 책 설정을 보존하는 업그레이드 검사를 다시 실행했다.
  화면과 실행 기록은 `output/first-line-to-book-20261204/`에 보관했다.
- [GitHub Pages 실행 47249441874](https://github.com/namsoon00/writing-human/actions/runs/47249441874)에서
  Flutter 테스트 532개, Chrome 동작 검사 189개와 음성 검사 6개, 웹 빌드와 게시가
  통과했다. 실제 주소의 앱 스크립트 SHA-256
  `b87472b8bb1eee9410e017fc9a6f8257603aa0c16d999a332c07354876895b9f`가
  로컬 검수 빌드와 일치했다.
- 공개 주소의 390×844 Chrome에서 예시 필사와 책장 방문 뒤 낱장 보존, 내 책의
  목차에서 같은 쪽 복귀, 작품에서 고른 구절과 출처 저장을 다시 확인했다.
  카페를 다시 열 때 책 없이 쓴 노트가 자동으로 펼쳐졌고 쪽·본문·커서가 유지됐다.

## 2026-12-04 · 원문을 담은 뒤 남는 밑줄

- 구절 긋기에서 원문 담기에 성공하면 고른 구절의 밑줄은 읽던 화면에 남고,
  하단은 다음 구절을 그을 수 있는 상태로 돌아갔다. 저장 실패 뒤 같은 구절을
  다시 담기, 쪽을 넘겼다 돌아오기, 두 번째 구절 담기, 글자 크기 조절을 검사했다.
- Dart 포맷, Flutter 정적 분석, 전문 읽기·책장 테스트 20개와 로컬 웹 빌드가
  통과했다. 로컬과 공개 Chrome 390×844·320×640에서 〈진달래꽃〉의 첫 줄을
  고르고 첫 책에 원문 한 건을 담았다. 긋기 전과 비교해 선이 생겼고, 담기
  전후에 같은 본문 영역에서 달라진 픽셀이 없었다.
- [GitHub Pages 실행](https://github.com/namsoon00/writing-human/actions/runs/47249441874)의 Flutter·Chrome 검사와 배포가
  성공했다. 공개 앱 버전은 `b87472b8bb1eee94`이다. 공개 실행 파일의 SHA-256을 확인했다.
  화면과 실행 기록은 `output/keep-saved-underline-20261204/`에 있다.
  iOS·Android 설치 앱은 실기기에서 확인하지 않았다.

## 2026-12-04 · 노트 여백의 ‘읽고 나서’

- 공개 웹의 Chrome 390×844와 320×640에서 쪽 아래 ‘내 생각’을 눌렀다. 펼친 여백에서
  ‘읽고 나서’ 제목과 입력란의 접근성 이름을 확인했다. 여백을 열고 접어도 보관했던 본문과
  생각이 유지됐다.
- 문구 변경 커밋의 로컬 환경에서 Dart 포맷, Flutter 정적 분석, 원문·카페·오디오
  회귀 테스트 29개를 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47249441874)의 Flutter 전체
  테스트 532개, Chrome 테스트 189개와 웹 빌드를 통과했다. 공개 파일의 버전과
  체크섬을 대조했다. iOS·Android 설치 앱 실기기는 미검수다.

## 2026-12-04 · 필사를 마친 쪽의 내 생각

- 로컬과 공개 웹의 Chrome 390×844·320×640에서 필사 중이나 키보드가 표시된 경우
  버튼이 접히고, 원문을 다 쓴 뒤 키보드를 내리면 쪽 번호 위 가운데에서 보였다.
  생각을 적고 새로고침한 뒤 같은 종이에서 다시 열어, 본문과 생각이 각각 보존되는지 확인했다.
- Flutter의 원문 동선 테스트 8개와 카페·저장 회귀 테스트 17개를 통과했다.
  짧은 오타 허용, 여러 쪽에 이어 쓴 원문의 완료, 조합 중 저장 보류, 320px·글씨 160%의
  누름 높이와 하단 조작부 위치, 글 안에서 쪽을 넘긴 뒤 같은 생각을 펼치는 경우를 확인했다.
- Dart 포맷과 Flutter 정적 분석을 통과했다. [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47236590879)에서
  Flutter 전체 테스트 529개와 Chrome 테스트 188개를 통과했다.
  공개 파일의 버전과 체크섬을 대조했다. iOS·Android 설치 앱 실기기는 미검수다.

## 2026-12-04 · 작품 읽기의 한 줄 조작부

- 로컬 릴리스의 390×668 Chrome에서 책장의 《제인 에어》와 카페의 《오만과 편견》을
  열었다. 카페는 320×640에서도 확인했다. 한국어 번역에서 영어 원문으로 전환하고
  돌아왔을 때 읽던 쪽과 조절한 글자 크기를 확인했다. 판본과 출처, 구절 긋기,
  원래 선반으로의 복귀도 확인했다.
- 390×668 Chrome에서 기존 배포본보다 《제인 에어》 본문은 63px,
  카페의 《오만과 편견》은 79px 위에서 시작했다. 본문의 기본 글자 크기 18과
  줄 높이 1.75를 위젯에서 확인했다. 320px·글씨 160%에서는 글자 크기 조절이
  다음 줄로 이동하고 누름 영역이 48px 이상이었다.
- Dart 포맷, Flutter 정적 분석, Flutter 테스트 525개와 로컬 웹 빌드가
  통과했다. [GitHub Pages 실행 47221900342](https://github.com/namsoon00/writing-human/actions/runs/47221900342)에서도
  Flutter·Chrome 검사와 웹 빌드·게시가 통과했다. 배포한 앱 스크립트
  `c86af19485d083f1`의 SHA-256이 GitHub Actions 배포 파일과 일치했다.
- 게시된 수정본의 390×668 Chrome에서 책장의 《제인 에어》와 카페에서 읽던 책으로
  복원한 《오만과 편견》을 열어 판본 전환, 글자 크기와 읽던 쪽 복원, 각 화면의
  뒤로 가기를 확인했다. 카페에는 격리한 브라우저의 검수용 복귀 기록을 사용했다.
  화면과 검사 결과는 `output/compact-work-reader-20261204/`에 보관했다.
  설치 앱 실기기는 미검수다.

## 2026-12-03 · 책장 하단에서 작품 보기

- ‘작품 보기’는 책장 오른쪽 아래의 48px 이상 누름 영역에서 별도 작품 화면을 연다.
  검수용 책 12권을 둔 브라우저와 Flutter 테스트에서 선반을 내려도 버튼이 보였고,
  작품 화면에서 뒤로 가면 같은 책장 위치가 유지됐다. 320px·글씨 160%에서도
  버튼과 전체 폭 검색창으로 작품을 열었다.
- 로컬과 배포 주소의 Chrome 390×844·320×640에서 ‘작품 보기’로 들어갔다.
  ‘세계문학’에서 《행복한 왕자》의 한국어판과 영어 원문을 펼쳤다. 브라우저 뒤로 가기로
  검색하던 작품 화면과 책장에 차례로 돌아왔고, 같은 책장에서 작품을 다시 열었을 때
  검색과 선반 위치를 복원했다.
- Dart 포맷, Flutter 정적 분석, 책장과 카페 복귀 관련 로컬 Flutter 검사 3개,
  로컬 웹 빌드가 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47120274640)에서
  전체 Flutter 테스트, Chrome 검사와 게시를 통과했다. 공개 웹 앱 버전
  `34e29aeebaf4c14d`의 SHA-256은 GitHub Actions 배포 파일과 일치했다.
  화면과 검사 기록은 `output/works-footer-20261203/`에 남겼다.
  설치 앱 실기기는 미검수다.

## 2026-12-03 · 작품 책등 49권의 삽화

- ‘책장 → 작품 보기’의 49권 중 기존 책등 삽화 7장을 그대로 두고,
  나머지 42권에 한국문학 작품 삽화와 세계문학 대표 구절의 삽화를 연결했다.
  320px·글씨 160%의 Flutter 테스트에서 긴 제목이 줄임표 없이 여러 줄로
  표시되고 제목 아래 삽화가 함께 남는지 확인했다.
- Dart 포맷과 Flutter 정적 분석, 책장 테스트 9개, 좁은 화면 추가 확인,
  웹 빌드가 통과했다. 로컬과 공개 주소에서 Chrome 390×844·320×640으로
  작품 서가를 스크롤해 49권의 삽화 응답을 확인했고, 긴 한국문학 제목과
  세계문학 작품을 검색해 제목과 삽화를 함께 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47120274640)에서 Flutter 검사 522개,
  Chrome 검사 192개와 게시가 통과했다. 공개 앱 버전 `34e29aeebaf4c14d`의
  실행 파일 SHA-256은 검증한 로컬 릴리스와 일치했다.
  화면과 실행 기록은 `output/works-spine-illustrations-20261203/`에 있다.
  iOS·Android 설치 앱 실기기는 확인하지 않았다.

## 2026-12-03 · 카페에서 원문을 읽고 돌아오기

- 창가에서 ‘원문 읽기’를 열고 같은 카페 책상으로 돌아왔다. 창가의 작은 책에서
  《이상한 나라의 앨리스》를 검색하고 ‘작품 전체 보기’를 열었을 때 밝은 종이 위에서
  전문을 읽을 수 있었다. 뒤로 버튼과 왼쪽 가장자리 스와이프는 보던 대목으로 돌아왔고,
  쓰던 쪽과 기록 수를 유지했다. 로컬과 배포 주소의 Chrome 390×844에서 확인했다.
- Flutter 테스트는 3D 추천 서가의 전문에서 시스템 뒤로로 돌아오면 같은 시선과 쓰던
  쪽이 유지되는지, 카페의 대목에서 열면 전문이 같은 책상 위에 펼쳐지는지 확인했다.
- Dart 포맷, Flutter 정적 분석, Flutter 전체 테스트 522개, Chrome 테스트
  186개와 웹 빌드를 통과했다. [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47120274640) 뒤
  공개 사이트의 앱 파일이 검증한 빌드와 일치했다. 로컬 전체 검사는 카페 렌더링
  테스트 한 건이 시간 초과된 뒤 중단했고, 해당 테스트만 다시 실행해 통과했다.
  초기 CI에서는 판본 로딩과 화면 전환을 기다리는 복귀 테스트가 실패했다.
  화면 전환을 마친 뒤 복귀 위치를 검증하고, 본문 로딩은 실제 브라우저에서 확인했다.
  iOS·Android 설치 앱은 실기기 미검수다.

## 2026-12-03 · 글자 탭 옆에서 작품 검색

- 390px 기본 글씨에서 ‘내 책’과 ‘작품’, ‘작품 검색’이 같은 높이에 있고
  탭과 검색의 누름 높이가 48px 이상인지 확인했다. 320px·글씨 160%에서는
  검색창이 탭 아래에 있고 작품을 찾아 열 수 있었다.
- 선반을 내려도 검색의 위치가 변하지 않았다. 두 탭을 오가거나 작품의 한국어판·영어
  원문을 읽고 돌아와도 검색어, 갈래, 선반 위치가 유지됐다.
- 로컬과 배포 주소의 Chrome 390×844·320×640에서 탭과 검색이 한 줄에 표시됐고,
  스크롤하면서 검색 위치를 확인했다. ‘세계문학’에서 《행복한 왕자》를 검색해 한국어판과
  영어 원문을 열고 브라우저 뒤로 가기로 검색하던 선반에 돌아왔다.
- Dart 포맷, Flutter 정적 분석, 로컬 전체 Flutter 테스트 521개와 웹 빌드가 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47108169053)에서
  Flutter·Chrome 검사와 웹 빌드·게시가 통과했다. 공개 웹 앱 버전은
  `291e22089d071491`이며 SHA-256은 GitHub Actions의 배포 파일과 일치했다.
  화면과 검증 결과는 `output/bookshelf-light-tabs-20261203/`에 남겼다.
  설치 앱 실기기는 미검수다.

## 2026-12-03 · 내 책과 작품을 오가는 책장

- ‘내 책’과 ‘작품’ 탭이 한 화면에서 전환된다. 책장 테스트에서 390px 기본 글씨는
  한 선반에 책등 여섯 권, 320px·글씨 160%는 세 권을 확인했다. 탭을 바꿨다
  돌아왔을 때 선반 위치가 유지되고, 작품 읽기에서 돌아오면 갈래와 검색어가 남았다.
  소장 정보를 여는 《어린 왕자》도 같은 ‘작품’ 탭으로 돌아왔다.
- 로컬 웹과 배포 주소의 Chrome 390×844·320×640에서 한 선반에 각각 책등 여섯 권과
  다섯 권이 보였다. 탭 전환 뒤 보던 선반을 유지했다. ‘세계문학’에서 《행복한 왕자》의
  한국어판과 영어 원문을 열고 브라우저 뒤로 가기로 검색하던 책장에 돌아왔다.
  설치 앱 실기기는 미검수다.
- Dart 포맷, Flutter 정적 분석, 로컬 전체 Flutter 테스트 521개와 웹 빌드가 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47063326776)의
  Flutter·Chrome 검사와 웹 빌드·게시도 통과했다. 공개 웹 앱 버전은 `52e4acc479d2dcb1`이다.
  앱 파일의 SHA-256은 GitHub Actions의 배포 파일과 일치했고, 책등 삽화 7개는
  저장소의 파일과 일치했다. 화면과 검증 기록은 `output/works-tab-and-spines-20261203/`에 남겼다.

## 2026-12-03 · 선반에 꽂힌 원문과 전문 글자 크기

- 원문 책장의 첫 선반은 390px에서 표지 세 권, 320px·글씨 160%에서 두 권을 표시했다.
  세계문학으로 좁힌 뒤 작품을 열고 돌아오면 선택한 갈래와 검색어를 복원했다.
- 시 〈진달래꽃〉과 작품 전문에서 크기 버튼을 눌러 2씩 조절했다. 읽던 장과 글자 위치,
  판본을 다시 열었을 때의 크기, 48px 버튼 영역을 확인했다. 관련 Flutter 검사 27개를
  통과했다. 설치 앱 실기기는 미검수다.
- Dart 포맷, Flutter 정적 분석, 전체 로컬 Flutter 검사 521개가 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47054863119)의
  Flutter·Chrome 검사와 웹 빌드·게시가 통과했다. 공개 브라우저의 앱 버전은
  `852e28b16e8f53ae`이며 JS 해시는 GitHub Actions의 배포 파일과 일치했다.
- 공개 웹의 390×844·320×640 Chrome에서 세계문학을 고르고 작품을 검색했다.
  선반의 표지를 눌러 전문을 펼친 뒤 한국어판과 영어판의 글자 크기를 각각 저장했다.
  글자 크기를 바꿀 때 읽던 문자 위치가 유지되고, 책장으로 돌아오면 갈래와 검색어가
  이어졌다. 화면과 검증 기록은 `output/original-bookshelf-reading-size-20261203/`에 남겼다.

## 2026-12-03 · 원문 책장과 원어·한국어 전문

- 세계문학 24편의 원어와 한국어 전문을 장별로 대조했다. 같은 원어 판본에서 번역한
  경우 장·문단 수와 삽화 위치를 함께 확인했다. 한국어 번역판의 빈 문단과 미번역
  문단을 검사하고, 짧게 출력된 번역문을 원어판과 다시 대조했다. 《어린 왕자》는
  판본 소개와 소장 정보로 연결한다.
- Chrome 390×844와 320×640의 로컬 웹에서 ‘책장 → 원문 책장 → 행복한 왕자’를
  열었다. 한국어 첫 쪽에서 한 쪽 넘긴 뒤 영어 원문을 열고, 한국어판으로 돌아와
  읽던 쪽을 이어서 보았다. 브라우저 뒤로 가기에서 작품 목록으로 돌아오는 것을
  확인했다. 설치 앱 실기기는 미검수다.
- Dart 포맷, Flutter 정적 분석, 로컬 전체 Flutter 테스트 519개를 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47015199129)의
  Flutter·Chrome 검사, 웹 빌드와 게시도 통과했다.
- 공개 앱의 SHA-256은 로컬 릴리스와 일치하며 버전은 `1a84fa2962d71a52`다.
  공개 주소에서 판본 파일 48개가 저장소의 파일과 일치했다. 모바일 크기 Chrome에서
  《행복한 왕자》와 《나는 고양이로소이다》의 판본을 전환하고 읽던 쪽과 작품 목록으로
  돌아가는 것을 확인했다. 화면과 검증 결과는 `output/catalog-editions-20261203/`에 남겼다.

## 2026-12-03 · 쓰던 쪽에서 펼치는 내 생각

- 원문이 연결된 필사 글에서 하단 ‘내 생각’을 눌러 같은 쪽의 여백을 접고
  펼쳤다. 같은 책에 담긴 원문이 있어도 글에 연결하지 않으면 버튼이 없다.
  본문의 입력 위치를 유지하고, 글의 다른 쪽에서 같은 생각을 읽고 고칠 수 있다.
- 320×640·글씨 160%의 키보드 상태에서 한글 조합 중 여백이 열려 있고
  본문과 저장 값이 보존되는지 확인했다. 조합이 끝난 입력과 빈 값 제거를 검사했다.
  버전 4·13 SQLite 파일을 v16으로 열어 기존 쪽과 제목을 보존했고, 실제 파일을
  닫았다 다시 열어 생각을 읽었다. 백업에 사용하는 JSON과 동기화 병합도 검사했다.
- 로컬과 공개 웹의 Chrome 390×844·320×640에서 여백을 펼치고 읽던 줄과
  필사 본문을 확인했다. 생각을 쓴 뒤 새로고침하고 같은 글에 새 쪽을 더해
  같은 내용이 열리는 것을 확인했다. 화면과 검사 로그는
  `output/inline-thought-release-20261203/`에 있다. iOS·Android 실기기는 미검수다.
- Dart 포맷, 정적 분석, 관련 Flutter 테스트 15개, 로컬 웹 빌드가 통과했다.
  로컬 전체 Flutter 검사 516개도 통과했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47010242922)에서
  전체 Flutter 테스트 516개, Chrome 검사와 게시가 통과했다. 공개 웹의
  앱 파일 해시는 로컬 빌드와 같고 앱 버전은 `294f70f65a141531`이다.

## 2026-12-02 · 이름이 계속 보이는 밑칠 필터

- 원문 목록의 검색 오른쪽에 체크칸과 ‘밑칠만 보기’를 표시한다. 켜면 먹갈색
  체크와 옅은 밑칠이 나타난다. Chrome 390×844와 320×640의 로컬 빌드와
  공개 웹에서 체크박스의 이름·상태, 48px 누름 높이, 켜기·끄기의 위치, 검색어
  보존, 원문 목록 필터링을 확인했다. 공개 웹 캡처와 로그는
  `output/mark-filter-design-20261202/`에 남겼다.
- 320px·글씨 160% 위젯 검사에서 검색과 필터가 같은 줄에 있고 이름이 보이며,
  켜고 끌 때 두 조작부의 크기와 입력한 검색어를 보존하는지 확인했다. 또 밑칠한
  원문에서 ‘이어서 쓰기’를 누르면 원래 필사 쪽이 열리는지 확인했다.
- Dart 포맷, Flutter 정적 분석, 관련 위젯 검사 3개와 로컬 웹 빌드가
  통과했다. GitHub에서 전체 Flutter 테스트 513개가 통과했다.
  로컬 전체 검사는 카페 이미지 검사가 45초를 넘겨 종료했다. 해당 검사는
  단독으로 다시 실행해 통과했다. iOS·Android 실기기는 미검수다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46888738575)의
  Flutter·Chrome 검사와 게시가 통과했다. 공개 웹 앱의 SHA-256은 로컬
  릴리스 빌드와 같으며 앱 버전은 `f1e2979dec22cd33`이다.

## 2026-12-02 · 남녀 카페 캐릭터의 여유 있는 옷

- 남녀 카디건의 몸통·소매, 바지의 허벅지·바짓단에 여유를 주었다. 두 아바타의
  서기, 걷기, 뒤, 착석, 명상을 실제 Flutter 메시로 렌더링하고 손·발과 교차한
  다리를 확인했다. 같은 포즈를 비교한 그림은
  `output/cafe-relaxed-fit-20261202/relaxed-outfits.png`다.
- Dart 포맷, Flutter 정적 분석, 아바타·보행·그래픽 검사 40개와 전체 Flutter 검사
  510개가 통과했다. [웹 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/46857577618)의
  Flutter·Chrome 검사와 릴리스 빌드·게시가 통과했다.
- 공개 웹 파일의 해시는 로컬 릴리스와 일치하며 버전은 `50538f50ca424139`이다.
  모바일 크기 Chrome에서 두 옷을 미리 보고, 여성 캐릭터로 바꾼 뒤 같은 카페에서
  걷는 것을 확인했다. WebGL과 브라우저 오류는 없었다. 공개 선택 화면은
  `output/cafe-relaxed-fit-20261202/public-outfits.png`다. 설치 앱 실기기는 미검수다.

## 2026-12-02 · 남성 캐릭터의 뒷머리와 손으로 돌 쌓기

- 남성 캐릭터의 후두부와 귀 뒤 경계를 뒤·뒷사선·앞사선에서 실제 Flutter
  메시로 확인했다. 뒷머리 렌더는 `output/cafe-stones-nape-20261202/avatar-back.png`다.
- 석탑에서 조작을 발견하고 돌 받침 앞까지 걸어가 한 개씩 올린다. 돌 한 개만
  움직이고 손이 돌을 따라가는지 확인했다. 두 캐릭터의 네 단계에서 손끝과 돌
  표면의 거리도 확인했다. 네 개를 쌓고 다시 열기, 초기화, 독립적인 석등 조작이
  위젯 검사에서 통과했다.
- Dart 포맷, Flutter 정적 분석, 로컬 전체 Flutter 검사 509개가 통과했다.
  [웹 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/46851721055)에서
  Flutter·Chrome 검사와 빌드·게시가 통과했다.
- 공개 앱 해시는 로컬 빌드와 같으며 버전은 `3b5178015c8525b6`이다.
  모바일 크기의 Chrome에서 공간 안내로 뜰에 들어가 돌 받침 앞으로 걸었고,
  두 개를 쌓은 뒤 새로고침해 개수가 남는 것을 확인했다. 공개 WebGL 렌더는
  `output/cafe-stones-nape-20261202/public-stone.png`다. 설치 앱 실기기는 미검수다.

## 2026-12-02 · 카페의 짧은 보폭과 이동 시간

- 5m 직선 경로의 계산 시간은 카페 9.74초에서 8.27초, 뜰 산책 10.85초에서
  9.08초로 줄었다. 더 좁은 양발과 앞뒤 보폭, 양쪽 발의 뒤꿈치 접지와 팔의 반대
  방향 움직임을 검사했다. 옆·뒤 시점에서 걸음을 끝까지 확인한 Flutter 렌더는
  `output/cafe-compact-gait-20261202/walking-front-and-back.gif`에 있다.
- Dart 형식 검사, Flutter 정적 분석, 보행·충돌·착석 전용 25개와 보행 커밋의 Flutter 전체
  507개가 통과했다. [배포 빌드](https://github.com/namsoon00/writing-human/actions/runs/46833830873)의
  Chrome 검사와 GitHub Pages 게시가 통과했다.
- 공개 웹 앱의 SHA-256이 로컬 릴리스와 일치한다. 버전은
  `46fbe51eca10cb60`이다. 모바일 크기 390×844 Chrome의 WebGL2에서
  바닥을 눌러 걷고, 목적지를 바꿔 도착해 멈추는 동작을 확인했다.
  브라우저와 WebGL 오류는 없었다. 설치 앱의 실기기 조작과 렌더 성능은 미검수다.

## 2026-12-02 · 오늘의 필사 작품 추천과 밑칠 필터

- 오늘의 필사는 번들 판본의 〈진달래꽃〉과 기존 세계문학 발췌를 추천한다.
  추천 본문과 출처가 작품 둘러보기의 실제 판본·대목과 일치하는지 검사했고,
  이미 쓴 구절 건너뛰기와 이미 시작한 쪽으로 복귀하는 동작을 확인했다.
- 로컬 릴리스의 모바일 크기 Chrome(390×844, 320×640)에서 ‘다른 구절’을 누르고
  ‘작품 둘러보기’에서 〈진달래꽃〉을 골랐다. 쪽지와 책장에 같은 작품이 보였고,
  구절을 고르는 동안 기존 쪽을 유지했다. 책장에서 ‘필사하기’를 누른 뒤 빈 쪽에
  본문과 김소월·위키문헌 판본 출처가 저장되는 것을 확인했다.
- 같은 브라우저에서 원문 목록 검색 오른쪽의 형광펜을 눌렀다. 켜면 ‘밑칠만 보기’와
  체크가 표시되고 표시하지 않은 원문이 목록에서 빠졌다. 같은 조작으로 전체 목록에
  돌아왔다. 위젯 검사에서 검색과 필터가 같은 줄에서 올바르게 보이는지 확인했다.
  화면과 검사 로그는 `output/daily-catalog-mark-filter-20261202/`에 있다.
- Dart 포맷, Flutter 정적 분석, 작품 선택·필터·320px 첫 노트 검사, 전체 Flutter 테스트 509개와 로컬 웹 빌드가
  통과했다. iOS·Android 실기기는 미검수다.
- 로컬 Chrome 390×844에서 〈오만과 편견〉도 골라 제인 오스틴과 원전
  대목의 링크가 저장되는 것을 확인했다. 위젯 검사에서는 320px·글자 크기
  160%에서도 검색 옆 필터를 켜고 끌 수 있었다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46833830873)의
  Flutter·Chrome 검사와 게시가 통과했다. 공개 웹 앱 파일의 SHA-256은 로컬
  릴리스 빌드와 일치했다. 앱 버전은 `46fbe51eca10cb60`이다.
  공개 웹의 Chrome 390×844와 320×640에서 구절 바꾸기, 작품 선택,
  필사를 시작할 때 출처 저장, 밑칠 필터 켜기·끄기를 반복 확인했다.

## 2026-12-02 · 노트와 책장의 오늘의 필사

- 빈 쪽에는 오늘의 구절을 펼치고, 글이 있는 쪽에는 윗여백의 쪽지를 접어
  보여 준다. 다른 구절을 고르면 책장 첫 선반에도 같은 문장이 나온다.
  여유가 적은 선반에서는 쪽지를 위 선반에 둔다.
- 첫 책을 만드는 동안 미저장 종이 상태를 유지하고 첫 입력부터 저장했다.
  기존 빈 쪽에서 시작하면 쪽 ID를 유지했고, 글이 있으면 같은 책에 새 글이
  생기고 기존 본문이 남았다. 하루 안에 다시 열 때 그날 시작한 쪽의 구절과
  본문을 복원했다. 추천 전환만으로 저장하지 않았다.
- 로컬 릴리스 빌드의 모바일 Chrome(390×844, 320×640)에서 추천 바꾸기와
  두 화면에 같은 구절이 보이는지 확인했다. 책장에서 필사를 시작하고 본문을
  입력해 브라우저 저장소에 저장한 뒤, 새로고침과 이어서 쓰기로 같은 쪽을 열었다.
  꽉 찬 선반에서 쪽지 위치를 확인하고 브라우저 저장 실패를 재현했다. 같은 책장에
  머무른 채 저장을 재시도했고 책 배치와 본문·쪽 ID를 보존했다.
  캡처와 검사 로그는 `output/daily-transcription-20261202/`에 있다.
- Dart 포맷, Flutter 정적 분석, 새 글에서 쪽지가 접히는 검사, 카페 노트 선택에서
  책 배치를 보존하는 검사, 전체 Flutter 테스트 503개, 로컬 웹 빌드가 통과했다.
  iOS·Android 실기기는 미검수다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46782925982)의
  Flutter·Chrome 검사와 게시가 통과했다. 공개 웹 앱 파일의 SHA-256은 로컬
  릴리스 빌드와 일치했고 앱 버전은 `8784d15a29fef261`이다. 공개 웹의
  Chrome 390×844와 320×640에서 구절 바꾸기, 책장에서 필사 시작, 본문 저장,
  새로고침과 이어서 쓰기로 같은 쪽으로 복귀하는 동작을 반복 확인했다.

## 2026-12-02 · 석탑과 석등, 명상 방석

- 석탑 높이 1.10m와 석등 높이 .90m, 바닥 충돌 폭과 석등·돌 받침의
  접근 경로를 검사했다. 한 시점에서 석등의 밤 조명을 켜고 끈 렌더를
  비교했다. 낮, 밤, 명상 장면의 실제 3D 캡처는
  `output/cafe-stone-scale-20261202/`에 남겼다.
- 명상 데크에는 낮은 둥근 방석 한 장이 있다. 두 캐릭터의 골반과 두 발이
  방석 높이에 닿고, 정강이가 나뉘며 앉고 일어나는 동작은 제자리에서 이어지는지
  검사했다. 석등은 직접 눌러 끄고 공간 안내에서 켰다 껐다 할 수 있는지
  위젯 테스트로 확인했다.
- Dart 포맷, Flutter 정적 분석과 관련 동작·렌더 검사가 통과했다.
  로컬 전체 Flutter 검사 503개가 통과했다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/46786489337)의 Flutter·Chrome 검사와 릴리스 빌드·게시가 통과했다.
- 공개 Chrome(390×844)의 WebGL에서 석탑·석등·방석의 새 높이가 적용된 것을
  검사하고, 터치 입력으로 명상 자리에 앉고 일어났다. 공간 안내에서 석등을 껐다
  켜고 돌 하나를 쌓았다. 공개 앱 버전은 `7f68140fd7818ece`이다.
  iOS·Android 설치 앱 실기기는 미검수다.

## 2026-12-02 · 카페 노트 쪽 넘기기와 원문 책

- 같은 책의 다른 글을 터치로 앞뒤로 넘기고, 하단 화살표와 ‘한 쪽 더’를
  확인했다. 둘째 쪽으로 돌아왔을 때 입력과 커서가 복원됐다. 한글 조합 중에는
  새 쪽을 만들지 않았다. 마지막 쪽에서 새 쪽을 추가하면 이전 글이 보존되고
  같은 글의 원문을 남은 위치부터 읽는다.
- 390×844와 320×640의 사진 기반 원문 책에서 제본, 종이 가장자리, 작품과
  출처를 확인했다. 원문에서 돌아오면 노트의 글·커서가 유지된다. 캡처는
  `output/cafe-paper-pages-20261202/`에 있다.
- Dart 포맷, Flutter 정적 분석, 카페 흐름 검사와 전체 Flutter 검사
  505개가 통과했다. [웹 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/46818296926)에서
  Flutter·Chrome 검사와 릴리스 빌드, 게시가 통과했다.
- 공개 웹의 로더 버전이 앱 파일 SHA-256의 앞자리 `70912e6445915b8e`와
  일치한다. 모바일 크기의 Chrome에서 합성 기록으로 앞뒤 스와이프, 원문 읽기와
  복귀, 남은 대목에서 새 쪽 추가, 새로고침 후 쓰던 글의 보존을 확인했다.
  로컬 릴리스의 Chrome 입력기로 한글 조합 중 현재 쪽과 입력 글자가 보존되는
  것도 확인했다. iOS·Android 설치 앱과 실기기 키보드는 미검수다.

## 2026-12-02 · 뜰의 사계절, 물 주기와 카페 이동

- 명상 데크 옆의 석탑·석등·돌 쌓는 자리, 여성 캐릭터의 정면과 뒷머리,
  12월 뜰의 색과 꽃에 물을 주는 동작을 실제 3D 모델로 렌더링했다.
  캡처는 `output/cafe-season-and-watering-20261202/`에 남겼다.
- 탭과 드래그에서 보행과 시선이 함께 이어지고, 카페에서 뜰로 넘어갈 때
  위치·시선·발걸음 위상이 문턱을 기준으로 연속되는지 확인했다. 나무와 꽃에 따로
  물을 주고 저장할 때 정원 모델이 교체되지 않았다. 계절이 바뀌어도 식물 번호와
  돌탑·식물 상태는 유지된다. 도심 건물 면과 가구는 각 물체에 연결된다.
- 실내 63개, 뜰 63개 위치에서 기존 전체 면 탐색과 공간을 나눈 뒤의 선택 결과가
  일치했다. Mac에서 같은 63개를 6번씩 선택한 합성 검사에서 실내는 약
  7.79초에서 0.039초, 뜰은 7.07초에서 0.534초로 줄었다. 렌더링과
  화면 갱신 시간은 별도로 측정하는 항목이다.
- Dart 포맷과 Flutter 정적 분석, 동작 검사 5개와 로컬 전체 Flutter 검사
  498개가 통과했다. [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/46778455272)에서
  Flutter·Chrome 검사, 릴리스 빌드와 게시가 통과했다. 공개 로더가 받은
  앱 파일의 SHA-256이 로더의 버전 값 `cdd81c6eaee4b339`와 일치했다.
- 390×844 Chrome의 공개 WebGL 화면에서 터치로 걸으며 시선을 돌려 카페와
  뜰을 왕복했다. 공개 WebGL과 로컬 Canvas에서 돌을 하나 쌓고 꽃과 나무에
  각각 물을 준 상태가 새로고침 후에도 별도로 남았다. iOS·Android 실기기
  움직임과 프레임은 미검수다.

## 2026-12-02 · 여성 캐릭터의 옷차림과 뜰의 작은 돌탑

- 실제 3D 모델로 머리, 니트, 와이드 팬츠와 스트랩 구두를 정면·사선·뒷모습,
  앉기와 명상에서 확인했다. 보행 표본에서 두 캐릭터의 뒤꿈치 착지와
  앞꿈치 밀기, 맨발과 구두의 바닥 접촉을 검사했다.
- 명상 데크 옆에서는 돌이 받침에서 떠올라 기존 돌 위에 내려오는 동안
  다른 소품이 겹치거나 이동하지 않는지 확인했다. 네 번 쌓기, 재입장,
  다시 쌓기, 석등 끄기를 위젯 테스트에서 검사했다. 밤에는 석등의 따뜻한
  조명이 바닥과 석탑에 닿는다. 실제 모델 렌더는
  `output/cafe-style-and-stones-20261202/`에 남겼다.
- Dart 포맷, Flutter 정적 분석과 카페 관련 검사 27개를 실행했다.
  검사는 통과했다. 로컬 전체 검사 494개 중 반복 렌더 검사 한 건은 제한
  시간에 걸렸고, 단독 재실행에서 통과했다. 공개 GitHub Pages의
  [배포 검사](https://github.com/namsoon00/writing-human/actions/runs/46769456332)에서
  Flutter와 Chrome 검사, 릴리스 빌드와 게시가 통과했다.
- @BROWSER@ 공개 번들의 버전은 `@BUNDLE@`이다.
  실제 iOS·Android 기기는 미검수다.

## 2026-12-02 · 전문 읽기, 책갈피와 장면 삽화

- 전문을 제공하는 세계문학 9편의 25개 삽화 위치와 번들 이미지 파일을
  검사했다. 한국문학 9편은 위키문헌의 고정 판본에서 삽화를 연결할 문단을
  확인했다. 〈이상한 나라의 앨리스〉의 토끼 굴 장면은 대목의 끝부분과 삽화가
  같은 쪽에 보인다. 〈동백꽃〉에서도 감자를 건네는 대목 뒤에 삽화가
  나오고 다음 쪽으로 본문이 이어지는 것을 확인했다. 캡처와 검사 로그는
  `output/catalog-full-reader-20261202/`에 있다.
- 모바일 크기의 Chrome(390×844)에서 본문을 왼쪽과 오른쪽으로 밀어 쪽을,
  위아래로 밀어 장을 왕복했다. 두 손가락으로 글자 크기를 키워도 장과 문자 위치는
  그대로였고 새로고침 뒤 같은 대목과 글자 크기가 돌아왔다. 길게 누른 상태에서 끌어 고른
  두 줄 분량의 본문과 판본 출처가 저장되고 읽던 쪽에 남는 것을 확인했다.
  320×640에서는 글자를 최대 크기로 키운 상태에서 쪽을 넘기고 다시 열었다.
- Dart 포맷, Flutter 정적 분석, 전체 Flutter 테스트 492개와 GitHub
  Pages용 로컬 빌드가 통과했다. iOS·Android 실기기는 미검수다.
- Flutter의 별도 Chrome 테스트에서 읽기 화면 검사 4개가 통과했다. 번들 전체를 읽는
  테스트 1개는 변경 전 코드와 변경 후 코드에서 모두 제한 시간에 걸렸다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46761101061)의
  Flutter·Chrome 검사와 게시가 통과했다. 공개 웹의 앱 파일 SHA-256이 로컬
  릴리스 빌드와 일치했고, 로더의 앱 버전은 `351fc55625027d83`이다.
  공개 주소에서 세계문학 본문 9개와 삽화 파일 25개가 번들과 일치했다.
  모바일 크기의 Chrome에서 〈이상한 나라의 앨리스〉와 〈동백꽃〉의 본문과
  삽화를 열고 쪽을 넘겼다. 앨리스에서 장 이동과 확대, 두 줄에 걸친 구절을
  출처와 함께 담기, 재진입 후 같은 쪽 복귀를 재확인했다.

## 2026-12-02 · 카페 여성 캐릭터와 선택 화면

- 실제 여성 모델을 정면·뒷모습·사선, 걷는 자세와 의자에 앉은 자세에서
  렌더링했다. 기존 캐릭터와 같은 동작에서 두 모델의 면 수와 발 위치를 검사했다.
  모델과 선택 화면, 걷는 모습은 `output/cafe-woman-character-20261202/`에 남겼다.
- 선택 화면에서는 적용 전 뒤로 가기, 저장 실패와 재시도, 같은 자리와
  카메라로 복귀, 카페 재진입 때 선택 복원을 위젯 테스트로 확인했다.
  Dart 포맷, Flutter 정적 분석, 카페 검사 25개, 전체 Flutter 검사
  489개, GitHub Pages용 로컬 빌드가 통과했다.
- 모바일 크기 Chrome(390×844)의 WebGL과 Canvas에서 여성 캐릭터를
  고른 뒤 일어나 걸었다. 브라우저를 새로고침하고 카페를 다시 열었을 때도
  선택이 복원됐으며, 남성 캐릭터로 다시 바꿀 수 있었다. 뜰로 이동했을
  때도 같은 여성 캐릭터가 보였다.
  캐릭터 선택 위젯 테스트는 Chrome에서도 통과했다. 실제 iOS·Android
  기기는 미검수다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46758270277)의
  Flutter와 Chrome 검사, 웹 빌드와 게시가 통과했다. 공개 앱 번들
  `86d018ac56c85a63`은 로컬 릴리스 SHA-256과 일치했다. 공개 웹의 두 렌더러에서
  캐릭터 선택·보행·새로고침 후 선택 복원과 원래 캐릭터로 전환을 확인했다.

## 2026-12-02 · 카페 캐릭터의 옷 핏, 목·어깨와 얼굴

- 카페의 실제 3D 모델을 정면, 뒷모습, 사선, 걷기, 앉기와 컵·책을 드는
  자세로 렌더링했다. 카디건과 소매, 어깨와 셔츠 깃, 얼굴과 이어진 미소를
  확인했다. 모델은 서 있기와 앉기, 걷기 표본에서 기존 3,500면 상한
  안에 있다. 카페에서 본 모습은 `output/cafe-avatar-applied-20261202/`의
  캡처에 남겼다.
- Dart 포맷과 Flutter 정적 분석, 카페 관련 검사 34개, 전체 Flutter
  테스트 487개, GitHub Pages용 로컬 빌드가 통과했다.
  모바일 크기의 Chrome(390×844)에서 WebGL과 Canvas로 책장을 열고
  카페 책상에 입장해 둘러보기와 바닥 탭 보행을 확인했다. 실제 iOS·Android
  기기는 미검수다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46752437626)의
  Flutter 검사, Chrome 검사, 릴리스 빌드와 게시가 완료됐다. 공개 웹의
  앱 파일 SHA-256은 릴리스 빌드와 일치했다. 로더의 앱 버전은
  `1bae112bc4e65937`이다. 공개 웹에서도
  모바일 크기의 Chrome에서 WebGL과 Canvas로 카페에 입장해 일어나고 걸었다.
  브라우저 예외가 없었다.

## 2026-12-01 · 창가 화분과 카페·뜰의 야간 문턱

- 21시 40분으로 고정한 Canvas 캡처에서 카메라와 아바타가 문턱 양쪽에 있으면
  연결된 방의 배경이 현재 방의 바닥과 벽을 덮는 현상을 재현했다. 실내에서
  뜰로 나갈 때 하늘과 잔디가 밝게 비고, 뜰에서 실내로 들어올 때는 실내
  바닥이 청색으로 비었다. 수정한 장면에서는 문턱 양쪽 바닥에 재질이 이어지고
  뜰의 밤하늘과 실내의 색이 각 장면에 맞게 보인다.
- 창가 기본 화분은 책상 옆 바닥으로 옮겼다. 높이 0.75m 이상 잎과 줄기가
  책상 상판 영역에 걸치지 않고, 걸어서 가까이 가면 화분을 누를 수 있는지
  확인했다. 사용자가 저장한 화분 좌표는 기존 기준을 쓴다.
- Dart 포맷, Flutter 정적 분석, 카페 회귀 검사 31개, 전체 Flutter 테스트 486개,
  GitHub Pages용 로컬 빌드가 통과했다. 모바일 크기 Chrome(390×844)에서
  기본 WebGL과 Canvas 방식으로 각각 책상에서 일어나 뜰로 나갔다 돌아왔다.
  렌더 전후 캡처와 브라우저 화면은 `output/cafe-window-bay-20261201/`에 있다.
  실제 iOS·Android 기기는 미검수다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46653293279)의
  전체 Flutter 검사, Chrome 검사, 빌드와 게시가 통과했다. 공개 앱 파일의 해시는
  로더 버전 `a13a17b0751f60fc`과 일치했다. 공개 웹에서도 모바일 크기의 Chrome으로
  창가 책상을 옆으로 돌아보고 뜰과 카페의 양방향 문턱을 WebGL과 Canvas에서
  통과했다. 브라우저 예외가 없었다.

## 2026-12-01 · 창가 필사의 연속 재생

- 음악 아이콘으로 재생을 켜면 〈짐노페디 1번〉, 〈짐노페디 3번〉,
  〈종이의 여백〉, 〈저녁의 쪽지〉의 순서로 재생한 뒤 첫 곡으로 돌아온다.
  사티 두 녹음의 연주자와 CC0 조건을 확인했다. 추가 음원은
  156.131초, 모노 24kHz AAC이며 곡의 시작과 끝을 짧게 페이드했다.
- 로컬 Chrome 390×844의 실제 창가 필사에서 각 음원을 재생하고 브라우저의
  오디오 위치를 곡 끝으로 옮겨 완료 이벤트로 다음 곡이 시작됨을 확인했다.
  네 곡 뒤 처음으로 돌아왔다. 음악을 끄거나 필사에서 책상으로 돌아가자 재생이 멈췄다.
- Dart 포맷, Flutter 정적 분석, 재생 순서와 중지·앱 비활성화 위젯 테스트 2개,
  Pages용 로컬 릴리스 빌드가 통과했다. 설치형 앱과 iOS·Android 실기기는 미검수다.

- [GitHub Pages 배포 46648954779](https://github.com/namsoon00/writing-human/actions/runs/46648954779)의
  전체 Flutter·Chrome 검사와 게시가 통과했다. 공개 웹의 JS와 음원 네 개는
  릴리스 빌드와 일치했다. 공개 Chrome에서도 네 곡 순환과 음악 끄기,
  필사 화면을 떠날 때의 중지를 반복 확인했다.

## 2026-12-01 · 카페에서 뒤꿈치로 디디고 걸음을 잇기

- 같은 아바타의 직선 보행을 변경 전후 각각 400위상에서 비교했다. 신발과
  맨발을 검사했을 때 지지 다리의 최대 무릎 굽힘은 51.77도에서 36.45도,
  공중에 든 다리는 44.21도에서 37.12도로 줄었다. 보폭과 발 높이를 줄이고
  골반이 두 발 사이에서 따라가도록 조정했다.
- 신발과 맨발 양쪽에서 뒤꿈치가 먼저 닿고, 중간에는 발바닥이 평평해지며
  마지막엔 앞꿈치가 지면을 누르는지 렌더링된 메시에서 검사했다. 발이 구를 때
  발목의 앞뒤 위치에 접촉점 보정을 적용했다. 실제 모델을 확대한 80프레임
  영상은 `output/cafe-light-steps-20261201/heel-to-toe.gif`에 있다.
- 이동 중 목적지가 바뀌면 들어오던 속도로 이어지고 가구를 피하는 곡선을
  지나도록 검사했다. 앉기 직전 감속과 정지할 때 공중 발이 먼저 내려오는
  순서, 반대 발의 지지도 확인했다.
- Dart 포맷, Flutter 정적 분석, 보행·카메라 검사 43개와 로컬 웹 빌드가
  통과했다. Chrome(390×844)의 로컬 웹에서 책장 → 필사 카페 → 둘러보기에
  들어가 바닥을 눌러 걷고, 이동 중 방향을 바꾼 뒤 정지했다. 실제 iOS·Android
  기기는 미검수다.
- 로컬 전체 실행에서는 이미지 수명 검사 한 건이 제한 시간을 넘겼다.
  해당 검사는 로컬 단독 실행과 GitHub의 전체 검사 및 Chrome 검사에서 통과했다.
- [GitHub Pages](https://github.com/namsoon00/writing-human/actions/runs/46646748181)에서
  전체 Flutter·Chrome 검사와 웹 빌드·게시가 통과했다. 공개 앱 파일의 해시가
  로더의 버전 `d0d3ae662e7f069f`과 일치했고, 보폭, 뒤꿈치부터 앞꿈치까지의 디딤, 방향 전환·정지
  로직을 확인했다. 공개 웹의 390×844 Chrome에서도 걷기, 이동 중 목적지 변경,
  정지까지 확인했으며 브라우저 예외가 없었다.

## 2026-12-01 · 세계문학 8편과 새 번역 35개

- 세계문학 25편, 전체 대표작 49편이다. 새 작품 8편은 공개 원어 판본에서
  직접 번역한 대목 4~5개와 대표 장면 삽화를 제공한다. 원전 주소 17개가
  열렸고 《은하철도의 밤》 원전의 장 위치 세 곳을 확인했다.
- 로컬 릴리스의 Chrome 320×640 및 390×844에서 ‘원문 목록 → 원문 담기 →
  작품 둘러보기 → 세계문학’으로 들어가 새 작품 8편을 작가명으로 찾았다.
  《은하철도의 밤》의 목록과 대표 대목에서 삽화를 확인했다. ‘물결치는 은빛 억새’를
  골라 ‘원문만 담기’를 눌렀고, 브라우저 저장소에 선택한 본문과 6장 출처가 남았다.
- Dart 포맷 검사, Flutter 정적 분석, 전체 Flutter 테스트 477개,
  GitHub Pages용 로컬 릴리스 빌드가 통과했다. iOS·Android 실기기는 미검수다.

- [GitHub Pages 배포 46638071712](https://github.com/namsoon00/writing-human/actions/runs/46638071712)의
  검사와 게시가 통과했다. 공개 실행 JS와 새 삽화 여덟 장은 로컬 릴리스와 바이트가
  일치했다. 공개 Chrome 390×844에서도 새 작품 8편을 찾아 같은 대목과 출처를 담았다.

## 2026-12-01 · 카페 보행의 좌우 디딤과 체중 이동

- ACCAD Male 1 원본에서 발을 떼는 시점과 공중의 발목 높이·기울기·전진
  궤적을 양발로 나눠 추출했다. 원본에서 다시 생성한 샘플이 저장된 Dart 파일과
  일치했다. 출처, 라이선스, 원본 해시와 보정 범위는
  [카페 보행 데이터 출처](cafe-motion-credits.md)에 있다.
- 보행 회귀 검사 29개와 Chrome의 동작·공간 검사 18개가 통과했다. 직선 보행
  중 양쪽 지지 발의 위치와 지면 접촉을 신발 착용 및 맨발 상태에서 검사했다.
  양쪽 발의 들림·착지 경계에서 발목 속도의 연속성, 좌우 체중 이동, 기존 출발과
  정지 전환을 확인했다. 앱의 보행 모델과 이동 컨트롤러로 옆과 뒤에서 렌더링한
  24fps 영상과 검수 화면은 `output/cafe-gait-20261201/`에 있다.
- Dart 포맷과 Flutter 정적 분석이 통과했다. 로컬 릴리스에서 모바일 크기
  Chrome(390×844)으로 책장 → 필사 카페 → 둘러보기에 들어갔다. 바닥을 눌러
  걷고, 이동 중 다음 지점을 눌러 방향을 바꾼 뒤 정지하는 장면을 확인했다.
  실제 iOS·Android 기기는 미검수다.
- 최종 작업 트리에서 Flutter 전체 테스트 477개와 GitHub Pages용 웹 빌드가
  통과했다. 로컬 앱 파일 해시는 로더의 버전과, 보행 샘플 122행은 Dart 소스와
  일치했다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46629981255)의
  전체 Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 공개 주소의 앱 파일
  버전 `e94dd935ff7ef461`의 해시와 보행 샘플 122행을 확인했다. 공개 웹에서도
  같은 모바일 크기의 Chrome으로 걸음을 시작하고 이동 중 방향을 바꾼 뒤
  정지하는 흐름을 확인했다. 검수 중 브라우저 예외가 없었다.

## 2026-12-01 · 작품 전문과 한국어 번역 읽기

- ‘작품 전체 보기’를 열고 돌아와도 같은 필사 대목에서 읽기를 이어 갔다.
  읽기 왕복으로 원문이나 필사 쪽이 생기지 않았고, 이미 불러온 위키문헌 판본을
  전문에 다시 사용했다. 웹 Chrome 390×844에서 〈동백꽃〉의 첫 문단부터 읽고
  왼쪽 가장자리 스와이프로 같은 대목으로 돌아왔다.
- 같은 크기의 Chrome에서 《이상한 나라의 앨리스》의 머리시에서 1장으로 옮겼다.
  본문과 라이선스 링크를 확인하고 뒤로 아이콘으로 읽던 대목에 돌아왔다. Chrome
  320×640에서도 브라우저 뒤로로 같은 대목에 돌아왔다. 〈마지막 잎새〉 전문은
  첫 문단과 판본 출처를 열었다. 번들 세계문학 9편의 장 수, 모든 장의 본문, 직접 번역한 〈마지막 잎새〉의
  55문단을 검사했다. 배포용 로컬 빌드의 본문 파일 9개가 저장소와 일치했다.
- Dart 포맷, Flutter 정적 분석, 전체 Flutter 테스트 477개와 Pages용 로컬 빌드가
  통과했다. 설치형 앱과 iOS·Android 실기기는 이번 검증 범위 밖이다.
- [GitHub Pages 배포 46629516327](https://github.com/namsoon00/writing-human/actions/runs/46629516327)의
  Flutter·Chrome 검사와 게시가 통과했다. 공개 웹의 HTML과 로더, 실행 JS를
  확인했다. 실행 JS 및 번역 전문 9편은 로컬 웹 빌드와 검증값이 일치했다.
  공개 Chrome 390×844에서 《이상한 나라의 앨리스》의 장을 바꾸고 브라우저 뒤로로
  돌아왔다. 〈동백꽃〉 전문은 첫 문단과 가장자리 스와이프 복귀를 다시 확인했다.

## 2026-12-01 · 옛 연습장을 일반 책으로 전환하고 카페에서 책 고르기

- Chrome 390×844 로컬 웹에서 기본 제목의 연습장과 별도로 남은 카페 낱장 기록을
  사용했다. 책장에서 ‘이전 필사’를 열고 카페에서 같은 책을 고른 뒤 기존 쪽 ID와
  본문, 담아 둔 원문, 내지 설정이 유지됨을 확인했다. 브라우저를 다시 불러와도 책과
  쪽의 수가 늘어나지 않았다.
- 빈 책장의 카페는 ‘새 책 만들기’를 보여 준다. 선택을 취소하면 카페로 돌아가며
  책과 필사 기록이 생기지 않는다. 새 책을 만든 뒤 첫 입력을 그 책에 저장했다.
  Flutter의 별도 SQLite 파일 검사에서 다시 열어 책 연결과 원문이 남았음을 확인했다.
- Dart 포맷, Flutter 정적 분석, 전체 Flutter 테스트 475개, 카페·책장·원문 회귀
  검사와 로컬 웹 빌드가 통과했다. `output/cafe-regular-books-20261201/`에
  화면과 로그를 보관했다. 실제 iOS·Android 기기는 미검수다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46599040923)의
  Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 공개 웹의 모바일 크기 Chrome에서
  ‘이전 필사’의 저장된 쪽을 다시 열고, 빈 책장에서 새 책을 만들어 첫 문장을 저장했다.
  공개 HTML, 로더, 앱 파일이 HTTP 200으로 열렸고 앱 파일 검증값이 일치했다.

## 2026-12-01 · 카페 필사 중 키보드 위에 펼치는 종이

- 이전 공개 웹과 변경한 로컬 릴리스를 같은 검수용 쪽으로 비교했다. Chrome에서
  390×844 화면을 입력 중 390×434로 줄이자 입력 영역 높이가 42px에서 150px로
  늘었다. 본문의 왼쪽 위치와 너비는 일치했고, 원문 세 줄이 아래에 보였다.
  입력한 문장이 같은 쪽 ID에 저장됐으며 높이를 복원하면 펼친 노트로 돌아갔다.
- 위젯 테스트는 같은 화면 높이에서 키보드 인셋과 웹 뷰포트 축소를 각각 재현했다.
  원문의 위치와 본문 글자 크기·줄 간격, 같은 편집 컨트롤러의 선택 영역과 두벌식
  조합 값을 확인했다. 실제 iOS·Android 키보드는 미검수다.
- Dart 포맷, Flutter 정적 분석, 로컬 전체 Flutter 테스트 475개, Chrome의 카페
  필사 흐름 검사가 통과했다. 웹 릴리스 화면과 로그는 `output/cafe-keyboard-20261201/`에 있다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46584877241)의
  Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 공개 Chrome에서도 390×434로
  줄였을 때 입력 영역 150px, 같은 쪽 저장과 펼친 노트 복귀를 확인했다. 공개 HTML,
  로더, 앱 파일은 HTTP 200이며 앱 파일의 해시가 로더의 버전과 일치했다.

## 2026-12-01 · 카페 필사 노트의 종이 단면과 제본

- Chrome 320×640과 390×844에서 앱 책장과 카페 노트 고르기의 선반 및 책 배치를
  비교했다. 미색지와 회백지 노트를 각각 펼쳐 다른 종이·표지와 저장한 문장이
  종이 면 안에 놓이는지 확인했다. 각 노트의 쪽 ID와 전체 쪽 수가 유지됐다.
  320px에서는 넓은 제목이 상단에서 말줄임으로 표시된다.
- Dart 포맷과 Flutter 정적 분석, 전체 Flutter 테스트 475개, 카페 동선의 Chrome
  테스트 8개를 통과했다. 압축한 노트 이미지를 포함한 로컬 웹 릴리스를 생성했다.
  원문을 붙인 상태에서도 쓰는 줄 아래에 원문을 두며, 키보드를 펼쳤다가 돌아가면
  입력과 저장을 보호하는 기존 동선을 확인했다.
- 노트 사진 계층은 종이와 표지에 현재 설정을 입힌다. 사용한 자산은
  `assets/images/cafe-open-notebook.webp`이며, 제작 기준과 화면 및 테스트 로그는
  `output/cafe-paper-bookshelf-20261201/`에 보관했다. iOS·Android 실기기는 미검수다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46580577580)의
  Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 공개 Chrome 390×844에서도
  책 순서와 노트별 저장된 쪽을 확인했다. 공개 JS와 노트 사진은 HTTP 200으로
  응답했고 SHA-256이 로컬 빌드와 일치했다.

## 2026-12-01 · 카페 책장과 펼친 필사 노트

- 검수용 책 세 권을 서로 다른 선반과 순서에 두고 표지, 책등, 눕힌 배치를 사용했다.
  Chrome의 390×844 화면에서 앱 책장과 카페 ‘노트 고르기’의 선반 순서와 책 위치·크기를
  비교했다. 두 노트를 번갈아 펼쳐 각자의 저장된 쪽이 열리고 쪽이 중복 생성되지 않음을
  확인했다. 두 노트에서 각각 선택한 종이 색과 결, 표지를 사용했다.
- 위젯 검사에서 원문 미리보기 및 노트 선택을 취소한 뒤 편집 위치와 입력 내용이 유지되고,
  글을 이어 쓴 뒤 카페 책상으로 돌아가면 원래 시점에 저장한 내용이 보이는 것을 확인했다.
  Dart 포맷, Flutter 정적 분석, 로컬 Flutter 테스트 475개와 Chrome 통합 검사가 통과했다.
- [첫 GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46577628599)의 Flutter·Chrome 검사와 게시가 통과했다. 공개 앱에서도 두 노트의 저장된 쪽과 선반 순서를 찾았으며 공개 JS가 로컬 빌드와 일치했다.
- Chrome의 검수 화면과 로그는 `output/cafe-paper-bookshelf-20261201/`에 보관했다.
  iOS·Android 실기기는 검수하지 않았다.

## 2026-12-01 · 창가에서 원문을 읽고 이어 쓰기

- 창가 카드 위 ‘원문 읽기’로 원문을 열었다. 읽는 동안 새 기록이 생기지 않았다.
  새 글에서는 ‘필사하기’, 일부를 기록한 뒤에는 창가와 원문 화면의 ‘이어서 쓰기’를
  확인했다. 앱을 다시 열어 같은 쪽에 남은 문장을 썼고 글이 중복 생성되지 않았다.
- Chrome 로컬 릴리스의 390×844 및 320×640과 공개 웹의 390×844에서 검수용
  문장으로 조작했다. 390×844 첫 글줄과 원문 사이의 간격은 이전 정기 검수의
  약 560px에서 약 100px로 줄었다. 큰 글씨, 키보드 인셋과 화면 높이 변경을
  위젯 테스트에서 확인했다. iOS·Android 실기기 검수는 별도 범위다.
- Dart 포맷, Flutter 정적 분석, 로컬 Flutter 테스트 474개와 배포 서버의 Flutter·
  Chrome 검사가 통과했다. 공개 GitHub Pages의 최신 앱에서 직접 재확인했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/46559006993)

## 2026-12-01 · 책장에서 책과 글 찾기

- 빈 책장과 기록이 있는 책장에서 별도 ‘내 글’ 화면 진입이 없고 ‘새 책’을 열 수 있는지
  검사했다. 첫 쪽으로 책을 열거나 목차에서 기존 글을 여는 동선과 연습장 기록 옮기기도
  확인했다.
- 책장 검색으로 본문을 찾으면 결과의 쪽을 열고 본문에 일치하는 위치를 표시했다.
  저장된 커서와 밑칠을 유지하고, 검색을 닫으면 보던 선반 위치를 복원했다.
- Dart 포맷과 Flutter 정적 분석, 로컬 Flutter 테스트 473개가 통과했다.
  390×844 Chrome에서 합성 기록을 사용해 로컬과 공개 웹에서 책 제목 검색과 본문
  검색을 각각 실행해 책 또는 해당 쪽이 열리는 것을 확인했다. iOS·Android 실기기
  검수는 범위에 포함하지 않았다.
- GitHub Actions의 Flutter 및 Chrome 검사와 GitHub Pages 릴리스 배포를 확인했다.
  [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/46553001753)

## 2026-12-01 · 책장에서 마지막 쪽 바로 펼치기

- 두 권을 오가며 책마다 저장된 쪽과 커서를 복원했다. 종이 위 제목에서 목차가 열리고,
  원문을 읽은 뒤에는 원문 목록과 목차를 거쳐 같은 쪽으로 돌아왔다.
- 첫 종이는 새 책을 만들거나 필사 예시를 이어 쓸 수 있다. 예시는 입력 전 기록을
  만들지 않는다. 빈 책장에는 연습장이 없었다. 기존 연습장 글을 다른 책에 옮긴 뒤
  글·쪽의 ID와 본문이 유지되는지 확인했다.
- macOS에서 실제 SQLite 파일을 닫고 다시 열어 본문·커서·스크롤을 확인했다.
  로컬 전체 실행 중 카페 정원 렌더링 테스트가 제한 시간을 넘겼고, 변경 동선과
  SQLite 검사는 개별 실행했다.
- 책 제목이 접근성 트리에서 ‘책 이름 목차’ 버튼으로 나타나는 것을 확인했다.
  390×844 Chrome에서 합성 기록으로 로컬과 공개 미리보기의 표지 선택, 목차 열기,
  브라우저 뒤로, 빈 책장 동작을 확인했다. iOS·Android 실기기 검수는 남아 있다.
- GitHub Actions에서 Dart 포맷, Flutter 정적 분석, 전체 Flutter 테스트 및 Chrome
  검사를 통과했다. GitHub Pages 릴리스 빌드와 배포가 완료됐고 공개 앱에서 최신
  부트스트랩과 동선을 확인했다. [배포 기록](https://github.com/namsoon00/writing-human/actions/runs/46547687053)

## 2026-12-01 · 소설 한 편에서 여러 대목 고르기

- 한국 소설 10편의 고정 위키문헌 판본을 확인했다. 내려받은 각 판본 응답을 앱의
  본문 추출기에 통과시켜 구절 44개가 중복 없이 고정 판본의 본문에 들어 있는지
  대조했다. 〈봄봄〉과 〈동백꽃〉, 〈운수 좋은 날〉, 〈메밀꽃 필 무렵〉은 각 5개다.
- 세계문학 16편에는 실제 발췌 69개가 있다. 기존 쇼츠 발췌와 기존 CC BY 번역을
  이어 제공하고 새 직접 번역 36개의 출처를 장이나 원전 주소로 표시한다.
  〈어린 왕자〉는 기존 감상 글 1편으로 제공한다. 한국 시 14편은 전문을 읽는다.

## 2026-11-30 · 원문 목록과 담기 동선

- 일반 노트 하단 ‘원문 목록’에서 담은 글을 고르고, 본문 아래 구절에서 그 쪽의 ‘필사
  원문’을 열었다. 목록 상세의 뒤로는 보던 목록·검색·스크롤을, 필사 원문의 뒤로는
  같은 노트와 글·커서를 복원했다. 작은 화면에서 담기 버튼 높이 48을 확인했다.
- ‘원문 담기’ 첫 화면에서 작품 둘러보기와 사진·붙여넣기·직접 쓰기를 열었다.
  ‘원문만 담기’로 새 항목을 목록 맨 위에 표시하고 다른 책에 저장한 경우 장소를 알렸다.
  ‘필사하기’는 원문과 새 쪽을 함께 저장한다. 저장 실패·한글 조합·공유 원문 재수신,
  사진 원본 보존·필사 위치 변경, 새로 시작할 때 기존 쪽과 커서 보존을 테스트했다.
- Dart 포맷, Flutter 정적 분석과 전체 검사 462개, 로컬 웹 릴리스 빌드가 통과했다.
  로컬 Chrome 390×720에서 합성 책과 글로 현재 원문을 읽고 돌아오기, 원문만 담기
  후 목록 확인, 가져온 원문으로 새 쪽 열기를 비교했다.
  iOS·Android 실기기의 카메라와 공유 메뉴는 이번 검증 범위에 포함하지 않았다.
- [GitHub Pages 실행 46431847841](https://github.com/namsoon00/writing-human/actions/runs/46431847841)의
  Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 게시본 Chrome 390×720에서도 동일한
  경로를 다시 눌러 목록과 새 쪽이 각각 열리고 기존 글과 커서가 남는 것을 확인했다.
  [원문 목록](../output/original-flow-20261130/published-saved-list.png) ·
  [원문 담기](../output/original-flow-20261130/published-intake.png) ·
  [새 필사 쪽](../output/original-flow-20261130/published-new-writing.png)

## 2026-11-30 · 세계문학 10편 추가

- 세계문학은 17편이며 기본 서가의 대표작은 41편이다. 새 번역 9편은 판본을
  대조했고 열 출처 링크를 열어 확인했다. 〈어린 왕자〉는 공개 배포에서
  [프랑스 출판협회의 보호기간 설명](https://www.sne.fr/editeur-et-auteur/duree-des-droits-dauteurs/)을
  참고해, 새로 쓴 감상 글로 올리고 [공식 작품 소개](https://www.lepetitprince.com/en/the-book/)를
  출처에 표시했다.
- 새 글마다 목록과 읽기 화면이 같은 삽화를 사용한다. 저장한 원문의 본문과
  출처가 다를 때에는 해당 삽화와 상황 설명을 연결하지 않는다.
- Dart 포맷, Flutter 정적 분석과 전체 테스트 454개가 통과했다.
- [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/46410828203)를
  통과했고 공개 사이트에서 새 삽화 10개를 원본 파일의 SHA-256과 대조했다.
- Chrome 390×844에서 작품을 작가 이름으로 찾아 〈마지막 잎새〉의 번역과 출처를
  저장했다. 이전에 담아 둔 검증용 원문과 〈어린 왕자〉의 감상 글 표시도 확인했다.
  iOS·Android 실기기는 별도 확인 범위다.

## 2026-11-30 · 대표작 31편 서가

- 작품 둘러보기와 카페 서가는 한국 시 14편, 한국 소설 10편, 세계문학 7편을
  제공한다. 한국 시는 전문을 읽고, 소설은 선택된 장면 한 대목을 펼친다.
  웹 검색과 기존 필사 사본은 별도 경로를 사용한다.
- 한국 작품 24편의 고정 위키문헌 판본을 가져와 포맷과 문단 경계를 확인했다.
  새 그림 11장을 포함해 31편 모두 카드와 읽기 본문이 같은 그림 한 장에
  연결되고, 그림 파일의 SHA-256이 서로 다른지 확인했다.
- 목록 검색·갈래 선택, 한 대목만 저장, 판본 읽기와 저장 실패 후 재시도를
  위젯 검사에서 확인했다. [작품·판본·그림 목록](../output/representative-shelf-20261130/shelf.json)
- 배포 커밋에서 Dart 포맷 검사, Flutter 정적 분석과 전체 테스트 453개가 통과했다.
- [GitHub Pages 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/46402045845)를
  통과했다. 공개 사이트에서 새 삽화 11개의 SHA-256을 대조했다.
  Chrome 390×844에서 갈래 선택과 제목 검색을 확인했다. 〈동백꽃〉과 〈크리스마스 캐럴〉을
  열어 각각 대표 대목 한 개와 작품별 삽화, 하단 필사 버튼을 확인했다. 이미 담은 원문도 유지됐다.
- iOS·Android 실기기는 별도 확인 범위다.

## 2026-11-30 · 카페 문장과 고전·번역 발췌 삽화

- 앱이 제공하는 위키문헌 고정 판본 355편을 실제로 열어 목록에 나오는 전문과
  짧은 구절을 집계했다. 카페 문장·쇼츠·번역 발췌문을 더하면 원문 담기에서
  읽을 수 있는 원문은 1,019개다. 새 삽화 64장을 연결해 총 76개에 전용 그림이
  있다. 나머지 943개는 삽화 제작이 남았다.
- [원문별 연결 결과](../output/catalog-illustrations-20261130/coverage.json)와
  [최종 프롬프트·경로](../output/catalog-illustrations-20261130/illustration-prompts.json)를
  확인했다. 새 그림 64장의 픽셀 폭과 알파, 번들 파일의 중복 여부를 점검했다.
- 원문·삽화·실제 목록 본문 검사 12개가 통과했다. 카페 문장 30개와 번역 소설
  발췌 20개의 연결은 각각 한 장이며, 같은 작품의 서로 다른 발췌문에도 별개 그림을
  표시한다. 새 원문 찾기에서 ‘짧게 필사’를 끄면 긴 시가 목록에 뜨고, 원문 담기의
  소설과 긴 수필은 짧은 구절로 표시된다.
- Dart 포맷과 Flutter 정적 분석, 전체 Flutter 테스트 451개, 로컬 release 웹 빌드가
  통과했다. 390×844
  Chrome에서 카페 한 줄, 〈자화상〉, 〈푸른 카벙클〉의 낡은 모자 대목을 열었다.
  각각 해당 그림만 로드됐고, 다른 본문은 그림을 요청하지 않았다. 저장 본문과
  커서를 대조했고 이미지 64개의 SHA-256이 번들과 일치했다.
  [로컬 원문 화면](../output/catalog-illustrations-20261130/local-reading.png)
- [GitHub Pages 실행 46389718255](https://github.com/namsoon00/writing-human/actions/runs/46389718255)의
  전체 Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 게시본 390×844 Chrome에서도
  같은 세 원문과 비교 원문을 열었다. 새 그림 64장 모두 번들 해시와 일치했다.
  [게시본 원문 화면](../output/catalog-illustrations-20261130/published-reading.png)
- iOS·Android 실기기는 별도 확인 범위다.

## 2026-11-30 · 원문별 삽화

- 별 헤는 밤·청포도·귀천·달빛 아래 메밀밭·흰 토끼를 따라·오늘의 문장 한 편에
  전용 삽화 여섯 장을 연결했다. 저장 원문과 카페 읽기에서 본문과 출처에 해당하는
  그림 한 장을 쓴다. 짧게 필사할 때 장면이 빠졌거나 전용 그림이 없는 원문에는
  공용 그림을 표시하지 않는다.
- Dart 포맷과 Flutter 정적 분석이 통과했다. 삽화·원문 상황 Flutter 테스트 9개에서
  작품별 이미지 구분, 에셋 로딩, 미리보기 한 장, 원본 사진 버튼, 짧은 본문에 맞춘
  그림 제외, 현재 본문과 입력 보호를 확인했다.
- 위키문헌에서 앱이 고정한 판본 여섯 편을 받아 실제로 골라지는 본문과 삽화를
  대조했다. 〈메밀꽃 필 무렵〉의 ‘메밀 밭’과 꽃이 따로 적힌 대목도 확인했다.
  판본과 삽화 회귀 검사 15개가 통과했다.
- 로컬 웹 빌드가 통과했다. Chrome 390×844에서 합성 기록 세 개를 열어
  〈청포도〉와 〈메밀꽃 필 무렵〉에 해당 삽화가 한 장씩 표시되고, 전용 그림이 없는
  원문에서는 이미지 요청이 없으며 세 기록의 본문과 커서가 유지되는 것을 확인했다.
  [로컬 원문 화면](../output/passage-illustrations-20261130/local-original.png)
- [GitHub Pages 실행 46365071897](https://github.com/namsoon00/writing-human/actions/runs/46365071897)에서
  Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 게시본 Chrome 390×844에서도
  동일한 세 기록을 열어 각 원문의 삽화와 본문·커서를 확인했고, 웹에서 받은 이미지
  여섯 개의 SHA-256이 번들과 일치했다.
  [게시본 원문 화면](../output/passage-illustrations-20261130/published-original.png)
- [전용 삽화 여섯 장](../output/passage-illustrations-20261130/illustrations.png)
  iOS·Android 실기기는 별도 확인 범위다.

## 2026-11-30 · 보조 버튼 누름 영역

- 하단 한 줄 원문, 원문 읽기의 ‘느낀 점’, 카페 공간 안내 물건 행과 본문 선택
  메뉴에 최소 48 논리 픽셀의 누름 높이를 적용했다. 본문 선택 메뉴와 빈 종이의
  ‘필사할 글 가져오기’는 글씨를 14로 키웠다.
- 320×600 위젯 화면에서 키보드 인셋 325와 340을 사용해 누름 영역, 한 줄 본문을
  쓸 공간, 원문 열기와 한글 조합을 확인했다. 320×640에서 본문 선택 메뉴의 크기와
  복사를 확인했고, 원문 세 줄이 들어가는 화면에서 이어 쓸 줄의 중앙 배치도 검증했다.
- Dart 포맷, Flutter 정적 분석과 로컬 웹 빌드가 통과했다. 로컬 전체 Flutter 검사에서
  437개가 통과하고 카페 렌더링 1개가 시간 제한에 걸렸다. 같은 테스트는 단독 재실행에서
  통과했다.
- 로컬 Chrome 320×400에서 하단 원문의 접근성 영역은 244×48이었다. 아래쪽 가장자리를
  실제 터치 입력으로 눌러 원문이 열리고 합성 기록의 본문과 커서가 보존되는 것을 확인했다.
  iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.
- [GitHub Pages 실행 46283162382](https://github.com/namsoon00/writing-human/actions/runs/46283162382)의
  Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 게시본 Chrome 320×400에서도
  244×48 영역의 아래 가장자리를 눌러 원문을 열고 본문과 커서 보존을 대조했다.
  [게시본 한 줄 원문](../output/button-sizing-20261130/published-one-line-source.png)

## 2026-11-30 · 필사 중 장면과 정서를 읽기

- 원문에서 확인한 장면과 정서가 따로 읽히도록 쇼츠 다섯 편의 설명과 짧은 문장을
  다듬었다. 〈귀천〉은 사용자가 담은 원문에서 작품이 확인될 때 작별의 정서를 안내한다.
  [문화포털 천상병 작품 해설](https://www.culture.go.kr/portal/cltKnw/artCont/view.do?cdVal=H&knwldgClsfCd=H731&knwldgClsfSubCd=&knwldgSn=8594&menuNo=200022)
- Dart 포맷과 분리 작업본의 Flutter 정적 분석을 확인했다. 상황과 원문 줄의 회귀를
  재확인한 Flutter 테스트 4개와 상황 표시 Chrome 테스트 5개가 통과했다.
- Flutter 320×640 화면에서 키보드 영역을 352px로 설정해 짧은 상황과 원문이 입력줄
  아래에 함께 있는지 확인했다. 한국어 조합 문자·선택·조합 범위가 유지됐고, 글의
  맥락을 확인하기 어려울 때는 기존 원문 표시 줄수를 유지했다.
- 로컬 release 웹에서 합성 필사를 열고 Chrome 뷰포트를 390×844에서 320×392로
  줄였다. 긴 설명이 짧은 문장으로 바뀌면서 원문과 저장된 본문·커서가 유지됐다.
  [로컬 축소 화면](../output/compact-scenes-20261130/local-compact.png)
- [GitHub Pages 실행 46282965008](https://github.com/namsoon00/writing-human/actions/runs/46282965008)에서
  전체 Flutter 검사, Chrome 회귀 검사, 웹 빌드, 게시가 통과했다.
  공개 Chrome에서도 같은 320×392 조건에서 요약, 여러 줄의 원문과 기존 본문·커서를
  확인했다. [공개 축소 화면](../output/compact-scenes-20261130/public-compact.png)
- 실제 iOS와 Android 키보드의 화면 높이와 입력은 별도 확인 범위다.

## 2026-11-29 · 필사 원문에 글 속 상황 표시

- 쇼츠에서 직접 번역하고 삽화를 만든 고전 다섯 편을 작품 둘러보기에 연결했다.
  등록 원문과 사진 OCR의 글은 저장된 본문에서 확인할 수 있는 상황 단서를 표시한다.
- 분리된 릴리스 작업본에서 Dart 포맷과 Flutter 정적 분석을 확인했다.
  원문 상황, 등록·사진·입력, 원문 읽기 관련 Flutter 테스트 67개가 통과했다.
  출처 표시를 손본 뒤 원문·카페 재현을 포함한 Flutter 테스트 5개와
  Chrome의 새 상황 테스트 3개가 통과했다.
- 로컬 release 웹을 Chrome의 390×844 화면에서 합성 기록으로 열어, 쓰는 자리 아래에서
  상황·삽화·원문 순서와 저장한 본문 및 커서를 확인했다.
  [로컬 일반 노트 화면](../output/original-scenes-20261129/local-notebook.png)
- [GitHub Pages 실행 46271654171](https://github.com/namsoon00/writing-human/actions/runs/46271654171)의
  전체 Flutter 검사, Chrome 회귀 검사, 웹 빌드와 게시가 통과했다.
  공개 앱 JS의 버전 해시와 삽화 6개의 체크섬을 대조했다.
  공개 Chrome 390×844에서는 상황과 삽화가 하단 참조 원문 위에 표시됐고,
  같은 합성 기록의 본문과 커서가 유지됐다.
  [공개 웹 화면](../output/original-scenes-20261129/public-notebook.png) ·
  [파일 체크섬](../output/original-scenes-20261129/public-assets.json)
- 실제 iOS·Android 기기의 키보드와 화면은 별도 확인 범위다.

## 2026-11-29 · 하단 원문에서 둘째 줄 이어 쓰기

- 하단 원문에 세 줄 이상 들어가면 이어 쓸 대목을 두 번째 줄에서 보여 줬다.
  390×844 키보드 인셋 검수에서 앞뒤 맥락이 보이고, 미확정 입력으로는 원문 칸이
  이동하지 않으며 확정 입력에서만 다음 줄로 움직이는 것을 확인했다. 원문 처음과 끝은
  실제 스크롤 범위에 맞췄고 작은 화면에서 원문을 따로 드래그해도 본문과 커서는 보존됐다.
- Dart 포맷, Flutter 정적 분석, 원문·카페 쓰기 관련 테스트 67개, 로컬 Flutter 전체 테스트
  428개, 로컬 웹 빌드가 통과했다.
  로컬 Chrome 390×390에서 검수용 본문을 열어 하단 원문이 세 줄이고 ‘이어 쓸 줄’이
  가운데에 표시되는 것을 확인했다. iOS·Android 실기기는 검증 범위에 포함하지 않았다.
- [GitHub Pages 검사와 배포 46271654171](https://github.com/namsoon00/writing-human/actions/runs/46271654171)의
  전체 Flutter 회귀 검사, Chrome 검사와 웹 빌드가 통과했다. [게시본](https://namsoon00.github.io/writing-human/)의
  Chrome 390×390에서 하단의 가운데 원문 줄과 저장된 본문·커서를 대조했다.

## 2026-11-29 · 쓰기 화면 메뉴 이름 크기

- 일반 노트의 ‘책장’, ‘원문’, ‘쓰기 도구’를 16으로 표시했다. 버튼의 가용 폭과
  시스템 글씨 크기를 반영해 이름과 아이콘을 한 줄에 담을 수 있을 때 아이콘을 표시했다.
- Dart 포맷, Flutter 정적 분석, 로컬 Flutter 전체 테스트 428개와 웹 릴리스 빌드가
  통과했다. 320×640, 시스템 글씨 2배, 하단 키보드 인셋 280 조건에서 누름 영역의
  최소 크기와 간격, 편집기 유지를 확인했다. 390×844에서는 키보드 내리기·쓰기 도구가
  한글 조합 중인 본문을 보존하는지 확인했다.
- 로컬 Chrome에서 검수용 기록으로 390×844 일반화면과 320×640에서 본문을 눌렀을 때의
  하단 조작부를 각각 확인했다. 작은 화면에서는 ‘쓰기 도구’ 이름이 한 줄이고 조절
  아이콘을 생략했다. 키보드 아이콘으로 포커스를 닫은 뒤 기록 본문과 현재 쪽을 대조했다.
  iOS·Android 실기기는 검증 범위에 포함하지 않았다.
- [GitHub Pages 검사와 배포 46261750759](https://github.com/namsoon00/writing-human/actions/runs/46261750759)의
  전체 Flutter 테스트, Chrome 회귀 검사, 웹 빌드와 배포가 통과했다.
  [게시본](https://namsoon00.github.io/writing-human/)의 Chrome 390×844·320×640에서 메뉴 이름과
  버튼 위치를 확인했다. 320×640에서 본문을 누른 뒤 ‘쓰기 도구’ 한 줄과 별도의 키보드
  내리기 버튼이 보였고, 키보드 닫기 뒤에도 검수용 쪽과 본문을 보존했다.

## 2026-11-28 · 작품 둘러보기의 짧게 필사 기본값

- 변경 전 GitHub Pages의 Chrome 390×844에서 ‘짧게 필사’가 꺼져 있어
  430자 시 〈가갸날〉이 바로 검색되는 것을 재현했다. 로컬 웹 릴리스에서 같은 검색으로
  긴 작품이 숨겨지고, 검색어를 유지한 채 필터를 풀면 다시 나오는 것을 확인했다.
- Dart 포맷, Flutter 정적 분석, 원문 담기·찾기 테스트 62개가 통과했다. 소설은 새 기본값에서
  선택한 300자 이하 구절과 판본 출처를 저장했다. 전체 작품 모드의 원문 서식도 회귀 검사했다.
  iOS·Android 실기기는 검증 범위에 포함하지 않았다.
- [GitHub Actions 46152579470](https://github.com/namsoon00/writing-human/actions/runs/46152579470)의
  전체 Flutter 테스트, Chrome 회귀 검사, 웹 빌드와 Pages 배포가 통과했다.
  [게시본](https://namsoon00.github.io/writing-human/)의 Chrome 390×844에서도 필터의 첫 상태,
  긴 작품의 숨김, 필터 해제 후 검색 결과 복귀를 확인했다.

## 2026-11-28 · 첫 종이의 필사 예시

- 320×640 첫 화면의 예시 한 줄과 다음 문장, ‘이어서 필사하기’와 ‘빈 종이 쓰기’를
  확인했다. 예시를 보거나 바로 입력을 열어도 저장되지 않았다. 실제 입력부터 같은 편집기에서
  사용자가 쓴 본문과 안내 원문을 저장했다. 빈 종이로 시작한 글에는 안내 원문이 붙지 않았다.
- Dart 포맷과 Flutter 정적 분석, 첫 화면·원문·편집기·SQLite 재열기 관련 로컬 테스트 31개,
  웹 릴리스 빌드가 통과했다. 로컬 Chrome 320×640·390×844에서 새 브라우저 프로필로
  두 경로의 포커스와 실제 브라우저 저장값을 확인했다. 로컬 전체 테스트는 카페 테스트에서
  진행이 멈춰 종료했다. iOS·Android 실기기는 검증 범위에 포함하지 않았다.
- [GitHub Actions 46114304081](https://github.com/namsoon00/writing-human/actions/runs/46114304081)에서
  전체 Flutter 테스트, 웹 낭독·Chrome 회귀 검사, 웹 빌드와 Pages 배포가 통과했다.
  [게시본](https://namsoon00.github.io/writing-human/)에서도 390×844의 예시 필사와 320×640의
  빈 종이 쓰기를 각각 열어 첫 입력 전 빈 저장소와 첫 입력 후 본문 및 원문 값을 대조했다.

## 2026-11-28 · 필사 위치 고르기·짧게 필사·지난 필사

- 현재 쪽의 원문에서 반복되는 구절 중 뒤쪽 위치를 직접 골랐다. 저장 실패 후
  같은 위치를 재시도했고 본문과 커서를 보존하면서 원문 표시가 새 위치를 따랐다.
  라이브러리 저장 형식으로 인코딩·복원하고 같은 원문을 다시 열어 위치를 확인했다.
- 짧은 작품 필터와 갈래·검색 조건을 함께 적용했다. 작품에서 고른 소설 구절과 판본
  출처만 새 필사에 담았고, 뒤로 가면 같은 필터로 돌아왔다. 카페에서 날짜가 있는
  지난 필사를 읽은 뒤 기존 쪽을 열었다. 액자 저장 실패 후 재시도 검사도 통과했다.
- Dart 포맷과 정적 분석을 확인했다. [최종 GitHub Pages 검사와 배포](https://github.com/namsoon00/writing-human/actions/runs/46107889865)에서
  전체 Flutter 테스트 410개, Chrome 검사 132개와 웹 낭독 검사 6개를 통과했다. 로컬 및 배포본 Chrome 390×844에서
  검수용 기록으로 원문 위치를 저장하고, 카페에서 기존 쪽을 열고, 짧은 소설 구절을
  골라 새 필사 쪽을 열었다. iOS·Android 실기기 검증은 포함하지 않았다.

## 2026-11-24 · 본문 빈 곳에서 이어 쓰기와 현재 원문으로 복귀

- 본문 안의 마지막 글줄 아래를 반복 탭해도 키보드와 포커스를 유지하고 글 끝에 커서를 둔다.
  제목·본문 바깥·키보드 내리기는 명시적인 닫기로 유지하며 조합 중 탭은 editing value를 바꾸지 않는다.
- 필사 중 하단 원문 버튼은 연결된 원문을 바로 연다. 기존 필사가 있으면 ‘이어서 쓰기’를
  주 버튼으로, ‘새로 필사하기’를 보조 버튼으로 둔다. 같은 원문을 여러 번 썼다면 현재 쪽을 우선한다.
  사용자 선택에 따라 원문 하단 배치는 유지했다.
- 분리한 배포 작업본의 Dart 포맷 검사와 `flutter analyze --no-pub`가 통과했다.
  본문 빈 곳·iOS/Android 탭·조합 보호·현재 원문·같은 원문 여러 쪽·새 필사 보존·좁은 읽기 화면을
  회귀 검사했고, 현재 원문에서 목록으로 돌아가 다른 원문을 여는 검사도 통과했다.
  카페 물건 사용 기능 병합 전 분리 작업본(ca2fb59 기준 + 이번 수정)의 전체 테스트 300개가 통과했다.
  최종 통합본의 전체 테스트와 웹 빌드 통과를 GitHub Pages 게시 조건으로 사용한다.
- 실제 iOS 26.2 시뮬레이터에 해당 소스를 빌드·설치해 Flutter 개발 드라이버로 조작했다.
  실제 iOS 키보드가 열린 상태의 연속 빈 곳 탭에서 인셋 308·포커스·글 끝 커서를 확인했다.
  키보드 버튼으로 닫은 뒤 원문을 바로 열고, FilledButton ‘이어서 쓰기’와 TextButton ‘새로 필사하기’를
  확인했다. 이어서 쓰기는 같은 쪽·본문·커서 위치로 돌아왔다. 원문 목록으로 이동하는 경로도 확인했다.
- 전후 실제 SQLite를 읽기 전용으로 대조해 책 1권·글 5편·쪽 6개와 모든 본문·현재 쪽이 같았다.
  검수 문장은 자체 작성한 자료다. 개발 드라이버와 디버그 연결 정보는 제품 코드에 포함하지 않는다.
- 합성 composing 값을 주입한 뒤 탭해 선택 영역·composing·본문 보존을 확인했다.
  이는 실제 한국어 키보드 조합 입력 검증이 아니다. iPhone·Android 실기기와 Safari 검수는 포함하지 않았다.
  초기 iOS 빌드·설치는 저장 공간 부족으로 실패했으며, 생성된 검수 빌드 캐시만 정리한 뒤 재시도에 성공했다.
- 최종 통합본 `538d2adc6ef388d50ac834a9d14eeb39ea744143`은 Dart 포맷 187개 파일·정적 분석·
  전체 테스트 309개·Chrome 음성 검사 6개·카페 Chrome 검사 25개·웹 빌드를 통과했다.
  [GitHub Pages 배포 45316412246](https://github.com/namsoon00/writing-human/actions/runs/45316412246)이 성공했다.
  공개 [미리보기](https://namsoon00.github.io/writing-human/)의 HTML·bootstrap·실행 파일 응답 200과
  새 문구를 확인했고, `main.dart.js` SHA-256은 `593fd597986fabee791139d704fc0b7ea42a055b106b778b92197285c40ae479`다.
  실행 파일의 버전 질의값과 실제 해시가 같았다. 공개 브라우저 UI·Safari 조작 검수와 구분한다.
- 시뮬레이터 앱을 종료·재실행해 본문과 저장한 커서 위치가 복원되는 것도 확인했다.
  오전 9시 실제 사용 보고서의 시간은 유지하고, 검수 항목을 새 원문 진입·이어서 쓰기·빈 곳 입력 유지에 맞췄다.


## 2026-11-22 · 낮은 두 음의 글쓰기 리듬

- 선택한 13.05초 WAV를 ‘글씨 쓰는 소리’에 넣었다. 새 글자가 들어오면 음원 하나를 반복
  재생한다. 입력이 3초 멈추거나 포커스를 잃으면 음량을 낮추며, 줄어드는 동안 다시 쓰면
  같은 위치에서 음량을 회복한다.
- Dart 포맷과 Flutter 정적 분석을 확인했다. 카페 변경을 합친 분리 작업본에서 테스트 269개를
  통과했고, 로컬 release 웹 빌드에 이어 [GitHub Pages 배포 45022800078](https://github.com/namsoon00/writing-human/actions/runs/45022800078)이 성공했다.
  음향 변경 `46278ab67d624f2f4462dc9b7a1ebf2bc62be88a`을 포함한 공개 WAV가 사용자가 고른 파일과 일치했다.
- 로컬·공개 Chrome 390×844에서 연속 입력, 짧은 쉼, 음량이 줄어들 때 재개, 쓰기 영역에서
  벗어나기, 본문 저장과 연속 종이 넘김을 검사했다. iOS Safari 및 iOS·Android 앱 실기기
  청취는 별도 검증 범위다.

## 2026-11-22 · 원문 담기에서 책과 출처 바로 편집

- 원문을 담는 화면을 열면 본문 아래에 현재 책 선택과 선택 사항인 출처 입력이 보인다.
  320×640 위젯 테스트에서 별도 펼치기 없이 책을 바꾸고, 키보드가 열린 상태로
  출처를 입력해 저장했다. 선택한 책에 글과 출처가 담겼고 쓰던 쪽은 보존됐다.
  한글 조합 중 원문 본문과 커서 위치를 유지하는 기존 테스트도 통과했다.
- Dart 포맷, Flutter 정적 분석과 전체 테스트 269개, 웹 릴리스 빌드가 통과했다.
  로컬 Chrome 390×844·320×640과 [배포된 미리보기](https://github.com/namsoon00/writing-human/actions/runs/45022800078)의
  390×844에서 열자마자 두 항목이 보이고 다른 책에 본문과 출처가 저장되는 것을 확인했다.
  iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.

## 2026-11-22 · 노트에 돌아올 때 원문 위치 복원

- 원문에 같은 문장이 두 번 있는 기록을 불러왔다. 두 번째 대목에서 이어진 2쪽의
  저장된 커서가 본문 중간에 있을 때 밑글씨가 해당 커서 다음 대목을 표시했다.
  하단 ‘원문’에서 같은 원문을 열 위치도 일치했고, 기존 원문의 느낀 점을 고쳐 저장한 뒤
  돌아와도 본문과 커서가 보존됐다. 메모의 짧은 구절이 멀리 떨어진 원문과 겹칠 때
  밑글씨가 건너뛰지 않는 동작과 키보드 전환 중 한글 조합 보존을 테스트했다.
- Dart 포맷, Flutter 정적 분석과 전체 테스트 265개, 웹 릴리스 빌드가 통과했다.
  로컬 Chrome 390×844·320×640과 [배포된 미리보기](https://github.com/namsoon00/writing-human/actions/runs/45016893938)의
  390×844에서 다른 노트로 이동한 뒤 ‘이어서 쓰기’로 2쪽에 돌아오고 새로고침해도
  원문 표시가 복원됐다. iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.

## 2026-11-22 · 하단 원문에서 목록 열기

- 필사 안내가 연결된 쪽의 하단 ‘원문’으로 받은 글 두 편과 ‘원문 담기’가 있는
  목록을 먼저 열었다. 원문을 골라 읽고 쓰기로 돌아온 뒤 같은 버튼을 누르면
  목록이 다시 열렸다. ‘원문 담기’에서 등록 화면을 열어 기존 글·선택·연결과
  저장 횟수가 유지되는지 위젯 테스트로 확인했다.
  iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.
- Dart 포맷, Flutter 정적 분석, 테스트 263개와 웹 릴리스 빌드가 통과했다.
  로컬 Chrome 390×844·320×640과 [배포된 미리보기](https://github.com/namsoon00/writing-human/actions/runs/45014372835)의
  390×844에서 목록 열기, 다른 원문 읽기, 목록 다시 열기와 ‘원문 담기’ 진입을 확인했다.

## 2026-11-22 · 내장 원문을 고르면 바로 필사

- 내장 작품을 한 번 눌러 원문과 첫 필사 쪽을 한 번에 저장했다. 책에 묶인 글과
  책 없는 글에서 모두 이전 쪽을 보존하고 새 필사 쪽을 열었다.
- 네트워크 오류와 저장 오류에서 재시도했고, 로딩 중 연속 탭은 한 번만 처리했다.
  작성 중인 원문 초안의 교체를 취소하면 입력값이 남았다.
  iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.
- Dart 포맷과 Flutter 정적 분석을 확인했고 Flutter 테스트 262개가 통과했다.
  로컬 Chrome 390×844·320×640과 [배포된 미리보기](https://github.com/namsoon00/writing-human/actions/runs/45005073053)의
  390×844에서 〈주리야〉를 한 번 눌러 본문 47,683자와 판본 출처를 저장했다.
  이전 쪽의 글이 남고 새 첫 쪽에 첫 글자를 바로 입력해 저장되는 것을 확인했다.

## 2026-11-22 · 천천히 잦아드는 연필 소리

- 사용자가 고른 시안에서 앞뒤 무음을 걷어 낸 1.64초 음원을 같은 음량으로 번들했다.
  글씨 효과음은 1.88초 간격으로 재생하고, 입력이 멈추면 오래된 대기 요청을 버린다.
- Dart 포맷, Flutter 정적 분석과 전체 테스트 259개, release 웹 빌드가 통과했다.
  [GitHub Pages 배포 45004297371](https://github.com/namsoon00/writing-human/actions/runs/45004297371)의
  `50ca487ea0f7bad181b595523c1ec820511a7561`에서 게시했으며 공개 WAV의 SHA-256이 선택한 음원과 일치했다.
- 로컬·공개 Chrome 390×844에서 글자를 연속 입력해 연필 소리 두 번이 서로 겹치지 않고
  끝까지 재생되고 입력을 멈춘 뒤 추가 재생이 없는지 확인했다. 종이 넘김 소리와 본문 저장도
  확인했다. iOS Safari 및 iOS·Android 앱 실기기 청취는 별도 검증 범위다.

## 2026-11-22 · 긴 원문 담기

- 긴 원문을 붙여넣으면 편집기를 바로 펼치지 않고, 스크롤한 구간을 읽을 수 있다.
  약 3만 자의 위젯 검증에서 ‘글 고치기’로 전문을 열고 한글 조합과 커서를 유지했다.
  저장에 실패한 뒤 같은 초안으로 다시 저장해 수정한 본문 전체와 출처를 확인했다.
  iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.
- Dart 포맷, Flutter 정적 분석, 전체 테스트 258개와 릴리스 웹 빌드가 통과했다.
  로컬 Chrome 390×844에서 〈주리야〉 본문 47,683자와 위키문헌 판본 출처를
  등록 화면에서 스크롤하고, 편집기를 열었다 닫은 뒤 저장했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/45004093486) 뒤
  같은 작품과 화면 크기에서 스크롤·편집 전환·본문과 출처 저장을 다시 확인했다.
  헤드리스 브라우저의 프레임 간격은 실행마다 달라 속도 개선 폭을 확정하지 않았다.

## 2026-11-22 · 작품 목록의 갈래와 글자 수

- 위키문헌 355개 판본을 앱의 본문 추출기로 읽어 첫 구절과 글자 수를 구했다.
  작품 분류와 작가별 목록을 대조해 시 225편, 소설 85편, 수필 44편, 기타 1편으로 표시한다.
- 원문 위젯 검사에서 작가 검색과 갈래 필터를 함께 적용하고, 해당 작품을 미리 보고
  돌아왔을 때 검색어와 갈래를 유지하는지 확인했다. 해당 판본의 구절과 출처로 등록을 이어 갔다.
  iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.
- Dart 포맷, Flutter 정적 분석, 전체 테스트 257개와 웹 릴리스 빌드를 통과했다.
  로컬 Chrome 390×844와 320×640에서 전체 목록과 소설 필터, 작가 검색,
  미리보기에서 돌아오기와 원문 저장을 확인했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/45002373177) 뒤
  Chrome 390×844에서 같은 흐름을 다시 검사했다. 〈운수 좋은 날〉의 본문과 판본 출처를 저장했다.

## 2026-11-22 · 글씨와 종이 넘김 효과음 이어 재생

- 글씨와 넘김 소리를 미리 준비하고 빠른 입력 구간에서 가장 최근 요청을 이어 재생한다.
  종이를 넘긴 뒤에는 기존 저장 성공 조건에서만 소리를 낸다.
- 해당 소스의 Dart 포맷, Flutter 정적 분석, 전체 테스트 254개와 GitHub Pages용 release 빌드를
  통과했다. [배포 45000340244](https://github.com/namsoon00/writing-human/actions/runs/45000340244)의
  `1853aa3ba8ee755bd464616b6a4acff049a1bf88`에서 게시됐고 공개 실행 파일이 로컬 빌드와 일치했다.
- 로컬·공개 Chrome의 390×844 화면에서 예시 책으로 약 43ms 간격의 입력 9회와 연속 넘김 두 번을
  실행했다. 연필 소리 5회와 넘김 소리 2회가 시작됐다. 각 효과음에서 앞뒤 소리가 겹쳤고,
  모든 소스가 음원 끝에 도달했으며 강제 정지 호출은 없었다. 입력과 쪽 위치 저장도 확인했다.
  iOS Safari 및 iOS·Android 앱의 실기기 청취는 별도 검증 범위다.

## 2026-11-22 · 위키문헌 원문 355편

- 기존 35편에 시·소설·수필 320편을 추가했다. 저장한 위키문헌 API 검사 응답으로 추가 판본 320개를 앱의 추출기에 통과시켰다. 작가와 출처를 대조하고, 판본이 나란히 실린 작품의 본문과 산문의 문단을 확인했다.
- 원문 위젯 검사에서 띄어쓰기가 섞인 작가 이름으로 목록을 좁히고, 산문 두 문단과 판본 출처를 등록 초안으로 가져왔다. 시의 줄바꿈 보존과 명시 저장도 기존 검사로 확인했다. iOS·Android 실기기는 이번에 검증하지 않았다.
- Dart 포맷, Flutter 정적 분석, 전체 테스트 255개와 웹 릴리스 빌드가 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/45000457252) 뒤
  Chrome 390×844에서 위키문헌에 연결해 〈님의 침묵〉과 〈운수 좋은 날〉을 검색하고
  본문과 판본 출처를 저장했다. 로컬 Chrome 320×640에서도 산문 저장을 확인했다.

## 2026-11-22 · 원문 목록의 색인표와 사진 견본

- 책 이름 아래에서 담아 둔 원문을 검색하고 밑칠 필터를 쓴다. 원문 카드에 구절·출처·작은
  원본 사진을 두고 책별 원문 쪽지와 구분 표시를 사용한다. ‘새 원문 찾기’는 ‘원문 담기’와
  빈 원문 목록에서 바로 연다.
- 사진이 있는 원문을 390×844·900×700·320×640의 위젯에서 목록과 읽기로 오가며
  확인했다. 목록에서는 축소 디코딩을 요청하고 확대 화면에서는 원본 바이트를 사용했다.
  긴 목록의 스크롤, 읽기 전 검색어, 기존 본문과 필사 연결을 검증했다.
- Dart 포맷, Flutter 정적 분석과 전체 테스트 253개, release 웹 빌드가 통과했다.
  [GitHub Pages 배포 44995496819](https://github.com/namsoon00/writing-human/actions/runs/44995496819)의
  소스 `b6f5af6b27d73995a4e35922be0e9f403ceef5b7`에서 빌드와 게시가 성공했다. 공개 JS의 SHA-256이
  로컬 빌드와 일치했다. 공개 Chrome 390×844에서 합성 원문의 사진, 밑칠 필터, 출처 검색,
  원문 열기와 ‘원문 담기’ 경로를 확인했다. iOS·Android 실기기는 별도 검증 범위다.


## 2026-11-22 · 큰 모양 견본과 한 줄 색 선택

- 장식 편집에 같은 색의 큰 모양 견본과 현재 색 이름, 원형 색 견본 네 개를 배치했다.
  선택은 상단 책 미리보기와 책별 저장값에 바로 반영된다.
- 390×620·하단 안전 영역 16px에서 장식 여덟 개의 색 견본이 한 줄에 있고 각 터치 영역이
  48×48px 이상이며 마지막 조작부까지 보임을 확인했다. 320×500·글자 두 배에서는
  스크롤로 압화 위치까지 이동해 저장했다.
- Dart 포맷, Flutter 정적 분석, 전체 테스트 239개, GitHub Pages용 release 빌드를 통과했다.
  로컬 및 공개 웹 Chrome 390×620에서 합성 책의 책갈피와 압화 모양·색·위치를 바꿨고,
  책 미리보기, 기본값 복원, 새로고침 후 선택과 본문 유지를 확인했다.
- [GitHub Pages 배포 44992231898](https://github.com/namsoon00/writing-human/actions/runs/44992231898)의
  `ed20fa79adeb9d5961b12976bedbb294ff1d1d11`에서 빌드와 게시가 성공했다. 공개 JS의 SHA-256이 로컬 release 빌드와
  일치했다. iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.

## 2026-11-21 · 책장에서 바로 목차 열기

- Dart 포맷과 Flutter 정적 분석을 확인했다. 책 두 권을 번갈아 열어 목차를 보는 동안 저장된 위치가 유지되고, 뒤로 가면 책장으로 돌아가며, 이어 쓰기를 누르면 해당 책의 마지막 쪽이 열리는지 위젯 테스트로 확인했다.
- 전체 Flutter 테스트 213개와 릴리스 웹 빌드가 통과했다. [배포된 미리보기](https://github.com/namsoon00/writing-human/actions/runs/44839484946)의 Chrome 390×844 화면에서 빈 책의 목차와 ‘새 글’, 최근 책의 목차와 첫 쪽 번호를 확인했다. ‘이어서 쓰기 · 1쪽’을 눌러 저장된 본문으로 돌아가는 동작을 검증했다. iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.

## 2026-11-21 · 표지에서 목차 열기

- Dart 포맷과 Flutter 정적 분석을 확인했다. 책장에는 목차 버튼이 없고 선택한
  책의 앞표지에서 해당 목차를 여는 경로를 검사했다. 표지로 돌아와 쓰던 쪽을
  다시 열었을 때 SQLite에 저장한 본문과 선택 위치를 복원하는 테스트도 통과했다.
  전체 Flutter 테스트 213개를 통과했다. [배포된 미리보기](https://github.com/namsoon00/writing-human/actions/runs/44838142456)의
  390×844 화면에서 최근 책과 다른 책의 앞표지를 각각 열고 선택한 책의 목차를 확인했다.
  iOS·Android 실기기 화면은 이번에 확인하지 않았다.

## 2026-11-21 · 첫 원문, 사진 범위와 책장

- Dart 포맷, Flutter 정적 분석과 전체 Flutter 테스트 212개를 통과했다.
  빈 원문 목록의 안내와 담기 버튼이 붙어 있는지, 책 이름을 읽는 목차 버튼이
  해당 책을 여는지, 책별 내지와 기본 종이가 독립적으로 저장되는지 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/44835633238)
  이후 Chrome의 320×640 화면에서 첫 원문 담기, 사진에서 범위 선택, 재인식 후
  필사 동작 표시까지 확인했다. 390×844에서는 책장의 목차로 책을 열고 내지를
  크림지로 바꿨다. 기본 종이를 회백지로 바꾼 뒤에도 해당 책의 크림지 선택이
  유지됨을 웹 저장값으로 확인했다.
- 320×640·글자 배율 2배의 별도 위젯 검증에서 책 꾸미기를 스크롤해 내지를
  고르고, 빈 원문의 담기 버튼과 사진 범위 화면의 안내·전체 선택을 확인했다.
- Android 디버그 APK와 iOS 시뮬레이터 빌드를 완료했다. iPhone 17 시뮬레이터의
  앱 시작 화면에서 배경 RGB (247, 242, 232)를 측정하고 실제 첫 종이를 확인했다.
  처음 자동 탭에서는 원문 목록 전환을 확인하지 못했다. 다시 실행해 버튼 영역을
  한 번 탭하여 빈 목록과 원문 담기 화면을 열고 설정에서 미색지를 선택했다.
  iOS·Android 실기기와 스토어 배포본은 이번 검증 범위에 포함하지 않았다.

## 2026-11-21 · 원문 읽기 화면 정리

- Dart 포맷, Flutter 정적 분석과 분리 작업본의 Flutter 테스트 209개를
  통과했다. 320×640, 390×844, 900×700에서 읽을 글이 먼저 보이고 원본
  사진을 펼쳤다가 돌아올 수 있는지 확인했다. 새 원문 담기 메뉴와 ‘필사하기’,
  ‘필사한 쪽 열기’가 각 동작으로 이어지는지 확인했다.
- 사진만 담긴 원문의 읽기와 글자 추출, 느낀 점과 저장 실패 보호도 검사했다.
  iOS·Android 실기기 화면은 미검증이다.

## 2026-11-21 · 오타 표시 없이 필사 위치 이어가기

- Dart 포맷, Flutter 정적 분석과 분리 작업본의 Flutter 테스트 209개를
  통과했다. 띄어쓰기를 생략하는 입력, 반복되는 원문, 다른 문장을 쓰다가
  뒤쪽 구절을 이어 쓰는 입력, 한글 조합과 본문 저장을 확인했다.
- Chrome 모바일 에뮬레이션에서 필사 도중에 메모를 덧붙여도 하단 원문이
  멈춰 있고, 원문 구절을 다시 쓰면 표시 위치가 이동하며 본문이 저장되는
  것을 확인했다. 키보드 위 원문과 별개로 오타 안내가 뜨지 않았다.
  iOS·Android 실기기 입력은 미검증이다.

## 2026-11-21 · 한 쪽에 원문 하나와 사진·글 함께 읽기

- 새 필사는 한 쪽에 원문 하나를 연결한다. 다른 원문이 연결된 쪽은 비어 있어도
  새 쪽을 열며, 글이 있는 자유 필기도 보존하고 새 쪽에서 시작한다. 같은 사본을
  다시 고르면 쪽·커서·입력·이어 쓰기 위치를 유지한다. 컨트롤러는 두 번째 원문으로
  기존 연결을 덮어쓰지 않는다. ‘필사하기’로 동작 이름을 통일했다.
- 새 쪽에는 원문 번호·개수와 여러 원문을 추가하는 조작을 표시하지 않는다.
  예전 다중 원문 쪽은 본문과 모든 사본을 보존하며 ‘필사 원문 → 이전 원문 기록’에서
  각 사본을 다시 읽을 수 있다. 기존 데이터를 자동으로 삭제하거나 분할하지 않는다.
- 원문 읽기와 쪽의 원문에서 사진과 글을 함께 표시한다. 휴대폰은 사진 위·글 아래,
  넓은 화면은 나란히 배치하며 사진의 비율과 지정 영역을 유지한다. 사진은 확대할 수 있다.
  필사 하단은 공간이 있을 때 작은 사진과 글을 함께 보여 주고, 작은 키보드 화면에서는
  온전한 글줄을 우선한다. 조합 중 사진 확대는 실행하지 않는다.
- 배포용 분리 작업본에서 `dart format`과 `flutter analyze --no-pub` 통과. `flutter test --no-pub` 전체
  208개 통과. 원문별 새 쪽·같은 원문 재선택·기존 본문 보존·추가 연결 거절·
  예전 사본 읽기와 사진/본문 배치를 검사했다. 실제 호스트 SQLite 파일 마이그레이션·
  재열기, 백업·동기화와 한글 composing·선택·스크롤 보존 회귀도 포함한다.
- `flutter test --no-pub tool/capture_single_source_test.dart` 통과. 번들 글꼴과
  직접 만든 검수 사진·문장으로 390×844, 900×700, 320×700의 글자 두 배,
  키보드 영역을 모의 적용한 필사 화면을 렌더했다. 이는 실기기 키보드 화면이 아니다.
- 로컬 release 웹의 Chrome에서 실제 버튼·입력과 합성 사진으로 휴대폰·넓은 화면의
  사진/글 읽기를 확인했다. 다른 원문을 선택하면 새 쪽이 열리고, 비어 있어도 이미
  원문이 있는 쪽은 유지됐으며, 같은 원문 재선택은 쪽을 늘리지 않았다. 기존 본문과
  각 쪽의 원문 사본이 보존됐고 런타임 예외가 없었다. 임시 프로필만 사용했다.
- [GitHub Pages 배포 44827822875](https://github.com/namsoon00/writing-human/actions/runs/44827822875)의
  `292932e`에서 포맷·정적 분석·전체 테스트·release 웹 빌드와 배포가 모두 통과했다.
  공개 주소를 새 Chrome 프로필에서 열어 390×844·900×700의 사진/글 읽기,
  다른 원문의 새 쪽, 원문이 있는 빈 쪽 보존, 같은 원문 재선택과 기존 본문 보존을
  다시 확인했다. 런타임 예외는 없었다. 직접 만든 검수 사진만 사용했고
  `output/single-source-20261121/*-browser.png`를 최종 배포 캡처로 교체했다.
- iOS/Android 실기기의 카메라·키보드·사진 확대 검수는 별도 범위다.

## 2026-11-21 · 필사의 문장부호와 줄바꿈 비교 완화

- Dart 포맷, Flutter 정적 분석과 Flutter 테스트 202개를 통과했다.
  문장부호·이모지·줄바꿈을 넣거나 생략해도 점선 없이 원문을 따라가며,
  다른 한자와 빠진 띄어쓰기는 원래 UTF-16 위치에서 표시하는지 검사했다.
- 위젯 검사에서 조합 중인 본문과 저장된 입력, 하단 원문의 전체 표기와
  다음 구절 위치를 대조했다. iOS·Android 실기기 입력은 미검증이다.

## 2026-11-21 · 필사 줄바꿈 뒤 원문 유지

- Flutter 포맷과 정적 분석, 분리 작업본의 Flutter 테스트 201개를 통과했다.
  기존 개행 앞에서 두 번 Enter를 입력해 같은 원문, 입력 위치와 다음 구간의
  기존 글이 저장되는지 확인했다. 추가한 줄바꿈은 원문의 다음 문자를 소비하지
  않으며 원문에 포함된 줄바꿈은 이어 읽기를 진행한다.
- 수정 전 공개 웹을 Chrome 모바일로 에뮬레이션해 기존 개행 앞의 Enter로
  하단 원문이 사라지는 것을 재현했다. iOS·Android 실기기 입력은 미검증이다.

## 2026-11-21 · 첫 종이와 사진 구절 필사

- 첫 종이에 안내가 보이고 해당 위치를 누르면 바로 편집되는지 위젯에서 확인했다.
  한글 조합·선택 영역은 유지됐고 안내는 본문에 저장되지 않았다. 새 글에는 안내가 다시 나타나지 않았다.
- 사진에서 선택한 구절로 필사할 때 원본 사진과 선택한 글이 연결됐고, 기존 본문이 있으면 같은 글의 새 쪽이 열렸다.
  원문만 담기와 사진만 담기, SQLite 파일을 닫고 다시 열어 기록을 읽는 경로도 검사했다.
- 포맷 검사와 정적 분석을 통과했다. Flutter 전체 테스트 199건과 첫 줄 터치 회귀 테스트를 실행했다.
  로컬 미리보기의 모바일 크기 Chrome에서 합성 사진으로 필사 시작과 원문만 보관을 각각 확인했다.
- Android 디버그 APK와 iOS 시뮬레이터용 앱을 빌드했다.
- [GitHub Pages 배포 44824318714](https://github.com/namsoon00/writing-human/actions/runs/44824318714)가 완료됐다.
  배포된 주소에서 390×844 크기의 Chrome으로 사진 속 ‘책을’을 선택해 새 쪽에 연결했고 기존 본문이 남는 것을 확인했다.
  320×640에서는 ‘원문만 담기’가 필사 연결을 만들지 않았다. 두 경우 모두 브라우저에 저장된 원본 바이트가 시험 사진과 일치했다.
- 실제 첫 사용자 관찰은 참여자의 첫 터치와 발화가 도착하면 별도로 기록한다.
  iOS·Android 실기기 촬영과 실제 한글 키보드 입력은 이번 자동 검사 범위에 포함되지 않았다.

## 2026-11-21 · 읽고 고른 뒤 담는 원문 동선

- 첫 원문 진입에서도 목록과 ‘새 원문 찾기’·‘원문 담기’를 먼저 보여 준다.
  추천 시·시 목록·웹 검색의 제목은 같은 전문 미리보기를 연다. ‘전체 선택’과
  ‘이 구절 선택’은 등록 초안으로 가져오며, 저장은 마지막 ‘담기’에서만 한다.
- ‘담기’는 저장한 원문 읽기로, ‘담고 필사하기’는 필사 쪽으로 이어진다.
  글이 있는 쪽은 보존하고 같은 기록 끝의 새 쪽에서 시작한다. 담을 책을 바꾼
  경우에도 해당 원문을 펼치며 쓰던 쪽은 바꾸지 않는다. 사진·공유 경로도 같은
  완료 동작을 사용하고, 공유 전달 ID와 저장 뒤 확인 처리를 유지한다.
- 원문 등록은 실제 저장 콜백 성공 뒤에만 화면을 닫는다. 저장 실패 시 초안을
  고쳐 다시 담을 수 있고 중복 원문을 만들지 않는다. 입력·사진 인식 결과를
  수정한 상태에서 닫기와 뒤로 가기를 누르면 버릴지 확인한다.
- `dart format --output=none --set-exit-if-changed lib test tool/capture_preview_test.dart tool/capture_source_flow_test.dart`,
  `flutter analyze --no-pub` 통과. `flutter test --no-pub` 전체 198개 통과.
  첫 진입·전문 읽기·선택 전 미저장·두 완료 동작·다른 책에 담기·초안 닫기와
  저장 실패 재시도를 검사했다. 한글 composing·선택·스크롤 보존과 사진 인식,
  외부 공유 중복 방지 회귀, 실제 호스트 SQLite 파일 저장·재열기도 포함한다.
  메모리 저장 실패 테스트를 실제 디스크 장애 재현으로 간주하지 않는다.
- `tool/capture_source_flow_test.dart`로 합성 예문과 번들 글꼴을 렌더했다.
  390×844의 목록·검색·읽기·선택·저장과 320×700의 글자 두 배·닫기 확인을
  확인했다. 이 캡처는 실기기 화면이나 실제 작품 본문 검수가 아니다.
- 로컬 release 웹을 macOS Chrome의 390×844 화면에서 실제 버튼과 입력으로
  확인했다. 새 원문 찾기 취소 후 목록 복귀, 담기 후 원문 읽기, 담고 필사하기 후
  새 쪽 열기와 기존 본문 보존, 닫기 취소 후 초안 보존을 검사했고 런타임 예외가 없었다.
  임시 브라우저 프로필과 직접 만든 예문만 사용했다.
- 최종 통합본의 원문 동선·사진·공유 테스트 50개를 다시 통과했다.
  [GitHub Pages 배포 44823248194](https://github.com/namsoon00/writing-human/actions/runs/44823248194)의
  `a9e6210`에서 포맷·정적 분석·전체 Flutter 테스트·release 웹 빌드와 배포가 모두 통과했다.
  배포 뒤 공개 웹을 새 Chrome 프로필의 390×844 화면에서 열어 새 원문 찾기와 취소,
  담기 후 읽기, 담고 필사하기 후 새 쪽과 기존 본문 보존, 닫기 취소 후 초안을 다시 확인했다.
  런타임 예외가 없었고 `output/source-flow-20261121/*-browser.png`에 배포 화면을 복사했다.
- iOS/Android 실기기 키보드·카메라·공유 확장 검수는 별도 범위로 남겨 둔다.

## 2026-11-21 · 작은 키보드 화면에서 필사 줄 잘림 수정

- Dart 포맷과 Flutter 정적 분석을 확인했고 배포 전 분리 작업본에서
  Flutter 테스트 193개를 통과했다. 320×640 키보드 레이아웃에서 본문
  한 줄 이상과 온전한 하단 원문 줄, 원문 스크롤과 입력 진행이 맞는지 확인했다.
  320×600에서 키보드 영역 340px을 뺀 조건에서도 본문과 원문 한 줄이 보였다.
- Chrome의 390×650 모바일 화면에 키보드 영역 290px을 모의 적용했다.
  수정 전에는 본문 첫 줄과 원문 마지막 줄이 잘렸고 수정 후에는 본문 한 줄과
  하단 원문 두 줄이 온전히 보였다. 출처 줄에는 작품·저자·자료원만 표시됐다.
  iOS·Android 실기기와 인앱 브라우저는 미검증이다.

## 2026-11-21 · 키보드 전환 중 필사와 종이 위치 보존

- Dart 포맷, Flutter 정적 분석, Flutter 테스트 193개와 터치 연결 테스트
  8개를 통과했다. 390×844 위젯 검사에서 키보드를 반복해서 열고, 포커스를
  유지하는 전환과 앱 버튼으로 내리는 전환을 각각 확인했다. 본문·커서·
  스크롤과 저장값이 유지됐고 긴 밑글씨 끝에서 다시 편집기로 돌아올 수 있었다.
- Chrome 모바일 에뮬레이션에서 키보드 영역을 290px로 모의 적용해 두 전환,
  본문 재연결, Backspace 전체 삭제를 확인했다. 비어 있는 웹 입력 요소의
  선택 이벤트를 주입했을 때 수정 전에는 합성 기록이 지워졌고 수정 후에는
  브라우저 저장소에 남았다. iOS·Android 실기기의 키보드는 미검증이다.

## 2026-11-21 · 종이와 잉크의 공통 룩앤필

제품의 ‘브랜드 컨셉과 룩앤필’에 제목·본문·도구·선택 상태·책과 원문의 기준을
정의했다. 공통 패널 표제와 잉크 표식, 가는 인쇄선, 문구 모양의 도구 선택,
인쇄 견본 형태의 글꼴 선택, 실제 종이와 잉크를 쓰는 본문 견본을 적용했다.

- 작업 공간에서 `dart format --output=none --set-exit-if-changed lib test tool/capture_preview_test.dart`를
  실행했다. `flutter analyze --no-pub lib test tool` 문제 없음,
  `flutter test --no-pub` 전체 192개 통과. 원문 등록·선택, 한글 composing,
  책별 설정, 실제 호스트 SQLite 파일 재열기와 쪽 이동 회귀를 포함한다.
- 배포용 분리 작업본의 전체 정적 분석도 통과했다. 작업 공간 전체를 대상으로
  분석한 실행에서는 과거 `artifacts/` 안의 두 캡처 스크립트에 기존 미사용 경고
  6개가 있어, 실제 소스·테스트·도구 디렉터리를 지정해 다시 검사했다.
- `flutter test --no-pub tool/capture_preview_test.dart` 통과. 실제 번들 글꼴과
  합성 검수 기록으로 도구·필사·책장·목차·원문을 렌더했다. 320×700에서
  시스템 글자 두 배로 확대했을 때 도구가 세로로 이어지고 오버플로가 없는 것을
  확인했다. `output/brand-20261121/`에 검토한 화면을 복사했다.
- 로컬 release 웹 빌드를 macOS Chrome 158에서 열었다. 390×844에서 실제 접근성
  버튼으로 도구·책장·원문을 열고 저장된 예문이 유지되는 것을 확인했다.
  도구 세 개의 접근성 이름과 런타임 예외가 없음을 검사했다. 임시 브라우저 프로필의
  합성 예문을 사용했으며 `output/brand-20261121/*-browser.png`는 이 브라우저 캡처다.
- [GitHub Pages 배포 44818873815](https://github.com/namsoon00/writing-human/actions/runs/44818873815)의
  `e699e39`에서 포맷·정적 분석·전체 테스트·release 웹 빌드와 배포가 모두 통과했다.
  배포 뒤 공개 웹을 새 Chrome 프로필의 390×844 화면에서 다시 열어 쓰기·도구·책장·원문을
  확인했다. 실제 버튼으로 이동한 뒤 본문 예문이 그대로였고 런타임 예외가 없었다.
  브라우저 캡처를 최종 배포 화면으로 교체했다.
- Flutter 렌더는 실기기 화면이 아니다. iOS/Android 실기기 입력·가독성 검수는
  별도 범위로 남겨 둔다.

## 2026-11-21 · 키보드 상태에 맞춰 필사 원문 배치

- Dart 포맷과 Flutter 정적 분석을 통과했고 전체 Flutter 테스트 183개를 통과했다.
  390×844에서 키보드를 열면 원문이 하단에 표시되고 320×350에서 키보드가
  닫혀 있으면 종이에 밑글씨가 보였다. 320×640에서 키보드를 닫을 때
  한글 조합과 선택이 유지됐고, 긴 하단 원문은 본문과 별도로 스크롤할 수 있었다.
- iOS·Android 실기기에서 화면과 키보드 동작은 미검증이다.

## 2026-11-21 · 시를 골라 바로 필사

- Dart 포맷과 Flutter 정적 분석을 확인했고 통합 작업본의 Flutter 테스트
  183개를 통과했다. 추천 시와 ‘시 더 보기’에서 작품을 한 번 눌러 전체와
  판본 출처를 저장하고 필사면을 여는 흐름을 검사했다. 쓰던 쪽에 글이
  있으면 그 쪽을 보존하고 같은 기록에 새 쪽을 열었다.
- 작품 요청이 실패한 경우 다시 선택할 수 있음을 확인했다. 별도 위젯
  검증에서 책 상세로부터 필사면까지 돌아가는 흐름과 초안 교체를 취소할 때
  입력을 보존하는 동작을 확인했다. iOS·Android 실기기 흐름은 미검증이다.
- [GitHub Pages 배포 44816066971](https://github.com/namsoon00/writing-human/actions/runs/44816066971)
  뒤 macOS Chrome의 390×700 추천 시와 320×565 전체 목록에서 실제 판본
  전체 저장과 빈 필사면으로의 이동을 확인했다.

## 2026-11-21 · 추천 시와 원문 목록의 쪽지

- Dart 포맷, Flutter 정적 분석, 전체 Flutter 테스트 182개를 통과했다.
  같은 책에서 연 원문 목록과 추천 시의 쪽지 설정·종이 색·서체·구분
  표시를 대조했다. ‘시 더 보기’에서도 같은 행을 사용하고, 작품을
  눌러 미리보기와 옮겨 쓰기로 이어지는지 확인했다.
  iOS·Android 실기기 화면은 미검증이다.
- macOS Chrome의 390×720 화면에서 같은 책의 접힌 모서리 쪽지와 짧은 구분선을
  대조했다. 추천 시를 열어 위키문헌 본문을 확인하고 같은 쪽에서 필사를 시작했다.
- [GitHub Pages 배포 44814564766](https://github.com/namsoon00/writing-human/actions/runs/44814564766)
  후 공개 주소에서 추천 시의 쪽지와 필사 시작을 확인했다. 320×565 화면에서는
  ‘시 더 보기’에서 고른 구절을 저장하고 필사까지 이어 갔다.

## 2026-11-21 · 원문 담기에서 시 고르기

- Dart 포맷, Flutter 정적 분석, 전체 Flutter 테스트 182개를 통과했다.
  작품을 고르기 전에는 본문을 요청하거나 저장하지 않았다. 빈 쪽과 기존 글이
  있는 쪽에서 고른 연과 판본 출처를 저장한 뒤 원문을 펼치는 경로를 확인했다.
- 모바일 크기(390×700)의 macOS Chrome으로 위키문헌의 실제 판본을 열었다.
  원문 담기에서 한 연을 골라 출처와 함께 저장하고, 같은 빈 쪽에서 필사를
  시작했다. iOS·Android 실기기와 오프라인 본문 확인은 미검증이다.
- [GitHub Pages 배포 44812465823](https://github.com/namsoon00/writing-human/actions/runs/44812465823)
  뒤 공개 주소에서 추천 작품과 ‘시 더 보기’ 두 경로를 확인했다. 전체 목록은
  320×565 화면에서 열어 한 연을 담고 필사까지 이어 갔다.

## 2026-11-20 · 필사 원문 한 곳에 표시

- Dart 포맷, Flutter 정적 분석, 전체 Flutter 테스트 180개를 통과했다.
  넓은 종이의 밑글씨와 320×640 키보드 레이아웃의 하단 원문이 동시에
  표시되지 않는지 검사했다. 화면 높이 변경 전후의 한글 조합과 선택을
  대조했고, 기존 글에 참고용으로 연 원문은 하단에서 읽을 수 있음을 확인했다.
  iOS·Android 실기기의 키보드 동작은 미검증이다.
- macOS Chrome에서 화면을 390×844에서 320×335로 줄인 뒤 다시 넓혀
  원문 표시가 한 곳씩 전환되는지 확인했다. 긴 밑글씨를 스크롤한 뒤
  본문과 커서가 유지됐고 하단 ‘원문’으로 전체 원문을 열었다.
- [GitHub Pages 배포 44706529194](https://github.com/namsoon00/writing-human/actions/runs/44706529194)
  후 공개 주소에서 같은 전환과 스크롤, 커서 보존을 확인했다.

## 2026-11-20 · 원문 사진의 추출 버튼과 인식 비교

- Dart 포맷, Flutter 정적 분석, 원문 흐름 위젯 테스트를 확인했다.
  320×640에서 사진과 아래의 추출 버튼이 겹치지 않고, 쪽지 조작이 다음 줄에
  배치되는지 검사했다. 추출 화면에서 글자 영역 선택 버튼은 사진 위에 표시한다.
  전체 Flutter 테스트 179개를 통과했다. 모바일 크기의 Chrome에서 세로 사진을
  열어 쪽지와 필사한 쪽 도구가 추출과 별도 행으로 보이는 것도 확인했다.
- 첨부 화면에 보이는 작은 사진에서 본문 영역을 잘라 기준 81자와
  비교했다. 공백을 제외한 추가·누락·대치의 합은 웹 Tesseract.js에서
  5건, iOS 앱과 동일한 인식 설정으로 실행한 macOS Apple Vision에서 0건이었다.
  전체 사진을 웹에서 읽을 때는 상단 메뉴도 잡혔다. 이 비교는 첨부 화면 속
  한 사례이며 iOS·Android 실기기의 결과는 측정하지 않았다.
- [GitHub Pages 배포 44699567611](https://github.com/namsoon00/writing-human/actions/runs/44699567611)
  뒤 공개 주소의 390×650 화면에서 세로 사진과 버튼 배치를 확인했다.

## 2026-11-20 · 사진 보관과 글자 추출

- Dart 포맷과 Flutter 정적 분석을 확인했다. 전체 Flutter 테스트 179개와
  웹 OCR 브리지 테스트 4개를 통과했다. 촬영·사진 선택 뒤 요청할 때만 인식,
  영역 추출, 원문 저장 실패 후 재시도, 사진 보관과 글자만 표시되는 필사 가이드를 검사했다.
- macOS Chrome의 320×640 뷰포트에서 합성한 한글 사진 한 장을 보관한 뒤
  같은 원문에서 추출했다. 불필요한 문단을 뺀 뒤 두 문장을 저장하고, 기존 필사
  본문을 유지한 채 원문 글을 펼쳤다. 모바일로 설정한 Chrome에서는 카메라
  파일 입력의 후면 촬영 요청을 확인했다. iOS·Android 실기기 촬영은 미검증이다.
- iOS 시뮬레이터용 앱과 Android 디버그 APK를 빌드했다.
- [GitHub Pages 배포 44696166214](https://github.com/namsoon00/writing-human/actions/runs/44696166214)
  뒤 같은 320×640 화면에서 사진 보관, 추출, 불필요한 문단 빼기, 필사 시작을
  확인했다. 새로고침 뒤 원본 사진의 바이트와 저장한 원문을 다시 확인했다.

## 2026-11-20 · 사진을 보며 필사하기

- Flutter 위젯 테스트에서 320×600 화면에 340px의 키보드 영역을 적용한 뒤,
  하단에 표시한 원문 사진을 스크롤해도 입력 포커스와 키보드가 유지되는지
  확인했다. 한글 조합 중 입력값 보존과 조합 완료 후 저장을 확인했다.
- 로컬 macOS Chrome의 모바일 뷰포트를 390×844에서 320×340으로 줄인 뒤
  원문 사진을 보면서 한글 필사 본문을 입력하고 브라우저 저장소에 반영된
  것을 확인했다. 실제 iOS·Android 키보드와 인앱 브라우저는 미검증이다.

## 2026-11-20 · 원문 담기 화면 간소화

- Dart 포맷과 Flutter 정적 분석을 확인했고 전체 Flutter 테스트 173개를
  통과했다. 사진 바로 담기, 책·출처 펼치기, 더 보기에서 검색, 담은 뒤 같은
  쪽에서 필사하기와 320×640 화면에서 한글 조합 입력을 확인했다.
- Chrome 390×844에서 기본 화면을 확인하고, 사진 선택을 한 번 눌러 파일
  선택창을 연 뒤 현재 책에 사진만 담는 동작을 검증했다. 사진을 담은 뒤
  ‘이 구절 필사하기’가 나타났다. 실제 iPhone 인앱 브라우저는 미검증이다.
- [GitHub Pages 배포 44658057822](https://github.com/namsoon00/writing-human/actions/runs/44658057822)
  이후 공개 주소에서 같은 사진 담기 흐름을 확인했다.

## 2026-11-20 · 그림자와 기울기를 보정해 다시 읽기

- 국립중앙도서관의 『국어. 2-2』 스캔 PDF 8·11·13·15쪽에서 고른 구절
  네 개를 대조했다. 사진의 글자에는 손대지 않고, 그림자와 기울기를
  별도로 더한 이미지도 만들었다. 공백을 빼고 확인한 기준 글자는 각
  조건에서 309개였다. 브라우저 Tesseract 한국어 모델의 페이지 인식
  설정으로 비교했다. [시험에 쓴 교과서 스캔](https://commons.wikimedia.org/wiki/File:CNTS-00124387638_1_%EA%B5%AD%EC%96%B4._2-2.pdf)
- 삽입·누락·대치 합계는 그림자만 있는 경우 211에서 72, 기울기만 있는
  경우 218에서 74, 두 조건이 겹친 경우 245에서 86으로 줄었다.
  스캔 그대로의 구절은 45에서 90으로 늘었다. 보정은 사용자가 요청할
  때 적용하고 첫 인식 결과와 선택으로 돌아갈 수 있게 했다.
- Dart 포맷과 정적 분석을 확인했고 Flutter 테스트 169개를 통과했다.
  기울어진 줄을 원본으로 투영하는 좌표, 보정 취소, 좁은 화면의 OCR
  진행 표시를 검사했다. 로컬 Chrome에서도 사진 업로드, 보정, 첫 결과
  복원을 확인했다. [GitHub Pages 배포 44655534297](https://github.com/namsoon00/writing-human/actions/runs/44655534297)
  이후 공개 주소에서도 같은 흐름을 확인했다.
- 실제 휴대폰의 카메라 촬영과 책등의 곡률 보정, 심한 반사광에서의
  정확도는 측정하지 않았다.

## 2026-11-20 · 작은 글씨의 선택 영역 다시 읽기

- Dart 포맷과 Flutter 정적 분석을 확인했고 Flutter 테스트 161개와
  웹 OCR 브리지 테스트 4개를 통과했다. 4,000px 원본의 같은 영역에서
  인식할 픽셀이 1,200×240에서 1,800×360으로 늘고 전체 미리보기 크기는
  그대로인지 검사했다.
- macOS Chrome에서 같은 Tesseract 한국어 모델과 문단 분할 모드로 합성
  샘플을 비교했다. 4,000px 이미지에 작은 인쇄체를 넣은 12장에서는
  공백을 뺀 기준 글자 964개에 대한 편집 거리 합계가 289에서 51로 줄었다.
  보통 크기 글씨 샘플 12장은 양쪽 모두 9였다. 실물 책과 실기기의 정확도는
  측정하지 않았다.
- 별도의 12장 합성 샘플에서 한국어 단독 tessdata_fast와 tessdata_best를
  비교하면 오류 합계가 125 대 130이고 인식 시간 중앙값이 399ms 대 674ms였다.
  영어를 함께 읽는 후보는 혼용 샘플의 오류를 줄였지만 한국어 전용 샘플과
  응답 시간에 영향이 있어 기본 모델은 유지했다.
- [GitHub Pages 배포 44649712856](https://github.com/namsoon00/writing-human/actions/runs/44649712856) 후
  공개 주소의 새 번들에서 사진 업로드, 문단 선택, 선택 영역 다시 읽기를 확인했다.

## 2026-11-20 · 사진과 공유로 원문 담기

- 게시 작업본에서 Dart 포맷과 Flutter 정적 분석을 확인했고 Flutter 테스트
  159개를 통과했다. 공유 이미지와 링크의 구분, 기존 쪽으로 돌아오기,
  원문 삭제 후 당시 출처 보존과 SQLite 마이그레이션·재열기를 확인했다.
- 동기화 서버 계약 테스트 12개를 통과했다. Swift 공유 보관함 시험에서
  사진 파일을 다시 읽고, 저장 확인 뒤 해당 파일만 지우는 동작을 확인했다.
- Chrome의 모바일 크기 화면에서 사진 파일을 선택해 범위를 담고,
  새로고침한 뒤 같은 쪽에 원문을 펼쳤다. 필사 본문은 빈 상태로 유지됐다.
- Android 디버그 APK와 iOS 시뮬레이터 앱을 빌드했다. 실제 기기에서
  사진 앱·Safari·전자책 앱의 공유 메뉴와 카메라로 가져오는 흐름은 미검증이다.
- [GitHub Pages 배포 44639296518](https://github.com/namsoon00/writing-human/actions/runs/44639296518)의
  검사·빌드·배포가 통과했다. 공개 주소에서도 사진 범위 저장, 새로고침, 빈 본문에서
  같은 쪽에 원문을 펼치는 동작을 확인했다.

## 2026-11-16 · 종이에서 형광펜과 지우개 사용

- 게시 작업본의 Dart 포맷 118개 파일, Flutter 정적 분석과 전체 테스트 154개를 통과했다.
  iOS·Android 위젯 테스트에서 도구 전환, 드래그 취소, 겹친 밑칠만 지우기,
  한글 조합과 커서 유지, 글쓰기 복귀를 확인했다.
- Chrome의 390×844 터치 에뮬레이션에서 형광펜으로 긋고 가운데만 지우면
  양옆 밑칠과 본문·쪽·선택 위치가 유지되고, 새로고침해도 지운 결과가 남는다.
  로컬 최종 빌드에서 Android와 iPhone 사용자 에이전트로 각각 확인했다.
  실제 iPhone 인앱 브라우저와 Android 기기는 미검증이다.
- 공유 작업본의 `lib test` 정적 분석과 전체 Flutter 테스트 153개를 통과했다.
  공유 작업본 전체 정적 분석은 기존 미리보기 생성물에서 경고 6건을 보고했다.
- [GitHub Pages 배포 43789518413](https://github.com/namsoon00/writing-human/actions/runs/43789518413)의
  검사·빌드·배포가 성공했다. 배포된 번들에서도 모바일 Chrome 터치 에뮬레이션으로
  형광펜, 지우개, 글쓰기 복귀와 새로고침 후 보존을 재확인했다.

## 2026-11-16 · 밑칠 지우기

- 게시 작업본에서 Dart 포맷과 정적 분석을 확인했다. iOS·Android 위젯 테스트에서
  밑칠 위에 길게 눌렀다 떼면 지우기 메뉴가 표시되고 본문과 커서가 유지되는지 검사했다.
  밑칠과 일부만 겹치는 선택에서는 겹친 부분만 지워지는 것도 확인했다.
- 실제 iPhone 인앱 브라우저와 Android 기기에서의 터치는 미검증이다.
- 전체 Flutter 테스트 150개를 통과했다. [GitHub Pages 실행 43779504393](https://github.com/namsoon00/writing-human/actions/runs/43779504393)의
  검사·빌드·게시가 성공했고 공개 앱 번들에서 지우기 레이블을 확인했다.

## 2026-11-15 · 가운데 줄에서 원문을 보며 필사

- Dart 포맷 112개 파일, Flutter 정적 분석, 전체 테스트 148개를 통과했다.
- 위젯 테스트에서 키보드 인셋 290px일 때 첫 입력 줄과 줄바꿈 직후 커서가
  보이는 종이 중앙에 놓였고, 그 아래 원문이 다음 줄로 이동하는지 확인했다.
  한글 조합 중에는 조합 값과 스크롤을 유지했다. 오타 점선과 편집 전 밑글씨의
  수동 스크롤도 확인했다.
- 설치형 iOS·Android의 실제 소프트웨어 키보드는 검증하지 않았다.

## 2026-11-15 · 저장된 원문 수정

- Dart 포맷 112개 파일, Flutter 정적 분석, 전체 테스트 147개를 통과했다.
- 위젯 테스트에서 원문 본문·출처 불러오기, 한글 조합 중 저장 보류, 저장 실패 후
  초안 유지와 재시도, 작성한 필사 보존을 확인했다.
- SQLite 파일을 닫고 다시 열어 수정한 원문과 기존 ID·사진 연결, 옮겨진 밑칠 및
  필사 범위를 확인했다. 양쪽에서 이전 사본을 동기화하는 경우와 이전 형식의
  원문을 수정할 때도 같은 쪽의 필사가 유지되는지 테스트했다.
  설치형 iOS·Android 실기기와 운영 계정 동기화는 검증하지 않았다.

## 2026-11-15 · 저장된 원문 삭제

- Dart 포맷 111개 파일, Flutter 정적 분석, 전체 테스트 144개를 통과했다.
- 위젯 테스트에서 원문 삭제의 취소, 저장 실패 시 원문과 느낀 점 보존,
  재시도와 목록 복귀, 이미 작성한 필사 보존을 확인했다.
- 실제 SQLite 파일을 닫았다 다시 열어 원문 삭제 기록과 밑글씨 해제를 확인했다.
  이전 백업 복원과 양방향 동기화 병합에서 같은 원문이 돌아오지 않는지,
  다른 책의 원문·필사 본문·선택·밑칠이 보존되는지 확인했다.
  설치형 iOS·Android 실기기 조작과 운영 계정 동기화는 검증하지 않았다.

## 2026-11-15 · 터치 웹에서 키보드 다시 열기

- Dart 포맷 110개 파일, Flutter 정적 분석 및 전체 테스트 142개를 통과했다.
- Node 터치 연결 테스트 7개를 통과했다. Flutter 의미 요소의 화면 원점,
  본문·검색창에서 이미 포커스된 입력의 키보드 재요청, 취소할 수 없는 탭,
  표시된 키보드·조합·의도한 포커스 해제의 분기를 확인했다.
- Mac 잠금으로 iPhone 시뮬레이터 UI에 접근하지 못했다. 실제 iPhone의
  소프트웨어 키보드 표시와 Android 실기기는 검증하지 않았다.

## 2026-11-15 · 단어 단위 검색 자동완성

- Dart 포맷 110개 파일, Flutter 정적 분석과 전체 테스트 142개를 통과했다.
- 위젯 테스트에서 저장 원문, 노트 제목, 내 글, 웹 자료의 후보가 한 단어로
  표시되는지 확인했다. 후보를 누르면 커서가 있던 단어의 앞뒤 조각만 바뀌고
  나머지 검색어는 유지된다. 공백 바로 뒤와 한글 조합 중에는 후보를 열지 않는다.
- 웹 자동완성은 모의 응답으로 조합이 끝난 뒤의 요청과 구절 검색어 조립을
  확인했다. 설치형 iOS·Android 실기기 조작은 검증하지 않았다.

## 2026-11-15 · 검색창 커서와 종이 스타일

- Dart 포맷 110개 파일, Flutter 정적 분석, 전체 테스트 142개를 통과했다.
  위젯 테스트에서 저장된 원문 검색어의 앞과 끝을 탭해 접힌 커서 위치를 확인했다.
- 터치 연결의 Node 테스트 5개를 통과했다. 검색 입력이 포커스를 얻는 경우,
  이미 활성화된 입력과 조합 중인 입력, 종이 제스처 및 주변 조작의 분기를 확인했다.
- GitHub Pages용 로컬 빌드를 모바일 Chrome 390×844에서 실행했다. 한글 검색어의
  앞에서 끝으로 커서를 옮긴 뒤 한 글자를 덧붙였고, 입력칸과 자동완성 위치를
  캡처로 확인했다. 실제 iPhone Safari와 Android 실기기는 미검증이다.

## 2026-11-15 · 저장된 원문 검색과 자동완성

- 배포용 작업 트리에서 Dart 포맷 109개 파일, Flutter 정적 분석과 전체 테스트
  142개를 통과했다.
- 위젯 테스트에서 저장된 원문의 본문·출처 검색, 검색어 후보 선택, 상세를 읽고
  돌아왔을 때 검색어 유지, 검색 시 저장 횟수 보존을 확인했다. 책장과 내 글에서
  후보 선택 후 노트와 필사 대목을 여는 흐름도 확인했다.
- 웹 검색은 모의 응답으로 한글 조합 중 요청 보류, 작품·작가·구절 모드 전환,
  늦게 도착한 이전 후보 무시와 선택에 따른 실제 검색 요청을 확인했다.
  작품 제목 접두어, 작가 이름, 구절 스니펫의 공개 API 응답도 별도로 확인했다.
  설치형 iOS·Android 실기기 조작은 검증하지 않았다.

## 2026-11-15 · 작업용 팝업 전체 화면

- 배포용 작업 트리에서 Dart 포맷 108개 파일과 Flutter 정적 분석, 전체 테스트
  141개를 통과했다.
- 390×844 화면에 상단 47px, 하단 34px 안전 영역을 넣고 기록 보관의 종이 배경이
  화면 끝까지 이어지는지 확인했다. 닫기 버튼은 안전 영역 안에 있고 책 단면 장식은
  표시되지 않는다.
- 책장 검색의 한글 조합과 키보드 인셋, 장서표의 큰 글자, 쓰기 도구의 가로 화면,
  원문 검색·필사 범위 선택·편집기 복귀를 위젯 테스트로 확인했다. 실제 iOS·Android
  기기 조작은 검증하지 않았다.

## 2026-11-15 · 브라우저에서 복사한 구절 담기

- Dart 포맷과 Flutter 정적 분석, 전체 테스트를 통과했다.
- 원문 링크를 열 때 클립보드를 읽지 않고, 담기 버튼에서만 읽는지 확인했다.
  빈 클립보드 안내, 기존 초안 교체 확인, 본문과 작품 출처 전달을 위젯 테스트로
  확인했다. 설치형의 Safari 뷰와 Android Custom Tabs 실기기 동작은 미검증이다.

## 2026-11-15 · 원문 등록 전체 화면과 단일 저장

배포용 작업 트리에서 변경 파일 포맷과 정적 분석, 원문 등록 테스트 25개를
확인했다. 320×640 화면과 270px 키보드 인셋에서 저장 버튼이 하단에 놓이고
조합 중에는 비활성 상태인지 검사했다. 기본 저장, 저장 후 바로 필사, 사진 검토와
공유 원문 저장 경로를 포함한다. 실제 iOS·Android 기기 조작은 검증하지 않았다.

## 2026-11-15 · 원문 검색 인앱 브라우저

- Dart 포맷 103개, Flutter 정적 분석, 전체 테스트 138개를 통과했다.
- 모바일 Chrome 에뮬레이션에서 위키문헌의 실제 검색 결과를 앱 화면 안에
  열고, 닫은 뒤 선택한 결과로 돌아가는 흐름을 확인했다.
- 설치형의 iOS Safari 뷰와 Android Custom Tabs는 실기기에서 검증하지 않았다.

## 2026-11-14 · 필사할 줄을 원문에 밑칠

- Dart 포맷 98개 파일, Flutter 정적 분석, 전체 테스트 129개를 통과했다.
- 사진에서 한 줄을 고른 뒤 글 보기로 전환하고, 줄 범위를 줄이거나 넓힐 때
  글자 배경이 갱신되는지 확인했다. 글자를 직접 선택한 경우의 표시와 범위 적용 후
  저장된 시작·끝 위치도 위젯 테스트에서 확인했다. iOS·Android 실기기는 미검증이다.

## 2026-11-14 · 새 글자가 시작될 때 나는 펜촉음

- Dart 포맷 및 정적 분석, Flutter 테스트 128개를 통과했다. 새 한글 음절·확정
  입력과 같은 음절 수정·공백·삭제·여러 글자 삽입을 구분하는 테스트를 갱신했다.
- 84ms 펜촉 음원의 RMS 진폭을 2.8배 올렸다. 피크 진폭은 최대치의 약 74%다.
  웹 오디오가 준비되기 전 들어온 최근 입력은 최대 200ms 보류한다.
- iOS·Android 실기기의 소리 크기와 무음 모드 동작은 검증하지 않았다.

## 2026-11-14 · 본문에서 키보드 내리기

- Dart 포맷 97개 파일, Flutter 정적 분석, 전체 테스트 128개를 통과했다.
- 긴 글로 채운 390×844 화면의 위젯 테스트에서 키보드 위 버튼의 48px 터치
  영역, 탭 후 포커스 해제와 편집 값 보존, 한글 조합 중 비활성화,
  키보드가 닫힌 뒤 쓰기 도구 복귀를 확인했다.
- Pages용 Flutter 빌드를 완료했다. iOS·Android 실기기 소프트웨어 키보드는
  검증하지 않았다.

## 2026-11-14 · 길게 눌러 형광펜으로 밑칠

- Dart 포맷과 Flutter 정적 분석 및 전체 테스트 128개를 통과했다.
- iOS·Android 위젯 테스트에서 길게 누른 뒤 끄는 동안의 밑칠 미리보기, 손을 뗄
  때의 저장, 반복 밑칠과 손가락 취소, 짧은 탭과 커서 위치, 한글 조합 유지를
  확인했다. 제자리에 누르고 있으면 밑칠하거나 페이지를 넘기지 않는다.
- 제스처 테스트는 메모리 저장소를 사용했다. 전체 테스트에서 별도로 기존
  SQLite 파일 재열기를 확인했다. iOS·Android 실기기 제스처는 미검증이다.
- Pages용 Flutter 빌드를 Chrome 390×844의 Android 터치 에뮬레이션에서 실행했다.
  드래그 중 반투명 표시, 손을 뗀 뒤 localStorage 저장, 새로고침 후 복원,
  짧은 탭의 커서와 입력 포커스를 확인했다. 데스크톱 플랫폼을 유지한
  Chrome 터치 에뮬레이션에서는 밑칠 중 커서도 이동했다.

## 2026-11-14 · 원문 이어 읽기와 느낀 점

- 게시 작업본에서 Dart 포맷 96개, 정적 분석과 Flutter 테스트 127개를 통과했다.
- 원문 선택을 다시 열고, 목록으로 돌아갈 때 읽던 항목이 보이는지 확인했다.
  한글 조합값을 저장하지 않고 확정된 메모를 자동 저장하며 저장 실패 시 재시도할 수 있다.
  메모를 지운 뒤 본문과 선택 영역이 보존되는지도 검사했다.
- 실제 iPhone 인앱 브라우저는 미검증이다.
- [GitHub Pages 실행 43527268096](https://github.com/namsoon00/writing-human/actions/runs/43527268096)의
  검사·빌드·게시가 성공했다. 공개 웹 번들에서 자동 저장 실패의 재시도 문구를 확인했다.
- 합성 데이터로 필사 종이와 원문 아래 메모 입력을 렌더링했다.

## 2026-11-14 · 내지에 맞춘 도구와 원문 패널

배포용 작업 트리에서 포맷 96개 파일, flutter analyze, flutter test 127개가
통과했다. 크림지·회백지 변경 시 쓰기 도구와 칩의 색이 갱신되고 글꼴 선택이
이어지는지 확인했다. 원문 패널의 낮은 종이 결, 쪽지와 필터 칩 색, 원문 목록의
먹갈색을 위젯 테스트로 확인했다. 실제 브라우저 조작과 모바일 기기 검증은
별도 범위다.

## 2026-11-14 · 구절 밑칠

선택 메뉴의 ‘밑칠하기’와 ‘밑칠 지우기’는 기존 구절 범위를 사용한다.
필사·원문·미리보기의 표시는 글자 배경의 반투명 색으로 바뀐다. 기존 세 모양
값은 농도 세 단계에 대응하며, 기본 회색은 옅은 황토빛으로 바뀐다.
한글 조합 표시와 저장 형식은 유지한다.

- 변경 파일의 dart format 및 flutter analyze 통과. 작업 폴더의 flutter test 129개 통과.
- 배포용 작업 트리에서 96개 파일 포맷 확인, flutter analyze 통과, flutter test 127개 통과.
  선택 표시·부분 지우기·저장 재시도, 한글 조합과 실제 SQLite 파일 재열기를 포함한다.
- 책 꾸미기 견본을 Flutter로 렌더하여 밑칠 농도 세 단계를 확인했다.
  실제 브라우저 조작과 iOS·Android 기기 입력은 검증 범위에 포함되지 않는다.

## 2026-11-14 · 쓰는 인간체 0.008 가독성 보완

겹받침의 두 자음 사이와 모음 아래에 여백을 주고 획이 많은 받침의 윤곽을 조정했다.
영문 대문자와 숫자의 높이를 7%, 소문자는 3% 낮췄으며 필사 본문 자간을 0.55px 줄였다.

- 이전 파일과 비교해 전체 11,422자의 매핑 및 글자 폭이 일치했다. 한글 6,384자의
  받침 부품만 바뀌었으며 일치하지 않는 초성·중성 윤곽은 없었다.
- HarfBuzz에서 현대 한글 11,172자의 NFC/NFD 조판과 명시적 합성 규칙을 확인했다.
  14px 및 27.6px Flutter 견본은 테스트 렌더러로 확인했다. iOS/Android 실기기와
  모바일 Safari 가독성은 별도 검수 범위다.
- 최종 Pages 소스 `4a555af74b6819abf2011e8da415e5279d1fbeb9`의
  [Actions 43517672438](https://github.com/namsoon00/writing-human/actions/runs/43517672438)에서
  Dart 포맷 94개 변경 없음, Flutter 분석 문제 없음, 전체 Flutter 테스트 127개,
  웹 빌드와 배포가 통과했다. 앞선 배포 시도에서 발견한 원문 백업 테스트의
  API 불일치와 저장 화면을 닫기 전에 조작하던 테스트를 정리했다.
- 공개 웹의 번들 TTF와 메타데이터가 HTTP 200으로 응답했고, 검수한 0.008 TTF와
  공개 TTF의 SHA-256이 일치했다.
  `52e61fbf08b165ccd2d5f17d232d2e5d509b87edf69b46397668b8398b2d903f`


## 2026-11-14 · 원문과 통합 메뉴

- 게시 작업본에서 Dart 포맷 94개, 정적 분석과 Flutter 테스트 125개를 통과했다.
- 왼쪽 원문, 가운데 쪽수, 오른쪽 메뉴 위치와 메뉴에서 책에 넣기, 쓰기 설정 변경,
  동기화 연결을 확인했다. 합성 데이터로 필사 화면과 메뉴를 렌더링했다.
- 실제 iPhone 인앱 브라우저는 미검증이다.
- [GitHub Pages 실행 43511686139](https://github.com/namsoon00/writing-human/actions/runs/43511686139)의
  검사·빌드·게시가 성공했다. 공개 웹 번들에서 메뉴의 책 이동 레이블을 확인했다.

## 2026-11-13 · 책장 검색 중 키보드와 포커스

- 게시 작업본에서 Dart 포맷 94개, 정적 분석, Flutter 테스트 120개와 웹 터치
  이벤트 검사 4개를 통과했다.
- Flutter 테스트에서 키보드 인셋을 반복 변경해도 검색창의 위쪽 위치, 포커스,
  한글 조합값이 유지되고 뒤쪽 필사 입력이 접근성 트리에서 가려지는 것을 확인했다.
- 사용자 사진의 iPhone 인앱 브라우저와 실기기 소프트웨어 키보드는 미검증이다.
- [GitHub Pages 실행 43394335546](https://github.com/namsoon00/writing-human/actions/runs/43394335546)의
  검사·빌드·게시가 성공했다. 공개 HTML의 본문 터치 범위 변경을 확인했다.

## 2026-11-13 · 더 보기의 연필 안내 제거

- 게시 작업본에서 Dart 포맷 92개, 정적 분석과 Flutter 테스트 119개를 통과했다.
  더 보기에서 설명 행을 제거했으며 본문의 연필 표시 메뉴는 기존 구현을 사용한다.
- [GitHub Pages 실행 43393434649](https://github.com/namsoon00/writing-human/actions/runs/43393434649)의
  검사·빌드·게시가 성공했다.
- 실제 iPhone 인앱 브라우저는 미검증이다.

## 2026-11-13 · 필사 본문의 펜촉 소리

- Dart 포맷, 분석, Flutter 테스트 120개와 서버 테스트 10개를 확인했다.
  한글 조합 중 무음, 확정 시 재생 조건, 다음 글자를 조합하며 앞 글자를 확정하는
  경우, 여러 글자 붙여넣기·삭제·선택 이동의 제외 조건을 검사했다.
  쓰기 도구에서 독립 설정을 바꾸고 실제 SQLite 파일 재열기와 설정 병합을 검사했다.
- 브라우저와 물리 기기의 실제 청음은 미검증이다.
- [GitHub Actions 43394051570](https://github.com/namsoon00/writing-human/actions/runs/43394051570)의
  검사와 게시가 완료됐다. 공개 앱 JS와 WAV가 로컬 빌드와 일치했다.
  `artifacts/writing-sound-settings.png`는 Flutter 테스트에서 렌더링한 설정 화면이다.

## 2026-11-13 · 내 글의 다시 만난 문장 제거

- 게시 작업본에서 Dart 포맷 92개, 정적 분석과 Flutter 테스트 118개를 통과했다.
  내 글에 추천 구절 대신 저장한 필사가 표시되고, 검색으로 연 쪽의 연필 표시와
  선택 범위가 보존되는 것을 확인했다.
- 실제 iPhone의 인앱 브라우저는 미검증이다.
- [GitHub Pages 실행 43392798974](https://github.com/namsoon00/writing-human/actions/runs/43392798974)의
  검사·빌드·게시가 성공했다. 공개 웹 번들에서 추천 레이블이 제거된 것을 확인했다.

## 2026-11-13 · 시트 상단의 배경색

- 게시 작업본에서 Dart 포맷 92개, 정적 분석과 Flutter 테스트 118개를 통과했다.
- 합성 책으로 책장, 내 글, 목차와 쓰기 도구를 렌더링해 손잡이 뒤로 이어지는 배경을 확인했다.
  목차의 손잡이를 아래로 끌어 닫는 동작도 확인했다. 실제 iPhone 인앱 브라우저는 미검증이다.
- [GitHub Pages 실행 43389829131](https://github.com/namsoon00/writing-human/actions/runs/43389829131)의
  검사·빌드·게시가 성공했다. 공개 주소의 앱 번들이 응답하는 것을 확인했다.

## 2026-11-13 · 책의 속표지와 목차

- 별도 게시 작업본에서 Dart 포맷 91개, 정적 분석, Flutter 테스트 115개를 통과했다.
  이어서 쓰기가 마지막 쪽을, 목차 항목이 기록의 첫 쪽을 여는 동작과 쪽수 표시를 확인했다.
- 합성 필사 한 편을 사용해 Flutter에서 390×844 화면과 320×640의 두 배 글자 크기를
  렌더링했다. 실제 iPhone의 인앱 브라우저는 미검증이다.
- [GitHub Pages 실행 43386497556](https://github.com/namsoon00/writing-human/actions/runs/43386497556)의
  검사와 배포가 성공했다. 공개 웹 번들에서 새 이어서 쓰기 레이블을 확인했다.

## 2026-11-13 · 책 상세의 종이와 잉크 색

- 게시 작업본의 Dart 포맷과 정적 분석을 확인했다. Flutter 렌더에서 책 상세의 종이 배경,
  장서표의 밝은 종이색, 검색 밑줄과 갈색 새 종이 버튼을 확인했다.
- [GitHub Pages 실행 43364492249](https://github.com/namsoon00/writing-human/actions/runs/43364492249)의
  포맷·분석·테스트·웹 빌드와 게시가 성공했다.
- [GitHub Pages 실행 43364836548](https://github.com/namsoon00/writing-human/actions/runs/43364836548)의
  책 목차 개편본도 포맷·분석·테스트·웹 빌드와 게시를 통과했다. 새 목차와 더 보기의 장서표를
  Flutter에서 각각 렌더링해 종이와 잉크 색을 확인했다.
- 물리 iPhone의 인앱 브라우저 화면은 미검증이다.

## 2026-11-13 · 린넨 표지와 책의 디테일

- Dart 포맷과 정적 분석을 확인했고 Flutter 테스트 109개가 통과했다. 320px 화면과
  2배 글자 크기에서 긴 제목과 압화가 겹치지 않고 압화를 따로 숨길 수 있는지 검사했다.
  기존 디테일 설정의 SQLite 재열기, 한글 조합과 선택 범위 보존도 통과했다.
- Flutter에서 디테일 10종과 책장·큰 표지의 압화 켜기 및 끄기, 장서표·필사·원문
  화면을 렌더링했다. 물리 모바일 기기와 배포 웹의 직접 조작은 미검증이다.
- [GitHub Actions 43362740494](https://github.com/namsoon00/writing-human/actions/runs/43362740494)의 검사와 게시가 완료됐다. 공개 앱 JS와 새 표지 세 가지가 로컬 빌드와 일치했다.

## 2026-11-13 · 종이 쪽지부터 시작하는 원문 등록

- 배포 작업본의 Dart 포맷 85개, 정적 분석 및 Flutter 테스트 108개를 통과했다.
  원문 등록·붙여넣기, 두 사진 인식 모드의 진입과 검수, 공유 수신, 사진 저장,
  한글 조합 중 저장 제한을 검사했다.
- `flutter test --no-pub tool/capture_source_intake_test.dart`의 합성 사진과 Flutter
  렌더로 원문 등록, 사진 메뉴, 검수와 필사 복귀를 확인했다. 실제 기기의 카메라,
  공유 확장, 한글 키보드는 이번 검증 범위에 포함하지 않았다.
- [GitHub Pages 실행 43360721589](https://github.com/namsoon00/writing-human/actions/runs/43360721589)에서
  `141772701be18cdc7f777820ddf77c596d48f3ea`를 게시했다. 제공 JS가 로컬 release와
  일치했다. 운영 주소의 iPhone 17 Pro 시뮬레이터 Safari에서 합성 책의 원문 등록을
  열어 책 표시와 두 사진 인식 메뉴 항목을 확인했다.

## 2026-11-13 · iPhone 본문 터치와 길게 누르기

- Dart 포맷 84개, 정적 분석과 Flutter 테스트 108개가 통과했다. iOS 위젯 검사에서
  단어 안의 삽입 위치, 길게 누르기, 누른 채 범위 늘리기, 빈 줄의 접힌 선택,
  한글 조합값 보존을 확인했다.
- iPhone 17 Pro 시뮬레이터 Safari에서 기존 웹의 첫 줄 탭이 다음 줄의 글자를
  선택하는 현상을 확인했다. 수정 웹에서 첫 단어의 글자 사이를 탭해 커서와 입력
  포커스를 확인했고, 길게 눌러 첫 단어와 종이 쪽지 메뉴를 확인했다.
- [GitHub Pages 실행 43348515929](https://github.com/namsoon00/writing-human/actions/runs/43348515929)에서
  `cca8e7ba8a690a6e0ac2701c29a7b2372ad61228`을 게시했다. 운영 JS가 로컬 웹 빌드와 일치했다.
  iOS 26.4.1 시뮬레이터 Safari에서 운영 주소의 탭·길게 누르기를 다시 확인했고, DOM
  입력 이벤트로 선택 위치의 글 삽입과 저장을 확인했다. 실제 iPhone의 키보드·한글
  조합·클립보드와 다른 앱의 내장 브라우저는 미검증이다.

## 2026-11-13 · 책장과 ‘내 글’ 전환

- Dart 포맷 84개를 확인했고 분석 문제 없이 Flutter 테스트 107개가 통과했다.
  보관함 안에서 책장과 ‘내 글’의 스크롤 위치를 독립적으로 복원하고, 책 없이 쓴
  종이와 문장 검색 결과를 열어 쪽·선택 영역·스크롤을 확인했다.
- 390×844의 Flutter 위젯 렌더를 `artifacts/collection-shelf.png`와
  `artifacts/collection-writing.png`에 보관했다. 모바일 실기기 조작은 미검증이다.
- [GitHub Actions 43339186920](https://github.com/namsoon00/writing-human/actions/runs/43339186920)에서
  `8cf7d81ddec0f3987d3a7bcdee22b02a1a0c140e`의 검사·빌드·게시가 완료됐다. 배포 소스에서 실행한 로컬 테스트
  107개도 통과했다. 공개 앱 JS와 번들 서체·잉크 이미지가 로컬 빌드와 일치했다.
  앱 JS SHA-256은 `b492356fada69d2a9e60e4bad923b29a341436cacaaa5d473ec07fa9d87d0f56`이다. 공개 웹의 직접 조작은 미검증이다.

## 2026-11-13 · 종이 위에 바로 쓰는 느낀 점

- 배포 작업본의 Dart 포맷 83개, 정적 분석과 Flutter 테스트 106개를 통과했다.
  본문 줄 아래와 선택 메뉴에서 같은 종이의 손글씨 입력을 열고, 원문 보기 없이 메모가
  자동 저장되는지 확인했다. 키보드 인셋을 바꾸고 한글 조합 값과 본문 위치·선택을 검사했다.
- 저장 실패 시 입력을 유지하고 같은 자리에서 재시도했다. 메모를 비우면 본문은 그대로
  남고 원문의 메모만 제거되는지, 원문 보기와 노트에서 같은 메모를 읽고 고치는지 확인했다.
- [GitHub Pages 실행 43338309717](https://github.com/namsoon00/writing-human/actions/runs/43338309717)에서
  소스 `dda1d9b560653208ce8cfb60fecc88d2f52d38ce`를 게시했다. 제공 JS가 로컬 release와
  일치했다. 운영 주소의 Chrome 390×844 터치 에뮬레이션에서 합성 기록으로 종이에
  메모를 쓰고 새로고침 뒤 본문과 메모 복원을 확인했다. iOS·Android 실기기와 비공개 Sites는 미검증이다.

## 2026-11-13 · 입력 위치의 잉크 아이콘

- 현재 펜 색의 14px 아이콘을 실제 커서 영역 중앙에 표시한다. 줄바꿈, 방향키,
  스크롤, 키보드 높이, 글자 확대, 한글 조합과 범위 선택을 위젯 검사로 확인했다.
- [GitHub Pages 실행 43334266858](https://github.com/namsoon00/writing-human/actions/runs/43334266858)에서
  소스 `2543db389efe206db4aaa1c0ccdd5df14cffb39e`를 게시했다. 제공되는 실행 JS가
  같은 소스의 로컬 웹 release와 바이트 단위로 일치했다.

## 2026-11-13 · 안정된 쓰기 화면과 종이 선택 쪽지

- Flutter 3.41.2의 배포 작업본에서 Dart 포맷 79개, 정적 분석, Flutter 테스트
  106개를 통과했다. 위젯 테스트에서 키보드 인셋 변화 시 제목과 본문 시작 위치,
  여백 탭 뒤 선택 위치, 큰 글씨와 좁은 화면, 원문 패널의 한글 조합·스크롤 복원을 확인했다.
- 선택 쪽지의 복사, 연필 표시 저장 실패와 재시도, 빈 줄의 붙여넣기 항목, 중복 원문에서
  느낀 점 숨김, 유일한 일치에서 메모와 밑줄 저장, 본문의 선택 상태에서 저장한 메모 표시를 확인했다.
  시각 검사용 Flutter 렌더 도구의 뒷표지에서 새 쪽을 만드는 동선도 확인했다.
- 운영 주소의 Chrome 390×844 터치 에뮬레이션에서 합성 기록으로 길게 누르기,
  쪽지의 느낀 점 열기·저장, 빈 줄에서 클립보드 붙여넣기·저장, 여백 탭 뒤 입력 해제,
  새로고침 뒤 본문과 메모 복원을 확인했다. 물리 iOS·Android
  기기의 키보드와 클립보드, 비공개 Sites의 조작은 이번 검증 범위 밖이다.

## 2026-11-13 · 책장에서 표지로 바로 열기

- Dart 포맷 78개를 확인했고, 분석과 Flutter 테스트 105개가 통과했다. 큰 표지와
  상단 최근 노트 영역에서 쓰던 쪽으로 이동했다. 현재 쪽을 다시 열 때 불필요한
  저장이 발생하지 않는지 확인했다.
- 390×844의 Flutter 위젯 렌더를 `artifacts/bookshelf-direct.png`에 보관했다.
  배포 웹과 모바일 실기기의 직접 조작은 미검증이다.
- [GitHub Actions 43333046498](https://github.com/namsoon00/writing-human/actions/runs/43333046498)에서
  `3bea66233a0806ac72eb9714c976376c2b815b71`의 검사·빌드·게시가 완료됐다. 공개 앱 JS와 번들 서체·잉크 이미지가
  로컬 빌드와 일치했다. 앱 JS SHA-256은 `4f4b05f61a38ebf4ca03427b314c338056df0b20302580dd7bbce8dee5e16cbc`이다.

## 2026-11-13 · 노트 책장

- Dart 포맷 78개를 확인했고, 분석과 Flutter 테스트 105개가 통과했다. 표지와
  ‘이어 쓰기’에서 같은 노트의 위치를 열고, 다른 노트로 갔다 돌아와도 사용 중의
  위치가 이어지는지 검사했다. 16권을 스크롤하고 제목을 검색했으며, 검색만으로
  저장이 발생하지 않는지 확인했다. 기존 책 상세와 실제 SQLite 파일 재열기 검사도 통과했다.
- 390×844 화면에서 노트 3권과 12권을 실제 Flutter 위젯으로 렌더링했다.
  작업 폴더의 `artifacts/bookshelf-few.png`, `artifacts/bookshelf-many.png`에 보관했다.
- 모바일 실기기의 터치와 키보드, 공개 웹에서의 브라우저 조작은 미검증이다.
- [GitHub Actions 43331995801](https://github.com/namsoon00/writing-human/actions/runs/43331995801)에서
  `1e7e330c2d36bc9addd48945789f5be646af27a9`의 검사·빌드·게시가 완료됐다. 공개 앱 JS와 번들 서체·잉크 이미지가
  로컬 빌드와 일치했다. 앱 JS SHA-256은 `a9aa8e765567cb9e48036b08f22d9669e11c82b1d83eb21e422fbc13bfde2f67`이다.

## 2026-11-13 · 마지막 장에서 겉뒷표지 닫기

- Dart 포맷 73개를 확인했고, 분석 문제 없이 Flutter 테스트 100개가 통과했다.
  마지막 장에서 오른쪽 책등이 고정되고 표지가 드래그한 거리만큼 종이를 덮는지
  확인했다. 1440px 화면에서는 뒷표지와 본문 폭이 맞았다. 취소와 다시 펼치기,
  편집 내용 보존, 동작 줄이기, 실제 SQLite 파일 재열기 검사도 통과했다.
- Flutter 위젯 테스트에서 닫기 중간, 닫힌 겉면, 다시 열기 중간을 렌더링했다.
  작업 폴더의 `artifacts/back-cover-closing.png`, `artifacts/back-cover-closed.png`,
  `artifacts/back-cover-reopening.png`에 보관했다.
- 배포 웹에서 직접 스와이프하거나 모바일 실기기에서 조작하는 검증은 하지 않았다.
- [GitHub Actions 43327094278](https://github.com/namsoon00/writing-human/actions/runs/43327094278)에서
  `d92ce19231c77c1221ea92414a42603c9c982f61`의 검사·빌드·게시가 완료됐다.
  공개 앱 JS와 번들 서체·브랜드 이미지가 캐시를 지운 뒤 만든 로컬 빌드와 일치했다.
  앱 JS SHA-256은 `fc30de776dfccbcbfef8bf74cb8a956d7364a095fbb0a1863dc8a70f7f664e09`다.

## 2026-11-13 · 마지막 장과 뒷표지 안쪽

- Dart 포맷 73개를 확인했고 분석 문제 없이 Flutter 테스트 100개가 통과했다.
  마지막 장을 넘길 때 면지가 제자리에 있고 되넘기면 같은 장으로 돌아오는지,
  드래그 거리와 종이의 경계가 일치하는지, 1440px에서도 면지가 종이 폭에
  맞는지 검사했다. 본문·선택 영역·스크롤 및 실제 SQLite 재열기 검사도 통과했다.
- Flutter 위젯 테스트에서 넘기는 중간, 면지가 드러난 상태, 되넘기는 중간을
  렌더링했다. 작업 폴더의 `artifacts/back-endpaper-turn.png`,
  `artifacts/back-endpaper-rest.png`, `artifacts/back-endpaper-return.png`에 보관했다.
- 배포 웹에서 직접 스와이프하거나 모바일 실기기에서 조작하는 검증은 하지 않았다.
- [GitHub Actions 43325687143](https://github.com/namsoon00/writing-human/actions/runs/43325687143)에서
  `7933a6ef977b73e2d83929b650881a00eb903ba4`의 검사·빌드·게시가 완료됐다.
  공개 앱 JS와 번들 서체·브랜드 이미지가 로컬 빌드와 일치했다.
  앱 JS SHA-256은 `b14f081e94579ddd66e521b81b7b17ca11f549b437b8d1fb8948e620d4750c35`다.

## 2026-11-11 · 앞뒤 표지의 책등과 손가락 움직임

- 포맷과 분석을 확인했고 Flutter 테스트 95개가 통과했다. 앞뒤 표지를 열고 닫을 때
  책등 위치, 바깥 가장자리의 방향·이동량, 독자 쪽으로 들리는 원근을 검사했다.
  1440px 화면에서도 뒷표지의 바깥 가장자리가 드래그 거리와 일치했다.
  중간 취소와 글·선택·스크롤 보존 검사도 통과했다.
- Flutter 위젯 테스트에서 열리는 앞표지와 닫히는 앞뒤 표지를 렌더링했다.
  작업 폴더의 `artifacts/cover-opening-spine.png`,
  `artifacts/cover-closing-spine.png`, `artifacts/back-cover-closing-spine.png`에 보관했다.
- 배포 웹에서 직접 조작하는 검증은 하지 않았다.
- [GitHub Actions 43009158211](https://github.com/namsoon00/writing-human/actions/runs/43009158211)에서
  `a240562da795a0df365a818687af7942559e4785`의 검사·빌드·게시가 완료됐다.
  공개 앱 JS와 번들 서체·브랜드 이미지가 검증한 로컬 산출물과 일치했다.
  앱 JS SHA-256은 `02d810c98cd46f540402b11b6aac49ff845bb858bd59958d8453184de267b054`다.

## 2026-11-11 · 책 이름 변경과 작성 화면 제목

- Dart 포맷과 분석을 확인했고 Flutter 테스트 94개가 통과했다.
- 실제 SQLite 파일에 저장하는 화면 테스트에서 보관함의 책 이름 변경을 실행했다.
  공백 이름은 저장할 수 없고, 새 이름은 작성 화면의 제목에 바로 반영됐다.
  같은 책 ID, 본문과 선택 영역이 유지됐으며, 파일을 닫고 다시 열어 새 이름과
  원문·본문·쪽 위치를 확인했다. 빈 편집기의 안내 문구가 사라진 것도 검사했다.
- 공개 웹에서 직접 조작하는 검증은 하지 않았다.
- [GitHub Actions 42989432484](https://github.com/namsoon00/writing-human/actions/runs/42989432484)에서
  `9c900593df179f6532934c4e123d1c86ded8f3d4`의 검사·빌드·게시가 완료됐다.
  공개 앱 JS와 번들 서체·브랜드 이미지가 검증한 로컬 산출물과 일치했다.
  앱 JS SHA-256은 `ffd3010cc38865096d2bd73544c9230213bb93c5e290a88b408852e197ccacb2`다.

## 2026-11-11 · 한 쪽에 이어지는 원문

- Dart 포맷 72개, 분석 문제 없음, Flutter 테스트 94개 통과.
- 첫 문단과 다음 문단이 함께 나타나고, Enter 한 번으로 이어 쓸 수 있는지 확인했다.
  긴 원문을 같은 쪽에서 터치로 스크롤해도 본문과 쪽이 그대로였으며, 밑글씨만
  스크롤한 위치는 저장하지 않았다. 기존 SQLite 파일 재열기 검사도 통과했다.
- Flutter 위젯 테스트에서 두 문단이 한 종이에 표시되는 화면을 렌더링했다.
  작업 폴더의 `artifacts/continuous-guide-page.png`에 보관했다.
  배포 웹에서 직접 조작하는 검증은 하지 않았다.
- [GitHub Actions 42960026122](https://github.com/namsoon00/writing-human/actions/runs/42960026122)에서
  `e0c239e51f36630d94e62f0adc843cbadcd7d9ff`의 검사·빌드·게시가 완료됐다. 공개 앱 JS와
  번들 서체·브랜드 이미지가 로컬 빌드와 일치했고 시작 스크립트와 앱 JS의 버전 해시를 확인했다.
  앱 JS SHA-256은 `085316263fe15948799e6b5ece08108cf0a23b238601645e90fdd57e42aaf45e`다.

## 2026-11-11 · 저장한 글의 따라 쓰기 복원

- Dart 포맷 70개, 분석 문제 없음, Flutter 테스트 93개 통과. 두 번째 원문 문단과
  일부 필사를 저장하고 앱을 다시 열어 남은 밑글씨와 본문을 확인했다.
  기본 화면에 원문 카드가 없고 `원문 보기`로 펼칠 수 있는지도 확인했다.
- 위젯 복원 검사는 메모리 저장소를 사용했다. 실제 SQLite 파일 재열기 검사도
  전체 테스트에서 통과했다. 브라우저에서의 직접 조작은 미검증이다.
- [GitHub Actions 42948864291](https://github.com/namsoon00/writing-human/actions/runs/42948864291)에서
  `aee9f6b9ac7343c3c02a9fd76341c1f7ea4cd1bb`의 검사·빌드·게시가 완료됐다. 공개 앱 JS와
  번들 서체·브랜드 이미지가 로컬 빌드와 일치했고 시작 스크립트와 앱 JS의 버전 해시를 확인했다.
  앱 JS SHA-256은 `67969b6beab50a0a6380c85b1d9a606a44523645b9ae6b193a554f8637fa8976`다.

## 2026-11-11 · 백업, 문장 검색, 원문 이어 쓰기

- 변경한 Dart 파일에 `dart format --output=none --set-exit-if-changed`를 실행했다.
  `flutter analyze --no-pub`, `flutter test --no-pub` 93개,
  `npm run test:server` 8개가 통과했다.
- 호스트 SQLite에 실제 JSON 백업을 가져온 뒤 데이터베이스를 닫고 다시 열었다.
  기존 본문과 다른 백업 사본, 연필 표시, 선택·스크롤, 원문 문단 번호, 마지막
  백업 시각이 저장됐다. 같은 파일을 다시 가져와도 동일 사본이 추가되지 않았다.
  위젯 테스트에서 키보드가 열린 동안 보관함 검색 초점을 유지하고, 두 번째 쪽의
  검색 위치로 이동하면서 해당 쪽의 선택 영역과 본문 입력값을 보존했다.
- 로컬 전용 웹 릴리스 빌드를 헤드리스 Chrome에서 열었다. 잘못된 버전의 파일 거부,
  백업 미리보기와 가져오기, 새로고침 후 원문 문단 복원, JSON·TXT·PDF 다운로드를
  합성 기록으로 확인했다.
- 번들 서체를 넣은 한글 PDF 샘플을 Poppler로 렌더링해 3쪽의 글자·여백·쪽수를
  확인했다. pypdf 추출 결과를 공백 기준으로 정규화해 72개 행과 두 원본 쪽의
  경계 문장을 확인했다. PDF의 공백 추출은 뷰어에 따라 달라질 수 있다.
- iOS 무서명 시뮬레이터 빌드와 Android 디버그 APK 빌드가 성공했다.
  iOS·Android 실기기의 파일 선택·저장과 한글 IME, 모바일 Safari, 운영 계정
  동기화는 이번에 확인하지 않았다.


## 2026-11-11 · 화면을 채우는 앞·뒷표지

- 배포 작업본의 Dart 포맷, 정적 분석과 Flutter 테스트 89개가 통과했다.
  1440×900에서 안전 영역을 적용해도 두 표지가 화면을 채우고, 펼친 종이의
  폭과 편집기가 복원되는 것을 확인했다.
- 로컬 웹 release를 390×844와 1440×900의 Chrome 터치 화면에서 열어
  표지 닫기·취소·다시 열기, 넘김 소리, 새로고침 후 저장한 쪽 복원을 확인했다.
- 실제 iOS·Android 기기와 Safari의 전환 성능은 미검증이다.

## 2026-11-11 · 따라 쓰기와 잉크 반응

- 원문 확인의 실행 버튼을 `따라 쓰기` 하나로 정리했다.
- Dart 포맷 64개, 분석 문제 없음, Flutter 테스트 86개 통과. 입력 위치에 고정된 잉크 점,
  확정 글자 효과의 종료, 한글 조합·emoji·선택·스크롤·화면 회전·글꼴/배율 변경,
  효과 끄기·OS 동작 줄이기 상태에서 컨트롤러와 본문 보존을 확인했다.
  기존 호스트 SQLite 재열기 검사도 통과했다.
- `flutter test --no-pub tool/capture_source_intake_test.dart`를 실행해 합성 문단으로
  390×844 Flutter 화면을 렌더링했다. 한 글자를 추가한 35ms 시점의 새 잉크 효과와
  종료된 화면, 버튼 하나인 원문 확인 화면을
  `artifacts/ink-follow-{start,writing,settled}.png`에 보관했다.
- [GitHub Actions 42940050834](https://github.com/namsoon00/writing-human/actions/runs/42940050834)의
  `ccaa2104bb08362c4a7d4ad9d58b4e9937437ce8`에서 검사·빌드·게시가 완료됐다.
  공개 주소의 앱 JS·번들 서체·브랜드 이미지가 검증한 로컬 산출물과 일치했다.
  공개 HTML에서 시작 스크립트, 앱 JS로 연결되는 주소의 버전 해시도 각각 확인했다.
  앱 JS SHA-256은 `4fb6e4da2e707b5d1aedd9e167b8d35080676b2e5f6c1f310471238c766ffc11`다.
  세부 결과는 `artifacts/ink-web-check.json`에 보관했다.
- 실제 휴대폰의 한글 키보드와 배포 웹의 직접 조작은 미검증이다.

## 2026-11-11 · 표지 회전과 뒷표지

- Dart 포맷과 정적 분석이 통과했고 Flutter 검사 88개가 통과했다. 표지 닫기와
  취소·버튼 재개·동작 줄이기, 마지막 장의 입력기와 선택 영역 보존을 확인했다.
- 실제 호스트 SQLite 파일에서 마지막 장을 넘겨 뒷표지를 연 뒤, 페이지 수·본문·
  선택 영역·스크롤을 확인했다. ‘한 쪽 더’로 실제 쪽을 추가한 뒤 파일 재열기로
  두 장의 내용과 마지막 위치 복원을 확인했다.
- 로컬 release 빌드의 Chrome 터치 화면에서 표지 닫기·취소·재개와 소리 재생을
  확인했다. 검사용 기록은 임시 브라우저 프로필에만 넣었다.
- iOS·Android 실기기의 표지 전환 성능과 실제 한글 키보드, 모바일 Safari는 미검증이다.

## 2026-11-11 · 원문 입력 화면에서 바로 따라 쓰기

- 원문이 없는 종이에 `따라 쓰기`가 표시된다. 원문 입력 화면에서 같은 이름의 버튼으로
  원문을 저장하고 바로 밑글씨를 펼친다. `이 원문으로 쓰기`는 읽기 화면을 연다.
- 포맷·분석과 Flutter 테스트 86개를 확인했다. 위젯 테스트에서 새 진입 경로와 원문 저장,
  편집기 포커스 및 한글 조합을 검사했다. 320px 화면과 글자 배율 2에서 필사 공간을
  확보하는 기존 회귀 검사도 통과했다. 실제 SQLite 재열기 검사 역시 통과했다.
- 390×844 Flutter 화면을 합성 문단으로 렌더링했다. 첫 화면과 원문 확인 화면을
  `artifacts/guide-entry-paper.png`와 `artifacts/guide-entry-review.png`로 보관했다.
- [GitHub Actions 42934498994](https://github.com/namsoon00/writing-human/actions/runs/42934498994)의
  `b630c729de6b81ddd24f3708e47724e60672f715`에서 검사·빌드·게시가 완료됐다. 공개 HTML이 가리키는 시작 스크립트와
  그 스크립트가 가리키는 앱 파일이 HTTP 200이며 주소의 버전 값이 각각 파일 해시와 일치했다.
  공개 앱 JS의 SHA-256은 `0199529d5af9ccdd7e0f23c9816cd51cb6dd0e4c17e28ed104565ab41d07268b`로
  로컬 빌드와 같다. HTML과 시작 스크립트는 Flutter가 빌드마다 생성하는 서비스 워커 버전과
  그에 따른 시작 스크립트 해시에서만 달랐다.
- 브라우저와 실제 휴대폰에서의 직접 조작은 미검증이다.

## 2026-11-11 · 밑글씨를 보며 따라 쓰기

- Dart 포맷·분석을 확인했고 로컬 작업 폴더와 웹 배포 작업본의 Flutter 테스트 86개가 각각 통과했다.
- 원문 가져오기부터 따라 쓰기까지 위젯 테스트를 실행했다. 한글 조합 값, 입력한 부분의
  남은 밑글씨, 자유 입력과 줄바꿈, 수동 문단 이동, 원문 보기에서 돌아올 때의 이어 쓰기를
  검사했다. 앱에 저장한 본문과 원문을 각각 비교했고 기존 호스트 SQLite 재열기 검사도 통과했다.
- `flutter test --no-pub tool/capture_source_intake_test.dart`가 합성 원문으로 Flutter 화면을
  렌더링했다. `artifacts/source-intake-guide.png`와 `artifacts/source-intake-guide-writing.png`에서
  옅은 원문과 진한 본문이 이어지는 줄, 옆줄로 이어지는 원문을 확인했다.
- [GitHub Actions 42931409566](https://github.com/namsoon00/writing-human/actions/runs/42931409566)의
  `2ea0aef4a1a5522e48ced33e82a4c7487cbf4861`에서 웹 검사·빌드·게시를 완료했다.
  공개 주소의 HTML, main.dart.js, 쓰는 인간체 TTF가 검증한 로컬 빌드와 일치했다.
  main.dart.js SHA-256은 `f4d6eaf38c36a381ede0d3576085f38440135136389ae3eed7bc0ccfcbaa41ea`다.
- 실제 휴대폰에서의 입력과 배포 웹의 직접 조작은 미검증이다.

## 2026-11-11 · 한 문단씩 읽고 옮겨 쓰기

- Dart 포맷과 분석을 확인했다. 작업 폴더의 Flutter 테스트 85개와 GitHub Pages용
  작업본의 82개가 통과했다.
- 키보드 높이 300px·글자 배율 1.4의 320×640 위젯 테스트에서 긴 원문 스크롤 영역,
  한글 조합 중 문단 넘김 대기, 문단을 넘긴 뒤 편집기 위치·포커스·텍스트·선택과
  저장 횟수를 확인했다. 기존 SQLite 재열기 검사도 통과했다.
- `flutter test --no-pub tool/capture_source_intake_test.dart`로 390×844 Flutter 화면을
  렌더링했다. 합성 문단을 사용한 읽기·작성·다음 문단 화면은
  `artifacts/source-reading-{first,writing,next}.png`에 있다.
- [GitHub Actions 42929373524](https://github.com/namsoon00/writing-human/actions/runs/42929373524)의
  `d2a9bfa7daf8a3b4f1b7b94aa565c1789113a011`에서 웹 검사·빌드·게시를 완료했다.
  공개 주소의 HTML, main.dart.js, 쓰는 인간체 TTF가 검증한 로컬 빌드와 일치했다.
  main.dart.js SHA-256은 `f2a824e0b490437d4d88c386cb356f54d06d05c5a9d510e52f3fd1f631d2e262`다.
- 물리 iOS·Android 기기의 입력 및 브라우저에서의 직접 조작은 미검증이다.

## 2026-11-11 · 원문 놓기 웹 게시 완료

[Actions 42915266930](https://github.com/namsoon00/writing-human/actions/runs/42915266930)의
`b50e8747b5451f2fb5e24f78ca59bc9f9e7956b1`에서 검사·빌드·게시가 성공했다.
[공개 웹](https://namsoon00.github.io/writing-human/)의 HTML, 앱 JS, 인식 작업자·엔진,
번들 서체가 HTTP 200이며 검증한 로컬 산출물과 바이트 단위로 일치했다.
앱 JS SHA-256은 `7cdbc71102d036b941d2add77159d0230a966e7a63cbf10600c9bf657dffe14c`이다. 한글 모델은 빌드 환경에 따라 gzip 결과가 다르지만
압축을 푼 모델 바이트는 일치했다. 세부 결과는
`artifacts/source-intake-deployment-check.json`에 있다.
로컬 작업 폴더에서도 분석 및 원문·디스크 관련 8개 테스트가 통과했다.
기존 비공개 Sites의 project_id와 접근 범위는 유지했다.

## 2026-11-11 · 원문 놓기

- 최신 책장 넘김과 통합한 코드에서 Dart 포맷 62개 변경 없음, `flutter analyze --no-pub`
  문제 없음, `flutter test --no-pub` 81개 통과. 붙여넣기, 문단 선택과 오탈자 수정,
  한글 조합 중 공유 대기, 저장 실패 후 수신함 유지·재시도, 작은 화면과 키보드를 검사했다.
  OCR·공유의 위젯 입력은 테스트 대역이다. 별도 호스트 테스트에서는 앱 화면에서 넣은
  원문과 필사 본문을 임시 SQLite 파일에 기록하고 연결 종료·재열기 후 쪽·선택·스크롤도
  확인했다.
- `node --test tool/source_ocr.test.mjs` 2개 통과. 같은 출처의 인식 리소스,
  문단 구분, 인식 취소를 검사했다. 고정 버전의 실제 WASM 엔진을 Node에서 실행해
  합성 한글 이미지의 두 문단을 읽었다. 일부 오인식이 있었고 결과는
  `artifacts/source-intake-ocr-check.json`에 기록했다.
- `swiftc ios/Runner/SourceInbox.swift tool/check_source_inbox.swift`로 빌드한
  파일 수신함 검사 통과. 재열기, 항목별 삭제, 과대 입력 및 손상 파일 보존을
  확인했다. 실제 기기의 App Group 접근 검사는 아니다.
- `flutter test --no-pub tool/capture_source_intake_test.dart`에서 390×844의
  앱 화면을 렌더링했다. `artifacts/source-intake-{paper,choose,paragraphs,review,writing}.png`의
  문단 선택·편집 화면은 검수용 인식 결과를 주입한 화면이다.
- iOS 시뮬레이터용 무서명 빌드에 `SourceShare.appex`, Android 디버그 APK에
  한국어 ML Kit 모델이 포함됨을 확인했다. 실제 카메라·공유 창·모바일 한글 입력,
  iOS App Group 서명 배포, 공개 웹 브라우저의 OCR·클립보드 조작은 미검증이다.

## 2026-11-11 · 페이지 넘김과 앞표지 웹 게시 완료

[Actions 42913862981](https://github.com/namsoon00/writing-human/actions/runs/42913862981)의
`9445cf49d0fbf91d2f9e1bdc2df25cc6506d4224`에서 검사·빌드·게시가 성공했다.
[공개 웹](https://namsoon00.github.io/writing-human/)의 HTML, main.dart.js, 번들 쓰는 인간체가
HTTP 200이며 검증한 로컬 빌드와 바이트 단위로 일치했다.
main.dart.js SHA-256: `3ccb2048417439a3cb6dedf1912fe0964e6b2e2b9d6459fc5b74459d6c13614b`.
공개 URL에서도 임시 Chrome 프로필의 터치 에뮬레이션으로 본문 드래그·취소·확정,
앞표지 왕복, 세로 스크롤과 한글 입력의 브라우저 저장을 확인했다.
`artifacts/book-turn-deployment-check.json`과 `artifacts/chrome-turn-*.png`는 검증 작업본에 있다.
기존 비공개 Sites의 project_id와 접근 범위는 유지했다.

## 2026-11-11 · 손가락을 따라 넘기는 페이지와 앞표지

- 작업본과 배포용 작업본에서 Dart 포맷 55개 변경 없음, `flutter analyze --no-pub` 문제 없음,
  `flutter test --no-pub` 74개 통과. 휴대폰·넓은 화면에서 누른 채 움직인 75/205/60px의
  노출 폭, 드래그 취소 시 편집기·선택 유지와 무저장, 회전, 한글 composing, 저장 오류,
  책 안의 기록 간 이동, 표지에서 첫 장 재개를 확인했다.
- 호스트 SQLite 임시 파일을 종료·재개해 두 장의 실제 본문과 선택·스크롤 복원을 검사했다.
  앞표지를 본 상태에서 파일을 읽어 페이지 수와 저장된 첫 장의 ID·본문도 비교했다.
- `flutter test --no-pub tool/capture_preview_test.dart` 통과. 번들 서체로 그린
  `artifacts/readability-{backward-middle,cover-middle,cover}.png`에서 옆 장 본문과 표지를 확인했다.
- `node tool/build_github_pages.mjs /writing-human/` 성공. 빌드 산출물을 로컬 HTTP로 열어
  Chrome 157의 390×844 터치 에뮬레이션으로 드래그 중의 두 노출 폭, 짧은 드래그 취소,
  확정, 표지 열기·닫기, 세로 스크롤, 한글 문자열 입력과 브라우저 localStorage 반영을 확인했다.
  검수용 데이터는 임시 Chrome 프로필에만 넣었다.
- 물리 iOS/Android 기기와 모바일 Safari, 실제 모바일 키보드의 IME, 비공개 동기화 배포는 검증하지 않았다.

## 2026-11-11 · 새 세 요소 웹 게시 완료

[Actions 42912500229](https://github.com/namsoon00/writing-human/actions/runs/42912500229)의
소스 `4f6b64b1d5648b06dfc37dcf291e4ecbbba69551`에서 포맷·분석·테스트·빌드·게시가 성공했다.
[일반 웹](https://namsoon00.github.io/writing-human/)에서 색인 탭·문장 구분표·압화를 제공한다.
HTML, main JS, FontManifest, 실제 쓰는 인간체 0.007 TTF, 종이 이미지 5개가 HTTP 200이며
검증한 로컬 빌드와 바이트·SHA-256이 모두 일치했다. main.dart.js는 2,706,732바이트,
SHA-256 `862e63368a86cf0ac4d678494b29f4130fa7e3bee41726fe54f0b705bf69b40e`다. 확인 시각은 2026-11-10 22:16 UTC다.
`artifacts/additional-details-release-state.json`과 `artifacts/additional-details-deployment-check.json`에 기록했다.

이 게시는 로컬 저장 전용이다. 기존 비공개 Sites의 project_id·접근 권한과 서버는 유지했다.
기기와 실제 브라우저 조작의 검증 범위는 아래 기록과 같다.

## 2026-11-11 · 색인 탭·문장 구분표·압화 장식

보관함의 실제 책 이동 탭과 책별 이름, 같은 책 기록 사이의 구분표, 표지와 장서표에
놓는 압화를 추가했다. `Aa → 책의 디테일`에서 모양·색·표시를 따로 바꾸고 압화의
위치를 고를 수 있다. 기존 일곱 요소의 설정과 본문·원문·선택·composing을 보존한다.

- `dart format --output=none --set-exit-if-changed lib test tool/capture_book_detail_design_test.dart tool/capture_preview_test.dart`: 54개 파일, 변경 없음.
- `flutter analyze --no-pub`: 문제 없음. `flutter test --no-pub`: 72개 통과.
  실제 SQLite v4 파일의 v5 이전과 재열기, 기존 기록·장서표·위치 보존, 책별 색인 이름과
  열 가지 독립 설정 저장, 한글 composing 유지, 320px·글씨 2배, 탭 48px, 오류 재시도를 포함한다.
  색인 이름과 소유자·압화의 모양/색/위치 병합과 저장 한도를 넘는 이름 거부도 확인했다.
- `node --test server/sync.test.mjs`: 6개 통과. 새 이름·스타일 검증, 기존 JSON 수용,
  계정 격리와 실제 임시 서버 테스트 DB 파일 재열기를 확인했다.
- `flutter test --no-pub tool/capture_book_detail_design_test.dart`: 2개 통과.
  `artifacts/book-detail-elements-{indexTab,recordDivider,pressedFlower}.png`와
  `artifacts/book-details-elements-{shelf,bookplate,records}.png`에서 실제 Flutter 위젯을 확인했다.
  이 이미지는 번들 서체와 합성 테스트 기록으로 렌더한 것이며 실제 브라우저나 실기기 캡처가 아니다.
- `node tool/build_github_pages.mjs /writing-human/`: 로컬 저장 전용 웹 빌드 성공.

실제 iOS/Android 빌드·IME 조작과 실제 브라우저 조작, 비공개 동기화 서버 배포/실서버 기록 저장은
검증하지 않았다. 비공개 Sites project_id·접근 권한과 쓰는 인간체 0.007을 유지했다.

## 2026-11-10 · 일곱 디테일 다듬기 웹 게시 완료

[Actions 42830964689](https://github.com/namsoon00/writing-human/actions/runs/42830964689)의
소스 `18321f76fc89700a27c67a4c9d1e38c4abac6a46`에서 포맷·분석·전체 테스트·빌드·게시가 성공했다.
[일반 웹](https://namsoon00.github.io/writing-human/)의 HTML, main JS, FontManifest,
쓰는 인간체 0.007 TTF, 종이 이미지 5개 요청은 모두 HTTP 200이고 검증한 로컬 release와
바이트/해시가 일치했다. main.dart.js는 2,693,748바이트, SHA-256
`8a10e86c3d394097c1c75537647bdcd37cb204949d92a47c421da392a5742623`이다.
실제 검사 시간은 2026-11-10 14:13 UTC이며 결과는
`artifacts/details-polish-release-state.json`, `artifacts/details-polish-deployment-check.json`에 기록했다.

일곱 기존 요소의 재질·비례·가독성이 반영됐고 새 요소 후보는 아직 구현하지 않았다.
실제 브라우저 조작과 iOS/Android 검증 범위는 아래 기록의 제한을 그대로 따른다.
기존 사용자 기록과 비공개 Sites project_id·권한은 변경하지 않았다.

## 2026-11-10 · 일곱 디테일의 재질·비례·가독성 다듬기

책갈피의 직조와 비례, 제본 실, 원문 쪽지의 종이 가장자리와 접힘, 장서표의 인쇄와
이름 편집, 구분 장식, 날짜인의 눌린 잉크를 정적인 Flutter 벡터로 다듬었다.
종이·펜·글꼴과 일곱 디테일의 기존 독립 설정/저장 형식은 유지했다.
색인 탭·문장 구분표·압화는 설계 문서의 추가 후보이며 이번에 새 기능으로 추가하지 않았다.

- `dart format --output=none --set-exit-if-changed lib test tool/capture_book_detail_design_test.dart`: 51개 파일, 변경 없음.
- `flutter analyze --no-pub`: 문제 없음.
- `flutter test --no-pub`: 68개 통과. 실제 임시 SQLite 파일 재열기, 개별 설정·이름·위치 보존,
  저장 실패와 한글 composing 회귀, 작은 화면/큰 글씨 검사와 작은 인쇄 글씨의 대비 4.5:1 검사를 포함한다.
- `flutter test tool/capture_book_detail_design_test.dart --no-pub`: 2개 통과.
  실제 번들 서체/아이콘을 사용한 일곱 디테일 판과 작성 화면·원문·보관함·설정의 Flutter 렌더를 확인했다.
  앱 렌더는 명시적으로 주입한 합성 테스트 기록이며 사용자 기록이나 실제 브라우저/실기기 캡처가 아니다.
- `node tool/build_github_pages.mjs /writing-human/`: 성공. 로컬 저장 전용 웹 빌드 생성.

Mac 잠금으로 실제 브라우저 UI를 열 수 없었고 잠금을 우회하지 않았다.
실제 iOS/Android IME·최종 서체 자형/실기기 가독성·모바일 빌드·실서버 저장은 이번 검증 범위가 아니다.
쓰는 인간체 0.007과 기존 확대 글씨/커서 정책은 유지했다. 기존 비공개 Sites project_id/권한은 바꾸지 않았다.

## 2026-11-10 · 크고 선명한 글씨 웹 게시 완료

[Actions 42827190338](https://github.com/namsoon00/writing-human/actions/runs/42827190338)의
소스 `750e9081310e9999b4e6d315bcedf48dfa7de551`에서 포맷·분석·테스트·빌드·게시가 성공했다.
[일반 웹](https://namsoon00.github.io/writing-human/)에 전체 표시 크기 20% 확대,
일반 안내/조작 문구 최소 14px, 본문 약 27.6px와 실제 획을 두껍게 한 0.007을 반영했다.
최신 일반 진입·커서 표시 정책을 유지했고 종이·펜·글꼴 설정과 본문/선택/composing을
다시 설정하지 않았다. 배포 대상 코드의 테스트 67개가 통과했다.

일반 HTML·main JS·FontManifest·실제 TTF·메타데이터의 HTTP 200을 확인했다.
실제 main JS SHA-256은
`6178eb5d727dae603e05cdf835e7d32d49bda9b2ba76ff933975b670b9289e02`,
TTF는 778,776바이트, SHA-256
`927e67acd9d116c3ca4a4fec66a0327ed6f0ca3a18fb1c4eb5c89a5f21cb398b`로
검사한 로컬 release와 일치했다. 메타데이터 revision=0.007·hangul_syllables=11172도 확인했다.
결과는 `artifacts/typeface/v007/web-deployment.json`, 기준 빌드는 `web-build.json`에 있다.

작은 화면/키보드/큰 시스템 글씨와 실제 번들 TTF의 Flutter 렌더를 검사했다.
실제 브라우저 타이핑·iPhone/Android의 새 서체 가독성·최종 광학 승인은 미검증이다.
이 결과를 실기기 화면·실서버 기록 저장 검증으로 보고하지 않는다. 기존 비공개 Sites의
project_id·접근 권한과 사용자 기록은 변경하지 않았다.

## 2026-11-10 · 본문 커서 숨김 웹 배포 완료

[Actions 42826786100](https://github.com/namsoon00/writing-human/actions/runs/42826786100)의
소스 `4c3f69de5c7eb3bae7cfa57528f06ff295e57261`에서 포맷·분석·67개 검사·웹 빌드·배포가
성공했다. [웹 앱](https://namsoon00.github.io/writing-human/) 본문의 점멸 세로 커서를
숨기고 기존 펜 추적·한글 조합·선택/이동·저장을 유지했다.

HTML, main JS, FontManifest, 개발 TTF, 펜 이미지, 종이 소재 6개 요청이 HTTP 200이고
해당 소스의 로컬 release와 바이트가 일치했다. main.dart.js는 2,683,915바이트,
SHA-256 `b6c30be76a8a7098ee99380157f74bb72c313112a151b63ed43202bf462fdf6d`다.
`artifacts/hidden-caret-{build-check,deployment-check}.json`에 기록했다.

실제 UI 접근은 Mac 잠금과 Work 브라우저 사용 비활성화로 진행하지 못했다.
설정을 바꾸거나 다른 UI 제어로 우회하지 않았다. 새 화면 PNG 12개는 Flutter
테스트 렌더이며 실제 브라우저/실기기 캡처가 아니다. 실제 모바일 IME·접근성
보조기기·펜만으로 입력 위치를 구분하는 사용성은 미검증이다. 모바일 빌드는
수행하지 않았다. 이번 결과는 위 소스 기준이며 이후 독립적인 서체 확대 변경의
실행 파일·서체 해시 검증으로 사용하지 않는다. 기존 hosting 설정·기록은 유지했다.

## 2026-11-10 · 글씨 크기와 실제 획 굵기 보강

일반 화면의 본문·제목·메뉴 표시 크기를 20% 키우고 조작/안내 문구는 최소 14px로
표시한다. 시스템 TextScaler에 확대된 기준 크기를 전달해 접근성 확대를 유지한다.
기본 본문은 23px에서 약 27.6px로 커진다. 작은 표지 썸네일만 비례 장식 글씨를
유지하며 실제 책 제목은 옆의 목록 텍스트로 제공한다. 날짜 안내는 Wrap으로 바꿔
320px·시스템 글씨 2배 및 가로 화면에서 넘치지 않게 했다.

쓰는 인간체 0.007은 원래 벡터 윤곽을 바깥으로 6/1000em 확장해 실제 TTF의 획을
두껍게 만든다. 가짜 bold나 이미지 문자가 아니다. 편집 프로필은
`design/typeface/source/reading-v007.json`이며 원래 자모/영문 중심선을 보존한다.
TTF는 778,776바이트, SHA-256은
`927e67acd9d116c3ca4a4fec66a0327ed6f0ca3a18fb1c4eb5c89a5f21cb398b`다.

- 전체 cmap 11,422개와 advance를 이전판과 비교해 유지됨을 확인했다. 현대 한글
  11,172자의 고유 윤곽·경계·NFC/NFD HarfBuzz 조판과 자모 합성 규칙 검사 통과.
  원형 자모가 들어간 16개 공통 부품의 속공간은 열려 있다. 획 교차부의 작은 ㅈ/ㅊ 틈은
  두꺼운 획이 합쳐지면서 줄어든다. 이 자동 검사를 최종 광학 승인으로 보고하지 않는다.
- 최신 일반 진입 흐름에 통합 후 dart format 변경 없음, flutter analyze 문제 없음,
  flutter test 67개 통과. 본문 약 27.6px, 기존 선택·composing·커서·스크롤/실제 SQLite
  재열기·저장 실패·작은 화면과 큰 시스템 글씨의 회귀 검사를 포함한다.
- `flutter test tool/capture_preview_test.dart --no-pub`: 실제 번들 0.007 TTF로 일반 앱의
  작성·도구·보관함·페이지·키보드·넓은 화면 렌더 1개 통과. `artifacts/readability-*.png`는
  합성 문장의 Flutter 테스트 렌더이며 실제 브라우저나 실기기 화면이 아니다. 작성·도구·
  보관함 및 이전/새 획 비교를 시각적으로 확인했다.
- 폰트 검사와 로그는 `artifacts/typeface/v007/`에 있다. 실제 웹 빌드·게시 결과는
  완료 후 후속 기록에 남긴다. iPhone/Android 키보드·실제 화면 가독성과 최종 자형
  승인은 미검증이며 이전 실기기나 디스크 검사로 새 결과를 대체하지 않는다.

## 2026-11-10 · 점멸 커서 없는 본문

`lib/ui/editor.dart`의 실제 TextField에 showCursor: false를 적용했다. 본문
커서만 숨기며 입력기와 저장·선택·조합 처리는 유지한다. 기존 WritingPen이
논리적 입력 위치를 읽어 따라간다. 보조 입력칸과 펜 반응/동작 줄이기 설정은 유지한다.
원문 밑글씨를 채우는 필사는 제안 단계이며 이번 변경의 구현 결과로 보고하지 않는다.

변경 파일: `lib/ui/editor.dart`, `test/pen_motion_test.dart`,
`tool/capture_preview_test.dart`, 제품·구조·검증 문서.
실행: `flutter run -d chrome --dart-define=WRITING_HUMAN_LOCAL_ONLY=true`.

이번 코드의 검사:

- `dart format lib test tool/capture_preview_test.dart`: 50개 파일, 변경 없음.
  `flutter analyze --no-pub`: 문제 없음. `flutter test --no-pub`: 67개 통과.
- 기존 펜 검사에서 실제 RenderEditable.showCursor 값이 false인 상태에서도
  펜촉과 논리적 입력 위치가 일치하는지 확인했다. 확정 입력·줄바꿈·탭 이동·한글
  조합·emoji·서체/스크롤 변경 검사에 적용했다. 방향키로 선택 위치를 옮긴 뒤
  펜이 새 위치를 따르고 650ms 뒤에도 커서가 보이지 않으며 입력 값이 유지됐다.
- 기존 저장 실패·페이지 스와이프·선택·복원 검사가 통과했다. 호스트 SQLite
  파일 재연결 후 본문·두 쪽·마지막 선택/스크롤 복원 검사도 새 소스에서 통과했다.
  실제 모바일 프로세스·키보드 검증으로 계산하지 않는다.

화면 렌더 `flutter test tool/capture_preview_test.dart --no-pub` 1개도 통과했다.
`artifacts/hidden-caret-*.png` 12개를 새 코드로 생성해 펜 반응 프레임에서 세로
커서가 보이지 않는 것을 직접 확인했다. 실제 제품 위젯·번들 서체의 Flutter 테스트
렌더이며 합성 문장과 test inset을 사용했다. 브라우저/실기기 실행 화면은 아니다.
웹 빌드·배포는 후속 기록에 남긴다. 실제 브라우저·모바일 IME와
키보드·접근성 보조기기·입력 위치 판독성은 미검증이다. 모바일 빌드를 수행했다고
보고하지 않는다. 기존 hosting 설정·사용자 기록과 진행 중인 다른 변경은 보존한다.

## 2026-11-10 · 예시 진입 제거와 일반 앱 직접 적용 검증

일곱 요소와 독립 설정은 일반 화면에 유지하고, 저장되지 않는 예시 앱으로 이동하는
사용자 진입을 제거했다. 이전 reference/typeface 데모 링크도 실제 저장소의 같은 앱을 연다.
웹에서는 해당 매개변수만 정리하고 다른 쿼리·fragment·origin을 보존한다. history 변경이
제한되어도 실제 저장소 열기를 막지 않는다. 합성 자료를 개인 기록에 자동으로 넣지 않는다.

- 배포 작업본에서 dart format lib test/entry_location_test.dart: 37개 파일, 변경 없음.
- flutter analyze --no-pub: 문제 없음. flutter test --no-pub: 67개 통과.
- 새 검사 3개는 이전 두 종류 링크와 반복 쿼리·fragment·인코딩된 경로의 정리, 빈 보관함의
  예시 진입/자동 샘플 생성 없음과 첫 실제 입력 저장·복원, 기존 기록에서 일곱 설정의
  실제 저장을 확인한다. 새 UI 검사의 메모리 저장소를 실제 디스크 검증으로 보고하지 않는다.
  기존 실제 SQLite 파일 재열기·이전, 한글 조합·선택·스크롤, 독립 설정 검사도 함께 통과했다.
- node tool/build_github_pages.mjs /writing-human/: release 빌드 성공. 실제 사용자 진입 코드에 비영구 데모 자료가 포함되지 않음을 검사했다.
- DemoStore는 테스트와 명시적으로 주입하는 개발용 자료로만 남고, main/Workspace/보관함과
  연결하지 않는다. 사용자에게 보이는 예시 배너·예시 상태·예시 둘러보기 메뉴를 제거했다.
- 실제 브라우저의 history 정리·한국어 키보드 및 iOS/Android 실기기 조작은 미검증이다.
  이번 배포의 결과와 실제 제공 JS 일치는 완료 후 기록으로 구분한다.

## 2026-11-10 · 일곱 스타일 요소와 독립 설정 웹 배포 완료

[Actions 42824161690](https://github.com/namsoon00/writing-human/actions/runs/42824161690)의
소스 `86122ea1743b5df81e004f89ac0125b73ed651a4`에서 포맷·분석·테스트·빌드·게시가 성공했다.
기존 서체·쪽수/스와이프를 보존한 별도 배포 작업본에서 Flutter 검사 64개와 서버 검사 5개도 통과했다.

[웹 앱](https://namsoon00.github.io/writing-human/)의 Aa → 책의 디테일에서
천 책갈피·장서표·원문 쪽지·연필 흔적·판면 장식·제본·날짜인을 각각 켜고 끄며
세 모양·네 색을 선택한다. 예시 진입은 필수 조건이 아니며, 이름·원문·구절 범위·날짜를
꾸밈 설정과 분리해 보존한다. [합성 예시](https://namsoon00.github.io/writing-human/?demo=reference)도 같은 배포다.

실제 index HTML·bootstrap·main JS·FontManifest·쓰는 인간체 TTF·잉크/종이 자산 7개 요청이
모두 HTTP 200이었다. main JS는 2,687,640바이트이며 SHA-256은
`339ca71884c9612c1c305c2ccb88d469e63cf8e45e1403c4136092cd6eeadfc6`으로 검증한 release와 같다.
이 중 bootstrap을 제외한 6개는 바이트가 동일했다. bootstrap은 생성된 serviceWorkerVersion
값만 다르고 나머지 로더·엔진·실행 경로가 동일했다. 추가로 서비스 워커도 HTTP 200 및
784바이트의 정확한 일치를 확인했다. 결과는 artifacts/book-details-deployment-check.json,
소스·빌드 기준은 artifacts/book-details-release-state.json에 보관한다.

현재 Mac이 잠겨 있고 활성 브라우저가 없어 실제 브라우저 조작·캡처는 수행하지 못했다.
테스트 렌더·HTTP·파일 일치를 실제 iOS/Android 키보드·터치·접근성 검증으로 보고하지 않는다.
이번 배포는 기존 공개 GitHub Pages를 갱신한 것이며, 비공개 Sites의 project_id·접근 범위·기록은 변경하지 않았다.

## 2026-11-10 · 독서와 쓰기의 일곱 요소 배포 전 검증

최신 공개 소스 9d7826efa7b69e9f4522b48b47e5c4cde91cc602를 기준으로 별도의 작업본을 만들고 일곱 요소·개별 설정·원문/소유자/날짜/연필 표시 보존을 합쳤다. 기존 전체 서체·종이 전체 넘김·스와이프 흐름을 유지했다. 사용자 기록·자격 증명·로컬 실행 산출물을 업로드하지 않는다.

- dart format lib test tool/capture_preview_test.dart tool/capture_book_detail_design_test.dart: 47개 파일, 변경 없음. flutter analyze --no-pub: 문제 없음.
- flutter test --no-pub: 이 배포 작업본에서 64개 통과. 실제 SQLite 파일 재열기·v3→v4 이전, 한글 composing·선택·스크롤 보존, 스타일 독립 저장/병합, 구절 표시/지우기, 실패 재시도, 기존 기본 서체·스와이프·페이지 넘김 회귀를 포함한다. 메모리 원격 어댑터 검사를 실제 다기기 동기화로 보고하지 않는다.
- npm run test:server: 5개 통과. Node SQLite 파일의 실제 재열기, optional 메타데이터·독립 선택의 검증 및 보존을 포함한다. 배포 서버 검증과 구분한다.
- node tool/build_github_pages.mjs /writing-human/: release 웹 빌드 성공. 출력은 build/github-pages이며 /writing-human/ base href, 로컬 저장 전용 설정, .nojekyll을 확인했다.
- 기존 .openai/hosting.json의 project_id와 서체 파일이 변경되지 않았음을 확인했다. 비공개 Sites 접근 설정은 변경하지 않는다.
- 현재 컴퓨터가 잠겨 있고 활성 브라우저가 없어 실제 브라우저 조작·캡처는 수행하지 못했다. 실제 모바일 한국어 키보드·접근성·실기기 성능은 미검증이다. 실제 게시 성공과 제공 파일 일치 결과는 배포 후 검증 기록으로 구분한다.


## 2026-11-10 · 쪽수·스와이프 웹 배포 완료

[Actions 42823317701](https://github.com/namsoon00/writing-human/actions/runs/42823317701)의
소스 `9d7826efa7b69e9f4522b48b47e5c4cde91cc602`에서 포맷·분석·49개 검사·웹 빌드·배포가
성공했다. [웹 앱](https://namsoon00.github.io/writing-human/)의 하단 화살표·추가 버튼을
제거하고 현재 쪽수·좌우 넘김·마지막 쪽에서 새 종이 추가를 반영했다.

기본/예시 HTML, 실행 JS, FontManifest, 개발 TTF, Material 아이콘 6개 요청이
HTTP 200이었고 검증한 로컬 release와 바이트가 일치했다. main.dart.js는
2,640,177바이트, SHA-256 `d7fb332a48adb834819742d446aaa4295d38096ced3a58dbf1597c914dc9d83f`다.
`artifacts/paper-swipe-{build-check,deployment-check}.json`에 기록했다.

실제 UI 확인은 Mac 잠금·Work의 브라우저 사용 비활성화로 진행하지 못했다.
설정을 바꾸거나 다른 UI 제어로 우회하지 않았다. 새 PNG 12개는 현재 제품 위젯의
Flutter 테스트 렌더이며 실기기/브라우저 실행 화면과 구분한다. 실제 한국어 IME,
트랙패드·모바일 전환 성능은 미검증이다. 기존 비공개 hosting 설정·기록을 유지했다.

## 2026-11-10 · 버튼 없이 쪽수와 스와이프로 넘기기

변경 파일: `lib/ui/paper_swipe.dart`, `writing_chrome.dart`, `workspace.dart`,
`test/page_navigation_test.dart`, `test/data/editor_disk_test.dart`,
`tool/capture_preview_test.dart`와 제품·구조 문서.

하단 이전/다음/추가 버튼과 분수형 쪽수를 없앴다. 현재 쪽수와 작은 저장 상태,
도구·더 보기/완료를 64px 기본 높이 한 줄에 놓아 본문 공간을 늘렸다.
읽는 상태에서는 종이 위를 좌우로 넘긴다. 마지막 쪽의 다음 넘김은 같은 필사에
새 빈 쪽을 실제 저장한다. 첫 쪽의 이전 넘김은 그대로 둔다. 글을 쓰는 동안은
본문 드래그를 기존 편집기에 맡기고, 쪽수 영역에서 넘긴다. 번호 탭은 미리보기를 연다.

실행: `flutter run -d chrome --dart-define=WRITING_HUMAN_LOCAL_ONLY=true`.
빌드: `node tool/build_github_pages.mjs /writing-human/`.

이번 코드의 검증:

- `dart format lib test tool/capture_preview_test.dart`: 37개 파일 포맷 완료.
  `flutter analyze --no-pub`: 문제 없음. `flutter test --no-pub`: 49개 통과.
- 페이지 검사 13개: 본문/쪽수 넘김, 첫 쪽 경계·마지막 쪽 추가, 느린 드래그,
  작은 이동·세로 스크롤 무시, 입력 중 본문 드래그 유지, 마우스 글 선택과 쪽수
  드래그, 길게 눌러 글 선택을 확인했다. 한글 조합 중 이동 차단·저장 실패 재시도,
  각 쪽 선택/스크롤 복원·전체 화면 전환·동작 줄이기 검사도 새 UI로 통과했다.
- 호스트 SQLite UI 검사에서 쪽수 스와이프로 둘째 쪽을 작성하고 DB를 종료/재연결했다.
  둘째 쪽과 마지막 위치 복원, 이전 쪽의 본문·선택 영역·스크롤 710 복원을 확인했다.
  호스트 파일/Flutter 검사이며 실제 모바일 프로세스·키보드 검증으로 계산하지 않는다.
- `flutter test tool/capture_preview_test.dart --no-pub`: 1개 통과. 실제 제품
  위젯과 번들 서체·종이로 `artifacts/paper-swipe-*.png` 12개를 새로 만들었다.
  합성 문장과 test inset이며 브라우저/실기기 실행 캡처가 아니다. 정지 화면에서
  하단 버튼 제거·작은 쪽수·늘어난 본문 공간을 직접 확인했다. 한 화면은 도구를
  두 번 렌더하므로 파일 개수는 12개다.
- `/writing-human/` base href의 로컬 저장용 웹 release 빌드 성공.

초기에는 본문의 pan recognizer가 먼저 잡아 종이 넘김이 빠지는 문제가 검사에서
발견됐다. 수평 의도를 먼저 구분하되 세로·탭·길게 누르기는 기존 입력기로 보내도록
수정한 뒤 전체 검사를 통과했다. 입력 리스너에서 본문·selection·composing을
되쓰거나 포인터 이벤트를 재생하지 않는다.

미검증: 실제 브라우저·모바일 IME/트랙패드·전환 프레임 성능, OS 강제 종료.
이번에는 iOS/Android 빌드를 실행하지 않았다. 공유 작업 공간의 진행 중 변경을
보존하고 배포 main의 기본 쓰는 인간체를 유지한 별도 체크아웃에서 검증했다.
배포 결과는 후속 항목에 기록한다. 기존 비공개 hosting 설정과 사용자 기록은 유지한다.

## 2026-11-10 · 일반 웹 전체 쓰는 인간체 기본 적용 게시 완료

[Actions 42804908393](https://github.com/namsoon00/writing-human/actions/runs/42804908393)에서
소스 `79a3c989606d2f89f1c5cde8dfe40961390dd576`의 검사·빌드·게시가 성공했다.
구현 소스는 `7894e4601ff66ccdca4cfdd28c9f3d7d08ba6e29`이며 재게시 버전의 앱 코드는 같다.
[일반 웹 주소](https://namsoon00.github.io/writing-human/)에 쓰는 인간체를 기본 적용했다.
예시나 최초 글꼴 선택 없이 기존 페이지·작성지·제목·메뉴·보관함·페이지 목록·도구·
입력 대화상자에 적용한다. 이후 사용자가 명시적으로 선택한 다른 본문 글꼴은 유지한다.

배포 소스의 포맷·분석·테스트 46개, 실제 폰트로 일반 화면을 렌더한 검사 1개,
release 웹 빌드가 통과했다. 구형 JSON/실제 SQLite의 1회 기본 글꼴 전환과 재열기,
본문·선택·스크롤·독립 도구 설정 보존을 확인했다. 상세 범위는 아래 구현 기록을 따른다.

첫 실행 42802990398은 GitHub Pages의 syncing_files 상태에서 10분 시간 초과였고,
실패 단계만 재실행하면 같은 SHA가 Deployment cancelled를 반환했다. 검증된 앱 코드를
바꾸지 않고 새 SHA로 게시해 성공했다. 시간 초과나 취소를 게시 성공으로 보고하지 않았다.

실제 일반 HTML·main JS·FontManifest·TTF·메타데이터 5개 요청이 HTTP 200이었다.
main JS SHA-256은
`f10f7c39f0d6d7a6cf3a34a6e47f5a0f2835e5327e3adda063c06589169de5bd`이며 로컬 release와 동일했다.
실제 JS의 typefaceDefaultsVersion 전환 필드도 확인했다. TTF는 기존 전체 한글 0.006과
동일한 742,856바이트이며 해시는
`1b7c824ece6e653e9e2d72751346b1b703fd3a6e695171a9a62f60e2e21044f0`이다.
결과는 `artifacts/typeface/v006/global-web-deployment.json`, 기준 빌드는 `global-web-build.json`이다.

이는 Flutter 실행 검사와 배포/HTTP 동일 파일 확인이다. 실제 브라우저 입력·iPhone/Android
키보드·최종 가독성/광학 검수는 미검증이며 예시 렌더를 실기기나 사용자 디스크 검증으로
보고하지 않는다. 기존 비공개 Sites의 project_id와 접근 범위는 변경하지 않았다.

## 2026-11-10 · 전체 화면 넘김 웹 배포 완료

[Actions 42802397738](https://github.com/namsoon00/writing-human/actions/runs/42802397738),
소스 `bcafc0ee6791138081e661252d4078ecf25c1949`의 포맷·분석·43개 검사·웹 빌드·배포가
성공했다. [웹 앱](https://namsoon00.github.io/writing-human/)에서 페이지 추가·이동 시
상단 브랜드부터 하단 도구까지 종이 한 장으로 넘어간다.

기본/예시 HTML, main JS, FontManifest, 개발 TTF, Material 아이콘 6개 요청이
HTTP 200이었다. 최초 로컬 캐시 빌드는 JS가 달라 `flutter clean` → pub get →
release 빌드를 새로 수행했다. 새 빌드와 공개 JS는 2,637,077바이트로 동일하며
SHA-256은 `3abeea53fddd9efad4b5c3514ea63ca6faefd3ef29b612bebd7ea8eb82f45064`다.
최종 6개 파일이 모두 로컬과 일치했다. 기존 0.006 개발 서체도 유지했다.
`artifacts/fullscreen-turn-{build-check,deployment-check}.json`에 결과를 기록했다.

실제 UI 접근을 시도했으나 Mac 잠금과 Work 브라우저 사용 비활성화로 진행하지
못했다. 설정을 바꾸거나 다른 UI 제어 수단으로 우회하지 않았다. 새로 만든 13개
PNG는 제품 위젯의 Flutter 테스트 렌더다. 실제 브라우저·기기 IME·전환 성능은
미검증이며 이번 변경에서 모바일 빌드/실행을 수행했다고 보고하지 않는다.

## 2026-11-10 · 일반 화면 전체에 쓰는 인간체 기본 적용

사용자의 전체 적용 요청에 따라 일반 주소의 작성지·기존 페이지·브랜드 제목·보관함·
페이지 목록·도구·대화상자의 기본 글꼴을 실제 WritingHumanDevelopment로 변경했다.
예시 진입이나 사용자의 최초 선택은 필요하지 않다. 글꼴 선택지에는 쓰는 인간체로
표시하며 TTF의 최종 광학/실기기 검수 상태를 출시 완료로 바꾸지 않는다.

기존 style JSON은 typefaceDefaultsVersion이 없으면 useDevelopmentTypeface=true로
한 번 읽고, 이후 저장에 typefaceDefaultsVersion: 1을 남긴다. 이후 명시적으로 선택한
나눔 글꼴은 다시 강제 전환하지 않는다. 본문·페이지 ID·선택·스크롤·종이·펜·줄 가이드를
보존한다. 새 DB 스키마나 입력 중 문자열/selection/composing 재설정은 추가하지 않았다.

배포 대상 최신 페이지 넘김 코드에 통합 후 dart format 변경 없음, flutter analyze 문제 없음,
flutter test 46개 통과. 새 회귀 검사 3개는 구형 웹 JSON의 1회 전환과 선택 보존,
실제 SQLite 파일의 구형 설정 재열기 및 대체 글꼴 재열기, 일반 앱의 본문·테마·보관함·
대화상자·도구 실제 스타일과 같은 편집 컨트롤러/선택 보존을 검사한다.

`tool/capture_preview_test.dart`는 일반 WritingHumanApp에 실제 번들 TTF를 로드하고
글꼴 선택 없이 작성 화면과 도구·보관함·페이지 이동·넓은 화면을 렌더한다.
`artifacts/global-typeface-*.png`는 Flutter 테스트 렌더/합성 데이터이며 실제 브라우저나
실기기 입력·사용자 디스크 기록의 검증 화면이 아니다. iPhone/Android 키보드와 최종
가독성·광학 승인은 미검증이다. 최신 통합 코드로 렌더 검사 1개와
GitHub Pages release 빌드도 성공했다. 실제 게시 결과는 후속 기록에 남긴다.

## 2026-11-10 · 화면 전체를 한 장으로 넘기기

사용자 피드백으로 본문 안쪽에 한정됐던 전환을 앱의 종이 화면 전체로 넓혔다.
상단 브랜드·본문·하단 도구가 함께 넘어간다. OS 상태 표시·키보드는 전환 대상이 아니다.

변경 파일은 `lib/ui/page_turn.dart`, `lib/ui/workspace.dart`,
`test/page_navigation_test.dart`, `tool/capture_preview_test.dart`와 제품·구조 문서다.
PageTurnView가 Scaffold 본문 전체를 감싸고 떠나는 화면의 마지막 paint layer를
임시 메모리 이미지로 쓴다. 실제 편집기·포커스·저장 리스너는 복제하지 않는다.
메모리 이미지는 전환 종료·중단·dispose 때 해제하며 파일로 저장하거나 업로드하지 않는다.
스냅샷 실패는 저장 오류와 분리해 장식만 생략하며 페이지 이동과 입력은 유지한다.

실행: `flutter run -d chrome --dart-define=WRITING_HUMAN_LOCAL_ONLY=true`.
페이지 추가·이전/다음·하단 넘김·미리보기에서 페이지를 선택하면 전체 전환을 볼 수 있다.

새 코드의 검사:

- `dart format lib test tool/capture_preview_test.dart`: 35개 파일 포맷 완료.
  `flutter analyze --no-pub`: 문제 없음. `flutter test --no-pub`: 43개 통과.
- 새 검사 3개는 390×844·1440×1000과 safe area에서도 장식 영역이 화면
  위부터 아래까지 이어지고 상단·하단을 포함하는지, 이미지 크기 제한, 빠른 역방향
  이동과 편집기 하나 유지, 화면 회전 시 이미지 제거·같은 입력 controller 보존을 확인한다.
- 기존 한글 조합 보호·저장 실패 후 재시도·각 페이지 선택/스크롤 복원 검사도
  새 코드에서 통과했다. 호스트 SQLite 파일 종료/재연결 후 두 쪽의 본문과 마지막
  위치를 복원하는 UI 검사도 포함한다. 이는 실제 폰 프로세스/IME 검증은 아니다.
- 첫 시도에서는 버튼 반응으로 repaint 대기 중인 화면을 제외해 넘김이 빠지는 문제가
  위젯 검사에서 드러났다. 마지막으로 그려진 layer를 읽도록 수정한 뒤 전체 검사를
  다시 통과했다. 분석기의 if 블록 경고도 수정 후 문제 없음으로 확인했다.

`flutter test tool/capture_preview_test.dart --no-pub` 1개와 웹 release 빌드도
성공했다. `artifacts/fullscreen-turn-*.png` 13개를 새 소스로 생성했고 양방향
중간 프레임에서 상단·하단을 가로지르는 종이 휨과 본문·도구를 직접 확인했다.
실제 제품 위젯과 번들 폰트의 테스트 렌더이며 합성 문장·키보드 inset을 썼다.
브라우저/실기기 실행 화면으로 보고하지 않는다. 배포 결과는 후속 항목에 기록한다.
실제 브라우저 조작·기기 IME,
모바일/CanvasKit의 실제 프레임 지연·메모리 사용량, 키보드 전환 성능은 미검증이다.
이 변경에서 iOS/Android 빌드를 실행했다고 보고하지 않는다. 이전 빌드 결과와 구분한다.
공유 작업 공간의 진행 중인 책 상세·장식 변경을 보존하고 배포된 main 기반 별도
체크아웃에서 이번 변경만 검증한다. 기존 hosting 설정·사용자 기록은 변경하지 않는다.

## 2026-11-10 · 페이지 넘김 웹 배포 완료

[Actions 42800541152](https://github.com/namsoon00/writing-human/actions/runs/42800541152)의
소스 `212458ed3618434b034eed34163fc258f90b0543`에서 포맷·분석·테스트·웹 빌드·배포가
모두 성공했다. [웹 앱](https://namsoon00.github.io/writing-human/) 하단의 페이지 추가,
이전/다음, 쪽수 → 미리보기에서 종이 넘김을 사용할 수 있다.
[두 쪽 예시](https://namsoon00.github.io/writing-human/?demo=typeface)는 비영구 합성 데이터다.

기본/예시 HTML, main JS, FontManifest, 실제 개발 TTF, Material 아이콘의
6개 요청이 HTTP 200이었고 로컬 release와 바이트가 일치했다. main.dart.js의
SHA-256은 `538ab05eb0ca4b0231a2c899e9466b0e0dfec6c77508edd4c79b3f2f053ef994`다.
이미 게시된 0.006 개발 서체도 그대로 보존했다. 결과는
`artifacts/page-turn-{build-check,deployment-check}.json`에 있다.

통합 소스의 iOS 시뮬레이터 빌드도 성공했다. 실제 UI 확인은 Mac 잠금과 Work의
브라우저 사용 비활성화로 진행하지 못했다. 설정을 바꾸거나 다른 제어 수단으로
우회하지 않았다. 13개 화면 PNG는 새 제품 위젯의 Flutter 테스트 렌더이며
브라우저/실기기 실행 화면으로 보고하지 않는다. 실제 기기 IME·전환 성능은 미검증이다.
기존 비공개 Sites의 project_id·접근 범위와 사용자 기록을 변경하지 않았다.

## 2026-11-10 · 종이를 넘기는 페이지 추가·이동

변경 파일:

- `lib/ui/page_turn.dart`, `pages_sheet.dart`: 곡선 종이 넘김과 본문 미리보기.
- `lib/ui/workspace.dart`, `writing_chrome.dart`: 쪽수·이전/다음·추가·하단 좌우
  넘김, 시트를 닫은 후 전환, 한글 조합·저장 실패·계정 변경 보호.
- `lib/ui/paper.dart`, `editor.dart`: 편집기와 전환 미리보기의 여백 공유.
- `lib/data/library_controller.dart`: 명시적인 빈 쪽 보관과 다음 쪽 번호 계산.
- `lib/data/demo_store.dart`: 비영구 예시의 첫 기록에 실제 두 쪽을 제공.
- `test/page_navigation_test.dart`, `test/data/editor_disk_test.dart`,
  `tool/capture_preview_test.dart` 및 제품·구조 문서.

실행: `flutter run -d chrome --dart-define=WRITING_HUMAN_LOCAL_ONLY=true`.
하단 페이지 추가를 누르면 종이가 휘어 넘어가며 새 쪽이 나타난다. 이전/다음
또는 하단 쪽수 영역의 좌우 넘김으로 이동한다. 쪽수 → 미리보기에서 쪽 선택과
‘한 쪽 더’를 사용할 수 있다. 본문은 기존 선택·스크롤 동작을 유지한다.

이번 소스의 검사:

- `dart format lib test tool/capture_preview_test.dart`: 35개 파일, 변경 없음.
  `flutter analyze --no-pub`: 문제 없음. `flutter test --no-pub`: 40개 통과.
- 새 위젯 검사 7개: 빈 쪽 추가·복원, 전환 중 실제 편집기 하나와 즉시 입력,
  각 쪽 선택 영역·스크롤 복원, 미리보기 종료 후 이동, 조합 입력 중 이동 금지,
  동작 줄이기, 저장 실패 후 재시도, 하단 넘김과 본문 드래그 분리를 확인했다.
- 호스트 실제 SQLite UI 검사를 확장했다. 첫 쪽 본문·선택 영역·스크롤 710을
  저장하고 둘째 쪽 작성 후 DB 연결을 종료/재연결했다. 둘째 쪽과 마지막 위치가
  복원되고 이전 쪽으로 이동하면 첫 쪽 본문·선택 영역·스크롤도 복원됐다.
  메모리 저장을 디스크 검증으로 계산하지 않았다.
- `flutter test tool/capture_preview_test.dart --no-pub`: 1개 통과. 실제 제품
  위젯·번들 글꼴·Material/Cupertino 아이콘·종이 소재로 13개 프레임을 렌더한다.
  `artifacts/page-turn-{forward-middle,backward-middle,overview,new-page,desktop}.png`
  등을 직접 확인했다. 합성 문장과 테스트 키보드 inset이며 실제 브라우저/폰
  실행 캡처가 아니다. 초기 캡처의 Material 아이콘 폰트 누락을 수정해 재생성했다.

페이지 변경은 별도 체크아웃에서 검증했다. 병행 작업에서 이미 원격 main에
게시된 서체 확장 커밋 `9150f6f`를 받아 보존한 뒤 포맷·분석·40개 검사를
다시 통과했다. 공유 작업 공간의 미게시 서체/기록 모델 변경을 섞거나 덮어쓰지 않았다.

미검증: 실제 브라우저·iOS/Android 한국어 IME와 키보드, 모바일 애니메이션
프레임 성능, OS 강제 종료, 실제 두 기기의 동기화. 넘김 소리·자동 쪽 나누기는
추가하지 않았다. 통합 소스의 웹 release 빌드와 iOS 시뮬레이터 빌드도 성공했다.
시뮬레이터 설치·실행 검증과는 구분한다. 배포 결과는 후속 항목에 기록한다.

## 2026-11-10 · 전체 한글 쓰는 인간체 웹 게시 완료

[Actions 42799991684](https://github.com/namsoon00/writing-human/actions/runs/42799991684)에서
소스 `9150f6f1d1a5db7832682e9d01450bb9fa4664a5`의 포맷·분석·테스트·웹 빌드·배포가 성공했다.
배포 대상만 분리한 로컬 검사에서도 포맷·분석·테스트 33개와 release 빌드가 통과했다.
다른 기능의 진행 중 변경은 이 배포에 포함하지 않았다.

[웹 앱](https://namsoon00.github.io/writing-human/)에서 Aa → 글꼴 → 쓰는 인간체 · 개발 중을
선택하면 현대 한글 11,172자·자모·영문·숫자를 지원하는 0.006을 사용한다.
[서체 예시](https://namsoon00.github.io/writing-human/?demo=typeface)는 합성 데이터다.
기존 글꼴 선택은 유지한다.

실제 기본/서체 예시 HTML, FontManifest, TTF, 메타데이터, main JS의 6개 요청이 HTTP 200이었다.
TTF는 742,856바이트, SHA-256
`1b7c824ece6e653e9e2d72751346b1b703fd3a6e695171a9a62f60e2e21044f0`으로 로컬과 동일했다.
메타데이터의 revision=0.006·hangul_syllables=11172를 확인했다. 실제 main JS 해시
`3313e3135065aeeab830da5a1a1b6f4e049ac2ad8be715b0e242faf9317aa881`도 로컬 release와 일치했다.
결과는 `artifacts/typeface/v006/web-deployment-check.json`, 빌드 기준은 `web-build-check.json`에 있다.

이는 배포·HTTP·동일 파일 확인이며 실제 브라우저 타이핑·iPhone/Android 키보드·가독성
검수는 이번 게시에서 수행하지 않았다. 최종 광학 검수 전까지 개발 중 표기를 유지한다.
기존 비공개 Sites의 project_id·접근 범위와 사용자 기록은 변경하지 않았다.

## 2026-11-10 · 전체 한글 서체 웹 반영 준비

기존 GitHub Pages의 main을 별도 체크아웃으로 열고 서체 관련 변경만 적용했다.
현대 한글 11,172자·자모·영문·숫자를 지원하는 0.006 TTF를 기존 Flutter family에
연결하며 기본/기존 글꼴 선택과 사용자 기록을 유지한다. 실제 적용은 Aa → 글꼴 →
쓰는 인간체 · 개발 중, 즉시 확인용 합성 예시는 `?demo=typeface`다.

앱 번들 TTF SHA-256: `1b7c824ece6e653e9e2d72751346b1b703fd3a6e695171a9a62f60e2e21044f0`.
`dart format lib test tool/capture_preview_test.dart tool/render_full_typeface_test.dart`: 변경 없음.
`flutter analyze --no-pub`: 문제 없음. `flutter test --no-pub`: 배포 대상 코드에서 33개 통과.
`node tool/build_github_pages.mjs /writing-human/`: release 빌드 성공.
FontManifest 등록·빌드 TTF 해시·새 지원 범위 안내 문자열을 확인했다.
실제 배포 결과는 완료 후 후속 기록에 남긴다. 기존 소유자 비공개 Sites의
project_id·접근 권한과 다른 기능의 진행 중 변경은 이 배포에서 변경하지 않는다.
실제 브라우저·모바일 키보드/가독성 검증과 HTTP·빌드 검증은 구분한다.

## 2026-11-10 · 개발 서체 포함 웹 배포 확인

[Actions 42795999490](https://github.com/namsoon00/writing-human/actions/runs/42795999490)에서
소스 `28884e22f860c815722c0b6a52712e6b8698a6bf`의 분석·테스트·빌드·배포가 성공했다.
즉시 확인용 합성 예시는 https://namsoon00.github.io/writing-human/?demo=typeface 이다.
실제 기록에는 Aa → 글꼴 → 쓰는 인간체 · 개발 중을 선택하면 저장·복원된다.

기본/서체 예시 HTML, main JS, FontManifest, 실제 TTF, 서체 메타데이터,
나눔명조 7개 요청이 HTTP 200이었다. 제공 JS의 SHA-256
`80d8cefcb784c30122d69b81dd558c0226c4e44f7ab763bc381ec2dee54e657e`가
로컬 release와 일치했다. FontManifest의 WritingHumanDevelopment 등록과
배포 TTF의 SHA-256 `eda1b102b1d09cf322fa625bc25f1826333486142b6098570188690a99d83a2e`가
원본과 동일함을 확인했다. `artifacts/typeface-deployment-check.json`에 기록했다.

이는 실제 서체 파일을 포함한 배포 확인이며 브라우저 조작·실기기 IME 검증은 아니다.
한글 111자 개발판이고 나머지는 나눔명조 등으로 표시한다. 기본/기존 선택을 자동
변경하지 않으며 데모를 사용자 영구 저장 검증으로 보고하지 않는다.

## 2026-11-10 · 실제 앱에 쓰는 인간체 개발판 연결

사용자가 실제 적용을 요청해 한글 111자 개발 TTF를 앱에 연결했다. 완성 서체로
표시하지 않으며 `쓰는 인간체 · 개발 중` 선택지와 대체 표시 범위를 명시했다.

변경 파일:

- `assets/fonts/WritingHumanDevelopment-Regular.ttf`, `-info.json`, `-README.md`,
  `pubspec.yaml`: 원래 제작한 0.005 TTF를 실제 앱 family로 등록했다.
  SHA-256은 `eda1b102b1d09cf322fa625bc25f1826333486142b6098570188690a99d83a2e`다.
  문자 114개 중 완성형 한글은 111개다. 편집 원본과 재생성기는 `design/typeface/`다.
- `lib/ui/paper.dart`, `editor.dart`, `tools_screen.dart`, `writing_chrome.dart`,
  `workspace.dart`: 선택 시 본문·브랜드 제목에 실제 서체를 사용하며 미지원
  글자는 NanumMyeongjo → NanumGothic → 플랫폼 글꼴로 보완한다.
  본문은 실제 TextField이며 문자열·selection·composing을 나눠 다시 쓰지 않는다.
- `lib/data/model.dart`, `demo_store.dart`, `lib/main.dart`, `lib/sync/merge.dart`:
  optional bool `useDevelopmentTypeface`를 저장하고 `?demo=typeface` 합성 예시를
  추가했다. 기존 fontIndex 0–2와 DB 버전 3을 유지하며 기존 선택은 자동 변경하지 않는다.
  병합 시 fontIndex와 개발 서체 선택 여부를 한 선택으로 처리한다.
- `server/index.mjs`, `server/sync.test.mjs`, 앱/폰트/영구 저장 검사와 문서.

실행 방법: 일반 주소에서 Aa → 글꼴 → 쓰는 인간체 · 개발 중을 선택한다.
별도의 `?demo=typeface`는 사용자 기록에 쓰지 않는 즉시 확인용 합성 예시다.
`flutter test tool/capture_preview_test.dart --no-pub`로 화면을 다시 렌더한다.

이번 변경 후 검사:

- `dart format --output=none --set-exit-if-changed lib test tool`: 34개 파일,
  변경 없음. `flutter analyze --no-pub`: 문제 없음.
- `flutter test --no-pub`: 33개 통과. 실제 앱 TTF 해시/로드, 지원 글자의 실제
  윤곽 차이, 미지원 `똠뷁힣ABC2026`의 나눔명조와 동일한 픽셀 렌더를 확인했다.
  이는 전체 자형의 미적 완성도를 보증하는 검사는 아니다.
- 실제 SQLite UI 검사는 도구에서 새 서체 선택 → 한글 composing 입력 →
  본문·선택 영역·스크롤 저장 → DB 종료/재열기 후 같은 본문과 새 서체 선택의
  복원을 확인했다. 호스트 SQLite이며 모바일 실제 키보드 테스트는 아니다.
- 한글 조합 중 서체를 바꿔도 같은 TextEditingController와 composing 값이
  유지됐다. 기존 펜 추적·저장 실패·계정 보호 검사도 통과했다.
- 두 SQLite 파일의 동기화 시뮬레이션에서 새 옵션의 수신·영구 저장, 병합 시
  글꼴 선택과 종이 선택의 독립성을 확인했다. 실제 PC/모바일 서비스 검증과 구분한다.
- `npm run test:server`: 3개 통과. optional bool의 구버전 호환·타입 검사 포함.
- 별도 화면 렌더 1개 통과. `artifacts/typeface-live-{blank,selected,writing,
  pen-stroke,keyboard,resting,tools,collection,desktop}.png`를 새 코드로 만들었다.
  실제 번들 TTF를 FontLoader로 읽은 Flutter 테스트 렌더이며 합성 데이터다.
  폰트를 이미지 생성기로 그린 결과나 실기기 캡처로 보고하지 않는다.
- 동일한 `/writing-human/` base href의 웹 release 빌드와 iOS 시뮬레이터 빌드
  성공. release FontManifest의 family 등록과 TTF 바이트가 원본과 일치함을 확인했다.

초기 메타데이터 생성에서 일반 Python 환경에 fontTools가 없어 중단됐으며,
서체용 venv에서 생성한 후 포맷·분석·전체 검사를 다시 실행한 통과 결과만 기록했다.

미검증: 실제 브라우저·iOS/Android IME, 실제 모바일 폰트 판독성, 전체 한글·
자모 조판·숫자·라틴 자형·힌팅·최종 광학 간격. 미지원 글자의 나눔명조 대체를
쓰는 인간체 자체 지원으로 계산하지 않는다. 웹 배포 결과는 후속 배포 항목을 따른다.

## 2026-11-10 · 종이 작성 화면 GitHub Pages 배포 확인

[GitHub Actions 42793174412](https://github.com/namsoon00/writing-human/actions/runs/42793174412)에서
소스 `e9ff3ec2e3499da5fb30091f26ff1f95c26795dc`의 포맷·분석·테스트·웹 빌드와
Pages 배포가 성공했다. 공개 주소는 https://namsoon00.github.io/writing-human/ 이다.

기본/예시 HTML, bootstrap, main JS, 새 잉크 소재, 면지와 나눔명조 7개 요청이
모두 HTTP 200이었다. 제공 main.dart.js의 SHA-256
`64ec5ca456940abbe238e691c472598434001d57518ee0cc495b11958d6232a3`가
로컬의 동일 base href release 빌드와 일치하고 새 잉크 이미지도 소스와 일치했다.
`artifacts/paper-deployment-check.json`에 결과를 보관했다.

이는 새 코드의 배포·파일 검증이며 실제 브라우저 타이핑이나 실기기 IME
검증이 아니다. GitHub Pages는 계속 기기 내 저장용 미리보기이며 기존 Sites의
비공개 project_id/접근 범위를 유지한다. 기록 저장 구조와 키는 변경하지 않았다.
아래의 로컬 구현 단위 기록 이후 이번 원격 배포를 완료했다.

## 2026-11-10 · 개발 계획 첫 구현 단위: 연속된 종이 작성 화면

최신 시안을 실제 Flutter 작성 화면에 반영했다. 이번 단위는 디자인 요소와
작성 화면의 구현이며 백업·복원·설치형 계정 동기화까지 완료한 단계는 아니다.

변경 파일:

- `lib/ui/paper.dart`: 종이 #F7F2E8, 브랜드 잉크 #70472F, 본문 #302C27,
  은은한 면지와 왼쪽 안쪽 음영을 한 장의 정적인 배경으로 통합했다.
- `lib/ui/writing_chrome.dart`: 보관함·브랜드·＋, Aa·저장 상태·더 보기/완료를
  실제 위젯으로 분리했다. 아이콘의 접근성 이름과 터치 영역을 유지한다.
- `lib/ui/workspace.dart`, `editor.dart`, `main.dart`: 본문의 별도 종이 카드와
  금박 식물 표식을 제거하고 브랜드/책 이름을 구분했다. 키보드·작은 화면에서는
  여백을 줄이며, 기존 TextEditingController와 저장·동기화 계층은 유지한다.
  입력 리스너에서 본문·selection·composing을 다시 설정하지 않는다.
- `assets/images/ink-mark.png`: 내장 imagegen으로 최신 시안의 작은 잉크
  자국을 참조해 만든 투명 소재. 원본·프롬프트는 `docs/visual-assets.md`에 기록.
- `test/data/editor_disk_test.dart`, `test/widget_test.dart`,
  `tool/capture_preview_test.dart` 및 제품·구조·소재 문서.

실행 방법:

```sh
# 현재 실행 중인 로컬 미리보기와 같은 빌드/서버
node tool/build_github_pages.mjs /
python3 -m http.server 4186 --bind 127.0.0.1 --directory build/github-pages
# 개발 실행이 필요한 경우
flutter run -d chrome --dart-define=WRITING_HUMAN_LOCAL_ONLY=true
```

`http://127.0.0.1:4186/`은 이 Mac의 로컬 저장용 미리보기다. root base href로
빌드했으며 원격 GitHub Pages나 비공개 Sites 배포를 갱신하지 않았다.
기존 hosting project_id/접근 범위와 사용자 저장 데이터는 수정하지 않았다.

이번 변경 후 실행한 검사:

- `dart format --output=none --set-exit-if-changed lib test tool`: 33개 파일,
  변경 없음. `flutter analyze --no-pub`: 문제 없음.
- `flutter test --no-pub`: 31개 통과. 새 SQLite UI 검사는 새 화면의
  보관함 → 책 만들기 → 한글 composing 값 입력 → 긴 본문 확정 → 선택 영역과
  스크롤 710 저장 → 실제 DB 연결 종료·재열기 → 화면 재생성 흐름을 수행했다.
  본문·책 연결·페이지 ID·선택 영역·스크롤·나눔명조 복원을 확인했다.
  이는 호스트 SQLite 파일과 Flutter 위젯의 결합 검사이며 iOS/Android
  실제 키보드나 프로세스 강제 종료 검사가 아니다.
- 기존 입력·저장 실패·펜 추적 검사와 함께 320×640, 시스템 글자 배율 2,
  280px 키보드 inset에서도 같은 본문 controller와 조작 가능한 영역이
  유지되고 overflow가 없음을 확인했다. 실제 OS 키보드 대신 test input을 사용했다.
- `flutter test tool/capture_preview_test.dart --no-pub`: 1개 통과.
  합성 데이터로 실제 제품 위젯과 번들 나눔 글꼴·종이·잉크 소재를 렌더했다.
- `node tool/build_github_pages.mjs /`: 로컬 저장용 웹 release 빌드 성공.
- `flutter build ios --simulator --no-codesign --no-pub`: 성공.
  `build/ios/iphonesimulator/Runner.app` 생성. 설치·실행·실기기 검증과 구별한다.
- 로컬 HTTP 검사에서 HTML·bootstrap·main JS·잉크/종이/나눔명조 자산 6개가
  모두 200이었다. 제공한 새 잉크 파일의 SHA-256이 소스와 일치했다.
  `artifacts/paper-v1-preview-check.json`에 기록했다. HTTP 검사는 타이핑 검사가 아니다.

화면 확인:

- `artifacts/paper-v1-{blank,writing,pen-stroke,keyboard,resting,tools,collection,desktop}.png`
  8개를 새 코드로 생성하고 직접 확인했다. 모바일 390×844와 데스크톱
  1440×1000 논리 픽셀, PNG는 2배 해상도다. keyboard 화면은
  키보드 높이만 모사한 상태이며 OS 키보드를 그린 캡처가 아니다.
- 실제 컴퓨터/브라우저 실행 확인을 시도했으나 Mac 잠금과 Work 설정의
  로컬 브라우저 비활성화로 접근하지 못했다. 설정 변경이나 다른 UI 제어 수단으로
  우회하지 않았다. 위 PNG는 Flutter 테스트 렌더이며 실제 브라우저·실기기
  실행 화면으로 보고하지 않는다. 이번 결과를 과거 시안 이미지로 대체하지 않았다.

미검증·후속 범위: 실제 iPhone/Android 한국어 IME와 키보드 전환·백그라운드·
강제 종료, Android 빌드, 실제 브라우저 타이핑·새로고침, 설치형 계정 인증과
실제 PC·모바일 양방향 동기화, 백업·복원과 소리. 장문·대량 기록의 저장 성능도
별도 점검이 필요하다. 개발 중인 쓰는 인간체는 제품에 연결하지 않았으며
현재 본문은 나눔명조다. 사용자 글꼴·종이·펜 선택 값과 DB 구조는 유지했다.

## 2026-11-10 · 단순한 UX와 기획 이미지의 룩앤필

- [GitHub Actions 42740934395](https://github.com/namsoon00/writing-human/actions/runs/42740934395)에서 소스 26fedeaabb6dcab65e84db42025a62d2703cd41f의 분석·테스트 30개·빌드·배포가 성공했다. 기본/예시 HTML, 면지/만년필 자산이 HTTP 200이었으며 제공 main.dart.js의 SHA-256 9716d882acb787d86ed3c930c19bea2a87fb9acd2c633df81c3cfa1d78d5441a가 로컬 검증 빌드와 일치했다. writing-surface 표식도 확인했다. artifacts/brand-deployment-check.json에 기록했다. 이는 HTTP/파일 검증이며 실제 브라우저 타이핑 검사로 보고하지 않는다.
- 원본 첨부 브랜드 보드와 새 Flutter 렌더를 비교했다. 종이빛·브라운·그린·포도빛·블루 팔레트, 면지의 결, 가는 종이 끝, 명조 제목과 작은 금박 식물 표식을 적용했다. 바로 쓰는 진입 흐름, 제어 순서, 저장 구조는 바꾸지 않았다.
- dart format lib tool/capture_preview_test.dart, flutter analyze --no-pub 통과. flutter test --no-pub: 이번 변경 후 30개 통과. 첫 한글 입력의 편집기 유지·저장 실패·복원·독립 도구·펜/조합 보호 검사를 포함했다.
- node tool/build_github_pages.mjs /writing-human/: 새 release 웹 빌드 성공.
- flutter test tool/capture_preview_test.dart --no-pub: 렌더 검사 1개 통과. 390×844 및 1440×1000의 새 brand-*.png에서 빈 종이, 작성/펜, 키보드 inset, 도구, 보관함과 넓은 화면을 확인했다. 실제 번들 글꼴/소재와 메모리 예시 데이터의 Flutter 렌더이며 실제 브라우저·실기기 캡처가 아니다.
- 실제 기기의 색 표현·한국어 키보드 및 실제 브라우저 조작은 이번 룩앤필 변경에서도 미검증이다. 완전한 픽셀 일치나 개발 중인 쓰는 인간체 제공을 주장하지 않는다. 웹 빌드/배포 결과는 게시 후 별도로 기록한다.

## 2026-11-10 · 바로 쓰는 종이 UX

- [GitHub Actions 42732777232](https://github.com/namsoon00/writing-human/actions/runs/42732777232)에서 소스 80ddcb5d75e93449a5824e1333c77ebe3dbebe3c의 분석·테스트 30개·release 빌드·Pages 배포가 성공했다. 공개 URL의 기본/예시 HTML, UI 나눔고딕 및 면지 자산이 HTTP 200이었다. 실제 제공 main.dart.js의 SHA-256 905485076443d1c821900ed124f294e6634f97da5f1b8558e0ba8e62f95b9bba가 로컬 검증 빌드와 일치했고 writing-surface 표식, 사진 배경/계정 API 경로 미포함을 확인했다. artifacts/calm-deployment-check.json에 기록했다. 이는 게시·파일 확인이며 실제 브라우저 실행 확인과 구분한다.
- dart format lib test tool/capture_preview_test.dart 및 flutter analyze --no-pub 통과. flutter test --no-pub: 이번 개편 후 30개 통과.
- node tool/build_github_pages.mjs /writing-human/: 새 정적 release 웹 빌드 성공. 실제 공개 URL 배포와 파일 일치는 게시 후 따로 확인한다.
- 첫 진입에서 바로 입력창이 보이고, 열기/포커스만으로는 저장·빈 기록 생성이 발생하지 않는 것을 확인했다. 첫 한글 composing 입력으로 기록을 만들 때 TextEditingController와 TextEditingValue가 그대로인 것을 검사했다. 실제 입력 후에는 자동 저장·다시 열기·마지막 페이지/선택 영역 복원을 확인했다. 위젯의 저장소는 메모리이며 아래 실제 파일 검사와 구분한다.
- 실제 임시 SQLite 파일에서 빈 초안 무생성 → 첫 한글/emoji 기록 저장 → 같은 기록을 새 책에 묶기 → 닫고 새 연결로 재열기 후 ID·본문·선택 영역 보존을 추가 확인했다.
- UI 검사에는 쓰고 나서 새 책으로 묶을 때 빈 기록이 추가되지 않음, 새 종이를 여러 번 열어도 빈 기록이 늘지 않음, 원문을 먼저 저장한 빈 본문 복원, 첫 저장 실패 시에도 같은 편집기와 조합 범위 유지, 한 시트의 독립 도구 설정, 계정 변경/로그인 만료 보호를 포함했다. 실제 PC·모바일 로그인 동기화 검증과 구분한다.
- flutter test tool/capture_preview_test.dart --no-pub: 별도 렌더 확인 1개 통과. 실제 번들 글꼴/소재로 390×844의 빈 종이·작성·펜 반응·가상 키보드 inset·도구 시트·보관함과 1440×1000 작성면을 확인했다. artifacts/calm-*.png는 Flutter 테스트 런타임/메모리 예시 데이터이며, 실제 브라우저나 실제 키보드 캡처가 아니다.
- 컴퓨터가 잠겨 있고 Work의 로컬 브라우저 제어가 비활성화되어 실제 브라우저/실기기 조작과 화면 캡처는 진행하지 못했다. 다른 제어 수단으로 우회하지 않았다. 실제 기기의 키보드·글자 크기·빠른 입력 성능과 사용성 관찰은 미검증이다.

기존 JSON/SQLite 구조와 저장 기록을 보존한다. 새 사용자의 본문은 Regular로 시작하지만, 기존 저장된 글꼴과 이전 JSON의 기본값은 유지한다. 웹 빌드/배포 결과는 아래 후속 기록 및 이번 최종 보고를 따른다.

## 2026-11-10 · 커서를 따라 쓰는 펜

- [GitHub Actions 42729878343](https://github.com/namsoon00/writing-human/actions/runs/42729878343)에서 소스 0ad93baf6e87833bb5893c364499fa79e8a72524의 분석·테스트 25개·웹 빌드·게시가 모두 성공했다. 공개 주소 https://namsoon00.github.io/writing-human/ 의 새 main.dart.js는 로컬 검증 빌드와 SHA-256이 fe9da4ec2b9405f956710505b7731206b00c44128fed9bbcb53cf34680c44cf6으로 일치했다. penMotion·writing-pen 표식, 정적 호스팅의 계정 API 미포함, 기본/예시 HTML 및 만년필 자산 HTTP 200을 확인했다. artifacts/pen-deployment-check.json에 기록했다. HTTP 확인을 실제 브라우저 타이핑 검사라고 보고하지 않는다.
- dart format lib test tool/capture_preview_test.dart 적용 및 변경 없는 형식 검사, flutter analyze --no-pub 통과. flutter test --no-pub: 25개 통과.
- 새 위젯 검사 3개: 실제 RenderEditable 커서와 펜촉 좌표 비교, 입력 직후 중간 프레임의 이동과 최종 정착, 자동 줄바꿈·개행·커서 탭·터치 통과, 한글 composing/emoji TextEditingValue 보존, 선택 영역 시 숨김, 스크롤로 커서가 가려질 때 숨김, 키보드 inset·가로 화면·글꼴/글자 배율 변경, 움직임 끄기와 OS 동작 줄이기를 확인했다. 실제 모바일 키보드 테스트가 아니다.
- 기존 검사에 펜 움직임 설정의 실제 SQLite 파일 닫기/재열기, 예전 JSON의 기본값, 두 SQLite 기기 + 메모리 원격의 설정 병합, 도구 스위치 변경 후 같은 편집 컨트롤러/본문/선택 영역 유지를 추가했다. 이 검사들을 실제 배포 서버·실기기 동기화 검증으로 보고하지 않는다.
- flutter test tool/capture_preview_test.dart --no-pub: 별도 렌더 검사 1개 통과. artifacts/material-pen-follow.png와 material-pen-stroke.png는 새 코드와 실제 번들 폰트/자산으로 만든 Flutter 테스트 런타임 렌더다. 예시 데이터이며 실제 브라우저 캡처가 아니다.
- node tool/build_github_pages.mjs /writing-human/: 새 release 웹 빌드 성공. 배포의 Actions 결과와 공개 주소 점검은 최종 보고 및 후속 기록을 따른다.
- 현재 컴퓨터가 잠겨 있고 로컬 브라우저 제어가 비활성화되어 실제 브라우저·실기기 조작/화면 캡처는 하지 못했다. 우회 수단을 사용하지 않았다. 실기기의 한글 키보드·빠른 입력 지연·긴 문서 프레임 성능은 미검증이다.

추적 펜은 기본 켜짐이며 쓰기 도구 → 펜 → 펜 움직임에서 끈다. 조합 중에는 위치만 표시하고 보간/흔들림을 멈춘다. 쓰기·종이 넘김 소리는 아직 준비 중이다. 본문·selection·composing을 입력 리스너에서 다시 설정하지 않았다.

## 2026-11-10 · GitHub Pages 게시 완료

- 사용자의 Pages 설정 완료 후 API에서 build_type=workflow 및 https://namsoon00.github.io/writing-human/ 주소를 확인했다. 실행 42727457916의 실패 작업을 재실행했고 Configure Pages, Deploy to GitHub Pages가 성공했다. 배포 소스는 bb82d230d576f452ec077189929c968aef512ca4다.
- 해당 소스의 GitHub Actions에서 포맷·flutter analyze·테스트 22개·release 웹 빌드·github-pages 산출물 업로드가 통과했다. 문서 링크 반영만 추가했으므로 앱 검사와 빌드를 불필요하게 반복하지 않았다.
- 실제 공개 URL의 기본/예시 HTML GET 200, base href=/writing-human/ 및 bootstrap 참조를 확인했다. flutter_bootstrap.js, main.dart.js, 나눔명조 Regular, 면지·아이보리 표지·햇빛 배경 HEAD도 모두 200이었다. artifacts/github-pages-deployment-check.json에 결과를 남겼다. 이 결과는 HTTP/배포 확인이며 브라우저 내 실행을 검증한 것은 아니다.
- 실행 주소는 https://namsoon00.github.io/writing-human/ 이며 예시는 ?demo=reference다. GitHub Pages 버전은 브라우저 로컬 저장만 제공한다. 계정 동기화 Sites와 사용자 기록을 공유하지 않는다.
- 미검증: 브라우저 제어가 비활성화되어 실제 브라우저·실기기 조작/화면 캡처는 이번 게시에서도 수행하지 못했다. 과거 캡처를 새 배포의 실행 결과로 재사용하지 않았다.

## 2026-11-10 · GitHub 저장소 업로드 및 원격 검사

- 두 번째 실행 [42727457916](https://github.com/namsoon00/writing-human/actions/runs/42727457916), 소스 bb82d230d576f452ec077189929c968aef512ca4에서 포맷·분석·테스트 22개, Flutter Pages release 웹 빌드와 github-pages 산출물 업로드가 통과했다. Pages 활성화가 되지 않아 실제 웹 게시 확인은 아직 남아 있다. Settings → Pages → Source를 GitHub Actions로 선택하도록 사용자에게 요청했다. 이 상태를 웹 게시 성공으로 안내하지 않는다.
- 사용자가 namsoon00/writing-human Public 저장소를 생성했다. 환경 PAT의 Git 푸시·Pages 설정 요청은 403이었으나 연결된 GitHub 도구의 파일 쓰기는 성공했다.
- 연결 도구로 37개 바이너리의 Git blob SHA와 99개 텍스트를 확인해 총 136개 소스 파일을 업로드했다. 원격 main의 파일 트리와 로컬 스냅샷은 git diff로 동일함을 확인했다. 토큰·사용자 기록·빌드 산출물은 업로드하지 않았다. GitHub 최초 소스 반영 커밋은 183ea5282a0cca9cd5db87bbf6d659214a3d9295다.
- GitHub Actions 실행 42727127765의 Ubuntu runner에서 포맷·flutter analyze·flutter test가 통과했다. 로그의 실제 결과는 No issues found, 22 tests passed였다. Pages API가 Not Found를 반환해 Configure Pages에서 실패했으며, 이 실행을 게시 성공으로 보고하지 않는다.
- 이후 build에서 먼저 웹 산출물을 준비하고 deploy에서 Pages 설정을 조회하도록 순서를 정리했다. Pages 최초 설정 후 실패한 deploy만 재시도할 수 있다. 최종 실행 결과는 이어지는 기록 및 이번 최종 보고를 따른다.
- 브라우저 제어는 계속 비활성화되어 이번에도 실제 브라우저 화면 캡처를 하지 않았다.

## 2026-11-10 · GitHub Pages 배포 준비

- dart format lib test tool/capture_preview_test.dart: 변경 없음. flutter analyze --no-pub: 문제 없음. flutter test --no-pub: 이번 변경 후 22개 통과.
- node tool/build_github_pages.mjs /writing-human/: Flutter release 웹 빌드 성공. 실제 산출물 build/github-pages의 base href, .nojekyll, bootstrap/main JS, CanvasKit, 나눔명조와 새 종이/표지/배경 자산 존재를 확인했다. 컴파일된 JS에 세션·기록 API 및 ChatGPT 로그인 경로 문자열이 없는 것도 검사했다. 정적 검사를 실제 브라우저 실행이라고 보고하지 않는다.
- GitHub Actions YAML은 로컬 파서에서 읽혔고 build/deploy 작업을 확인했다. Node 빌드 스크립트 구문 검사와 git diff --check도 통과했다. 실제 GitHub Actions 실행·업로드·Pages 게시 검증은 아직 하지 못했다.
- GitHub 연결 계정은 namsoon00, 저장소 조회는 404였다. 저장소 생성 요청은 HTTP 403 Resource not accessible by personal access token으로 거절됐다. 브라우저 제어는 비활성화되어 대체 조작도 할 수 없었다. 저장소 생성/접근 권한을 사용자에게 요청했다. 미게시 주소를 운영 링크로 안내하지 않는다.
- 이번 작업에서 실제 브라우저·실기기 화면 캡처는 수행하지 않았다. 과거 UI 캡처를 새 Pages 앱의 실행 결과로 재사용하지 않았다.

기존 Sites의 project_id, 비공개 범위, Worker/D1 배포 산출물은 변경하지 않았다. Pages는 별도의 정적 빌드이며 기기 간 계정 동기화는 제공하지 않는다. 절차는 docs/github-pages.md에 기록했다.

## 2026-11-09 · 종이 질감과 분위기 보강

이번 소재·화면 변경 후 새로 실행한 결과다.

- dart format lib test tool/capture_preview_test.dart 적용 및 변경 없는 형식 검사 통과. flutter analyze --no-pub: 문제 없음.
- flutter test --no-pub: 22개 통과. 한글 조합·선택 영역·스크롤 보존, 저장 오류, 실제 SQLite 파일 재열기와 이전, 독립 도구 설정, 동기화 병합·계정 보호 등의 회귀 검사다. 메모리 원격 어댑터 검사를 실제 서버 동기화로 보고하지 않는다.
- flutter test tool/capture_preview_test.dart --no-pub: 별도 렌더 확인 1개 통과. 실제 번들 글꼴과 이미지로 390×844의 책장·책 상세·필사·글꼴·종이·펜 및 1440×1000의 넓은 화면을 확인했다. Flutter 테스트 런타임이며 예시 데이터다. 사용자 저장소는 열지 않았다.
- artifacts/material-{shelf,book,writing,fonts,paper,pen,desktop}.png는 위 위젯 렌더 결과다. 실제 브라우저나 실기기 실행 화면으로 보고하지 않는다. 테스트 기본 설정에서 생기는 단색 그림자 대신 실제 그림자를 렌더하고, 확인 후 디버그 설정을 복원한다.
- npm run build: Flutter 웹 자산과 기존 동기화 Worker 빌드 성공. 새 면지·아이보리/블루 표지·햇빛 배경을 자산에 포함했다. 기존 project_id, D1 바인딩, 소유자 비공개 접근을 유지해 배포한다.
- 현재 컴퓨터는 잠겨 있고 Work 설정에서 로컬 브라우저 제어도 비활성화되어 실제 앱/브라우저 조작·캡처는 진행하지 못했다. 다른 제어 수단으로 우회하지 않았다.

미검증: 새 소재의 실제 iOS/Android·모바일 브라우저 성능과 한국어 키보드 조작, 실제 PC·모바일 로그인 동기화 전체 흐름. 첨부 이미지의 개발 중 서체를 복제하거나 제공하지 않았으며 실제 나눔명조를 사용한다. 완전한 픽셀 일치 검증은 수행하지 않았다. 배포 완료와 URL은 이번 작업의 Sites 결과 및 최종 보고를 따른다.

## 2026-11-09 · PC·모바일 웹 동기화

이번 변경에서 다시 실행한 결과다. 이전의 화면·테스트 결과로 새 동기화 검증을 대신하지 않았다.

- dart format 적용, flutter analyze --no-pub: 문제 없음.
- flutter test --no-pub: 22개 통과. 기존 기능 외에 두 개의 실제 SQLite 파일을 사용한 기기별 기록·기준 버전 보존, 오프라인 본문 충돌 사본과 수렴, 동시 새 페이지 번호 충돌, 전송 도중 추가 입력, IME와 포커스 보호, 마지막 위치의 반복 덮어쓰기 방지, 명시적 기존 기기 기록 가져오기와 원본 보존, SQLite v2→v3 이전, HTTP 계정 일치 헤더와 세션 변경, 로그인 만료·계정 변경 UI 보호를 확인했다. 이 중 원격 저장소가 메모리인 테스트는 실제 배포 서버 검증과 구분한다.
- Node 서버 테스트 2개 통과. 실제 SQLite 파일 재열기, 계정별 행 분리, 버전 조건부 갱신, 잘못된 구조·출처·계정 변경 요청 거절. Node SQLite 어댑터를 사용했으며 Cloudflare 실서버라고 보고하지 않는다.
- 실제 로컬 Wrangler Worker + D1 HTTP 통합 검사 1개 통과. 독립 HTTP 요청의 같은 합성 계정에서 본문·선택 영역 읽기, 오래된 쓰기 409, 다른 합성 계정의 자료 분리, 위조 사용자 헤더와 다른 출처 요청 거절을 확인했다. 프런트엔드 루트 HTML 응답도 HTTP 200이었다. 실제 브라우저 두 대의 조작은 아니다.
- npm run build: Flutter 웹 자산 + 동기화 Worker 빌드 성공. flutter build ios --simulator --no-codesign --no-pub 성공. iOS 빌드는 설치형 앱의 계정 동기화를 검증한 결과가 아니다.
- 실행 화면: 현재 Work 설정에서 로컬 브라우저 사용이 비활성화되어 이번 버전의 실제 브라우저 조작·캡처는 수행하지 못했다. 다른 브라우저 제어 수단으로 우회하거나 설정을 바꾸지 않았다. artifacts/sync-widget.png는 실제 Flutter 위젯을 테스트 런타임에서 렌더한 미리보기이며, 표시된 계정과 동기화 상태는 합성 데이터다. 실제 브라우저·실서버 화면이라고 보고하지 않는다.
- 배포는 동일한 기존 Sites ID와 비공개 접근을 유지한다. 배포 결과와 개인 기록을 읽지 않는 readiness/정적 자산/인증 거절 점검 결과는 최종 보고 및 artifacts/sync-deployment-check.json을 따른다. 검증용 합성 필사 문장은 로컬 서버에만 썼다.

미검증·미구현: 실제 PC·모바일 브라우저의 ChatGPT 로그인 후 양방향 조작, 실제 한국어 키보드 및 강제 종료, 큰 계정 기록의 장기 부하. 설치형 iOS·Android 앱의 계정 인증은 아직 연결하지 않았으며 로컬 저장을 유지한다. 백업 파일 내보내기와 펜 반응·소리도 후속 범위다. 서버 스냅샷 요청은 2 MiB까지이며 초과 시 로컬 원본을 보존하고 오류를 표시한다.

## 2026-11-09 · 첨부 이미지 UI 개편

이번 변경에서 다시 실행한 결과다. 이전 검증을 새 버전 결과로 대신하지 않았다.

- dart format: 적용. flutter analyze --no-pub: 문제 없음.
- flutter test --no-pub: 10개 통과. 초기 저장/복원·IME·오류 처리 7개와 함께 실제 SQLite v1→v2 이전 후 본문·커서·스크롤 보존, 종이/펜/글꼴/즐겨찾기/원문 재열기, 이전 웹 JSON 호환, 도구 선택 시 기존 편집 컨트롤러·본문·선택 영역 유지 항목을 검증했다. 기존 좁은 화면 테스트에는 844×390 가로 화면도 추가했다.
- 웹의 예시 책장은 사용자 저장소와 분리된 메모리 저장소다. 표지/문장/쪽수는 첨부 이미지 외관을 확인하는 예시이며 사용자의 실제 기록이라고 표시하지 않는다.
- 실제 브라우저에서 이전 버전 localStorage의 책 1권과 2개 페이지가 그대로 보이는 것을 확인했다. 새 검증 노트를 만든 뒤 한글 본문 작성 → 나눔고딕 선택 → 미색지 선택 → 블루 잉크 선택 → 새로고침을 수행했고 본문, 종이빛, 잉크빛, 글꼴, 마지막 페이지와 저장됨 표시가 복원됐다. 이 데이터는 localhost에만 존재한다.
- 390×844 실제 브라우저에서 책장·책 상세·필사·종이·글꼴 5개 화면을 확인했고 최종 5개 캡처를 나란히 합친 artifacts/reference-overview.jpg를 만들었다. 캡처를 새로 그리거나 앱 목업으로 대체하지 않았다.
- 실제 화면 캡처는 artifacts/reference-*.jpg, 저장 복원 확인은 artifacts/redesign-persistence.jpg에 보관한다. 예시 캡처와 실제 저장 검증 캡처를 구분한다.
- 새 버전 flutter build web --release --no-wasm-dry-run --no-web-resources-cdn --output dist --no-pub 및 flutter build ios --simulator --no-codesign --no-pub 성공. 실기기 실행과 구별한다. 비공개 Sites 배포 결과는 최종 보고를 따른다. 배포용 소스와 정적 출력은 같은 커밋으로 패키징한다.

미검증: 실제 iOS/Android 한글 키보드, 실제 모바일 브라우저, 모바일 프로세스 강제 종료·재시작, 스토리지 할당량과 대용량 성능. 펜 반응·소리와 백업·복원은 아직 구현하지 않았다. ‘쓰는 인간체’는 개발 중인 잠금 항목이며 실제 폰트로 제공하지 않는다.

---

## 초기 구현 때의 기록 (아래는 이전 결과)


2026-11-09. 이 저장소에서 새로 실행한 결과만 기록했다. 기존 프로토타입의 테스트 결과는 사용하지 않았다.

## 통과

- Flutter 3.41.2 / Dart 3.11.0, macOS 26.6.2.
- flutter analyze --no-pub: No issues found.
- flutter test --no-pub: 7개 통과.
  - 실제 임시 SQLite 파일에 책·기록·2개 페이지 저장 → 연결 종료 → 새 연결로 열기. 한글·emoji·빈 본문 덮어쓰기·마지막 페이지·선택 영역·스크롤 326.5 복원.
  - 책 없는 기록을 기존 책에 묶은 뒤 페이지 ID와 본문 유지.
  - 지원하지 않는 버전·손상 JSON·잘못된 활성 페이지 거부.
  - 위젯에서 책 만들기 → 한글 composing 값 전달 → 조합 영역 변형 없음 → 선택 영역과 본문 저장 → 위젯 재생성으로 복원. 이 테스트의 저장소는 메모리이며 실제 기기 키보드 테스트가 아니다.
  - 저장 실패 표시 → 재시도로 최신 본문 저장. 메모리 저장소의 오류 주입 테스트.
  - 390×844 화면에서 긴 본문 스크롤 340→710 저장 및 위젯 재생성 후 710 복원. 320 높이의 키보드 inset을 주어 overflow 없음.
  - 읽기 실패 시 복구 화면을 표시하고 저장을 시도하지 않음.
- flutter build web --release --no-wasm-dry-run --no-web-resources-cdn --output dist --no-pub: 성공.
- 정적 서버 http://127.0.0.1:4173 HTTP 200.
- 브라우저 실제 조작: 빈 책장 → 책 생성 → 한글 본문 입력 → 저장됨 → 새로고침 후 같은 본문 표시. 두 번째 페이지에 긴 한글 본문 입력 → 하단 스크롤 → 새로고침 후 2/2 페이지와 화면에 보이는 28~35행 위치 유지.
- 브라우저 390×844에서 필사 화면과 책장 전환 확인. 데스크톱에서는 1280×720으로 확인.
- 실제 실행 화면은 artifacts/editor-desktop.jpg, artifacts/editor-mobile.jpg, artifacts/scroll-before-reload.jpg, artifacts/scroll-after-reload.jpg에 보관한다. 사용자 기록과 함께 커밋하지 않는다. 캡처의 문장은 검증을 위해 직접 입력한 문장이다.

## 빌드/배포 진행 상태

- flutter build ios --simulator --no-codesign --no-pub: 성공. build/ios/iphonesimulator/Runner.app 생성. 실기기 실행 검증과 구별한다.
- 비공개 웹 배포의 완료 여부와 URL은 이번 작업 최종 보고 및 Sites 배포 결과를 따른다. 소스와 정적 빌드는 같은 Git 커밋으로 패키징한다.
- GitHub 새 저장소 생성: 토큰에 repository 생성 권한이 없어 HTTP 403 Resource not accessible by personal access token. 브라우저는 로그인 화면. 로컬 Git과 Sites 비공개 소스 저장소는 GitHub와 구별한다.

## 미검증 또는 후속 범위

- 실제 iPhone·Android의 한국어 IME, 받침 수정·빠른 연속 입력·선택 편집·백그라운드 전환·강제 종료.
- Android SDK 라이선스 일부 미동의 상태로 Android 빌드/실기기 테스트를 진행하지 않았다. 약관 자동 동의는 하지 않았다.
- Safari·Firefox, 실제 모바일 브라우저 및 시크릿 모드, 웹 저장 할당량 초과의 실제 재현, 여러 탭 충돌, 대용량 라이브러리 성능.
- 모바일 프로세스를 실제 종료·재실행한 전체 E2E 검증. SQLite 파일 재열기 테스트 및 브라우저 새로고침과 구분한다.
- 종이·펜·글꼴 선택, 백업·복원, 소리·펜 반응, 설치형 오프라인 웹 캐시는 아직 구현하지 않았다.

## 2026-11-11 · 한 쪽에 여러 구절 쓰기

- Flutter 3.41.2 격리 체크아웃에서 전체 Dart 포맷 검사(71개 파일), `flutter analyze --no-pub`, `flutter test --no-pub`(96개), `node --test server/sync.test.mjs`(8개)를 통과했다.
- Flutter 위젯 테스트에서 빈 줄 터치 → 여백의 추가 버튼 → 원문·출처 입력 → 같은 쪽 저장, 쓰는 위치에 따른 원문 열기, 원문을 닫은 뒤 입력기와 선택 영역 유지, 마지막 줄에서 다음 쪽을 열고 남은 원문 이어 쓰기를 확인했다. 한글 조합 중 원문 진입 차단과 기존 본문·스크롤 보존도 확인했다.
- 호스트의 실제 SQLite 파일로 v4 데이터를 v8로 이전하고 본문을 보존한 뒤 구절 원문·출처를 저장하고 파일을 다시 열었다.
- `node tool/build_github_pages.mjs /writing-human/`로 같은 Flutter 코드의 웹 release 빌드를 생성했다. 기존 비공개 Sites 설정은 그대로 유지했다.
- Chrome 390×844 터치 에뮬레이션의 release 빌드에서 짧은 글에 다음 쪽 버튼이 숨는 것, 같은 쪽에 둘째 구절 추가, 전체 화면 원문 문단 이동, 새로고침 뒤 브라우저 localStorage 복원을 확인했다. 확인에는 합성 기록을 사용했다.
- iOS·Android 실기기 키보드와 설치형 앱의 저장 동작, 비공개 Sites 환경의 D1 동기화는 이번 변경에서 검증하지 않았다.

## 2026-11-11 · 책에 원문을 등록하고 종이에서 바로 쓰기

- Flutter 3.41.2 격리 체크아웃에서 Dart 포맷 검사(72개 파일), 정적 분석, Flutter 테스트 95개, 원문 화면 캡처 테스트 1개, 서버 테스트 9개, 웹 release 빌드를 완료했다.
- 위젯 테스트에서 한 책에 원문 두 개를 등록하고 다른 필사에 이어서 사용했다. 다른 책의 원문 제외, 중복 일치 대기, 원문 중간 일치, 한글 조합 상태 유지, 패널 닫기 뒤 입력기·커서·스크롤 보존을 확인했다. 구절에 붙였던 원문과 출처만 적어 둔 항목도 원문 목록에서 확인했다.
- 호스트 실제 SQLite 파일로 v4 → v9 이전과 기존 본문·구절 메타데이터를 확인하고, 책과 책 없는 기록의 원문을 저장해 재열었다. Flutter 입력기와 호스트 SQLite를 결합한 테스트에서도 책 원문을 등록하고 파일을 다시 열었다. 동기화 단위 테스트는 두 기기에 등록한 원문을 모두 보존했다.
- Chrome 390×844 터치 에뮬레이션에서 배포용 release로 책 상세 원문 등록, 본문 입력, 일치한 원문 패널 열기, 닫은 뒤 커서 유지, 새로고침 뒤 원문과 본문 복원을 확인했다. 확인에는 합성 기록을 사용했다.
- iOS·Android 실기기 키보드와 설치형 앱, 비공개 Sites의 D1 동기화는 이번 변경에서 검증하지 않았다. 기존 비공개 호스팅 설정을 유지했다.
- 원문 버튼으로 포커스가 먼저 이동하는 경우를 위젯 테스트에 추가했다. 패널을 닫으면 쓰던 입력기가 키보드 입력을 다시 받고 같은 커서 위치에서 이어 쓴다.

## 2026-11-11 · 하단 원문 등록과 한 단어부터 밑글씨

- Flutter 3.41.2 격리 체크아웃에서 Dart 포맷 검사(72개 파일), 정적 분석, Flutter 테스트 96개, 원문 화면 캡처 테스트 1개를 통과했다.
- 책에 원문이 없을 때 하단 버튼으로 등록 화면에 바로 들어갔다. 원문이 있는 경우에는 일치한 대목을 읽는 패널에서 원문을 추가했다. 같은 책의 등록 목록과 쓰던 본문·커서가 보존됐고, 패널을 닫은 직후 입력을 이어 갔다.
- 단어 전체가 원문의 한 곳과 일치하면 이어지는 밑글씨를 계산했다. 단어 일부, 한 원문 안의 반복, 여러 원문의 중복, 한 글자로 된 온전한 단어를 각각 검사했다. 한글 조합·사진 등록·공유 수신의 기존 검사도 통과했다.
- iOS·Android 실기기와 비공개 Sites 배포는 이번 검증 범위에 포함하지 않았다.

## 2026-11-11 · 원문 여백의 연필 메모

- Flutter 3.41.2 격리 체크아웃에서 Dart 포맷 검사(71개 파일), 정적 분석, Flutter 테스트 98개, 서버 테스트 9개를 통과했다.
- 원문 패널에서 밑줄을 남기고 메모를 작성·수정했다. 한글 조합이 진행 중이면 저장을 쉬고, 저장 실패 뒤 입력을 유지해 재시도했다. 저장 뒤 원래 편집기·선택 위치·입력 연결을 복원했다. 작은 화면과 키보드 높이 조건도 Flutter 위젯으로 검사했다.
- 호스트 실제 SQLite 파일을 v4에서 v9로 이전한 뒤 원문의 메모와 밑줄을 저장하고 다시 열었다. 이전 필사 본문과 줄별 원문·출처도 보존했다. 동기화 단위 테스트는 한 메모의 양쪽 동시 수정 내용을 보존했다.
- iOS·Android 실기기 입력, 비공개 Sites의 실제 동기화는 검증하지 않았다. 기존 비공개 호스팅 설정을 유지했다.
- 웹 release 빌드를 만들고 Chrome 390×844 터치 에뮬레이션에서 메모 작성·저장, 필사 입력 재개, 새로고침 뒤 원문과 메모 복원을 합성 기록으로 확인했다. 작성 중과 저장 후 화면을 캡처했다.

## 2026-11-11 · 원문 쪽지 목록과 노트 여백의 느낀 점

- Flutter 3.41.2 격리 체크아웃에서 Dart 포맷 검사(71개 파일), 정적 분석과 Flutter 테스트 99개를 통과했다.
- 같은 책의 원문 두 개에서 각각 쪽지 모양과 색을 적용하고 사이의 구분표 한 개를 확인했다. 원문 읽기에는 책의 종이 색·결·제본과 글꼴, 연필 겹밑줄과 색을 확인했다. 원문 미리보기의 줄바꿈을 정리한 뒤에도 펼친 원문 본문은 보존했다.
- 노트에서 메모 편집을 바로 열고, 조합 중 저장 차단과 실패 후 재시도, 저장 뒤 본문 입력기와 커서 유지, 이전 줄의 메모 표시를 확인했다. 노트와 원문에서 같은 메모를 쓰고 고쳤다.
- iOS·Android 실기기 입력과 비공개 Sites 환경은 이번 검증 범위에 포함하지 않았다.

## 2026-11-11 · 필사 줄 아래에 붙는 손글씨 메모

- Flutter 3.41.2 격리 체크아웃에서 Dart 포맷 검사(73개 파일), 정적 분석과 Flutter 테스트 100개를 통과했다.
- 저장된 원문 밑줄을 필사 본문의 위치로 연결했다. 위젯 테스트에서 해당 줄 바로 아래에 메모가 나타나고, 스크롤을 따라 이동하며, 기준 줄이 화면을 벗어나면 숨는 것을 확인했다. 다음 줄의 본문과 겹칠 때는 같은 줄 옆의 연필 표시를 확인했다.
- 노트의 메모를 열어 한글을 조합하는 동안 저장을 차단했다. 저장 실패 후 입력을 보존해 재시도했고, 저장 뒤 원래 입력기와 선택 영역을 복원했다. 본문 및 편집기 크기와 이전 원문 메모를 보존했다.
- iOS·Android 실기기 입력과 비공개 Sites 환경은 이번 검증 범위에 포함하지 않았다.

## 2026-11-13 · 또렷한 입력 위치

- Flutter 3.41.2 격리 체크아웃에서 Dart 포맷 검사(73개 파일), 정적 분석과 Flutter 테스트 100개를 통과했다.
- 입력 위치를 읽어 펜 색의 불투명한 6px 점으로 표시한다. 위젯 테스트에서 입력을 멈춰도 크기와 색의 농도를 유지하고, 줄바꿈·커서 이동·스크롤·키보드 높이·글자 크기 변경을 따라가는 것을 확인했다. 잉크 반응 끄기와 동작 줄이기에서도 점을 유지하고 글자 효과를 쉬었다. 선택 영역과 한글 조합 값도 보존했다.
- 웹 release 빌드를 만들었다. iOS·Android 실기기 입력과 비공개 Sites 환경은 이번 검증 범위에 포함하지 않았다.
- Chrome 390×844 터치 에뮬레이션에서 합성 기록으로 같은 글·펜·종이를 사용해 이전 공개 버전과 새 release를 캡처했다. 1.3초 멈춘 뒤에도 일반·잉크 반응 끄기·동작 줄이기 세 경우 모두 같은 색의 점을 확인했다. 종이를 눌렀을 때 커서가 이동하고 본문은 보존됐다.

## 2026-11-14 · 원문 등록 화면과 시·문장 검색

- 변경한 Dart 파일 포맷, Flutter 3.41.2 격리 체크아웃의 `flutter analyze --no-pub`와 `flutter test --no-pub`, GitHub Pages 웹 release 빌드를 통과했다.
- 위젯 테스트에서 제목 검색의 위키문헌 요청과 무관한 제목 제외, 구절 검색의 인용구 요청, 출처만 입력, 복사한 구절과 출처 입력 및 기존 초안 교체 확인을 검증했다.
- Chrome 390×844 터치 에뮬레이션에서 원문 읽기·등록 화면의 제목과 닫기 버튼 배치, 실제 위키문헌의 ‘서시’ 검색 결과, 외부 원문 열기, 클립보드 구절과 출처 등록을 합성 기록으로 확인했다.
- iPhone·Android 실기기, iOS Safari 및 인앱 브라우저의 클립보드 권한은 검증하지 않았다.

## 2026-11-14 · 작품 제목 검색과 작가 페이지

- 격리 체크아웃에서 전체 Dart 포맷 검사(98개 파일), Flutter 정적 분석, Flutter 테스트 130개와 GitHub Pages 웹 release 빌드를 통과했다.
- 위젯 테스트에서 띄어쓰기가 다른 제목 검색, 시집의 무관한 하위 작품 제외, 정확한 제목 우선 배치와 작가 검색을 확인했다. 실제 위키문헌 API로 ‘진달래 꽃’에 해당하는 개별 작품, ‘별헤는밤’에 해당하는 판본 두 개, ‘윤동주’ 저자 페이지, ‘귀천’ 제목 검색의 빈 결과를 확인했다.
- iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.

## 2026-11-14 · 위키문헌 원문 미리보기

- 격리 체크아웃에서 Dart 포맷 검사(99개 파일), Flutter 정적 분석과 테스트 132개를 통과했다.
- 위젯 테스트에서 검색 결과를 열 때 판본을 요청하고, 연을 역순으로 선택해도 원문 순서와 줄바꿈을 유지하는지 확인했다. 선택하지 않은 연과 페이지 머리말은 빠졌고, 작품명·작가·판본 링크가 등록 초안에 들어갔다. 기존 외부 링크 및 클립보드 등록 흐름도 확인했다.
- 한국어 위키문헌 Action API에서 지원 판본 4개의 페이지·판본 ID 및 PD-old-70 표시를 확인했다. iOS·Android 실기기는 검증하지 않았다.

## 2026-11-14 · 원문에서 바로 담을 수 있는 시 35편

- 위키문헌 API에서 새로 추가한 윤동주·김소월·이상화 작품 31편의 원문 영역, 작가, 페이지·판본 ID 및 PD-old-70 표시를 확인했다. 여러 판본이 나란히 실린 작품은 현대어 판본의 위치를 지정했다.
- 위젯 테스트에서 검색 전 작품 목록, 해당 판본 요청, 다른 판본 제외, 전체 담기의 줄바꿈과 기존 등록 초안 경로를 검증했다.
- Android와 iOS 실기기는 이번 검증 범위에 포함하지 않았다.

## 2026-11-14 · 바로 담기와 웹 검색

- Dart 포맷과 Flutter 정적 분석, 원문 가져오기 위젯 테스트 24개를 통과했다. 기본 바로 담기 목록에 검색 입력이 없는지, 웹 검색과 목록을 오가도 검색 결과가 유지되는지, 외부 원문 결과에 복사 안내가 붙는지 확인했다.
- 웹 검색에서 미리보기 지원 작품은 구절을 직접 담고, 외부 원문 결과는 기존 클립보드 등록을 사용한다. iOS·Android 실기기는 검증하지 않았다.

## 2026-11-15 · 오타가 나도 직접 고른 원문 이어 보기

- Dart 포맷과 Flutter 정적 분석을 실행했다. 위젯 테스트에서 오타가 난 상태의 남은 밑글씨, 한글 조합 중의 미리보기 위치, 오타 수정과 다시 열기 뒤의 원문 및 입력 보존을 확인했다.
- iOS·Android 실기기 키보드와 실기기 화면은 검증하지 않았다.

## 2026-11-15 · 긴 원문 전체를 밑글씨로 보기

- 32줄과 400글자 이상인 합성 원문에서 전체 밑글씨 레이아웃, 본문이 비어 있을 때의 세로 스크롤, 본문과 선택 유지, 다시 열 때 스크롤 복원을 Flutter 위젯 테스트로 확인했다.
- iOS·Android 실기기 키보드와 실기기 화면은 검증하지 않았다.

## 2026-11-15 · 원문과 다른 글자 확인

- Flutter 비교 테스트에서 글자 대체, 이모지 삽입, 누락 뒤 다시 맞는 구절, 남은 밑글씨를 확인했다. 위젯 테스트에서 한글 조합 중에는 새 점선이 생기지 않고, 확정 뒤 점선을 누르면 원문 글자가 표시되며 직접 고치면 점선이 사라지는지 확인했다.
- iOS·Android 실기기의 입력과 터치는 검증하지 않았다.

## 쓰는 인간 도장 아이콘과 장서표

- 배포 소스 격리 체크아웃에서 Dart 포맷 검사 109개 파일, Flutter 정적 분석,
  테스트 142개 및 GitHub Pages 웹 release 빌드를 통과했다.
- iOS 앱 아이콘 파일, Android 기본·적응형 아이콘 및 웹 설치 아이콘은 먹갈색 도장으로
  교체했다. 브라우저 탭의 favicon 파일과 주소는 유지했다.
- iOS 시뮬레이터용 빌드를 설치해 iPhone 17 Pro 홈 화면에서 도장 글자와
  테두리가 표시되는 것을 육안 확인했다. Android Debug APK를 패키징해
  적응형 XML과 밀도별 아이콘을 확인했다. iOS·Android 실기기 및 Android
  홈 화면에서의 표시 여부는 검증하지 않았다.

## 장서표 하단의 도장

- 격리 체크아웃에서 Dart 포맷 검사와 Flutter 정적 분석을 통과했다. 합성
  장서표에서 압화 위치가 오른쪽·왼쪽·가운데일 때 각각 도장이 소유자 이름
  아래 왼쪽에 있고 압화와 겹치지 않는 것을 위젯 검사로 확인했다.

## 2026-11-15 · 책 꾸미기 진입 위치

- 책 상세에서 ‘책 꾸미기’는 상단 ‘책 더 보기’에 둔다. Flutter 위젯 테스트에서 목차 본문에 책 꾸미기 버튼이 없고, 더 보기에서 기존 표지·내지 설정을 열어 저장할 수 있는지 확인한다.
- iOS·Android 실기기는 이번 변경에서 검증하지 않았다.

## 앞표지 뒤 장서표

- 앞표지와 장서표를 넘겨보는 동안 이전 필사 위치가 유지되고, ‘첫 쪽 펼치기’와
  ‘이어서 쓰기’가 서로 다른 쪽을 여는 것을 격리 체크아웃의 위젯 테스트 및
  합성 책을 사용한 모바일 크기 Chrome에서 확인했다. 실제 SQLite에서 첫 필사
  페이지의 본문·선택·스크롤 보존 경로도 테스트했다.

## 2026-11-15 · 원문 등록과 저장된 원문 검색 배치

- 원문 목록의 검색은 밑칠 필터와 같은 조작 영역에서 열고, 원문 등록은 제목 줄에 둔다. Flutter 테스트는 두 버튼의 위치, 본문·출처 검색, 원문을 읽고 목록으로 돌아올 때 검색어 유지, 320×640 화면에서 글자 배율 1.4의 조작 가능 여부를 확인한다.
- iOS·Android 실기기는 이번 변경에서 검증하지 않았다.

## 런처 도장 크기 축소

- iOS·Android와 웹 설치 아이콘 25개를 이전 파일과 비교해 파일 규격 안에서
  도장만 작아졌는지 확인했다. iPhone 180px 아이콘의 도장 높이는 137px에서
  117px, 웹 192px 아이콘에서는 146px에서 125px로 줄었다.

## 2026-11-15 · 원문 목록 조작과 최신순

- 원문 검색과 밑칠 필터를 한 줄에 배치하고, 원문 목록을 등록 시각의 내림차순으로 표시한다. Flutter 테스트에서 두 조작의 위치, 날짜가 있는 원문과 이전 원문의 순서, 검색·필터와 동기화에서의 등록 시각 보존을 검사한다.
- Node 동기화 검증 테스트를 실행했다. iOS·Android 실기기는 이번 변경에서 검증하지 않았다.

## 2026-11-15 · 책 꾸미기의 쪽 장식 탭

- 책 꾸미기에서 표지·내지, 책 장식, 쪽 장식 탭을 분리했다. Flutter 위젯 테스트로 320×640 화면에서 글자 배율 2일 때 탭별 항목, 상단 미리보기, 탭을 다시 열었을 때 펼친 항목을 확인한다.
- iOS·Android 실기기는 이번 변경에서 검증하지 않았다.

## 2026-11-16 · 쪽 전환과 여백 연필 표시

- Flutter 위젯 테스트에 저장된 스크롤이 있는 쪽으로 넘길 때 저장 위치에서 그려지는지, 글줄이 위쪽에서 잘리면 여백 연필이 숨고 메모 데이터는 남는지 검사를 추가했다.
- Chrome 390×844에서 합성 기록으로 처음 스크롤 위치가 423인 쪽에 돌아가는 동작을 검사했다. 드래그 중에는 출발 쪽이 유지되고, 목적지가 열린 직후와 안정화 후의 화면은 같았다. 본문, 선택 영역, 저장 스크롤을 확인했다.
- iOS·Android 실기기와 Safari 실기기에서의 전환은 검증하지 않았다.

## 2026-11-16 · 필사 낭독

- Dart 포맷과 Flutter 정적 분석을 확인했다. Flutter 테스트 154개를 통과했다.
  현재 쪽과 책 전체의 재생 순서, 긴 본문의 분할, 정지·닫기 이후의 재생 취소와 한국어
  음성 설치 안내 후 재시도를 검사했다. Chrome 390×844에서 재생을 모의해 기기 내 한국어
  음성 선택, 쪽 순서, 빈 쪽 건너뛰기와 정지를 확인했다.
- GitHub Pages용 웹, iOS 시뮬레이터, Android 디버그 빌드를 생성했다. 테스트용 Mac의
  Chrome에서 설치된 한국어 음성이 제공되지 않을 때 안내가 표시되는 것을
  확인했다. iOS·Android 실기기와 Safari 실기기의 재생 및 실제 목소리는
  검증하지 않았다.

## 2026-11-16 · 필사 원문 하단 고정

- Dart 포맷 검사, Flutter 정적 분석, Flutter 테스트 154개를 통과했다.
- 위젯 테스트에서 편집을 시작하기 전과 키보드를 열거나 닫은 뒤에도 원문을
  본문 아래에 배치하는 것을 확인했다. 320×640 화면에서 키보드 인셋 290을
  적용해도 하단 원문이 보이며, 긴 원문의 독립 스크롤과 필사 진행에 따른
  이동이 본문·선택·조합을 바꾸지 않는 것을 검사했다.
- GitHub Pages용 웹 빌드를 생성했다. Chrome에서 390×844와 320×430
  화면으로 원문 위치를 확인하고, 작은 화면에서 하단 영역만 터치로
  스크롤해도 저장된 본문·선택·본문 스크롤이 그대로임을 확인했다.
- iOS·Android와 Safari 실기기에서의 키보드와 원문 스크롤은 검증하지 않았다.

## 2026-11-16 · 필사 낭독의 호흡

- Dart 포맷 검사, Flutter 정적 분석과 Flutter 테스트 157개를 통과했다.
  행·연의 경계, 긴 인용문의 닫는 따옴표, 쪽 사이의 쉼과 쉼 중 정지를 검사했다.
- GitHub Pages용 웹 빌드를 생성했다. Chrome 390×844에서 한국어 음성 엔진을
  모의해 문장부호, 재생 속도, 행·연·쪽의 쉼 길이와 쉼 중 정지를 확인했다.
- iOS·Android 및 Safari 실기기의 음색과 억양은 청취 검증하지 않았다.

## 2026-11-20 · 원문 특수문자 정리

- 배포 체크아웃에서 Dart 포맷 검사, Flutter 정적 분석과 Flutter 테스트
  166개를 통과했다. 작업 폴더에서는 앱 소스·테스트 분석과 테스트 167개를 통과했다.
- 따옴표·말줄임표·대시·전각 문자 변환, 그래핌 단위 이모지 제거와 한글·한자·
  외국어·줄바꿈 보존을 검사했다. 조합 중 정리 금지, 정리 후 새로 입력한 글의
  보존, 되돌리기와 원문 수정의 저장 실패 후 재시도를 확인했다.
- 원문 등록, 사진 인식 결과와 저장된 원문 수정에서 정리를 실행하고 저장하는
  경로를 위젯 테스트로 확인했다. GitHub Pages용 웹 빌드를 생성했다.
- Chrome 390×844와 320×640에서 정리·되돌리기·저장을 확인했다. 저장된 원문은
  정리한 내용이며 필사 본문과 선택 영역은 보존됐다.
- iOS·Android와 Safari 실기기 입력은 이번 변경에서 검증하지 않았다.

## 2026-11-20 · 글자 크기와 종이 위 확대·축소

- 배포 체크아웃에서 Dart 포맷 검사, Flutter 정적 분석과 Flutter 테스트
  172개를 통과했다. 작업 폴더에서는 앱 소스·테스트 분석과 테스트 173개를 통과했다.
- 기본 본문 20, 조절 범위 16–30과 쓰기 도구의 크기 변경을 검사했다. 두 손가락으로
  확대·축소할 때 본문·선택·활성 쪽이 유지되고 한글 조합 중에는 크기를 바꾸지
  않는 것을 확인했다. 실제 SQLite 파일을 닫고 다시 열어 크기가 복원되는 것과
  동기화에서 크기와 글꼴을 독립적으로 병합하는 것을 검사했다.
- 번들 서체를 읽은 Flutter 테스트 렌더러에서 390×844의 기본·최대 크기와 도구
  화면을 확인했다. 320×640에서 기기 글자 배율 2와 최대 크기를 함께 적용해도
  견본과 메뉴가 넘치지 않고 스크롤로 조작할 수 있는 것을 검사했다.
- [GitHub Pages 배포 44656517270](https://github.com/namsoon00/writing-human/actions/runs/44656517270)
  후 Chrome 390×844에서 합성 기록으로 크기 버튼과 두 손가락 터치를 검사했다.
  30으로 확대하고 16으로 축소한 뒤 새로고침해도 크기가 유지됐으며,
  본문과 선택의 시작·끝은 바뀌지 않았다.
- GitHub Pages용 웹 빌드를 생성했다. iOS·Android와 Safari 실기기의 두 손가락
  조작·키보드는 이번 변경에서 검증하지 않았다.

## 2026-11-20 · 원문 쪽지 끼우기

- Dart 포맷 검사와 Flutter 정적 분석, 배포 체크아웃의 Flutter 테스트 175개와
  작업 폴더의 Flutter 테스트 176개를 통과했다. 서버 동기화 테스트 12개를 통과했다.
- 위젯 테스트에서 원문 쪽지를 끼우고, 교체하고, 펼쳐 읽고, 빼는 흐름을 확인했다.
  SQLite 파일을 다시 열어 필사 범위, 출처와 사진 참조를 복원했고, 이전 버전
  파일의 본문이 보존되는 것을 확인했다. 쪽지 제거와 본문 편집의 병합을 검사했다.
- GitHub Pages용 웹 빌드를 생성했다. 모바일 크기 Chrome에서 쪽지를 끼우고
  새로고침한 뒤 사진·본문·출처를 펼쳐 본 다음 쪽지를 뺐다.
- iOS·Android 및 Safari 실기기와 기기 사이의 실제 동기화는 검증하지 않았다.

## 2026-11-20 · 하단 원문 사진의 글자 영역

- Dart 포맷 검사와 Flutter 정적 분석을 통과했다. 배포 체크아웃의 Flutter 테스트
  177개와 작업 폴더의 테스트 178개를 통과했다.
- 페이지의 선택 글줄, 문단 인식에서 고른 단어의 영역 저장, 이전 사진의 수동
  범위 저장을 검사했다. 원문 본문 변경과 범위 변경의 동기화 병합을 확인했다.
- GitHub Pages용 웹 빌드를 생성했다. 모바일 크기 Chrome에서 합성 세로 사진의
  선택 부분이 하단 너비에 맞춰 보이고 크게 열거나 전체 사진을 다시 볼 수 있음을
  확인했다.
- iOS·Android 및 Safari 실기기는 이번 변경에서 검증하지 않았다.

## 2026-11-20 · 원문 담기에서 카메라 바로 열기

- Dart 포맷 검사와 Flutter 정적 분석, Flutter 테스트 178개를 통과했다.
  카메라 선택 화면을 거치지 않고 촬영을 시작해 한 페이지 인식 결과를
  보여 주는 경로를 위젯 테스트로 확인했다. ‘붙여넣기’와 사진만 담기도 확인했다.
- GitHub Pages용 웹 빌드를 생성했다. Chrome 390×844에서 합성 한글 책 페이지를
  가상 카메라로 비춰 실시간 인식과 ‘현재 화면 읽기’를 실행했다. 두 경로에서 각각
  카메라 스트림을 닫고 인식 결과를 확인한 뒤 글과 원본 사진을 저장했다.
  카메라 권한을 거부한 상태에서는 390×844와 320×640에서 사진을 골라 인식하고
  저장했다.
- [GitHub Pages 배포 44683404271](https://github.com/namsoon00/writing-human/actions/runs/44683404271)
  후 공개 주소에서 Chrome 390×844의 실시간 인식과 320×640의 카메라 권한 거부 시
  사진 선택으로 글과 원본 사진이 저장되는 것을 다시 확인했다.
- 실제 책·카메라의 인식률과 iOS·Android 및 Safari 실기기는 이번 변경에서 검증하지 않았다.

## 2026-11-20 · 책·글·쪽과 원문 용어

- Dart 포맷 검사와 Flutter 정적 분석, Flutter 테스트 179개를 통과했다.
- 목차의 ‘새 글’로 첫 입력을 저장하면 같은 책에 다른 글이 만들어지고 기존 글과 쪽이
  보존되는 것을 확인했다. 쓰는 쪽의 ‘한 쪽 더’는 같은 글에 쪽을 추가하는 것을
  확인했다. 책장 검색, 원문과 사진 저장, SQLite 파일을 다시 여는 기존 테스트도 통과했다.
- GitHub Pages용 웹 빌드를 생성했다. [배포 44696663008](https://github.com/namsoon00/writing-human/actions/runs/44696663008)
  후 공개 웹에서 Chrome 390×844와 320×640으로 책장의 ‘새 책’, 목차의 ‘새 글’,
  ‘쪽 목록’과 ‘담을 책’·‘원문 출처’ 항목을 확인했다.
- iOS·Android 및 Safari 실기기는 이번 변경에서 검증하지 않았다.

## 2026-11-20 · 원문 동작과 화면 문구 규칙

- Dart 포맷 검사와 Flutter 정적 분석, Flutter 테스트 179개를 통과했다.
- 빈 쪽에서 원문을 옮겨 쓰고, 글이 있는 쪽에서는 기존 본문을 보존하며 하단에
  원문을 여는 경로를 확인했다. 담은 사진에 글을 추가하고, 옮겨 쓸 구절을 고르고,
  원문 쪽지를 끼우고, 기록 관리에서 휴지통을 여는 위젯 테스트도 통과했다.
- GitHub Pages용 웹 빌드를 생성했다. 로컬 Chrome 390×844와 320×640에서
  담은 원문 찾기와 새 원문 찾기, 사진에서 글자 읽기, 옮겨 쓸 구절과 원문 쪽지,
  빈 쪽과 글이 있는 쪽의 서로 다른 원문 동작을 확인했다. 쓰기 도구에서 기록 관리와
  휴지통도 열었다.
- [GitHub Pages 배포 44699802229](https://github.com/namsoon00/writing-human/actions/runs/44699802229)
  후 공개 웹의 Chrome 390×844와 320×640에서 두 원문 버튼으로 원문을 열고,
  기록 관리와 휴지통도 확인했다.
- iOS·Android 및 Safari 실기기는 이번 변경에서 검증하지 않았다.

## 2026-11-20 · 여성 F3와 남성 M2 기기 내 낭독

- 변경 Dart 포맷, 앱 소스·테스트 정적 분석, Flutter 전체 테스트 180개,
  서버 테스트 12개를 통과했다. 작업 폴더 전체 분석에는 기존 캡처 도구 경고
  6개가 표시됐으며, 별도 체크아웃 전체 정적 분석은 통과했다.
- 낭독 위젯 테스트에서 여성 F3 기본 선택, 남성 M2 전환, 현재 쪽과 책 전체
  범위, 정지 후 다음 쪽 재생 취소를 확인했다.
- Chrome에서 고정 리비전의 모델을 로컬 브라우저 캐시에 미리 넣고 실제 ONNX
  Runtime으로 합성 한국어 문장의 F3와 M2 WAV를 만들고 Web Audio 재생까지
  확인했다. iOS 26.2 시뮬레이터에서도 캐시를 미리 준비한 검증 앱으로 두 음색의
  실제 WAV 합성을 확인했다. 원격 모델 파일의 브라우저 접근 헤더를 별도로 확인했다.
- Flutter 웹 release, iOS 시뮬레이터 빌드 및 Android debug APK를 생성했다.
  모바일 실기기 청취, 모바일 Safari의 최초 모델 다운로드·재생 및 운영 배포는
  이번 검증에 포함하지 않았다.

## 2026-11-20 · 저장 안내와 고른 구절 미리보기

- Dart 포맷 검사와 Flutter 정적 분석, Flutter 테스트 180개를 통과했다.
- 위젯 테스트에서 저장 실패 안내 뒤 다시 저장하면 입력한 글과 느낀 점이 보존되고,
  사진에서 읽은 글을 검수할 때 고른 구절의 첫 줄이 표시되는 것을 확인했다.
- GitHub Pages용 웹 빌드를 생성했다. 로컬 Chrome 390×844와 320×640에서
  브라우저 저장 실패를 재현하고 입력한 글을 다시 저장했다. 320×640에서 원문
  목록을 통해 읽기 화면을 열어 고른 구절의 첫 줄과 원본 사진이 없을 때의 안내를
  확인했다. 실패한 내용과 다음 행동은 문장 단위로 줄을 나눴다.
- [GitHub Pages 배포 44705505839](https://github.com/namsoon00/writing-human/actions/runs/44705505839)
  후 공개 웹의 Chrome 320×640에서 저장 실패·다시 저장·사진 열기 안내를,
  390×844에서 원문의 선택 구절 미리보기를 다시 확인했다.
- iOS·Android 및 Safari 실기기는 이번 변경에서 검증하지 않았다.

## 2026-11-21 · 사진 원문을 한 칸에서 편집

- Dart 포맷 검사와 Flutter 정적 분석, Flutter 테스트 182개를 통과했다.
- 위젯 테스트로 앨범·촬영·공유·복구한 사진의 자동 인식과 한 입력칸, 고친 글을
  유지한 채 구절 선택을 취소하는 흐름, 인식 실패·사진만 담기·저장 재시도를 확인했다.
  기존 구절 선택의 읽는 순서와 사진 줄 좌표도 검증했다.
- GitHub Pages용 웹 빌드를 생성했다. 로컬 Chrome 390×844와 320×640에서 합성
  한글 사진을 골라 중간 선택 화면 없이 여러 문단이 한 칸에 나타나는 것을 확인했다.
  글을 직접 고치고 담아서 고친 글과 사진 ID가 함께 저장되는 것을 확인했다.
- [GitHub Pages 배포 44813537459](https://github.com/namsoon00/writing-human/actions/runs/44813537459)
  후 공개 웹의 Chrome 390×844와 320×640에서 사진 선택, 자동 인식, 한 입력칸에서의 수정,
  글과 사진을 함께 담는 흐름을 다시 확인했다.
- iOS·Android 실제 촬영과 Safari 실기기는 이번 변경에서 검증하지 않았다.

## 2026-11-21 · 원문을 끼운 자리에서 이어 쓰기

- 배포 체크아웃에서 Dart 포맷 검사, Flutter 정적 분석과 전체 테스트 191개를
  통과했다. 이후 예전 원문의 공백·진행 위치를 포함한 구간 검사 9개와 서버 검증
  13개를 통과했다. 작업 폴더에서도 정적 분석, 원문·구간 검사 52개와 추가 구간
  검사 9개를 실행했다.
- 한 쪽에서 여러 원문을 커서 위치에 끼우고, 앞선 구간으로 돌아가 원문을 전환하는
  경로를 검사했다. 중간에 끼울 때 뒤에 있던 글의 연결을 유지하고, 앞부분 편집에
  따라 경계를 옮기며, 한글 본문·선택·조합은 입력 리스너에서 되쓰지 않는다.
- 실제 SQLite 파일을 닫고 다시 열어 구절·출처와 경계를 복원했다. 백업 복원,
  서로 다른 기기의 본문 편집과 연결 해제 병합, 저장 실패 후 재시도, 원문 수정·
  삭제 후 본문 보존, 기존 원문 쪽지의 유지와 다음 쪽의 남은 구절 연결을 검사했다.
- 번들 글꼴을 읽은 Flutter 테스트 렌더러에서 390×844 화면과 320×640의 글자
  배율 2를 확인했다. GitHub Pages용 웹 빌드를 생성했다.
- [GitHub Pages 배포 44817929321](https://github.com/namsoon00/writing-human/actions/runs/44817929321)
  에서 전체 테스트 192개와 배포가 통과했다. 공개 Chrome 390×844에서 합성 기록을
  사용해 두 원문 끼우기, 직접 입력, 앞선 구간으로 이동, 한 연결만 빼기와 새로고침
  후 복원을 확인했다. 쓴 글과 보관된 원문 두 개는 유지됐다.
- iOS·Android와 Safari 실기기의 입력·키보드는 이번 변경에서 검증하지 않았다.

## 2026-11-21 · 사진 원문에서 선택한 글 담기와 지우기

- Dart 포맷 검사, Flutter 정적 분석, Flutter 테스트 183개를 통과했다.
- 위젯 테스트에서 한글 조합 중에는 범위 동작을 막고, 조합이 끝나면 선택한 글을
  지울 수 있는 것을 확인했다. 지운 뒤 입력 초점과 커서가 유지되고, 직접 고친 글을
  다시 선택해 담으면 선택 범위에 맞춘 사진의 줄 정보와 원본 사진이 남는다.
- GitHub Pages용 웹 빌드를 생성했다. 로컬 Chrome 320×640에서 선택한 글만
  담는 흐름과 범위를 지운 뒤 나머지 글을 담는 흐름을 각각 확인했다. 390×844에서
  직접 고친 글을 다시 선택해 원본 사진과 함께 담았다.
- [GitHub Pages 배포 44816641555](https://github.com/namsoon00/writing-human/actions/runs/44816641555)
  후 공개 웹에서 같은 세 가지 흐름을 반복했다.
- 320×640 Chrome 자동화에서 범위를 지운 직후 가상 키 입력으로 글을 덧붙이면
  저장에 반영되지 않는 경우가 있었다. 지운 뒤의 연속 키보드 입력과 재선택,
  iOS·Android 및 모바일 Safari 실기기는 검증이 남아 있다.

## 2026-11-21 · 원문 화면의 고정 미색 바탕

- Dart 포맷 검사와 Flutter 정적 분석, Flutter 전체 테스트 192개를 통과했다.
- 위젯 테스트에서 크림지를 고른 필사 쪽과 원문 화면의 바탕색을 확인했다.
  원문 목록·읽기·담기·검색과 끼운 원문에서 공통 미색이 표시되고,
  책에 설정한 쪽지 모양과 구분 표시가 적용되는 것을 확인했다.
- 로컬 웹 빌드를 Chrome 390×844에서 열어 회백지와 크림지를 비교했다.
  필사 쪽의 색은 달랐고, 원문 목록·읽기·담기·검색의 동일 위치에서
  두 설정의 배경 픽셀이 일치했다.
- [GitHub Pages 배포 44818352830](https://github.com/namsoon00/writing-human/actions/runs/44818352830)
  후 공개 웹의 Chrome 390×844에서 같은 두 종이를 열어 동일한 결과를 확인했다.
- iOS·Android 실기기와 Safari는 이번 변경에서 검증하지 않았다.

## 2026-11-21 · 사진 원문의 종이에서 구절 선택과 글 고치기

- Dart 포맷 검사, Flutter 정적 분석, Flutter 테스트 198개를 통과했다.
- 위젯 테스트에서 사진의 전체 글이 키보드 없이 열리고, 누른 글자에서 단어가
  선택되며, 손잡이를 끌어 여러 줄의 범위를 고르는 것을 확인했다. 지운 뒤에
  ‘글 고치기’로 들어가 한글을 조합할 때 입력을 보존하고, 종이로 돌아와 다시 고른
  구절을 원본 사진과 맞춘 줄 좌표와 함께 저장했다. 기존 사진 원문의 글 추가와
  저장 재시도도 검증했다.
- GitHub Pages용 웹 빌드를 생성했다. Chrome의 접근성 트리에서도
  실제 터치 좌표로 구절이 선택되도록 종이 영역의 클릭 처리를 분리했다.
- 로컬 Chrome 320×640에서 접근성 트리를 켜고 첫 단어를 눌러 지웠다.
  ‘글 고치기’로 입력을 시작해 새 글을 입력한 뒤, 종이에서 그 단어만 다시
  골랐다. 저장한 글과 사진 ID를 브라우저 저장 데이터에서 함께 확인했다.
- [GitHub Pages 배포 44824685681](https://github.com/namsoon00/writing-human/actions/runs/44824685681)
  에서 포맷·정적 분석·전체 테스트·웹 빌드와 배포를 통과했다. 공개 웹의
  Chrome 320×640에서 사진 선택, 첫 단어 지우기, 키보드로 고치기, 수정한
  단어만 다시 골라 ‘원문만 담기’까지 확인했다.
- iOS·Android 실기기의 터치 손잡이와 모바일 Safari의 소프트 키보드·팝업은
  이번 변경에서 검증하지 않았다.

## 2026-11-21 · 쓰기 도구와 책 주변 동작 배치

- Dart 포맷 검사, Flutter 정적 분석과 전체 Flutter 테스트 199개를 통과했다.
- 위젯 테스트에서 320×640과 시스템 글씨 2배에서 글씨 설정을 열고 글자 크기를
  바꿨다. 소리·잉크·종이 설정의 독립 저장, 한글 편집기와 선택 영역 유지,
  쪽 목록의 책 이동, 책 상세의 꾸미기, 책장 설정의 기록 관리·휴지통·동기화도 확인했다.
- GitHub Pages용 로컬 빌드를 Chrome 390×844와 320×640에서 확인했다.
  쓰기 도구와 글씨 설정, 이 쪽과 책 전체의 낭독 화면, 책 꾸미기,
  책장의 설정과 기록 관리를 열었다. 돌아와 이어서 쓰기를 눌러 같은 쪽과 본문을 확인했다.
- [GitHub Pages 배포 44825172417](https://github.com/namsoon00/writing-human/actions/runs/44825172417)
  후 공개 웹에서도 두 화면 크기로 같은 동선을 확인했다.
- 이번 변경의 낭독 검증은 재생 화면과 범위를 여는 동선까지이며,
  실제 음성 재생·iOS와 Android 실기기·Safari는 검증하지 않았다.

## 2026-11-21 · 글씨 설정 기본 펼치기

- Dart 포맷 검사와 Flutter 정적 분석, Flutter 전체 테스트 202개를 통과했다.
- 위젯 테스트에서 쓰기 도구를 열면 잉크·글꼴 선택이 표시되고, 제목으로 접은 뒤
  쓰기 도구를 다시 열면 글씨 설정이 펼쳐지는 것을 확인했다. 320×640에서 시스템
  글씨를 두 배로 늘린 상태로 글자 크기도 조절했다.
- GitHub Pages용 로컬 웹 빌드를 Chrome 390×844와 320×640에서 열었다.
  글씨 설정의 기본 펼침과 접기·다시 열기, 소리와 효과의 기본 접힘을 확인했다.
- [GitHub Pages 배포 44827371608](https://github.com/namsoon00/writing-human/actions/runs/44827371608)
  후 공개 웹의 두 Chrome 화면 크기에서 같은 동작을 확인했다.
- iOS·Android 실기기와 Safari는 이번 변경에서 검증하지 않았다.

## 2026-11-21 · 필사 중 원문과 원문 담기 정리

- Dart 포맷 검사, Flutter 정적 분석, 전체 Flutter 테스트 208개를 통과했다.
- 위젯 테스트에서 320×640 키보드 레이아웃의 원문 출처 줄을 걷어내고, 원문이
  온전한 글줄 단위로 보이면서 스크롤되는 것을 확인했다. 390×844에서는
  하단 구절을 눌러 연결된 원문과 출처를 확인했다.
- 원문 담기에서 추천 작품 영역을 숨기고, ‘새 원문 찾기’에서 작품 미리보기,
  불러오기 재시도, 구절 선택과 필사 시작을 확인했다.
- GitHub Pages용 로컬 빌드를 Chrome 390×844와 320×640에서 확인했다.
  쓰는 쪽에서 제목이 사라지고 ‘원문’에서 출처가 열리는 것과, 원문 담기에는
  작품 목록이 없고 ‘새 원문 찾기’에서 보이는 것을 각각 확인했다.
- [GitHub Pages 배포 44828721285](https://github.com/namsoon00/writing-human/actions/runs/44828721285)
  후 공개 웹에서도 같은 두 흐름을 확인했다. iOS·Android 실기기는 검증하지 않았다.

## 2026-11-21 · 원문 전체로 필사 시작

- Dart 포맷 검사, Flutter 정적 분석과 전체 Flutter 테스트 209개를 통과했다.
- 위젯 테스트에서 사진에서 읽은 글을 편집한 뒤 전체를 담고 필사하는 흐름,
  사진 확대·영역 재인식·보정 전 결과 복원, 한글 조합 중 저장 대기를 확인했다.
  검토한 시는 전문의 줄바꿈과 출처를 유지한다. 이전에 범위를 지정한 쪽은
  기존 가이드를 이어가고, 새로 연결한 쪽은 원문 전체를 사용한다.
- GitHub Pages용 로컬 웹 빌드의 Chrome 390×844에서 검수용 한글 사진을 실제로
  인식하고 교정한 뒤 원본 사진과 전체 글을 저장해 새 쪽에서 필사를 시작했다.
  320×640에서는 검수용 위키문헌 응답의 모든 연을 한 번에 가져와 같은 흐름을 확인했다.
- [GitHub Pages 배포 44830049559](https://github.com/namsoon00/writing-human/actions/runs/44830049559)
  후 공개 웹의 같은 Chrome 화면 크기에서 두 동선을 다시 확인했다.
- iOS·Android 실기기의 촬영·키보드 및 Safari는 이번 변경에서 검증하지 않았다.

## 2026-11-21 · 필사하는 쪽의 원문은 글만 표시

- Dart 포맷 검사, Flutter 정적 분석과 전체 Flutter 테스트 210개를 통과했다.
- 위젯 테스트에서 키보드를 연 필사 쪽의 원문 글이 왼쪽부터 온전히 표시되고
  사진은 표시되지 않는 것을 확인했다. 한글 조합 상태를 유지했고, 조합을 마친 뒤
  하단 글을 누르면 원문 상세의 사진이 열렸다. 글이 없는 원문은 필사 영역을
  차지하지 않았다.
- 로컬 GitHub Pages 빌드를 Chrome 390×844와 320×640에서 확인했다. 글과 사진을
  같이 담은 원문은 필사하는 쪽에서 글만, 사진만 담은 원문은 상세에서 사진을
  확인했다. 테스트 사진은 합성 파일을 Chrome의 IndexedDB에 보관해서 사용했다.
- [GitHub Pages 배포 44831490940](https://github.com/namsoon00/writing-human/actions/runs/44831490940)
  후 공개 웹에서도 두 원문의 필사 표시와 저장한 사진 열기를 확인했다.
  iOS·Android 실기기는 이번 변경에서 확인하지 않았다.

## 2026-11-21 · 웹 원문 캡처 가져오기

- Dart 포맷 검사, Flutter 정적 분석, 전체 Flutter 테스트 212개를 통과했다.
- 위젯 테스트에서 원문 브라우저와 검색 결과의 캡처 가져오기, 선택 취소,
  인식 실패 뒤 기존 초안과 출처 유지, 두 문단과 사진·원문 주소 저장을 확인했다.
  기존 복사·붙여넣기 경로도 전체 테스트에서 통과했다.
- Chrome 390×844에서는 글자 선택이 꺼진 검수용 웹 원문 화면에서, 320×640에서는
  검색 결과 상세에서 캡처 파일을 골랐다. 실제 웹 OCR로 두 문단을 인식하고
  이미지와 출처를 함께 저장했으며 이미 쓰던 글이 유지되는 것을 확인했다.
- [GitHub Pages 배포 44832395629](https://github.com/namsoon00/writing-human/actions/runs/44832395629)
  후 공개 웹에서도 같은 두 Chrome 크기로 캡처 선택과 OCR, 사진·출처 저장을 확인했다.
- iOS·Android 실제 사진 앱의 선택 동작과 Safari는 이번 변경에서 검증하지 않았다.

## 2026-11-21 · 종이 커서를 입력과 같은 프레임에 표시

- Dart 포맷 검사, Flutter 정적 분석과 전체 Flutter 테스트 212개를 통과했다.
- 위젯 테스트에서 한글 입력과 종이 탭 후 첫 프레임을 캡처했다. 새 위치의
  세로획 픽셀과 이전 위치가 지워진 것을 각각 검사했다. 줄바꿈과 스크롤,
  화면 크기·글꼴 변경, 한글 조합과 이모지, 범위 선택과 포커스를 잃었을 때의
  커서 숨김을 확인했다. 원문 담기의 작은 키보드 화면에서도 조합 글자에 따라
  세로획이 움직이고 입력값이 보존되었다.
- GitHub Pages용 로컬 빌드의 Chrome 390×844와 320×640에서 종이 탭으로
  입력을 열고, 한글 입력과 방향키 이동 후 본문과 커서 위치를 브라우저 저장
  데이터에서 확인했다.
- [GitHub Pages 배포 44833840562](https://github.com/namsoon00/writing-human/actions/runs/44833840562)
  후 공개 웹에서도 같은 두 화면 크기에서 한글 입력과 커서 이동을 확인했다.
  iOS·Android 실기기의 입력 지연과 모바일 Safari는 검증하지 않았다.

## 2026-11-21 · 새 원문 찾기의 터치 입력과 커서

- Dart 포맷 검사와 Flutter 정적 분석, 전체 Flutter 테스트 213개, Node 터치
  테스트 9개를 통과했다.
- iOS 플랫폼 위젯 테스트에서 검색칸 첫 탭으로 입력이 시작되는 것, 글 가운데
  탭으로 커서가 이동하는 것, 한글 조합 중의 값과 선택이 보존되는 것을 확인했다.
- Chrome 320×640에서 실제 터치 이벤트를 보내 ‘새 원문 찾기 → 웹 검색’을 열고,
  검색칸을 눌러 한글을 입력했다. 탭과 방향키로 커서를 옮겨 글을 넣고, 수정한
  검색어가 검색 요청에 사용되는 것을 로컬 웹과 공개 웹에서 확인했다.
- [GitHub Pages 배포 44835885544](https://github.com/namsoon00/writing-human/actions/runs/44835885544)
  를 완료했다. iOS·Android 실기기와 모바일 Safari의 시스템 키보드는 검증하지 않았다.

## 2026-11-21 · 사진 원문에서 글 선택과 사진 범위 바로 고르기

- Dart 포맷 검사와 Flutter 정적 분석, 전체 Flutter 테스트 213개를 통과했다.
- iOS 플랫폼 위젯 테스트에서 글 고치기 중 두 번 눌러 단어 선택, 선택 메뉴 표시,
  선택한 글 수정, 한글 조합 보존, 사진과 원문 전체 저장을 확인했다.
- 원문 확인에서 ‘글자 영역 고르기’를 열어 선택한 범위만 다시 읽고 저장할 때
  원본 사진과 영역 정보가 보존되는 것을 위젯 테스트에서 확인했다.
- 로컬과 [공개 웹](https://namsoon00.github.io/writing-human/)의 Chrome 320×640,
  390×844에 터치 이벤트를 보내 사진 OCR, ‘글자 영역 고르기’ 열기와 취소, 두 번
  눌러 단어를 고쳐 사진과 원문 전체를 저장하는 흐름을 확인했다. 320×640에서
  선택 손잡이를 끌어 범위를 늘린 뒤 수정하고 저장하는 것도 확인했다.
- [GitHub Pages 배포 44840451942](https://github.com/namsoon00/writing-human/actions/runs/44840451942)
  가 성공했다. iOS·Android 실기기와 모바일 Safari는 검증하지 않았다.

## 2026-11-21 · 종이 견본 중심의 쓰기 도구 배포 검증

- 배포 중인 `42ea0ad`에서 별도 체크아웃을 만들고 쓰기 도구 관련 변경만 적용했다.
  `dart format --output=none --set-exit-if-changed lib test tool/capture_preview_test.dart`,
  `flutter analyze --no-pub`, `flutter test --no-pub` 전체 217개를 통과했다.
- `node tool/build_github_pages.mjs`로 기존 `/writing-human/` 경로의 release 빌드를 완료했다.
  GitHub Pages 워크플로와 Sites의 project_id·접근 범위·서버 설정은 변경하지 않았다.
- 종이 견본은 실제 본문과 같은 글꼴·잉크·밑칠 표시 함수를 사용한다. 펜·형광펜 선택은
  도구 화면을 유지하고, 닫으면 같은 본문·커서로 돌아온다. 밑칠 지우기는 형광펜의
  보조 동작이며 색·농도는 현재 책에만, 책 밖에서는 기본 설정에 적용된다.
- iOS·Android 플랫폼 위젯 테스트에서 한글 조합 보호와 밑칠·범위 지우기를 확인했다.
  도구 전환만으로 저장하지 않는 것, 책별 설정 분리, 본문·커서·스크롤·밑칠 보존,
  설정 저장 실패와 재시도, 꺼 둔 밑칠 복원을 확인했다. 새 UI 저장 테스트는 메모리
  저장소를 사용했으며 실제 디스크나 실기기 검증으로 보고하지 않는다.
- 실제 브라우저 조작과 iOS·Android 실기기는 이번 변경에서 검증하지 않았다.
  이 대화에서는 브라우저 접근 도구를 사용할 수 없었다. 배포 완료와 제공 파일 확인은
  후속 검증 기록으로 구분한다.

- [GitHub Pages 배포 44878861329](https://github.com/namsoon00/writing-human/actions/runs/44878861329)가
  소스 `ad1fb27980df9f1605402e91b663a654950deb5a`에서 검사·빌드·게시를 모두 완료했다.
  [공개 웹](https://namsoon00.github.io/writing-human/)의 새 실행 파일이 검증한 로컬
  release와 바이트 단위로 일치했다(SHA-256:
  `d01b190cb58fa77970d7f9eb50cf587612b05fa55698bfdf504f6618225b7915`).
  새 종이 견본·밑칠 농도 키와 버전 쿼리를 확인했고 쓰는 인간체·종이 이미지의
  HTTP 200 응답을 확인했다. 브라우저 조작·실기기 미검증 범위는 위와 같다.

## 2026-11-21 · 도구 선택 위로 이동 · 작은 문장 견본

- 배포본 `7ecdcdd`에서 분리한 체크아웃에 도구 화면 관련 변경만 적용했다.
  Dart 포맷 검사, `flutter analyze --no-pub`, 전체 `flutter test --no-pub` 219개,
  `node tool/build_github_pages.mjs`의 `/writing-human/` release 빌드를 통과했다.
- 도구 선택을 위로 옮기고 아래 견본을 두 줄과 작은 여백으로 줄였다. 기본 본문 크기 20과
  선택한 크기를 유지한다. 일반 세로 화면은 도구·견본을 고정하고 설정만 스크롤한다.
  낮은 화면과 큰 시스템 글씨는 전체 스크롤을 사용하며 텍스트를 잘라 숨기지 않는다.
- 위젯 테스트에서 390×844의 위 44·아래 34 안전 영역 안에 펜 선택·견본·네 글꼴·줄 가이드가
  보이는 것과 견본 높이 110 이하를 확인했다. 320×640에서는 설정 스크롤 중 견본 위치가
  유지되고, 글자 크기를 조절하는 동안 견본만 갱신되며 손을 떼면 저장되는 것을 확인했다.
  기존 본문·선택·스크롤·밑칠 보존 테스트도 통과했다. 새 저장 검사는 메모리 저장소를 사용했다.
- `flutter test tool/capture_tools_test.dart --no-pub`에서 펜·형광펜·밑칠 지우기와
  320×640·시스템 글자 2배 상태의 Flutter 렌더를 확인했다. 이 결과는 브라우저나
  iOS·Android 실기기 검수가 아니다. 공개 웹 배포 결과는 후속 기록으로 구분한다.

- [GitHub Pages 배포 44880009175](https://github.com/namsoon00/writing-human/actions/runs/44880009175)가
  소스 `ce524f4ca63dc4c8f276e839ac699bed8a254872`의 검사·테스트·빌드·게시를 완료했다.
  [공개 웹](https://namsoon00.github.io/writing-human/)의 실행 파일이 검증한 로컬
  release와 바이트 단위로 일치했다(SHA-256:
  `e7d17dfdc8a284005c7498ebd4046540da91881f415bba410dc125cf891ebcf5`).
  위쪽 도구 선택과 설정/전체 스크롤 분기의 식별 키 및 갱신된 버전 쿼리를 확인했다.
  실제 공개 브라우저 조작과 iOS·Android 실기기는 미검증이다. 기존 Sites 설정은 유지했다.

## 2026-11-21 · 원본 사진 화면에서 전체 보기

- Dart 포맷 검사와 Flutter 정적 분석, 전체 Flutter 테스트 219개를 통과했다.
- Flutter 위젯 테스트에서 320×640, 390×844, 900×700 화면으로 기존 선택 영역이
  있는 원문을 열었다. 확대 화면이 저장된 원본 바이트를 표시하고 영역 편집 버튼을
  표시하지 않는 것과, 닫으면 읽던 원문으로 돌아오는 것을 확인했다.
- 사진을 담는 흐름의 ‘글자 영역 고르기’에서 선택한 구역을 다시 인식하고
  저장하는 기존 위젯 테스트도 통과했다.
- Chrome 320×640 로컬 웹과 390×844 공개 웹에서 사진을 가져와 ‘글자 영역
  고르기’를 열고, 원문을 저장한 뒤 전체 사진이 바로 열리는 것을 확인했다.
  두 손가락 터치 이벤트로 확대하고, 닫아 원문으로 돌아왔다.
- [GitHub Pages 배포 44880508158](https://github.com/namsoon00/writing-human/actions/runs/44880508158)
  가 성공했다. iOS·Android 실기기와 모바일 Safari는 검증하지 않았다.

## 2026-11-21 · 지우개를 상단 도구에 함께 표시

- 기존 배포본 `fc258a7`의 별도 체크아웃에서 도구 관련 파일만 수정했다.
  Dart 포맷 검사, `flutter analyze --no-pub`, 전체 `flutter test --no-pub` 219개와
  `/writing-human/` 경로의 웹 release 빌드를 통과했다.
- 상단에서 펜·형광펜·지우개를 바로 고르며 현재 도구 하나만 체크한다. 지우개 선택에
  형광펜 선택을 선행하지 않고, 다시 눌러도 지우개를 유지한다. 형광펜에는 색·농도,
  지우개에는 밑칠만 지우고 글씨는 유지한다는 안내를 표시한다.
- 위젯 테스트에서 320·390 너비의 상단 한 줄 배치, 최소 48px 터치 영역,
  도구별 단일 선택 상태와 접근성 실행 동작을 확인했다. iOS·Android 플랫폼 위젯
  테스트에서 밑칠 범위 지우기와 본문·커서 보존을 확인했다. 설정을 바꾸지 않는
  도구 선택은 저장하지 않으며 기존 책별 설정·저장 실패 재시도 검사도 통과했다.
- 새 검사는 메모리 저장소와 Flutter 테스트 렌더를 사용했다. 이미지는
  `output/tools-eraser-top-20261121/`에 보관했으며 실제 브라우저·실기기 캡처가 아니다.
  실제 공개 웹 조작과 iOS·Android 실기기는 이번 변경에서 검증하지 않았다.

- [GitHub Pages 배포 44896183228](https://github.com/namsoon00/writing-human/actions/runs/44896183228)가
  소스 `24ee5e060e71e9672654615a17671aa97a9c1180`의 검사·테스트·빌드·게시를 완료했다.
  [공개 웹](https://namsoon00.github.io/writing-human/)의 실행 파일이 검증한 release와 바이트 단위로 일치했다
  (SHA-256: `5b0509b9a6d6e52074849b6c7414c0d4fc74c4f6aa0fd3d5de5e97614dd5cbad`). 갱신된 로더·실행 파일의 버전 쿼리도 확인했다.
  실제 공개 브라우저 조작과 iOS·Android 실기기는 미검증이며 기존 Sites 설정은 유지했다.

## 2026-11-22 · 원문 읽기에서 필사로 이어지는 화면

- 배포본 `68371c9`의 별도 체크아웃에 원문 읽기 관련 변경만 적용했다.
  Dart 포맷 검사, `flutter analyze --no-pub`, 전체 `flutter test --no-pub` 220개와
  `/writing-human/` 경로의 release 웹 빌드를 통과했다.
- 원문 본문 → 출처와 작은 사진 → 필사하기로 구성을 정리했다. 출처를 본문 아래에서
  온전히 읽고, 사진을 누르면 선택 영역을 덧씌우지 않은 전체 원본을 확대한다.
  ‘필사하기’는 스크롤 밖의 전체 너비 버튼, ‘필사한 쪽 열기’는 출처 아래 보조 링크다.
- 사용자 의견에 따라 ‘느낀 점 남기기’ 진입점을 제거했다. 기존 메모 데이터는 유지하고
  구절 아래에서 읽고 수정할 수 있다. 위젯 테스트에서 기존 메모의 한글 조합·저장 실패·
  재시도·명시적 내용 지우기와 필사 본문·커서 보존을 확인했다. 새 메모 작성을 요구하지 않고,
  원문 읽기만으로 새 메모를 저장하지 않는 것도 확인했다. 새 저장 UI 검사는 메모리 저장소를 사용했다.
- 320×640·390×844·900×700의 원문/사진 배치와 전체 원본 바이트 보존, 큰 글씨의 긴
  원문을 스크롤해도 필사 버튼이 유지되는 것을 위젯 테스트로 확인했다.
- `flutter test tool/capture_single_source_test.dart --no-pub`를 통과했다.
  직접 쓴 검수 문장과 합성 사진으로 휴대폰·넓은 화면·큰 글씨를 렌더했으며
  `output/source-reading-20261122/`에 보관했다. 이는 Flutter 테스트 렌더이며
  실제 Safari·Chrome 조작이나 iOS·Android 실기기 검수가 아니다.

- 배포 준비 중 들어온 `b9e29ff`의 책 꾸미기 변경을 보존한 버전에 합친 뒤,
  포맷 검사·정적 분석·전체 Flutter 테스트 220개와 release 웹 빌드를 다시 통과했다.

- [GitHub Pages 배포 44961337913](https://github.com/namsoon00/writing-human/actions/runs/44961337913)가
  소스 `3ebd4c40d8823c3f2c77ae53d8e6c9069ff4b41b`의 검사·테스트·빌드·게시를 완료했다.
  [공개 웹](https://namsoon00.github.io/writing-human/)의 실행 파일이 검증한 release와 바이트 단위로 일치했다
  (SHA-256: `f6bbf0d1dc1accaaf3d992c1ca01c65c6276ca5c1b8ffcacfc108f042b8cc2e8`). 본문 아래 출처·사진과 전체 너비 필사 버튼의 식별 키,
  갱신된 버전 쿼리를 확인했다. 실제 Safari·Chrome 조작과 iOS·Android 실기기는
  미검증이며 기존 Sites 프로젝트·비공개 접근 범위·사용자 기록은 변경하지 않았다.


## 2026-11-22 · 1인칭 카페 GitHub Pages 배포 전 검증

- 기존 공개 배포 소스 `64eac7f`에서 별도 체크아웃을 만들어 카페와 연결부만 적용했다.
  최근 게시된 원문 읽기·책 꾸미기 변경을 유지하고 사용자 기록·자격 증명·임시 산출물은
  게시 소스에 포함하지 않았다.
- 배포 체크아웃에서 Dart 포맷 검사, `flutter analyze --no-pub`, 전체
  `flutter test --no-pub --reporter expanded` 238개를 통과했다.
- `node tool/build_github_pages.mjs /writing-human/`의 release 빌드가 통과했다.
  앱의 로컬 저장 구조와 기존 Sites 프로젝트·접근 범위·서버는 변경하지 않았다.
- 카페·카메라 테스트는 1인칭 회전·자리 선택·충돌·동작 줄이기, 한글 조합·본문·선택
  보존과 저장 실패 재시도를 검사한다. 별도의 카페 SQLite 검사는 실제 호스트 임시 파일을
  닫고 다시 열어 본문과 활성 쪽을 복원한다. 메모리 테스트와 실제 파일 검사를 구분한다.
- 로컬 미리보기와 공개 게시 상태를 구분해 주소와 완료 근거를 안내하도록 마케터
  페르소나를 보완했다. 공개 게시 결과는 배포가 끝난 뒤 별도로 기록한다.


## 2026-11-22 · 1인칭 3D 카페 공개 웹 배포 완료

- [GitHub Pages 배포 44963007065](https://github.com/namsoon00/writing-human/actions/runs/44963007065)가
  소스 `79bed25c5b1ae84713c8e69644c906c6c7f7ed72`의 검사·전체 테스트·빌드·게시를 완료했다.
  배포용 체크아웃과 GitHub Actions의 포맷·정적 분석·전체 Flutter 테스트 238개가 통과했다.
- [공개 웹](https://namsoon00.github.io/writing-human/)의 `책장 → 필사 카페` 진입 코드와
  1인칭 공간·일어나기·책 선택·필사 시작 식별 키를 공개 main.dart.js에서 확인했다.
  실행 파일 SHA-256은 `8ba08e7acb81e75d6bf1d2644474f038778fca4cd4134e4351a376df10a2477a`로 검증한 로컬 release와 바이트 단위로 일치했다.
- 목재·정원 이미지, 합성 빗소리와 쓰는 인간체가 HTTP 200이고 로컬 배포 파일과
  바이트 단위로 일치했다. `/writing-human/` 기준 경로와 버전이 붙은 bootstrap·main
  로더를 확인했다. 사용자 기록 저장 구조와 기존 Sites 프로젝트·비공개 접근 범위는 유지했다.
- 이 완료 확인은 공개 파일·배포 상태 검증이다. 실제 공개 브라우저 조작과
  iOS·Android 실기기 성능·빗소리 재생은 이번 배포에서 검증하지 않았다.


## 2026-11-22 · 필사하기는 새 쪽에서 시작

- 원문 화면의 ‘필사하기’는 같은 원문을 쓰던 쪽과 저장된 빈 쪽도 그대로 보존하고,
  같은 글 끝에 새 쪽을 만든다. 원문 전체를 처음부터 표시한다. 미저장 첫 빈 초안만
  그 자체를 새 필사 쪽으로 저장해 불필요한 빈 쪽을 추가하지 않는다.
- ‘필사한 쪽 열기’로 돌아오면 기존 편집기와 본문·선택 위치를 유지한다.
  위젯 테스트에서 기존 쪽 JSON 보존, 같은 원문 재필사의 빈 본문·sourceOffset 0,
  닫히는 화면의 연속 탭으로 쪽을 중복 생성하지 않는 동작을 확인했다.
  새 UI 저장 검사는 메모리 저장소를 사용하며 실제 기기 저장 검사로 보고하지 않는다.
- 최근 카페 변경을 보존한 별도 배포 체크아웃에서 Dart 포맷 검사,
  `flutter analyze --no-pub`, 전체 `flutter test --no-pub --reporter expanded` 238개,
  `node tool/build_github_pages.mjs /writing-human/`의 release 웹 빌드를 통과했다.
  이후 합친 원격 변경은 기존 카페 배포 결과의 문서 기록만 포함했다.
- `flutter test tool/capture_single_source_test.dart --no-pub --reporter expanded`를
  통과하고 휴대폰·큰 글씨의 ‘새 쪽에서 시작해요.’ 안내와 하단 버튼을 렌더로 확인했다.
  이미지는 `output/source-reading-20261122/`에 보관했다. Flutter 테스트 렌더이며,
  실제 Safari·Chrome 조작과 iOS·Android 실기기는 이번 변경에서 검증하지 않았다.
- 네 역할의 페르소나를 검토하고, 기획자의 새 필사/기존 쪽 복귀 구분과 개발자의
  경로 종료 중 연속 탭 검증 기준을 보완했다. 공개 배포 결과는 후속 기록으로 남긴다.

- [GitHub Pages 배포 44963456582](https://github.com/namsoon00/writing-human/actions/runs/44963456582)가
  소스 `4e2f9bf8876658a7583a4cee4c55873d92aba609`의 분석·테스트·빌드·게시를 완료했다.
  [공개 웹](https://namsoon00.github.io/writing-human/)의 실행 파일이 검증한 release와
  바이트 단위로 일치했다(SHA-256:
  `0f9a5b24c129873b6ced20525e0e9a436e71a1adb62a76871ff49cb3b6f87db0`).
  갱신된 로더·실행 파일 버전도 확인했다. 실제 Safari·Chrome 조작과 iOS·Android
  실기기는 미검증이며 기존 Sites 프로젝트·비공개 접근 범위·사용자 기록은 변경하지 않았다.


## 2026-11-22 · 필사 한 번마다 목차 한 항목

- ‘필사하기’는 같은 원문이어도 새 WritingRecord의 첫 쪽에서 시작한다. ‘한 쪽 더’는
  같은 글의 다음 쪽으로 이어지며 원문의 남은 부분부터 표시한다. 기존 글·빈 쪽·원문
  사본은 자동 분할하거나 덮어쓰지 않는다. 책 없는 필사에는 원문 목록도 함께 보존한다.
- 목차·검색·TXT·PDF는 직접 지은 이름 → 원문 출처의 작품명 → 내가 쓴 첫 줄 순으로
  제목을 표시한다. 주소·쪽수만 있는 출처는 제외하고, ‘글 더 보기 → 글 이름 변경’에서
  직접 바꿀 수 있다. JSON의 titleIsManual과 SQLite 14의 title_is_manual로 직접 지은
  ‘필사 N’ 같은 이름도 자동 이름과 구분해 보존한다. JSON 왕복·동기화 병합도 확인했다.
- 승인한 책 상세 시안의 실제 표지 견본·왼쪽 책 이름·목차·하단 이어 쓰기를 구현했다.
  작은 화면과 큰 시스템 글씨에는 장식용 표지를 생략하거나 주 동작을 목록 끝에 두어
  스크롤로 접근할 수 있게 한다. 실제 선택한 표지·내지·제본 설정을 사용한다.
- 별도 배포 체크아웃에서 Dart 포맷 검사(154개 파일), flutter analyze --no-pub,
  전체 flutter test --no-pub --reporter expanded 245개와 release 웹 빌드를 통과했다.
  node --test server/sync.test.mjs 14개도 통과했다. 기존 책 장식 배포 결과를 보존했다.
- 위젯 테스트에서 새 필사/반복 필사의 독립 recordId·첫 쪽·기존 쪽 JSON 보존, 이어 쓰기의
  같은 recordId·남은 원문, 목차의 시작 쪽수·직접 이름 변경·기존 본문과 선택 보존을 확인했다.
  새 UI 저장 검사는 메모리 저장소를 사용한다. 별도로 호스트의 실제 임시 SQLite 파일을
  버전 13에서 14로 올리고 이름을 바꾼 뒤 닫고 다시 열어 제목·수동 표시·본문을 확인했다.
  이 파일 검사는 iOS·Android 실기기 검수가 아니다.
- flutter test tool/capture_book_contents_test.dart --no-pub --reporter expanded를 통과했다.
  390×844·320×568·320×640(큰 글씨)·900×700을 앱의 실제 테마와 자체 검수 문장으로
  렌더했다. 큰 글씨에서 스크롤 후 이어 쓰기 버튼도 접근 가능했다. 산출물은
  output/book-contents-20261122/에 보관했다. Flutter 테스트 렌더이며 실제 브라우저
  조작·휴대폰 Safari·iOS·Android 실기기는 미검증이다.
- 네 페르소나를 검토하고 디자이너의 접근성 배치, 기획자의 필사/글/목차 단위,
  개발자의 수동 제목 보존 기준을 갱신했다. 기존 Sites 프로젝트·비공개 접근 범위와
  사용자 기록은 배포 대상으로 변경하지 않았다. 공개 게시 결과는 후속 기록으로 구분한다.

- [GitHub Pages 배포 44993214109](https://github.com/namsoon00/writing-human/actions/runs/44993214109)가
  소스 `61f12e9059d8a1321a8018b923814a9bb6c3e304`의 분석·테스트·빌드·게시를 완료했다.
  [공개 웹](https://namsoon00.github.io/writing-human/)의 실행 파일이 검증한 release와
  바이트 단위로 일치했다(SHA-256:
  `5e4a5005f72ecd0f39747d8a503e11225ad16f64800f154d58eb3d44c2b0952e`).
  로더와 실행 파일의 버전 쿼리도 갱신됐다. 실제 Safari·Chrome 조작과 iOS·Android
  실기기는 미검증이다. 기존 Sites 프로젝트·비공개 접근 범위·사용자 기록은 유지했다.

## 2026-11-22 · 세워 둔 문구와 바로 고르는 글꼴

- 배포 대상 코드에서 Dart 포맷 검사 153개 파일, Flutter 정적 분석, 전체 Flutter
  테스트 245개가 통과했다. 기존 도구 캡처 도구의 Flutter 렌더도 통과했다.
- 위젯 테스트에서 320px 폭의 글꼴 두 줄과 390px 폭의 한 줄, 세 도구의 세로 그림,
  선택 접근성 상태와 실제 크기 드래그를 확인했다. 견본이 바뀌어도 슬라이더가 같은
  위치에 있었고, 손을 떼기 전에 쓰기가 일어나지 않았다. 글자 크기와 글꼴 변경 후
  기존 글, 커서, 조합 보호를 확인했다.
- 로컬 웹의 Chrome 320×640·390×844에서 글꼴 직접 선택, 크기 25→28 드래그와
  손을 뗀 뒤 저장, 지우개 선택과 펜으로 돌아오기, 기존 쪽의 본문 보존을 확인했다.
- [GitHub Pages 배포 44994516150](https://github.com/namsoon00/writing-human/actions/runs/44994516150)
  가 성공했다. 공개 웹의 Chrome 320×640·390×844에서도 같은 터치 흐름을 확인했다.
  iOS·Android 실기기와 모바일 Safari는 검증하지 않았다.


## 2026-11-22 · 카페 공간 직접 클릭과 보행 구현

- 사용자가 선택한 중간 규모 카페를 8.8×10m, 천장 2.95m의 실제 기하로 배치했다.
  중앙 6인 테이블, 각기 다른 세 창가 책상, 안쪽 자리, 추천 서가·개인 책장·문구대와
  카운터를 구성했다. 생성한 사진 같은 시안 자체를 실행 화면으로 사용하지 않는다.
- 하단 자리 패널·방향 버튼·고정 쓰기 버튼을 제거하고 바닥·책상·노트·서가를 직접
  누르는 경로로 바꿨다. 가장 가까운 면을 고르며 가구를 관통해 대상을 고르지 않는다.
  A* 이동 구간의 가구 회피, 현재 의자 옆으로 일어나기, 이동 중 시선 회전 시 도착
  동작 취소, 동작 줄이기와 잘못된 포인터·카메라 값 거절을 검사했다.
- 기존 글·선택·한글 조합, 다른 책 이어 쓰기, 빈 공간 탐색 시 기록 미생성, 저장 큐
  대기, 저장 실패·명시적 재시도를 검사했다. 서가·문구대 열기만으로도 기록이
  바뀌지 않았다. SQLite 검사는 호스트 OS에서 실제 임시 DB 파일을 닫고 다시 열어
  본문·활성 쪽을 확인했다. 휴대폰 저장·재실행 검사로 확대하지 않는다.
- 번들 목재·정원 텍스처를 읽어 휴대폰 비율로 두 위치×세 pitch×열두 yaw, 총 72개
  자세를 별도 Canvas에 렌더하고 안내 UI 없이 빈 배경과 구분되는 방의 표시를 확인했다.
  iPhone 빈 화면의 원인은 재현·확정하지 못했으며 해결 완료로 표시하지 않는다.
- 원래 공유 작업 폴더의 전체 테스트는 250개 통과·기존 책 상세 문구 검사 1개 실패였다.
  실패는 test/book_details_test.dart:422의 ‘1편 · 1쪽 · 지은이 김소월’ 문구 기대다.
  전체 분석은 기존 artifacts 임시 캡처 파일 경고 6개를, lib·test·tool 분석은 문제 없음을
  보고했다. 다른 작업의 변경을 포함해 배포하거나 이 결과를 전체 통과로 보고하지 않았다.
- 최신 공개 소스 fc78e3e의 별도 체크아웃에 카페 변경과 도구 연결만 적용했다.
  Dart 154개 파일 포맷 검사·전체 분석·전체 테스트 251개가 통과했다. 이후 물체별
  광선 판정을 추가하고 창가 세 자리의 실제 위치를 분리한 최종 카페 검사 25개도 통과했다.
- 390×844와 1200×800에서 입구·중앙 착석 시점의 Flutter 테스트 렌더를 만들었다.
  출력은 output/cafe-spatial-20261122이며 실제 Safari·Chrome·실기기 캡처가 아니다.
  큰 글씨(320×640, 2배)와 저장 실패 안내의 조작 가능성은 위젯 검사로 확인했다.
- CUA 환경이 ‘Local browser access is unavailable for this chat’를 반환해 실제 브라우저
  드래그·터치·키보드·음원·외부 링크와 iOS·Android 성능·발열은 미검증이다.
- 네 역할을 검토하고 브랜드 페르소나의 공간 안 조작·도착 중단 기준을 갱신했다.
  추천 책의 공식 출처와 구체적 동작은 docs/cafe-spatial.md에 기록했다.
  쇼핑·다중 접속·저장 스키마와 기존 Sites 프로젝트·비공개 접근 범위는 변경하지 않았다.
  공개 빌드·게시 결과는 완료 후 별도로 기록한다.


## 2026-11-22 · 공간 직접 이용 카페 공개 게시 확인

- 카페 소스 509fe8de9a68a99a6eb5f30cd3b2315e4d2fd677과 휴대폰 시야·면 경계
  보정 1fe5c08fe2de40bd0d75391d0ee9807be9c41e05를 게시했다. 이후 원문 카드 변경을
  합친 b6f5af6b27d73995a4e35922be0e9f403ceef5b7이 이 카페 파일을 그대로 유지한다.
- 마지막 보정 전 합친 배포 체크아웃의 전체 Flutter 테스트 252개와 정적 분석이
  통과했다. 휴대폰 시야와 벽·바닥 경계 보정 뒤에는 카페 검사 25개·분석·154개
  파일 포맷·웹 빌드·입구와 착석 Flutter 렌더를 다시 확인했다.
- [배포 44995496819](https://github.com/namsoon00/writing-human/actions/runs/44995496819)의
  최신 소스 b6f5af6에서 포맷·분석·전체 테스트·웹 빌드·공개 게시가 모두 성공했다.
  [웹 앱](https://namsoon00.github.io/writing-human/)에서 ‘책장 → 필사 카페’로 들어간다.
- 해당 소스의 로컬 release와 실제 제공 main.dart.js가 바이트 단위로 일치했다.
  SHA-256: 50567cdf5be9a37c558cbd5dab69cbb59c5887b16b757ec795f87505b5ed162c.
  새 HTML → 버전이 있는 bootstrap → 새 main JS 연결과 HTTP 200을 확인했다.
  공개 목재·정원·빗소리·쓰는 인간체도 각각 검증한 파일과 일치했다.
- 실제 브라우저·iOS·Android 실기기 조작·성능·외부 원문 열기는 확인하지 못했다.
  이전 iPhone 빈 화면의 원인은 확정하지 않았으며 해결 완료로 표시하지 않는다.
  생성 시안의 사진 같은 표현과 실제 단순 조명·기하 렌더의 차이는 유지된다.
  Codex 브라우저 패널 열기는 queued로 반환됐으며 실제 화면 검증으로 보지 않는다.
- 기존 Sites 프로젝트 ID·비공개 접근 범위·서버와 사용자 기록은 변경하지 않았다.


## 2026-11-22 · 움직인 뒤 빈 카페와 어두운 화면 수정

- 사용자가 새 iPhone 화면으로 같은 현상을 제보했다. 첨부 사진 중앙은 RGB
  (200,188,164)로 이전 렌더의 빈 배경 (201,188,165)과 거의 같았다. 사용자 사진은
  저장소에 복사하거나 커밋하지 않았다.
- Flutter 3.41.2의 실제 SDK와 캐시된 웹 엔진 코드를 읽어 CkImageShader.dispose가
  원본 Image도 닫는 것을 확인했다. 이전 ‘원인 미확정’ 기록 이후 확인한 원인이다.
- b994bf3 소스에 이미지 수명 검사를 추가해 실제 Chrome·CanvasKit에서 실패를
  재현했다. 첫 paint 직후 `scene image closed by paint 0`, Expected false / Actual
  true로 실패했다. 수정 전 실패 로그는 /tmp/cafe-image-baseline-browser.log다.
- 웹 셰이더에 전용 이미지 복제 핸들을 전달한 뒤 같은 검사가 통과했다. 강화한
  최종 검사는 두 위치×열두 회전, 24회 연속으로 원본 핸들 생존과 실제 픽셀이 빈
  배경과 구분되는 것을 확인했다. /tmp/cafe-image-fixed-browser-final.log에 결과가 있다.
- 최초의 번들 자산을 읽는 웹 위젯 검사 시도는 비동기 자산 메시지를 기다려 중단했다.
  최종 검사는 내장 PNG를 실제 엔진에서 디코딩하는 비-위젯 검사로 바꿨다. 이는
  웹 엔진의 재그리기 회귀 검사이며 Safari의 실제 드래그 재현으로 보고하지 않는다.
- 최신 공개 소스 b994bf3의 별도 체크아웃에서 Flutter 전체 테스트 254개와 정적
  분석이 통과했다. 최종 픽셀 검사를 추가한 파일도 Chrome과 호스트에서 별도로 통과했다.
  Dart 155개 파일 포맷과 GitHub Pages release 빌드도 확인했다.
- 기본 광량·목재 표시색을 높이고 비네트를 줄였으며 상단 검은 막을 밝은 종이색으로
  바꿨다. 390×844와 1200×800의 같은 입구·착석 시점 Flutter 렌더를 확인했다.
  상단 20%를 제외한 PNG 평균 밝기는 입구 폰 99.8→133.3, 착석 87.1→115.1,
  가로 입구 93.7→122.6으로 약 31~34% 증가했다. 실제 디스플레이 밝기·조도 수치가 아니다.
- GitHub Pages 검사에 Chrome 대상 재질 수명 검사를 추가했다. 기존 .openai 프로젝트·
  비공개 접근 범위와 저장·입력·사용자 기록은 변경하지 않았다.
- 디자이너는 종이·통로의 밝기를, 기획자는 기존 직접 클릭 흐름과 저장 보존을,
  마케터는 웹 엔진 검사와 실기기 검증의 구분을, 개발자는 재질 핸들 소유권을 검토했다.
  밝기·원본 수명에 대한 판단을 브랜드 페르소나에 기록했다. CUA 브라우저 접근은
  지원되지 않았고 iPhone Safari 실기기 터치·발열·프레임 속도는 아직 미검증이다.
  배포 결과는 완료 후 별도로 기록한다.


## 2026-11-22 · 카페 재그리기 수정 공개 확인

- [배포 44998375243](https://github.com/namsoon00/writing-human/actions/runs/44998375243)가
  소스 6482b530c9543e6443c79c9c3791950317ee8616의 포맷·정적 분석·전체 테스트·
  Chrome CanvasKit 이미지 수명 회귀 검사·웹 빌드·게시를 모두 통과했다.
- [새 실행 파일로 여는 웹 앱](https://namsoon00.github.io/writing-human/?v=6482b53)의
  HTML·버전 bootstrap·main JS 연결과 각각 HTTP 200을 확인했다. 실제 main JS가
  검증한 로컬 release와 바이트 단위로 일치했다. SHA-256:
  b160bfef2eab54d4707082147f496e61b330567c9759717361a420047b11e0c6.
- 재그리기 시 원본 이미지가 닫히는 결함은 실제 CanvasKit 엔진에서 수정 전 실패와
  수정 후 통과를 확인했다. iPhone Safari 실기기의 실제 터치·프레임 속도·발열을
  확인한 결과로 확대하지 않는다. 기존 Sites 프로젝트·접근 범위·기록은 유지했다.


## 2026-11-22 · 승인한 아이보리 석재 카페 구현

- 사용자가 ‘아이보이 석재가 좋겠어’로 A안을 선택한 뒤 앱 구현을 진행했다.
  [승인 이미지](../design/cafe/20261122/material-study/selected-stone-concept.jpg)와
  [실제 입구](../output/cafe-ivory-20261122/entrance-wide.jpg)·
  [앉은 시점](../output/cafe-ivory-20261122/shared-wide.jpg)을 대조했다.
  실행 이미지는 Flutter 테스트/합성 빈 라이브러리 렌더이며 브라우저·실기기 캡처가 아니다.
- 600×900mm 석재판·3mm 줄눈, 오크/월넛 재질과 부재별 결, 둥근 35mm 상판과
  bevel, 튜브형 등받이·짜임 좌판, 황동 펜던트와 아치 공간을 구현했다.
  정점별 창/펜던트 조명, 간단한 표면 반사, 부드러운 접촉 그림자를 추가했다.
  긴 면이 작은 노트·펜을 덮던 가림은 세분화와 숨은 면 제거로 보완했다.
- 재질은 내장 imagegen의 albedo 3개를 JPEG로 인코딩해 번들에 저장했다(합계
  1,582,091 bytes). 프롬프트·원본 이름·해시는 [생성 기록](../design/cafe/20261122/material-study/implementation-materials.json)에 있다.
  생성 카페 이미지를 실제 공간 배경으로 붙이지 않았다.
- 최신 공개 코드 e39ebc0 위에 카페 변경만 올린 `/tmp/writing-cafe-ivory-release`에서
  포맷 159파일·전체 `flutter analyze --no-pub` 이상 없음·전체 `flutter test --no-pub`
  **257개 통과**를 확인했다. 이후 원격의 두 검증 문서 커밋은 보존했다(앱 코드는 동일).
- 실제 번들 재질의 72개 위치/시선 조합을 렌더했고, 실제 Chrome CanvasKit 엔진에서
  6개 이미지의 24회 재그리기·원본/clone 생존·픽셀 검사를 통과했다. 새 회귀 검사는
  앉은 시점의 펜 양끝과 중간·종이·컵이 상판에 덮이지 않는지도 확인한다.
  밝은 아이보리 면을 배경으로 오인하던 72시선 검사의 RGB 차이 기준은 45→12로
  바꾸었으며 빈 화면 배경과의 구분·65% 이상 면적 조건은 유지했다.
- 390×844/1200×800 입구·앉은 4장과 쓰는 인간체를 직접 확인했다. 바닥 클릭·
  가구/노트 클릭·시선 회전·이동 취소·접근성 안내·입력 선택/composing·저장 실패/
  재시도·실제 호스트 SQLite 재열기 검사는 전체 테스트에 포함됐다.
- 생성 시안은 사진 같은 목표이고 현재 Canvas는 평균 깊이 정렬과 단순 조명이다.
  물리 기반 재질·깊이 버퍼·그림자 맵·사진 같은 짜맞춤 디테일은 달성했다고 보고하지
  않는다. 복잡한 면 가림의 한계와 iPhone Safari 터치/성능/발열 미검증은 남는다.
  CUA 브라우저 접근은 이 대화에서 지원되지 않았다. 입력/저장/동기화와 기존 Sites
  프로젝트 ID·비공개 범위는 변경하지 않았다. 공개 빌드·배포·HTTP 확인은 뒤에 추가한다.


## 2026-11-22 · 아이보리 석재 카페 공개 배포 확인

- 소스 `9fb8468d330fd91084c71d9fa511771faea907dd`의
  [배포 45001213161](https://github.com/namsoon00/writing-human/actions/runs/45001213161)는
  서버의 포맷·정적 분석·전체 테스트·Chrome CanvasKit 회귀 검사·빌드·게시를 통과했다.
- [새 버전 웹 앱](https://namsoon00.github.io/writing-human/?v=9fb8468)은
  HTML→버전 bootstrap→버전 main JS가 모두 HTTP 200이며 실제 main JS가 로컬
  release와 바이트 단위로 일치했다. SHA-256:
  `3ea3d137ca1d4a4d573093fef2b7470d428b8363a6908510b5d21969d6cd2f95`.
- 새 석재·오크·월넛 JPG도 공개 URL에서 HTTP 200·번들 파일과 동일한 해시를
  확인했다. 경로·해시는 [공개 파일 확인 기록](../design/cafe/20261122/material-study/release-verification.json)에 보관했다.
  ‘책장 → 필사 카페’로 연다. 이 HTTP/엔진 검사를 iPhone Safari의 실제 터치·성능
  검증으로 확대하지 않는다. 기존 비공개 Sites 프로젝트와 접근 범위는 유지했다.


## 2026-11-22 · 고요한 뜰 구현과 검사

- 사용자가 꽃·나무·연못·금붕어 시안 뒤 실제 적용을 지시했다.
  [승인 방향](../design/cafe/20261122/quiet-courtyard/approved-goldfish-concept.jpg)과
  [실제 입구](../output/cafe-courtyard-20261122/entrance-390.jpg)·
  [벤치 시점](../output/cafe-courtyard-20261122/rest-wide.jpg)을 대조했다.
  실제 화면은 Flutter 테스트·합성 빈 라이브러리 렌더이며 브라우저/실기기 캡처가 아니다.
- 카페 안쪽 오른쪽 아치 접근까지 걸어간 뒤 별도 3D 뜰로 전환한다. 나무 두 그루·작은 꽃·
  금붕어 세 마리의 연못, 쉬는 벤치와 뜰의 쓰기 책상, 작은 종·차 한 잔을 추가했다.
  물체 직접 클릭과 같은 이름의 공간 안내가 연결된다. 물·식재 영역은 걷지 못한다.
- 직접 눌렀을 때만 종/차 소리를 재생한다. 먼 물체는 걸어간 뒤 다시 눌러야 하며 도착
  뒤 자동 음향을 시작하지 않는다. 배경 물소리는 별도 켜기이며 방 전환·앱 이탈 때 멈춘다.
  합성 WAV 3개를 파형/길이/피크로 검사했다. 실제 기기 스피커 출력·음량·음색은 미검증이다.
- 금붕어·잔물결·차의 김은 최대 10Hz 정점 메시로 갱신한다. 벤치에서 이름표를 숨기고,
  동작 줄이기·앱 비활성화·가려진 route에서 정지한다. 소리는 복귀 때 자동으로 켜지지 않는다.
- `/tmp/writing-cafe-courtyard-release`에서 포맷 163파일·전체 정적 분석 이상 없음,
  전체 네이티브 테스트 **261개 통과**를 확인했다. 검증 중 추가된 원격의 연필 음향
  변경은 보존하고 해당 신규 테스트와 최종 웹 빌드를 별도로 확인한다.
- 새 검사에는 뜰 진입/복귀·시선 회전으로 예약 방 전환 취소·연못 충돌·벤치에서 이동·
  차/종의 명시적 재생·노트 외의 조작에서 쓰기 미호출·동작 줄이기/백그라운드 정지를
  포함했다. 기존 IME/저장 실패/SQLite 디스크 재열기 검사는 전체 테스트에서 통과했다.
  Chrome CanvasKit에서는 카페/뜰의 24시선과 6개 원본 이미지·clone 생존을 통과했다.
- 생성 시안의 사진 같은 품질·물 반사/굴절·식물 흔들림은 구현하지 않았다. 입구와 벤치의
  390×844/1200×800 렌더를 확인했지만 iPhone Safari 터치·성능·발열·음향은 미검증이다.
  실제 사용자 데이터와 입력/저장 모델, 기존 Sites ID와 비공개 범위는 변경하지 않았다.
  공개 배포 결과와 실제 HTTP 파일 해시는 완료 뒤 별도로 기록한다.


## 2026-11-22 · 고요한 뜰 공개 확인

- [배포 45004626204](https://github.com/namsoon00/writing-human/actions/runs/45004626204)는
  소스 `3d7647b7d3b59146de58db22d0e6bff0acb01187`의 포맷·정적 분석·전체 테스트·
  Chrome CanvasKit 재그리기 검사·웹 빌드·게시를 모두 통과했다.
- [공개 앱](https://namsoon00.github.io/writing-human/?v=3d7647b)의 HTML·버전 bootstrap·
  main JS가 HTTP 200이며 실제 main JS는 검증한 로컬 빌드와 바이트 단위로 같았다.
  SHA-256 `02ca85d62ddd5383e424e7449375a97e4ee8e82ad94630ef74611238d04d49ff`.
  종·차·물소리 WAV도 각각 HTTP 200·로컬 번들과 동일한 해시를 확인했다.
- [공개 파일 증거](../design/cafe/20261122/quiet-courtyard/deployment-proof.json)를 보관했다.
  책장 → 필사 카페 → 공간 안내 → 고요한 뜰 또는 카페 안쪽 오른쪽 아치를 눌러 들어간다.
  실제 iPhone 터치·음향·성능은 미검증이며 기존 비공개 Sites 프로젝트와 범위는 유지했다.


## 2026-11-22 · 보행과 3인칭 적용 검사

- 사용자가 뒤 시점 시안을 본 뒤 걷기 구현을 지시했다. 상단에서 1/3인칭을 선택하며,
  기존 입력/저장 흐름과 공간 조작을 유지했다. [시안](../design/cafe/20261122/camera-study/approved-rear-follow.jpg)과
  [실제 휴대폰 보행](../output/cafe-walk-20261122/rear-walk-1.jpg)·
  [넓은 뒤 시점](../output/cafe-walk-20261122/rear-wide.jpg)을 대조했다.
  실제 이미지는 합성 빈 라이브러리의 Flutter 테스트 렌더이며 브라우저/실기기 캡처가 아니다.
- 관절 임시 인물의 무릎/팔·거리 기반 발 디딤·출발/정지 속도 곡선과 안전한 모서리
  곡선을 추가했다. 실제 위치와 표시 카메라를 분리하고 5광선과 경계 상자 선별로
  보간 중 벽/서가 충돌을 검사한다. 근접 시 카메라를 당기고 인물을 숨긴다.
- 이동 중 목적지 재지정은 미래 착석점이 아닌 현재 위치에서 시작한다. 시선 회전은
  이동과 예약 동작을 취소한다. WASD/위아래 키는 누르는 동안만 이동하며 키 해제·
  초점 이탈·앱 비활성화에서 중지한다. 대각 이동도 속도를 정규화한다.
- `/tmp/writing-cafe-walk-release`에서 포맷 166파일·전체 정적 분석 이상 없음,
  전체 네이티브 테스트 **271개 통과**를 확인했다. 마지막 발 그림자/시점 캐시/작은
  자세 보완 뒤에는 걷기+이미지 수명 대상 검사 7개와 뒤 카메라 실제 바닥 클릭을 포함한
  걷기 검사 6개를 통과했다. 큰 글씨 320×640에서 필사 시작 접근 검사도 별도로 통과했다.
- 새 검사는 최대 속도/종점·발 디딤의 월드 좌표 유지·방별 모든 접근 경로의 곡선 충돌·
  벽 가까운 시점 보간·착석 전 이동 취소/재지정·뒤 카메라로 실제 바닥 클릭·시점 선택의
  쓰기 미호출·W 키 누르기/해제를 다룬다. 기존 IME·저장 실패·실제 SQLite 디스크 재열기는
  전체 검사에서 통과했다. Chrome CanvasKit에서는 24개 뒤 시점과 카페/뜰, 원본 이미지
  6개와 clone의 생존을 검사했다. 최종 소스의 서버 전체 검사와 배포는 뒤에 추가한다.
- 390×844의 정지/3개 보행 단계와 1200×800의 뒤/1인칭 렌더를 확인했다.
  사진 같은 캐릭터·외부 모션 캡처·옷 물리·정밀 발목 굴림·물건을 잡는 손동작은
  구현하지 않았다. 인물과 발의 접촉은 단순 메시이며 iPhone Safari의 실제 터치·
  프레임 속도/발열은 미검증이다. 새 기록·사용자 프로필/외모 저장·DB 변경은 없고,
  기존 Sites 프로젝트 식별자와 비공개 범위를 유지한다.


## 2026-11-22 · 걷기와 뒤 카메라 공개 확인

- 소스 `c5ec31c6000f3e59e1e1de481657e4002ae87ff8`의
  [배포 45019693230](https://github.com/namsoon00/writing-human/actions/runs/45019693230)가
  포맷·정적 분석·전체 테스트·24개 뒤 시점의 실제 CanvasKit 검사·빌드·게시를 통과했다.
- [공개 앱](https://namsoon00.github.io/writing-human/?v=c5ec31c)의 HTML·bootstrap·
  main JS와 새 시점 아이콘 폰트가 모두 HTTP 200이며, 캐시를 지우고 다시 만든 검증
  빌드와 main JS/폰트가 바이트 단위로 같았다. 최종 main JS SHA-256:
  `a3f4167b74bcd770792b3ed81167e017ac5292016a1183544c1638769a38600b`.
- 첫 로컬 빌드는 실행 중 자세 상수를 수정해 캐시에 이전 값(-0.39)이 남아 있었다.
  공개 CI는 최종 소스(-0.2)로 정상 빌드됐으며 `flutter clean` 뒤 다시 빌드해 일치를
  확인했다. [공개 파일 증거](../design/cafe/20261122/camera-study/deployment-proof.json)를 보관했다.
- 책장 → 필사 카페의 상단 사람 아이콘으로 3인칭을 켜고 빈 바닥을 눌러 걷는다.
  드래그는 이동을 멈추고 둘러보기이며 키보드는 누르는 동안만 이동한다.
  기본 1인칭·입력/저장·기존 Sites 프로젝트와 비공개 범위를 유지했다.
  iPhone 실제 터치·프레임 속도/발열 검증은 남아 있다.


## 2026-11-22 · 아바타/3인칭 제거와 바닥 색 시안

- 사용자가 아바타는 시기상조라고 판단해 3인칭 제거를 명시했다. 아바타 클래스와
  관절/발 디딤 상태·뒤 카메라/충돌 광선·시점 보간·상단 전환 버튼을 제거했다.
  1인칭의 가감속·충돌을 확인한 곡선 경로·목적지 재지정·키보드 이동/중지와
  기존 뜰·물체·필사·입력/저장은 유지했다. 과거 3인칭 시안/캡처는 이력이다.
- 바닥은 내장 imagegen으로 [A 웜 토프](../design/cafe/20261122/darker-floor/warm-taupe-concept.jpg)와
  [B 모카 브라운](../design/cafe/20261122/darker-floor/warm-mocha-concept.jpg)을 제안했다.
  조도·벽·천장·가구를 유지하며 바닥 재질의 명도만 낮추는 목표다. 이미지에서 색을
  실측한 결과가 아니며 [전체 프롬프트/원본/해시](../design/cafe/20261122/darker-floor/proposal.json)를
  보관했다. 사용자가 아직 선택하지 않았으므로 바닥/조명은 앱에서 바꾸지 않았다.
- `/tmp/writing-cafe-first-person-release`에서 포맷 165파일·전체 정적 분석 이상 없음,
  전체 네이티브 테스트 **269개 통과**와 Chrome CanvasKit 24개 1인칭 시선·원본
  이미지 6개/clone 생존 검사를 통과했다. 테스트가 카메라 변경 후 그려진 프레임을
  기다리고 화면 안의 바닥을 선택하도록 1인칭 검수 좌표도 정리했다.
- 상단 1/3인칭 토글이 없는 것과 1인칭 바닥 클릭·W 누르기/해제·시점만으로 쓰기
  미호출을 검사했다. 기존 한글 조합/선택·저장 실패·실제 SQLite 재열기 검사는 유지됐다.
  390×844의 정지/보행 단계와 1200×800의 1인칭 화면을 Flutter 테스트로 렌더했다.
  실제 브라우저 UI·iPhone 터치/속도/발열 검증은 아니다.
- 배포용 main JS에도 `cafe-toggle-perspective`·`3인칭으로 보기`·`CafeAvatar`가
  없는 것을 확인했다. 사용자 데이터/DB/계정/기존 Sites 식별자와 비공개 범위는
  변경하지 않았다. 공개 배포와 실행 파일 비교 결과는 완료 후 별도로 기록한다.


## 2026-11-22 · 1인칭 전용 공개 배포 확인

- 소스 `cc256d841f4946c4233e85f29707bce68bd5aff0`의 [배포 45022269468](https://github.com/namsoon00/writing-human/actions/runs/45022269468)가 포맷·정적 분석·전체 테스트·실제 Chrome CanvasKit 검사·빌드·게시를 통과했다.
- [공개 앱](https://namsoon00.github.io/writing-human/?v=cc256d8)의 HTML·bootstrap·main JS·아이콘 폰트를 HTTP 200으로 확인했다. main JS와 아이콘 폰트가 로컬 검증 빌드와 바이트 단위로 같고 `cafe-toggle-perspective`·`3인칭으로 보기`·`CafeAvatar`가 없다. main JS SHA-256은 `4d8fa453456d158fd59b01e71bb33e5358cba923677b0e923f8bd7f69747a7d0`이다.
- [HTTP 비교 증거](../design/cafe/20261122/darker-floor/removal-deployment-proof.json)를 보관했다. 바닥 두 안은 이미지 시안이며 런타임의 바닥과 조명은 변경하지 않았다. iPhone 실제 터치·프레임 속도/발열 검증은 남아 있다.


## 2026-11-22 · B안 모카 바닥과 실내 세부 구현

- 사용자가 B안을 선택하고 전체 실내의 구현을 요청했다. 카페 바닥에 모카 석재와
  2mm 줄눈을 적용하고, 아이보리 카운터와 벽·종이의 밝기는 유지했다. 새 미장 벽
  재질·입구 월넛 패널·식물/풍경/종이 액자·황동 벽등/간판등·세이지 타일 벽·창 손잡이와
  스위치·콘센트를 추가했다. 커피 기계의 그룹 헤드/드립 트레이·잔/접시·코스터·연필 끝·
  책의 종이/제본·가지와 천 러너도 구현했다. 책은 각 자리의 시선 방향에 맞춘다.
- [입구](../design/cafe/20261122/mocha-interior/entrance-wide.jpg)·
  [입구 벽](../design/cafe/20261122/mocha-interior/entrance-wall-wide.jpg)·
  [휴대폰 착석](../design/cafe/20261122/mocha-interior/shared-390.jpg)을 실제 Flutter로
  렌더했다. 카운터 근접과 390/1200px 입구/착석을 포함한 6개 장면을 확인했다.
  합성 빈 라이브러리의 테스트 렌더이며 브라우저/실기기 캡처가 아니다.
- `/tmp/writing-cafe-mocha-release`의 최종 코드에서 포맷 **167파일** 변경 없음,
  전체 정적 분석 이상 없음, 전체 네이티브 테스트 **270개 통과**를 확인했다. 실제
  Chrome CanvasKit에서는 카페/뜰 **24개 시선과 이미지 8개/clone** 수명 검사를 통과했다.
  기존 72개 회전 검사는 실제 번들 재질과 새 미장/그림 아틀라스를 함께 사용한다.
  기본 1인칭·바닥 클릭/걷기·키 해제·서가/도구·기존 IME/선택·저장 실패·실제 SQLite
  재열기 검사를 유지했다. 새 두 질감은 방문당 한 번 만들고 종료 때 해제한다.
- 검수에서 액자/간판이 사선에서 뒷면에 덮이고 종이가 표지에 가려지는 현상을 발견해
  UV 패치 분할과 안이 빈 테두리로 수정했다. 정면/사선 그림의 실제 픽셀 검사와 기존
  종이·연필·잔의 픽셀 검사를 통과했다. 밝은 미장이 배경과 가까워 웹 빈 화면 판정의
  RGB 거리 기준을 기존 번들 회전 검사와 같은 12로 맞췄다. 빈 배경/비네트와 유효
  재질의 차이를 검사하는 기준이며 이미지 해제 여부/clone 검사도 별개로 유지했다.
- 캐시 정리와 겹친 첫 최종 테스트는 검증용 이미지가 지워져 중단했다. 정리/의존성
  복구가 끝난 뒤 전체 270개를 다시 실행해 통과한 결과만 위에 기록했다. 소스를 고정한
  깨끗한 웹 빌드는 성공했고, 공개 CI/실행 파일 비교는 게시 완료 후 추가한다.
- 가구/보행 장애물과 통로·기존 입력/저장·DB·계정·음향·아바타 제거 상태는 유지했다.
  기존 Sites 프로젝트/비공개 접근 범위도 변경하지 않았다. 이 채팅의 브라우저 UI
  접근은 제공되지 않았고 iPhone Safari 실제 터치·프레임 속도/발열은 미검증이다.
  Canvas 평균 깊이 정렬과 단순 국소 조명을 유지하며 사진 같은 PBR/광선 추적 결과로
  보고하지 않는다. [구현/렌더 기록](../design/cafe/20261122/mocha-interior/implementation.json)을 보관했다.


## 2026-11-22 · 모카 실내 공개 배포 확인

- 소스 `afda9fc3a3bc6faeaefb50e1d11f63ebc5a39f7f`의
  [배포 45024153409](https://github.com/namsoon00/writing-human/actions/runs/45024153409)가
  포맷·분석·전체 테스트·실제 Chrome CanvasKit·웹 빌드·게시를 모두 통과했다.
- [공개 앱](https://namsoon00.github.io/writing-human/?v=afda9fc)의 HTML·bootstrap·
  main JS·아이콘 폰트가 모두 HTTP 200이다. 실행 JS와 폰트가 깨끗한 로컬 검증 빌드와
  바이트 단위로 같았다. main JS SHA-256:
  `7dd19decb12a03493d78f53fc1e3b5fd931f93909716f2157aee4f68cf60f7f1`.
- B안 모카 석재와 벽/실내 세부가 적용된 배포이며 아바타·3인칭 항목은 계속 없다.
  [HTTP 증거](../design/cafe/20261122/mocha-interior/deployment-proof.json)를 보관했다.
  `책장 → 필사 카페`로 들어가 바닥을 눌러 걷고 끌어 둘러본다.
  iPhone Safari 실제 터치·프레임 속도/발열 검증은 남아 있다.


## 2026-11-22 · 승인한 창가 정원 적용

- 승인된 창가 정원 시안을 참고해 실내 사물/창틀을 제외한 2172×724px 파노라마를
  내장 imagegen으로 만들었다. 낮은 꽃·작은 나무·디딤돌·벤치·밝은 담장과 하늘·
  세 금붕어 연못을 확인했다. [앱용 배경](../assets/images/cafe-window-garden-panorama.jpg)과
  [전체 프롬프트/재질 해시](../design/cafe/20261122/window-garden/implementation.json)를 보관한다.
- 네 창은 하나의 가상 외부 평면을 샘플링한다. 정원을 창 면에 고정했을 때 과하게
  확대되는 첫 결과를 확인해 광선-외부 평면 교차로 수정했다. 사선/화면 끝에서 생기는
  끝 픽셀 늘어짐은 decal과 단순 하늘/담장/자갈 뒷면으로 처리했다. 유리의 굵은
  빗방울 선도 제외했다. 카페 가구/모카 바닥·벽·보행/선택·기존 별도 뜰은 그대로다.
- `/tmp/writing-cafe-window-garden-release`에서 포맷 **166파일** 변경 없음, 전체 분석
  이상 없음, 전체 네이티브 테스트 **270개 통과**, 실제 Chrome CanvasKit **24개 시선·
  이미지 8개/clone 생존** 검사를 통과했다. 네이티브 번들 재질 회전 검사는 창가 세 자리
  위치를 포함한 **180개 시선**으로 확장했다. 기존 IME/선택·저장 실패·실제 SQLite
  재열기와 1인칭 보행/도구/뜰 흐름도 전체 검사에 포함했다. 최종 소스를 고정한 웹 빌드가 성공했다.
- 입구와 창가 세 자리의 기본 쓰기 시선/올려 본 시선 **8개 화면**을 Flutter로 렌더했다.
  [휴대폰 창가](../design/cafe/20261122/window-garden/actual-window-390.jpg)·
  [연못 방향](../design/cafe/20261122/window-garden/actual-window-lookout-wide.jpg)·
  [안쪽 창가](../design/cafe/20261122/window-garden/actual-windowRear-lookout-wide.jpg)를 확인했다.
  합성 빈 라이브러리의 테스트 렌더이며 실제 브라우저 UI/실기기 캡처가 아니다.
- 창밖 정원과 금붕어는 **정지 사진 배경**이다. 개별 식물/연못의 실제 3D 깊이 또는
  움직임·밖으로 걸어가는 동작은 추가하지 않았다. 기존 아치로 들어가는 3D 뜰의 움직임과
  구분한다. 이 채팅의 브라우저 UI 접근은 제공되지 않았으며 iPhone Safari의 실제 터치·
  프레임 속도/발열은 미검증이다. 사용자 기록/DB·계정과 기존 Sites 식별자/비공개 범위는
  변경하지 않았다. 공개 CI/HTTP 실행 파일·배경 이미지 비교는 게시 후 별도로 기록한다.


## 2026-11-22 · 창가 정원 공개 배포 확인

- 소스 `39458571dccdf113170c0a6cd6b0beff0160c627`의
  [배포 45027743236](https://github.com/namsoon00/writing-human/actions/runs/45027743236)가
  포맷·분석·전체 테스트·실제 Chrome CanvasKit·빌드·게시를 통과했다.
- [공개 앱](https://namsoon00.github.io/writing-human/?v=3945857)의 HTML·bootstrap·
  실행 JS와 새 정원 JPG가 모두 HTTP 200이다. JS와 정원 파일은 로컬 검증 빌드와
  바이트 단위로 같았다. main JS SHA-256:
  `ef0e4c634323dde9002f7f7af593ab3672b593ac43966d1e91c27c57d919872b`.
  정원 JPG SHA-256: `2cfbe7b714e136acd37c0826a04e27fd7a46954b19d67c46c8f7c1aca678c8ad`.
- 컴파일된 앱은 새 정원 이미지를 참조하며 기존 숲 이미지 파일명은 없다.
  [HTTP 증거](../design/cafe/20261122/window-garden/deployment-proof.json)를 보관했다.
  창밖은 정지 파노라마이고 별도 3D 뜰의 기존 움직임과 구분한다. iPhone Safari의
  실제 터치·프레임 속도/발열 검증은 남아 있다.


## 여성 낭독 한 목소리로 통일 · 2026-11-22

- 사용자 선택: 따뜻한 여성 F1 저음, 느린 호흡, 부드러운 말끝. 남성·기기 음성 선택과
  선택값 저장/복원을 제거했다. 이전 선택값은 읽지 않으며 실패하면 같은 목소리로 재시도한다.
- 합성 .90 / 후처리 .78 / -2반음, 저역 +1.2dB·고역 -2dB, 마지막 유성 구간 약 1초의
  .88 속도와 -3.5dB 감쇠를 설치형 C++/웹 WASM의 Signalsmith Stretch로 처리한다.
  본문은 기존 로컬 경로로 처리하고 F1 프리셋도 고정 리비전·SHA-256으로 검증한다.
- `dart format`, `flutter analyze --no-pub`: 완료, 분석 이슈 없음.
- `flutter test`: 274개 통과, 병행한 브라우저 검사에서 테스트 asset bundle이 교체되어
  두 UI 검사에서 `shaders/ink_sparkle.frag` 누락 발생. 브라우저 검사 종료 뒤
  `flutter test --no-pub test/sync/sync_ui_test.dart test/tools_screen_test.dart
  test/read_aloud_test.dart test/narration_voice_profile_test.dart`는 21개 모두 통과했다.
- `node tool/test_narration_web.mjs`: 실제 Chrome에서 6개 통과. 두 번의 실제 DSP 처리 후
  잔음 없음, 처리 중 정지/닫기, PCM 오류, 음높이·길이 독립 처리, 부드러운 말끝을 검사했다.
  브라우저 테스트의 asset messenger에는 허용한 실제 번들 모듈만 로컬 HTTP로 공급한다.
  앱은 Flutter asset bundle을 사용한다. 공개 CI에도 브라우저 DSP 검사를 추가했다.
- `flutter build ios --simulator --no-codesign`: 성공. 앱에 `writing_voice.framework`와
  `writing_voice_stretch` 심벌이 포함됨을 확인했다. 물리 iPhone 청음은 수행하지 않았다.
- `node tool/build_github_pages.mjs`: 성공. 기존 공개 경로와 로컬 기록 저장 방식을 유지했다.
- 실제 앱의 Dart 음성 처리기로 앞서 만든 자체 검수 F1 WAV를 변환했다: 44.1kHz,
  492751샘플, 11.173초. WAV SHA-256은
  `47c7ab10987ad5da35d039b0b5d248abe7c9a5acfc635e2627e6576c521d6480`이다.
  승인한 미리보기는 Rubber Band, 앱은 MIT Signalsmith이므로 파형이 같지는 않다.
  새 본문의 전체 ONNX 합성·실제 기기 청음·장시간 낭독 품질을 이번 신호 검사와 혼동하지 않는다.
- 네 역할의 판단을 `docs/brand-personas.md`에 갱신했다. 기존 사용자 기록·입력·저장 구조와
  비공개 Sites project_id/접근 범위는 수정하지 않았다.
- `flutter build apk --debug`: 성공. arm64-v8a/armeabi-v7a/x86_64에
  `libwriting_voice.so`가 포함됨을 확인했다. 실제 Android 기기 재생은 미검증이다.

- 공개 CI [45029817944](https://github.com/namsoon00/writing-human/actions/runs/45029817944):
  포맷·분석, 전체 276개 테스트, 실제 Chrome 음성 DSP 6개 검사, CanvasKit 이미지 수명 검사,
  웹 빌드·게시 모두 성공했다. 로컬 병행 실행의 두 asset 누락은 공개 CI에서도 재현되지 않았다.
- 공개 주소 `https://namsoon00.github.io/writing-human/`의 앱 JS와 음성 worker/WASM factory/사용 조건을
  2026-11-22 22:58 KST에 내려받아 로컬 검증 빌드와 바이트 단위로 일치함을 확인했다.
  앱 JS SHA-256: `23097f401a03f74b5000887c8f9ea362437df51676450844b62641065cbc6477`.
  [배포 근거](evidence/20261122/voice-unified-deployment.json)에 커밋과 파일 해시를 남겼다.
- 공유 작업 폴더 분석에는 기존 `artifacts/button-style-release`와 `artifacts/source-footer-publish`의
  임시 캡처 도구 경고 6개가 남는다. 해당 파일은 이번 배포에 포함하지 않았고, 배포 소스의 분석은 통과했다.


## 2026-11-22 · 승인 시안과 실제 공간의 불일치 수정

- 사용자는 새 시안이 아니라 실제 등빛/벽 마감과 실내외 정원의 불일치를 지적했다.
  파노라마 사진을 실행 경로에서 제거하고 창으로 보는 뜰과 방문하는 뜰을 같은 객체로
  연결했다. 좌표 변환/반대편 실내 보기/출입구 위치를 맞추고 연못을 창 가까이 옮겼다.
- 기본 조도와 국소 등빛을 분리하고 실제 등 위치의 따뜻한 빛을 계산한다. 회벽 재질,
  원목 몰딩/패널, 자갈/디딤돌, 연못 바닥 재질을 추가했다. 투명 식물 WebP와 회벽은
  내장 imagegen으로 만든 실행 재질이다. [전체 프롬프트·경로·해시](../design/cafe/20261122/unified-cafe/materials.json)를 저장했다.
- 포맷(169개 변경 없음), `flutter analyze --no-pub`(문제 없음), 전체 `flutter test --no-pub`
  **280개 통과**, 실제 Chrome CanvasKit의 이미지 10개 반복 렌더 수명 검사 **1개 통과**.
  공유 장면 정체성/카메라 왕복, 두 시간대의 창/직접 연못 픽셀 일치, 디딤돌 픽킹,
  창에서의 물고기 움직임과 동작 줄이기 중단, 이동 취소/필사·SQLite 재열기를 확인했다.
- 초기 native/Chrome 동시 실행은 공유 `unit_test_assets` 충돌로 실패해 순차 재실행했다.
  새 상시 움직임 때문에 기존 무한 idle 대기 대신 이동 완료를 기다리거나 reduced motion을
  사용했다. 걷기 취소 검사는 일반 움직임 상태에서 따로 유지했다.
- `tool/capture_unified_cafe_test.dart`의 13개 화면은 빈 라이브러리의 Flutter 합성 렌더다.
  [실내 조명](../design/cafe/20261122/unified-cafe/actual-cafe-light-wide.jpg),
  [벽 마감](../design/cafe/20261122/unified-cafe/actual-wall-detail-wide.jpg),
  [창가](../design/cafe/20261122/unified-cafe/actual-window-390.jpg),
  [뜰 입구](../design/cafe/20261122/unified-cafe/actual-garden-entry-wide.jpg),
  [뜰에서 본 실내](../design/cafe/20261122/unified-cafe/actual-garden-to-cafe-wide.jpg)를 보관했다.
- 생성 시안의 사진 같은 수준을 달성했다고 보고하지 않는다. 식물은 3D 위치의 카메라
  방향 평면이고, 물 반사/굴절·볼륨 식물·PBR/실시간 그림자 맵은 없다. 평균 깊이 정렬의
  복잡한 가림과 iPhone Safari 실제 터치·프레임 속도/발열은 미검증이다.
  본문 입력/저장·사용자 기록·DB·계정과 기존 비공개 Sites 식별자/접근 범위는 바꾸지 않았다.
  병행 낭독 변경 `594360a`를 보존한 독립 릴리스에서 검사했다.


## 2026-11-22 · 실내외 공유 정원과 조명 공개 배포 확인

- 소스 `8040a0475ad5a002078ad0ea7073a40ee1091cd5`의
  [배포 45031653193](https://github.com/namsoon00/writing-human/actions/runs/45031653193)가
  포맷·분석·전체 테스트·낭독 DSP/카페 Chrome 검사·빌드·게시를 통과했다.
- [공개 앱](https://namsoon00.github.io/writing-human/?v=8040a04)의 HTML·bootstrap·
  main JS·새 재질 WebP 3개는 HTTP 200이며 JS와 재질이 로컬 검증 빌드와 바이트 단위로
  같다. main JS SHA-256: `c7e38906e1e1996198642b815056f3ed8c97f7e26f43150d2ef7f988fd760eb3`.
- 실행 JS에는 새 나무·꽃·회벽 재질을 참조하고 이전 숲/정원 파노라마 파일명은 없다.
  [HTTP 비교 증거](../design/cafe/20261122/unified-cafe/deployment-proof.json)를 보관했다.
  이 검사는 iPhone Safari 실제 터치·프레임 속도/발열·사진 같은 광원/식물 표현의 검증은 아니다.


## 2026-11-23 · 퇴근 후 필사 공간의 시각 평가 · 구현 변경 없음

- 기존 실제 Flutter 캡처의 입구·창가·뜰을 브랜드 기준과 함께 검토했다. 편안함/설렘,
  시선의 초점, 중앙 테이블과 개인 자리, 빈 담장과 바닥, 물체 이름표를 평가했다.
  사용자 관찰 조사·새 브라우저 조작·소리 청취·iPhone 실기기 검증을 수행하지 않았다.
- 내장 imagegen의 [보완 시안](../design/cafe/20261123/after-work-review/after-work-concept.png)은
  기존 구조를 참조한 미구현 제안이다. 실제 앱 캡처와 구분한다. 네 역할의 다음 판단을
  브랜드 페르소나에 남겼다. 앱 코드·설정·기록·배포는 변경하지 않았다.
- 문서와 이미지 작업만 수행해 dart format/flutter analyze/flutter test를 재실행하지
  않았다. 이전 280개 통과 기록을 이번 평가의 새 실행이나 편안함 검증으로 보고하지 않는다.


## 2026-11-23 · 하루 끝에 머무는 카페 구현

- 사용자가 공간 평가와 보완 시안을 보고 구현을 지시했다. 중앙 테이블·가구 수·통로와
  접근점은 유지하고 입구 위치/시선, 주변 빛과 종이/서가의 등빛 대비를 조정했다.
  안쪽 자리/앞 창가 방석, 안쪽 책상의 차·펜·책갈피, 추천 서가 표지 세 권을 더했다.
- 이름표는 3.5m 안에서 바라보는 실제 물체 후보 중 하나로 줄이고 앉은 노트의 동작은
  종이 아래로 옮겼다. 공간 안내의 전체 목적지·직접 픽킹·키보드 조작을 유지했다.
  첫 안내는 조작 후 물러나고 이동/쓰기/쉬기/실패 상태는 그대로 보여 준다.
- 공유 정원의 낮은 식재를 연결하고 담장 덮개/자갈 경계를 더했다. 두 나무·연못·물고기,
  반대편 실내 보기·좌표 변환·쉬기/쓰기 흐름을 유지했다. 새 실행 이미지는 만들지 않았다.
- `dart format --output=none --set-exit-if-changed lib test tool/capture_preview_test.dart`,
  `flutter analyze --no-pub`, 전체 `flutter test --no-pub` **281개 통과**를 확인했다.
  실제 Chrome CanvasKit 이미지 10개 반복 렌더 수명 검사도 **1개 통과**했다.
  새 문맥 안내 검사는 시선에 따른 표지 변경/한 개 제한, 안내의 모든 목적지, 앉은 노트
  실행 가능성을 검사한다. 기존 걷기·한글 조합·저장 실패·실제 SQLite 재열기도 통과했다.
- 초기 고정 바닥 클릭 좌표는 새 카메라에서 화면 밖으로 나가 실패했다. 새 화면 안의
  빈 바닥을 확인한 뒤 직접 눌러 목적지 도착을 검사하도록 고쳤다. 새 안내 테스트의
  스크롤 밖 닫기 선택과 보간 눈높이의 부동소수점 동등 비교도 보완한 뒤 전체 재실행했다.
- [승인 시안](../design/cafe/20261123/after-work-review/after-work-concept.png)과
  [실제 입구](../design/cafe/20261123/after-work-review/actual-entrance-wide.jpg),
  [안쪽 자리](../design/cafe/20261123/after-work-review/actual-quiet-wide.jpg),
  [창가](../design/cafe/20261123/after-work-review/actual-window-390.jpg),
  [정원](../design/cafe/20261123/after-work-review/actual-garden-entry-wide.jpg)을 구분한다.
  실행 캡처는 `capture_after_work_cafe_test.dart`의 빈 라이브러리 Flutter 합성 렌더다.
- 사진 같은 광원·물 반사·볼륨 식물은 구현하지 않았고 현재 렌더러/식물 평면의 한계는
  남는다. iPhone Safari 실제 터치·소리·속도·발열과 사용자의 편안함/설렘은 검증하지 않았다.
  입력/사용자 기록·DB·계정과 비공개 Sites 프로젝트/접근 범위는 바꾸지 않았다.


## 2026-11-23 · 하루 끝의 카페 공개 배포 확인

- 소스 `8a19d42dd3617613c3fa943c29535634f944641d`의
  [배포 45153366609](https://github.com/namsoon00/writing-human/actions/runs/45153366609)가
  포맷·분석·전체 테스트·낭독 DSP/카페 Chrome 검사·웹 빌드·게시를 통과했다.
- [공개 앱](https://namsoon00.github.io/writing-human/?v=8a19d42)의 HTML·bootstrap·
  main JS·유지한 식물/회벽 재질이 HTTP 200이며 JS와 재질이 로컬 검증 빌드와
  바이트 단위로 같다. main JS SHA-256:
  `6f1eca9d6f8bb77c5f46db20e0b8d82aeb40817addd00a54e6be9623dbc814d4`.
- [HTTP 증거](../design/cafe/20261123/after-work-review/deployment-proof.json)를 남겼다.
  캡처 15개는 Flutter 합성 실행 화면이다. iPhone Safari의 실제 조작/속도/발열과
  편안함/설렘에 대한 체험 검증은 수행하지 않았다. 비공개 Sites 범위는 그대로다.


## 2026-11-23 · 정원 연결 유리문 확장·밝기 재시안 · 앱 미반영

- 사용자가 좁게 보이는 출입구를 정원 ↔ 카페 유리문으로 확인했고 조명이 어둡다는
  의견을 더했다. 실제 소스의 약 1m 창 포털과 기존 실행 캡처를 확인하고, 약 1.8m 문 폭과
  문 앞 약 1.5m 여유·한쪽으로 미는 유리문·더 밝은 따뜻한 기본 빛을 이미지로 제안했다.
- 초기 2개 시안의 전면 출입구처럼 바뀐 배치와 문 높이/폭의 비례를 수정했다.
  [최종 재시안](../design/cafe/20261123/garden-door-study/wide-door-brighter-concept.jpg)은
  카운터가 왼쪽, 서가가 맞은편, 중앙 테이블의 긴 면이 오른쪽에 보이는 정원 쪽 시점이다.
  [전체 생성 프롬프트](../design/cafe/20261123/garden-door-study/proposal.json)를 남겼다.
- 생성 그림이며 치수는 설계 목표다. 실제 3D 메시/통로 치수·광량이나 실행 화면의 검증은
  아니다. 앱 코드·배포·저장 데이터는 변경하지 않았고 네 역할의 검토 기준만 갱신했다.
  문서/이미지 작업이므로 dart format/flutter analyze/flutter test는 재실행하지 않았다.


## 2026-11-23 · 개인 공간 꾸미기·상태 저장 제안 · 앱 미반영

- 사용자는 넓은 유리문 방향을 선호한다고 확인하고 개인 공간의 물건 배치/상태 저장과
  꾸미기 요소를 요청했다. 기존 고정 CafeWorld/방문 상태, LibraryStore 저장 큐와 오류
  보존 원칙, 공개 Pages의 local-only 범위를 확인했다.
- 내장 imagegen으로 [개인 공간 시안](../design/cafe/20261123/personal-space-study/personal-space-concept.jpg)을
  만들고 선택 물건 하나의 옮기기/돌리기/바꾸기·잔 상태 선택을 예시로 보여 준다.
  [전체 프롬프트·기능 계획](../design/cafe/20261123/personal-space-study/proposal.json)을 저장했다.
- 생성 디자인 제안이며 새 동작·저장 모델·DB/백업/동기화·공간 배치·문·조명 코드를
  구현하거나 배포하지 않았다. 자동 저장·재접속 복원·기기 간 동일 공간은 미검증이다.
  문서와 시안 작업이므로 dart format/flutter analyze/flutter test는 재실행하지 않았다.


## 2026-11-23 · 액자/그림 디테일 시안 · 앱 미반영

- 기존 프레임 원목 테두리/매트와 절차적 그림을 확인하고 가까운 디테일을 별도 이미지로 제안했다.
- 내장 imagegen의 [시안](../design/cafe/20261123/frame-art-study/frame-art-detail-concept.jpg)은
  벽면 배치와 프레임 코너/종이·식물화의 두 확대를 함께 보여 준다.
  [전체 프롬프트·세부 기준](../design/cafe/20261123/frame-art-study/proposal.json)을 저장했다.
- 원목 이음·매트 단면·종이 결·그림의 필선은 생성 시안의 표현이다. 실제 런타임 원화
  재질·프레임 메시·선택/저장·배포는 바꾸지 않았다. 실기기/광학 효과 검증을 수행하지
  않았고 문서/이미지 작업으로 dart format/flutter analyze/flutter test도 재실행하지 않았다.


## 2026-11-23 · 개인 공간·원화·넓은 유리문 구현 검증

- 승인된 방향을 Flutter 런타임에 구현했다. 정원 쪽 약 1.8m 통로와 약 1.5m 접근 영역,
  밝기/온기 조절, 원목 프레임의 45도 모서리·측면·매트 단면과 식물/연못/책 원화 3종을
  실제 연결된 카페/정원에 적용했다. 치수는 모델 기준이며 건축 규격 실측은 아니다.
- 물건 선택·이동·회전, 액자별 원화/매트/테두리 선택, 일부 소품과 문/잔/책 상태를
  별도 CafeSpace로 저장한다. 큰 테이블과 의자는 묶음으로 움직이고 개별 의자 이동은
  지원하지 않는다. 기존 필사 기록의 입력/선택/composing 처리와 백업 형식은 바꾸지 않았다.
- 최종 검사: `dart format --output=none --set-exit-if-changed lib test tool` 175파일 변경 0,
  `flutter analyze --no-pub` 문제 0, `flutter test --no-pub` 286개 통과.
- `flutter test --no-pub --platform chrome test/cafe_image_lifetime_test.dart
  test/cafe_space_web_test.dart` 2개 통과. CanvasKit 이미지 13개의 반복 렌더링/해제와
  실제 browser localStorage의 새 저장 객체 복원·계정 범위 분리·잘못된 쓰기/손상 데이터
  보존을 검사했다. 전체 웹페이지를 직접 새로고침한 수동 검수와 구분한다. CI에도 추가했다.
- 네이티브 테스트는 실제 SQLite 파일을 닫고 다시 열어 복원과 계정 범위 분리를 확인한다.
  SQLite trigger로 저장 실패를 유도해 마지막 정상 설정/필사 기록이 남는지 확인한다.
  위젯에서는 저장 실패 후 재시도·취소·재입장, 읽기 실패 중 편집/쓰기 차단을 검사했다.
  배치 검사는 지지면·겹침·벽·문 앞 통로·경로 도달 가능성을 포함한다.
- `flutter test --no-pub tool/capture_personal_cafe_test.dart` 통과. 고정 카메라 실행 캡처
  20개를 생성하고 액자 확대/모서리, 이동 통로와 종의 지지대, 조명과 편집 패널을 확인했다.
  [실제 액자 화면](../design/cafe/20261123/personal-room-implementation/botanical-close-wide.jpg),
  [문 통로](../design/cafe/20261123/personal-room-implementation/wide-garden-door.jpg),
  [편집 화면](../design/cafe/20261123/personal-room-implementation/personal-controls-wide.jpg)은
  합성 시안이 아닌 Flutter fixture 실행 캡처다. 사용자 기록은 사용하지 않았다.
- 원화는 내장 imagegen으로 생성한 자체 이미지다. [전체 프롬프트·자산 해시](../design/cafe/20261123/personal-room-implementation/materials.json)를 남겼다.
  실제 렌더러는 단순 광원/면 정렬 방식이며 시안 같은 실사 광학 효과, 액자 유리의
  반사/굴절은 구현하지 않았다. 식물은 기존 사진 cutout 표현을 유지한다.
- `node tool/build_github_pages.mjs` release 빌드 성공. main.dart.js SHA-256:
  `22868287dd7b799e299f0f012a572ab3337670789cb8ffdf24418acc1ff4b75d`.
  `.openai/hosting.json`의 기존 project_id와 비공개 범위는 변경하지 않았다.
- 설정은 네이티브 DB 또는 해당 브라우저/계정 범위의 로컬 저장이다. 기기 간 동기화와
  기존 책 백업에 공간 설정 포함은 지원하지 않는다. 브라우저 저장 삭제 시 보존되지 않는다.
- CUA가 `Local browser access is unavailable for this chat`을 반환해 공개 페이지의 직접
  UI 조작은 검수하지 못했다. 실제 iPhone/Android 터치·프레임률·오디오, 실기기 디스크
  복원도 미검증이다. 헤드리스 Chrome/SQLite/fixture 결과를 실기기 검증으로 보고하지 않는다.


## 2026-11-23 · 개인 공간 웹 배포 확인

- 구현 소스 `2eb51720960a5e41351bf59cecfba3c421b7c392`를 기존 Pages 흐름으로 배포했다.
  [Actions 45185897974](https://github.com/namsoon00/writing-human/actions/runs/45185897974)의
  build/deploy 모두 success다. 서버의 전체 테스트·음성 DSP·Chrome 두 검사·release 빌드가
  통과했다. 로컬 검사는 이 작업만 담은 분리 작업공간에서 실행했고 공유 작업공간의
  다른 미완성 변경을 배포하지 않았다.
- [공개 미리보기](https://namsoon00.github.io/writing-human/?v=2eb5172)의 index →
  versioned bootstrap → main.dart.js를 HTTP로 따라 확인했다. main의 SHA-256은
  `22868287dd7b799e299f0f012a572ab3337670789cb8ffdf24418acc1ff4b75d`로
  로컬 빌드와 동일하다. 원화 WebP 세 개와 MaterialIcons(9,332바이트)도 200 응답,
  바이트/해시 동일이며 원화 파일명은 실행 JS가 참조한다.
- [HTTP 확인 원문](../design/cafe/20261123/personal-room-implementation/deployment.json)을
  저장했다. 이는 파일 배포 확인이며 공개 페이지의 직접 터치·새로고침 UI 검사나
  iPhone의 실제 렌더링/성능 검증은 아니다. 공간의 기기 간 동기화는 지원하지 않는다.


## 2026-11-23 · 수채화 카페 방향 시안 · 앱 미반영

- 사용자가 각진 물체를 지적하고 요소마다 수채화 감성을 적용하길 요청했다.
  프로젝트의 시안 우선 지침에 따라 기존 실제 입구 캡처를 참고한 이미지 제안을 만들었다.
- 내장 image_gen으로 [전체 공간/소품 시안](../design/cafe/20261123/watercolor-study/watercolor-cafe-concept-v1.jpg)을
  생성했다. 중앙 테이블·창가·서가·안쪽 자리, 따뜻한 원목 조명을 유지하면서 둥근 가구와
  안료 농담, 종이 결, 부드러운 그림자 및 잔/노트·의자/조명·정원/연못 확대를 확인했다.
  [정확한 전체 프롬프트·참고 이미지·해시](../design/cafe/20261123/watercolor-study/proposal.json)를 저장했다.
- 이는 생성 디자인 시안이며 실제 렌더러 출력/수채화 재질 파일/실시간 조작 검증이 아니다.
  메시·재질·셰이더·입력·저장·배포를 수정하지 않았다. 문서와 시안 작업이므로
  dart format/flutter analyze/flutter test는 재실행하지 않았다. 이전 검사 결과를 이번
  수채화 구현의 통과 결과로 보고하지 않는다. 네 역할의 후속 판단과 요소별 표현 기준을 남겼다.


## 2026-11-23 · 수채화 1인칭 공간 구현 검증

- 생성 시안의 방향을 실제 3D 메시/재질에 적용했다. 둥근 좌판·다리, 곡면 등갓/찻잔,
  입체 손잡이와 잎을 추가하고 원목·벽·석재·천·소품/식재/연못의 색·음영을 맞췄다.
  전체 화면 필터나 생성 시안 배경을 사용하지 않는다. 같은 실내/정원 객체와 기존
  보행/선택·장애물·배치 저장 ID를 유지한다. 입력/선택/composing·기록 DB는 수정하지 않았다.
- `dart format --output=none --set-exit-if-changed lib test tool/capture_preview_test.dart
  tool/capture_watercolor_cafe_test.dart`: 179파일 변경 0. `flutter analyze --no-pub`: 문제 0.
  분리 작업공간에서 `flutter test --no-pub` 289개 통과. 테스트의 브라우저 파일 I/O를
  분리한 뒤 `flutter test --no-pub test/cafe_watercolor_test.dart` 3개를 다시 통과했다.
- `flutter test --no-pub --platform chrome test/cafe_image_lifetime_test.dart
  test/cafe_space_web_test.dart test/cafe_watercolor_test.dart` 5개 통과. CanvasKit 이미지
  13개의 반복 렌더 수명, 브라우저 저장 범위/복원/실패 보존, 파생 목재의 원본 해제 후
  생존과 색 구분, 이동한 소품의 동일 UV, 재입장 시 같은 안료와 식재의 투명 간격을 검사했다.
  CI에도 같은 명령을 연결했다. Chrome의 목재 수명 검사는 절차적 ui.Image를 원본으로
  사용하며, 실제 WebP 자산을 사용하는 회전 검사는 네이티브 테스트다.
- 초기 Chrome 목재 검사는 rootBundle 파일 I/O를 포함해 30초 timeout이었다. 해당 검사의
  원본을 절차적으로 생성해 이미지 수명 검사와 파일 읽기를 분리했다. 실제 WebP를 쓰는
  CafeScene/CafeRenderer의 경로와 픽셀 회전 검사는 유지했다. 이전 조명의 어두운 절대값에
  의존하던 액자 검사는 그림의 실제 안료 영역과 인접 매트 대비를 비교하도록 보완했다.
- `flutter test --no-pub tool/capture_watercolor_cafe_test.dart` 통과, 고정 카메라 캡처
  20개를 생성했다. 초기의 강한 벽 얼룩과 곡면의 재질 경계를 보완하고 최종 화면의
  원목/좌판/등갓, 가까운 잔/노트, 같은 정원과 잎/꽃의 투명 마스크를 확인했다.
  [실제 입구](../design/cafe/20261123/watercolor-implementation/actual-entrance-wide.jpg),
  [가까운 책상](../design/cafe/20261123/watercolor-implementation/actual-quiet-wide.jpg),
  [정원](../design/cafe/20261123/watercolor-implementation/actual-garden-pond-wide.jpg)은
  사용자 기록을 쓰지 않은 Flutter fixture 캡처다. 브라우저/실기기 캡처로 소개하지 않는다.
- 내장 image_gen의 창작 원목/나무/꽃 WebP 세 개와 절차적 512px 재질을 사용한다.
  [전체 프롬프트·선택 자산·해시](../design/cafe/20261123/watercolor-implementation/materials.json)를
  저장했다. 원화의 희미한 배경 번짐은 식재 재질의 soft alpha mask에서 줄이며 다른
  물체와 비네트에는 이 필터를 남기지 않는다. 매 프레임 안료 이미지를 재생성하지 않는다.
- 실제 렌더러는 단순 광원/면 정렬이며 식물은 카메라를 향하는 평면이다. 수채화 유체
  시뮬레이션·깊이 버퍼·PBR/반사/굴절·다중 접속은 구현하지 않았다. 생성 시안과
  같은 완성도를 달성했다고 보고하지 않는다. 공개 UI 직접 조작은 이 채팅의 CUA가
  불가한 상태라 수행하지 못했고 실제 iPhone/Android의 터치·성능·발열·오디오도 미검증이다.
  기존 hosting project_id/비공개 범위를 바꾸지 않았으며 공개 웹은 기존 Pages 흐름이다.


## 2026-11-23 · 수채화 공간 웹 배포 확인

- 소스 `aa1996e33ed94646067113d62d12b7cc87a78728`의
  [Actions 45191983136](https://github.com/namsoon00/writing-human/actions/runs/45191983136)
  build/deploy가 모두 success다. 서버의 전체 검사·음성 DSP·Chrome 다섯 검사와 release
  빌드가 통과했다. 로컬 release 빌드도 62.5초에 성공했다.
- [공개 미리보기](https://namsoon00.github.io/writing-human/?v=aa1996e)의 index → versioned
  bootstrap → main.dart.js를 HTTP로 따라 확인했다. main SHA-256은
  `4f16eeff4446c6416d33e28c1c32c4e97c8d78b5673aac37af56bae1a743c178`로
  검증한 로컬 빌드와 일치한다. 새 수채화 WebP 세 개와 아이콘 글꼴도 HTTP 200·바이트/해시
  동일, 새 재질 파일명은 실행 JS에서 참조한다.
- [HTTP 확인 원문](../design/cafe/20261123/watercolor-implementation/deployment.json)을 남겼다.
  공개 파일 배포 확인이며 브라우저 직접 조작이나 실제 iPhone/Android 검증은 아니다.
  현재 평균 깊이 정렬 방식으로 가까운 잔과 받침의 맞닿는 면에 작은 가림 오차가 남는다.
  수채화 시안의 표현과 실제 실행 캡처를 구분한다. 공유 작업공간의 다른 미완성 변경은
  배포하지 않았고 기존 개인 공간 저장 범위/계정 분리와 비공개 Sites 설정을 유지했다.


## 2026-11-23 · 화면 선명도/카페 정문 격자 깨짐 수정 검증

- 사용자 iPhone 사진과 같은 문 격자/글자판 깨짐을 기존 코드의 휴대폰 크기 캡처에서
  재현했다. [수정 전](../design/cafe/20261123/clear-entrance/before-exit-photo.jpg)은 같은
  앱 코드의 fixture다. 사용자 사진이나 기록을 공개 저장소에 복사하지 않았다.
- 수채화 방향의 범위 안에서 직접 수정했다. 정문의 불투명 backing·올리브 판·큰
  글자판을 제거하고 벽에 실제 개구부를 냈다. 두 유리 면·얇은 프레임과 약 2.2m 유리 폭,
  손잡이·낮은 문턱과 주변 벽 마감을 맞췄다. 정원 연결문과 구분하며, 유리 클릭은 기존
  카페 종료 동작이다. 문 앞 배치 여유도 넓히고 본문·IME/선택·저장 스키마는 바꾸지 않았다.
- 112px 상단 광막과 렌즈 비네트를 없애고 조작 영역만 종이색으로 받쳤다. 목재의 밝은
  채널 오프셋을 낮추고 대비/768px 해상도로 결을 선명하게 했다. 기본 광량과 사용자가
  고른 조명/개인 배치 값을 초기화하지 않았다. 화면 전체의 블러/샤프닝을 쓰지 않는다.
- 최종 `dart format --output=none --set-exit-if-changed lib test
  tool/capture_preview_test.dart tool/capture_cafe_entry_test.dart`: 181파일 변경 0.
  `flutter analyze --no-pub` 문제 0. `flutter test --no-pub` 291개 통과.
- `flutter test --no-pub --platform chrome test/cafe_image_lifetime_test.dart
  test/cafe_space_web_test.dart test/cafe_watercolor_test.dart test/cafe_entry_test.dart`
  7개 통과. 정면/좌우/근접의 문 너머에 대비색을 놓은 픽셀 검사로 backing/벽 조각이
  덮이지 않는지 확인하며 실제 가까운 조명/가구의 가림은 구분한다. 같은 지점의 ray
  picking이 출입문으로 연결되고 접근 경로와 넓은 유리 폭이 유지되는지 검사한다.
  기존 CanvasKit 이미지 수명·안료 좌표·저장 범위/복원/실패 검사도 통과했다. CI에 추가했다.
- `flutter test --no-pub tool/capture_cafe_entry_test.dart` 수정 전/후 모두 통과.
  최초 수정 전 캡처의 debug 변수 복원 누락을 도구에서 수정한 뒤 다시 실행했다.
  최종 수정 후 9개 고정 시점에서 문/글자판의 격자 깨짐과 상단 광막이 사라진 것을
  확인했다. [정면](../design/cafe/20261123/clear-entrance/after-exit-front.jpg),
  [제보와 가까운 시점](../design/cafe/20261123/clear-entrance/after-exit-photo.jpg),
  [실내](../design/cafe/20261123/clear-entrance/after-entrance-wide.jpg),
  [파일/해시 기록](../design/cafe/20261123/clear-entrance/verification.json)을 남겼다.
- 검사는 이 변경만 담은 분리 작업공간에서 실행했다. 기존 평균 깊이 정렬 렌더러 자체를
  교체하지 않았으며 다른 모든 물체/각도의 가림 오차가 사라졌다고 보고하지 않는다.
  기존 CUA 연결이 없는 채팅이므로 공개 페이지 UI 직접 조작, 실제 iPhone/Android의
  터치·프레임률·발열·오디오·새로고침 복원은 미검증이다. Chrome 자동 검사를 실기기
  검증으로 확대하지 않는다. 기존 hosting project_id/비공개 범위를 유지했다.


### 하부 레일의 추가 검증

전체 291개 검사 뒤 사선 캡처에서 하부 레일과 문턱 사이의 틈을 확인했다. 문턱 뒤쪽이
레일 밑으로 겹치지 않게 줄이고 레일 하단을 문턱 상면에 맞췄다. 낮은 지점의 대비색
픽셀 검사로 수정 전 실패를 재현했고, 수정 후 관련 네이티브 검사 13개·Chrome 7개와
최종 캡처 9개를 다시 통과했다. 이 추가 수정 후 로컬 전체 291개를 반복하지 않았으며
배포 서버의 전체 검사 결과는 아래 배포 기록에서 확인한다.


## 2026-11-24 · 선명도/정문 수정 웹 배포 확인

- 최종 소스 `c758694303982c871107f426951cd02f860d9abc`의
  [Actions 45199193077](https://github.com/namsoon00/writing-human/actions/runs/45199193077)
  build/deploy가 모두 success다. 하부 레일 수정까지 포함한 서버 전체 검사·음성 DSP·
  Chrome 일곱 검사와 release 빌드가 통과했다. 최종 로컬 release 빌드는 44.3초에 성공했다.
- [공개 미리보기](https://namsoon00.github.io/writing-human/?v=c758694)의 index →
  versioned bootstrap → main.dart.js를 HTTP로 따라 확인했다. main SHA-256은
  `6edcbeb127b83ebb9415e4d6d01a0ecc9ba1d43d9de36e183f768435006afaee`로
  검증한 로컬 빌드와 동일하다. 기존 수채화 재질 세 개와 아이콘 글꼴도 200 응답·
  바이트/해시 동일이며 재질 파일명을 앱이 참조한다.
- [HTTP 확인 원문](../design/cafe/20261123/clear-entrance/deployment.json)을 남겼다.
  공개 파일 배포 확인이며 공개 페이지 UI 직접 조작·실제 iPhone/Android 검증은 아니다.
  필사 기록/공간 설정의 저장 키나 초기화 정책을 바꾸지 않았고 공유 작업공간의 다른
  미완성 변경은 배포하지 않았다. 기존 비공개 Sites 식별자/접근 범위도 그대로다.


## 2026-11-24 · 카페 개별 아이템 구현

- 공유 작업공간의 다른 변경을 포함하지 않은 분리 작업공간에서 Flutter/Dart 카페와
  공간 저장만 수정했다. 중앙·창가·안쪽 가구/소품, 서가의 세워 둔 책 34권과 책 묶음,
  카운터 물건과 잔, 펜던트/벽등, 정원 나무/꽃을 독립 선택·배치/상태 대상으로 연결했다.
  건축 구조와 벤치, 물건 내부의 다리·잎 같은 부품은 독립 꾸미기 항목이 아니다.
- `dart format --output=none --set-exit-if-changed lib test
  tool/capture_preview_test.dart tool/capture_cafe_items_test.dart` 변경 0,
  최종 `flutter analyze --no-pub` 문제 0. 네이티브 44개 파일 전체를 8개 이하의 여섯 묶음,
  `flutter test --no-pub --concurrency=2 <files>`로 실행해 298개를 모두 통과했다.
  처음의 단일 전체 실행은 디스크 공간 부족으로 중단됐으며 통과로 집계하지 않았다.
  중단한 실행의 남은 프로세스와 재생성 가능한 빌드 중간 파일을 정리한 뒤 재실행했다.
- 새 검사는 v1 이행/필수 필드 손상 거부, 형제 물건의 상태 독립성, 책상과 자손 이동,
  의자 위치/방향의 실제 앉기·일어서기, 조상 회전 뒤 배치 역변환, 상판 끝·겹침과
  출입 경로, 개별 등 광량, 정원 식재의 입체 메시/배치 제한을 확인한다. 실제 ray hit로
  잔 하나만 바꾸고 편집·저장·선택 초기화/취소가 다른 물건을 바꾸지 않는지 확인했다.
- 기존 실제 SQLite 파일 재열기/계정 범위 분리/쓰기 실패/원본 필사 보존 검사에 새
  인스턴스 맵을 추가해 통과했다. 새 지지 범위에 걸리는 이전 배치를 그대로 불러와
  사용자가 고칠 수 있는지도 검사했다. 메모리 위젯 테스트를 디스크 검증으로 부르지 않는다.
- Chrome은 `cafe_image_lifetime_test`, `cafe_space_web_test`, `cafe_watercolor_test`,
  `cafe_entry_test`, `cafe_items_test`의 12개를 통과했다. 실제 localStorage 새 인스턴스
  복원·범위 분리·손상 보존, 이미지 수명/안료 좌표, 출입문 깨짐 회귀와 새 아이템의
  변환/상태 검사를 포함한다. 서버 CI에도 추가했다. 설치형/웹 저장 키와 Library/백업
  구조, 기존 hosting project_id/비공개 범위는 유지했다.
- `flutter test --no-pub tool/capture_cafe_items_test.dart`로 12개 고정 시점을 캡처했다.
  재질/원화 13개가 모두 로드되고 살아 있는지 검사한 뒤 캡처하고 정원 방문도 확인한다.
  [잔](../design/cafe/20261124/individual-items/cup-close.jpg),
  [종이와 연필](../design/cafe/20261124/individual-items/note-close.jpg),
  [개별 편집](../design/cafe/20261124/individual-items/cup-controls-phone.jpg),
  [정원](../design/cafe/20261124/individual-items/garden.jpg)과
  [캡처/검사 메타데이터](../design/cafe/20261124/individual-items/verification.json)를 남겼다.
  근접 컵/꽃 검수 카메라는 고정 검수 시점이며 모두 일반 보행 도착점이라는 뜻은 아니다.
- 배포용 `node tool/build_github_pages.mjs` release 빌드가 성공했다. 평균 깊이 정렬
  렌더러를 교체하지 않았으므로 모든 물건/각도의 가림 오차나 실제 광학 표현을 보장하지
  않는다. 공개 페이지 UI 직접 조작과 실제 iPhone/Android의 터치·FPS·발열·오디오는
  미검증이다. 기기 간 공간 동기화나 모든 물체의 별도 수작업 모델 파일 제작도 이번
  결과에 포함하지 않는다. 공개 파일 배포 확인은 별도 기록한다.


## 2026-11-24 · 카페 개별 아이템 웹 배포 확인

- 소스 `c2ea0db9de44241c08895954cb1dcc54fae4163a`의
  [Actions 45299252182](https://github.com/namsoon00/writing-human/actions/runs/45299252182)
  build/deploy가 모두 success다. 서버의 전체 검사·단일 음성 DSP·Chrome 검사·release
  빌드가 통과했고, 앱 코드를 로컬에서 검증한 동일 트리로 배포했다.
- [공개 미리보기](https://namsoon00.github.io/writing-human/?v=c2ea0db)의 index →
  versioned bootstrap → main.dart.js를 HTTP로 따라 확인했다. main SHA-256은
  `0becf07eb6c1746a5730248cb66321e1dbcb263f9464e7fd8263c32ff9c571e4`로 검증한 로컬 빌드와 바이트가 동일하다. 기존 수채화
  재질 세 개와 아이콘 글꼴도 200 응답·바이트/해시 동일이며 앱에서 참조한다.
- [HTTP 확인 원문](../design/cafe/20261124/individual-items/deployment.json)을 남겼다.
  공개 파일 배포 확인이며 공개 페이지 UI 직접 조작·실제 iPhone/Android의 터치/성능
  검증은 아니다. 개인 배치/필사 저장 키, 기존 비공개 Sites 식별자/범위, 공유 작업공간의
  다른 미완성 변경은 이번 배포에서 바꾸지 않았다.


## 2026-11-24 · 쓰는 인간체 0.009 자형 크기 보정

- 사용자가 같은 문장 안에서 자형 크기가 달라 보인다고 알려 주었다. 0.008의 완성 한글
  획 외곽 높이는 638–777, 폭은 610–751, 아래선은 82–146 디자인 단위였다(1em=1000).
  ㅣ 계열의 좁은 음절과 받침 유무·가로/복합 모음의 높이 차이가 함께 드러났다.
- 0.009는 완성 음절의 높이를 712–728, 폭을 690–728의 작은 범위로 보정하고
  아래선을 100에 맞췄다. 둥근 ㅇ 받침은 97로 두어 작은 광학적 여유를 남겼다.
  자형의 구조와 곡선은 공유 자모에서 유지하고 전체 음절에 같은 변환을 적용한다.
- 실제 측정 편차: 높이 139→16, 폭 141→38, 아래선 64→3. 이 수치는 획 외곽 경계의
  편차이며 가독성 향상률이나 모든 자형의 최종 광학 승인을 뜻하지 않는다.
  [전후 비교](evidence/20261124/typeface-v009/balance-comparison.png)와
  [14–42px 견본](evidence/20261124/typeface-v009/reading-sizes.png)은 실제 TTF의 FreeType 렌더다.
- `build_typeface.py --install`로 실제 앱 TTF와 배포 원본을 재생성했다. 같은 원본의 두 빌드에서
  SHA-256 `d759a18486b430fdb74c9b6192915e2456f99c31aa4416c89ec23e8bb75c0d05`가 같았다.
  원본·빌더 해시는 두 매니페스트에 기록한다. family와 저장된 글꼴/크기 선택은 유지한다.
- `audit_typeface.py`: 문자 매핑 11,422개, 고유 한글 11,172자, 전체 NFC/NFD 조판과
  명시적 합성 규칙 11,172개, 빈 글자·경계·윤곽 중복 검사 통과.
  [전수 검사](evidence/20261124/typeface-v009/coverage-audit.json)를 남겼다.
- `review_balance.py`: 기존 글자별 advance 11,422개와 비한글 윤곽, cmap, hhea/OS2 줄 메트릭,
  GSUB 조합, GPOS 영문 커닝이 같은지 대조했다. 본문·선택·composing·저장 구조는 수정하지 않는다.
  [크기·보존 대조](evidence/20261124/typeface-v009/balance-audit.json)를 남겼다.
- `dart format --output=none --set-exit-if-changed lib test tool/render_full_typeface_test.dart`:
  183개 파일 변경 없음. `flutter analyze --no-pub`: 이슈 없음.
  `flutter test --no-pub --concurrency=2`: 298개 모두 통과.
- `flutter test --no-pub tool/render_full_typeface_test.dart`: 실제 번들 TTF를 FontLoader로 읽어
  여러 본문 크기와 14·18·23·32·42px 견본을 렌더했다. Flutter 테스트 rasterizer 결과이며
  실제 앱 UI 조작이나 iOS/Android 물리 기기 캡처와 구분한다.
- 별도 임시 Chrome origin의 FontFace/Canvas 검사에서 실제 TTF 로드, 획 표시, `꽃값힣이기시`의
  NFC/NFD 픽셀 일치, advance 176.64px 유지가 통과했다.
  [Chrome 결과](evidence/20261124/typeface-v009/chrome-font-audit.json)는 웹 글꼴 엔진 검사이며
  앱 전체 UI·실기기 IME/성능·모든 자형의 수작업 광학 검수는 이번 확인 범위에 포함하지 않는다.
- 디자이너·기획자·마케터·개발자 판단을 브랜드 페르소나에 갱신했다. 배포와 공개 파일 대조는
  완료 후 따로 기록한다. 기존 비공개 Sites 설정과 사용자 기록은 건드리지 않는다.
- `node tool/build_github_pages.mjs`: 성공. 로컬 release 산출물의 TTF와 앱 자산이 같은
  `d759a184…` 해시인지 확인했으며, 실제 공개 주소의 파일 대조는 배포 후 기록한다.
- Flutter 렌더를 20px 본문 견본까지 포함해 다시 실행했고 1개 검사 통과. 14/20/27.6px
  읽기 견본과 14/18/23/32/42px 자형 견본은 실제 번들 파일로 생성했다.

- 공개 CI [45301791581](https://github.com/namsoon00/writing-human/actions/runs/45301791581)에서
  포맷·분석, 전체 298개 테스트, 음성 Chrome 6개, 공간 Chrome 12개, 웹 빌드·게시가 모두 통과했다.
- 2026-11-24 10:07 KST 공개 주소의 앱 JS·FontManifest·실제 TTF·글꼴 정보 JSON을
  내려받아 로컬 검증 빌드와 바이트 단위로 일치함을 확인했다. 공개 TTF는 895,652바이트,
  SHA-256 `d759a18486b430fdb74c9b6192915e2456f99c31aa4416c89ec23e8bb75c0d05`다.
  [게시 근거](evidence/20261124/typeface-v009/deployment.json)에 커밋과 파일 해시를 남겼다.
  실제 iOS/Android의 육안 가독성·IME·장시간 사용 검수는 이 게시 확인에 포함하지 않는다.


## 2026-11-24 · 아이템 색과 실제 텍스처의 일치 보완

- 마지막 시각 점검에서 먹갈색 의자가 텍스처 적용 뒤 월넛과 같아지고, 나무의 선택지가
  같은 잎 색을 재배열하며, 일부 꽃/책 묶음의 초기 선택 이름이 대표색과 다른 것을 찾았다.
  개별 재질 tint, 잎 팔레트, 기본 색 메타데이터/표지 색 순서를 보완했다. 기본 모습과
  저장 스키마·배치·필사 기록은 유지한다.
- 초기 전체 298개 통과 후의 이 보완에는 관련 네이티브 15개를 다시 실행해 통과했다.
  실제 월넛 이미지를 쓴 의자 화면에서 물체의 ray-hit 픽셀을 비교하는 회귀 검사를
  추가했다. 잎 팔레트가 달라지고 미색 표지가 실제 미색이 되는지도 검사한다.
- 기존 Chrome 12개에 재질 검사 네 개를 더한 16개를 통과했다. 실제 셰이더에 색이
  적용되는지를 네이티브/Chrome 양쪽에서 확인했다. 14개 시점 캡처·재질 13개 로드 검사,
  release 빌드·최종 정적 분석도 통과했다. 최신 전체 검사는 아래 서버 배포 기록에서 구분한다.
- [먹갈색 의자](../design/cafe/20261124/individual-items/chair-finishes.jpg),
  [연녹 잎](../design/cafe/20261124/individual-items/garden-light-leaves.jpg)과
  [검사 메타데이터](../design/cafe/20261124/individual-items/verification.json)는 실제 Flutter
  테스트 렌더/자동 검사다. 실제 휴대폰 터치/FPS 검증으로 보고하지 않는다.

- 동시 반영된 서체 0.009 커밋 `1ec24673abbfe0a07a79263883ac98deee93482f`를 보존해
  통합했다. 서체 관련 소스/TTF와 문서 추가를 덮어쓰지 않았다. 이 통합 상태에서 관련
  네이티브 15개·Chrome 16개·14개 캡처·release 빌드·정적 분석을 다시 통과했다.


## 2026-11-24 · 아이템 재질 색 보완의 웹 배포 확인

- 최종 소스 `4d4266e52abf8e55dcb8151a94ae1cf22d74419f`의
  [Actions 45303273947](https://github.com/namsoon00/writing-human/actions/runs/45303273947)
  build/deploy가 모두 success다. 새 재질 회귀를 포함한 서버 전체 검사·음성 DSP·Chrome
  검사·release 빌드가 통과했다. 병행 반영된 서체 0.009 및 배포 확인 문서를 보존했다.
- [최종 공개 미리보기](https://namsoon00.github.io/writing-human/?v=4d4266e)의 index →
  versioned bootstrap → main.dart.js를 HTTP로 따라 확인했다. main SHA-256은
  `3669880386909af0d12591034e93d97bff996c42c8f00c48e4e1ba5c13bc6e8a`로 통합 상태의 로컬 release 빌드와 바이트가 같다.
  수채화 재질 세 개·아이콘 글꼴·쓰는 인간체 TTF·FontManifest도 공개 파일과 동일하다.
  쓰는 인간체는 병행 반영된 `d759a184…` 파일과 같은 해시이고 매니페스트에 등록돼 있다.
- [공개 파일 대조](../design/cafe/20261124/individual-items/deployment-colors.json)를 남겼다.
  직접 공개 UI를 조작하거나 실제 iPhone/Android의 터치·FPS·발열·오디오를 검수했다는
  뜻은 아니다. 저장된 필사/배치의 키와 계정 범위, 비공개 Sites 설정은 그대로 유지했다.

## 2026-11-24 · 개별 물건의 1인칭 사용 동작

- 최종 `cafe_actions_test` 9개 + `cafe_camera_test` 13개 + 실제 재질 캡처 1개,
  네이티브 23개가 통과했다. 별도 공간/아이템/문맥 안내/입구/이미지 수명 검사 16개도 통과했다.
  `dart format --output=none --set-exit-if-changed`와 `flutter analyze --no-pub`를 실행했다.
- Chrome에서 새 동작 9개와 실제 찻잔 터치/채우기/편집 2개, 최종 11개가 통과했다.
  같은 실행 환경의 기존 재질/수명/웹 복원/입구/아이템 회귀 16개도 통과했다.
  들어 올린 기하와 picking의 일치, 받침 유지, 모금/재채우기, 경첩의 실제 종이 면,
  물 주기/가지/조명, 펜에서 기존 필사 진입, 의자 당기기/다시 넣기와 형제 독립성을 검사했다.
- 실제 SQLite 임시 파일을 닫고 재열어 남은 양/돌봄 상태와 계정별 복원을 대조하고,
  실패한 쓰기가 마지막 공간과 필사 데이터를 바꾸지 않는지 검사했다. Chrome의 실제
  localStorage는 새 store 인스턴스 복원·범위 분리·손상/실패 보존을 검사했다.
  메모리 store 위젯 검사에서는 모금 저장 실패의 draft/재시도와 앱 비활성화 중 취소를 확인했다.
- [실제 Flutter 동작 화면 6개](../design/cafe/20261124/actions/first-person-actions.jpg)와
  [검사 메타데이터](../design/cafe/20261124/actions/verification.json)를 남겼다. 390×844 뷰에
  실제 번들 글꼴과 13개 재질을 로딩한 합성 빈 라이브러리 fixture다. 손에 든 물건은
  상판/긴 선반의 평균 깊이 순서가 덮지 않게 하고, 앉아서 드는 높이와 돌아놓는 시선을 보완했다.
- iPhone/Android 실기기의 터치 감각·FPS·발열·스피커 소리와 직접 공개 UI 조작은 미검증이다.
  음원 네 개는 자체 합성 WAV이고 opt-in 동작을 유지했다. 저장된 필사/폰트/배치의 기존
  키와 계정 범위를 보존하며 .openai/hosting.json과 비공개 Sites 접근 설정은 변경하지 않았다.


## 2026-11-24 · 물건 사용 동작의 웹 배포 확인

- 소스 `29ba6ab2e2d05ca8b21a8569ad018776c64bc9b8`의
  [Actions 45316005092](https://github.com/namsoon00/writing-human/actions/runs/45316005092)는
  build/deploy 모두 success다. 서버 네이티브 전체 308개·음성 DSP 6개·Chrome 25개,
  포맷·정적 분석·release 빌드가 통과했다. 로컬 Pages release 빌드도 통과했다.
- [공개 미리보기](https://namsoon00.github.io/writing-human/?v=29ba6ab)의 index →
  versioned bootstrap → main.dart.js를 HTTP로 확인했다. main SHA-256
  `6c44e8cea962ca4be7a03258cadc4fe93aa99da167623caea86351c137a9aaff`는 로컬 빌드와
  바이트가 같다. 새 동작 음원 4개·재질 3개·아이콘/쓰는 인간체·FontManifest도 같은 파일이다.
  [공개 파일 대조 기록](../design/cafe/20261124/actions/deployment.json)을 남겼다.
- 공유 작업 폴더의 기존 전체 조명 설정 개선을 보존해 합쳤다. 합친 카페/아이템/실제 저장소
  검사 17개와 `flutter analyze --no-pub lib test tool hook`는 통과했다. 공유 폴더 전체 분석의
  6개 경고는 artifacts/button-style-release 및 artifacts/source-footer-publish에 있던
  복제 캡처 파일의 미사용 import/선언이다. 해당 생성물과 기존 인덱스는 변경하지 않았다.
- 직접 공개 UI 조작과 실기기 터치·FPS·스피커 검수는 수행하지 않았다. 새 저장 결과는
  기존 로컬 계정 범위를 사용하며 글과 공간의 저장 실패/재시도, 서체 0.009를 유지한다.

## 2026-11-24 · 돌아갈 자리와 오늘의 문장

- [생성 시안](../design/cafe/20261124/homecoming/window-homecoming-concept.png)과
  [프롬프트/생성 방식](../design/cafe/20261124/homecoming/concept.json)은 image_gen built-in의
  방향 제안이다. 사용자가 앞서 제안한 방향의 작업 진행을 요청해 시안을 먼저 제시하고 구현했다.
  생성 이미지를 앱 배경으로 쓰거나 실제 앱 품질로 소개하지 않는다.
- 새 홈/자리/문장/이미지 교체, 기존 아이템/의자/카메라/정원/실제 SQLite 복원과 캡처를
  묶은 네이티브 46개가 통과했다. 별도 전체 앱 연결 2개는 기존 책에 새 필사를 보관하고
  저장 실패 후 같은 후보를 재시도해 중복 글과 기존 본문 변경을 막는 것을 확인했다.
- Chrome 12개는 새 공간 흐름 9개, 전체 앱 필사/실패 재시도 2개, 실제 localStorage 복원
  1개다. v1~v3 이행, v4 잘못된 설정 거절, 저장 실패 draft/재시도, 계정 범위, 쓰지 않고
  머물기, 선호 의자로 돌아오기, 정확한 문장/출처 연결, 교체 atlas 수명을 검사했다.
- 마지막 문장의 의미 단위 줄바꿈을 보완한 뒤 최종 캡처·정적 분석·로컬 Pages release
  빌드도 통과했다. dart format은 193개 파일에서 수정 사항이 없었다.
- [실제 Flutter 구현 화면](../design/cafe/20261124/homecoming/actual-homecoming.jpg)은
  합성 빈 라이브러리 fixture에서 실제 글꼴·13개 재질과 글자 atlas 1개를 로딩한 렌더다.
  390×844와 1200×800 시점, 비/해 질 무렵, 오늘의 문장과 개인 액자 5개 화면을 캡처했다.
  [메타데이터](../design/cafe/20261124/homecoming/verification.json)에 해시와 범위를 남겼다.
- 초기에 임시 컴파일/캡처 저장 공간 부족으로 중단된 실행은 통과로 세지 않았다. 사용하지
  않는 빌드 캐시를 정리한 뒤 위 검사를 재실행했다. 사용자 기록과 실행 중 웹 서버는 유지했다.
- iPhone/Android 실기기 터치·FPS·발열·오디오와 직접 공개 UI 조작은 미검증이다.
  재방문하고 싶은 마음이나 휴식 효과가 좋아졌다는 사용자 실험 결과는 없다.
  기존 필사/저장 키·계정 범위·폰트와 비공개 Sites project_id/접근 설정은 유지했다.


## 2026-11-24 · 돌아갈 자리의 배포 회귀 보완

- 첫 서버 전체 회귀는 319개 통과·1개 실패로 배포되지 않았다. 기존 실제 SQLite
  필사 재열기 검사가 새 자리 저장 I/O보다 먼저 controller의 빈 대기열을 기다려
  입력 화면이 열리기 전에 입력하려 했다. 앱 코드를 바꾸지 않고, 실제 I/O와 프레임을
  진행하며 카페 화면이 닫히는 결과를 기다리도록 고쳤다. 로컬에서 실패를 재현한 뒤
  같은 실제 파일 저장·닫기·재열기 검사가 통과한 것을 확인했다.
- 공유 폴더의 기존 전체 조명 설정을 보존해 합친 뒤 14개 카페 검사가 통과했다.
  변경 Dart 19개 포맷은 수정 없음이며 앱 소스 `flutter analyze --no-pub lib test tool hook`는
  통과했다. 공유 폴더 전체 분석은 `artifacts/`의 복제 소스에서만 273개 문제를 보고했다.
  해당 생성물, 기존 인덱스, 로컬 폰트, 실행 중 웹/기기 세션은 변경하지 않았다.

- 보완 소스 `eee7a157a23d54e09d1fb6c856ae5cc6bb21f467`의
  [Actions 45382826020](https://github.com/namsoon00/writing-human/actions/runs/45382826020)는
  build/deploy 모두 success다. 포맷·정적 분석·네이티브 전체 320개·음성 DSP 6개·Chrome
  36개·최종 Pages release 빌드가 통과했다.
- [공개 웹 미리보기](https://namsoon00.github.io/writing-human/?v=eee7a15)의 index →
  versioned bootstrap → main.dart.js를 HTTP로 대조했다. main SHA-256
  `3b8c354417e33a2f62121a09b13b84155fecb2e1fc75ab347c61536a70ba66ba`는 로컬 release와
  바이트가 같다. 기존 재질 3개·동작 음원 4개·아이콘/쓰는 인간체 0.009·FontManifest도
  모두 같고 새 문장/공간 동작 키가 배포 파일에 포함됐다.
  [파일 대조 기록](../design/cafe/20261124/homecoming/deployment.json)을 남겼다.
- 이 검증은 직접 공개 UI 조작이나 iPhone/Android 실기기 검수가 아니다.
  저장 키·로컬 계정 범위·비공개 Sites project_id/접근 설정은 변경하지 않았다.


## 2026-11-24 · 문구대 종이와 상판의 가림 오류

- 사용자가 휴대폰에서 노트에 원목 줄무늬가 겹쳐 보이는 화면을 제보했다. 기존
  평균 거리 정렬은 긴 상판과 작은 종이 면의 실제 가림 관계를 보장하지 못했다.
  면 평면 분할(BSP)로 교체하고 분할점의 UV/조명색, 근평면/화면 밖 면 제외를 유지했다.
- 수정 전 HEAD의 렌더를 복제한 일회 진단에서 같은 지지면 검사가 실패하는 것을
  확인했다(종이 샘플의 R161, 기대값 >225). 진단 복제 코드는 검사 후 제거했다.
  수정 후 Chrome에서 양쪽/비스듬한 시점의 종이, 교차 면과 실제 nearest-hit 일치,
  이미지 핸들 반복 생존 검사 3개가 통과했다.
- 기존 동작/홈/180개 카메라 자세 렌더와 지지면 검사 20개가 통과했다. 해당 묶음의
  첫 캡처는 캡처 도구 자신의 debug shadow 복원 검증에 실패했다. 불필요한 override를
  제거한 최종 지지면/교차면/캡처 묶음 3개는 모두 통과했다. 위 숫자는 중복이 있으므로
  합산한 고유 테스트 수로 보고하지 않는다. `flutter analyze --no-pub`는 no issues다.
- [정면](../design/cafe/20261124/occlusion-fix/stationery-close.jpg),
  [비스듬한 시점](../design/cafe/20261124/occlusion-fix/stationery-oblique.jpg),
  [낮은 시점](../design/cafe/20261124/occlusion-fix/stationery-low.jpg),
  [중앙 테이블](../design/cafe/20261124/occlusion-fix/central-desk.jpg)은 실제 번들
  글꼴·13개 재질을 로딩한 Flutter 합성 빈 라이브러리 fixture의 390×844 렌더다.
  [검사 범위와 해시](../design/cafe/20261124/occlusion-fix/verification.json)를 남겼다.
- 저장한 배치/상태·필사·폰트·비공개 Sites 프로젝트/접근 설정을 변경하지 않았다.
  직접 공개 UI 조작과 iPhone/Android 실기기 터치·FPS·발열·오디오는 미검증이다.
- 최종 192개 Dart 파일 포맷은 수정 없음이며 로컬 Pages release 빌드도 통과했다.
- 공유 폴더에도 이번 14개 파일만 합쳤다. 기존 조명 UI/서체/인덱스와 다른 작업을
  보존했고 앱 소스 정적 분석 및 가림/물건 조작 5개 검사가 통과했다.
- 첫 서버 전체 회귀는 321개 통과·1개 실패로 배포되지 않았다. 밝은 금속 띠의
  실제 x=.20 지점을 어두운 연필 몸통으로 가정하던 기존 재질 검사가 원인이었다.
  몸통의 실제 지점을 고르고 nearest-hit가 연필인지 함께 확인하며, 금속 띠가 몸통보다
  밝게 남는 별도 검사도 추가했다. 테스트를 느슨하게 하거나 가구를 이동하지 않았다.
  최종 재질/가림 네이티브 6개는 통과했다. 이 보완은 검사 파일만 바꿨다.
- 검사 보완 후 Chrome 재질 검사 4개도 통과했다. 최종 소스
  `2444ed698b7f4c3b79a7dfafac3e9f8d34e31825`의
  [Actions 45396910273](https://github.com/namsoon00/writing-human/actions/runs/45396910273)는
  포맷·정적 분석·네이티브 322개·음성 DSP 6개·Chrome 38개·release 빌드·웹 배포가
  모두 success다.
- 게시 전 첫 HTTP 요청은 이전 버전을 반환했다. 배포 success 후 새 쿼리로 다시 확인한
  [공개 수정본](https://namsoon00.github.io/writing-human/?v=2444ed6&check=1795524959)의
  index → versioned bootstrap → main.dart.js는 로컬 release와 바이트가 같다. main
  SHA-256은 `9c4b82a46784986782fc14f37c0183d377911bfd2f125fa0e139aac127d7f475`다.
  재질 3개·기존 동작 음원 4개·아이콘/쓰는 인간체 0.009·FontManifest도 동일하다.
  [공개 파일 대조 기록](../design/cafe/20261124/occlusion-fix/deployment.json)을 남겼다.
  HTTP 파일 대조를 공개 UI 조작이나 실기기 검수로 표현하지 않는다.


## 2026-11-24 · 선택한 연필 원음으로 글씨 쓰는 소리 교체

- 사용자는 [기억창고의 사각사각 연필 ASMR](https://www.youtube.com/watch?v=KxVtZQxxA1s)을
  골랐고 재사용 조건 확인 질문 뒤 원음 적용을 명시했다. 외부 채널의 실제 녹음을 사용하며
  자체 합성이나 자유 이용 음원으로 표시하지 않는다. 공개 재사용 라이선스를 별도로 입증했다고
  주장하지 않는다. 영상 ID·제작자·원본/결과 해시·처리값은 번들 info JSON에 남겼다.
- 원본 Opus 스트림 SHA-256은 `7b21871ac969ec553884fe5fe97df5b7ab580475b72f1541db638fbd0de741f6`.
  부동소수점 디코드 후 모노 44.1kHz PCM16으로 준비했다. 앞 0.055초·뒤 약 0.017초를
  정리하고 40ms 선형 경계 겹침 및 고정 음량 +24.630dB만 적용했다. 음높이·속도·EQ·
  노이즈 제거·합성 대체는 적용하지 않았다.
- 새 파일 `pencil-on-paper-original.wav`: 321710샘플, 7.295011초, RMS 0.025,
  peak 0.3241. SHA-256 `10f5de0304ddfe461a19e57a5963bd7f1c973deadc3db1d5d7e632d18bb18360`.
  옛 두 음 리듬은 과거 검증 자료를 위해 보존하고 현재 앱 번들에서는 제외한다.
- 기존 글씨 쓰는 소리 설정, 한 재생 흐름, 3초 대기, 850ms 페이드, 재개·화면 종료·
  앱 비활성화 경로와 한글 입력 감지는 바꾸지 않았다. 입력·선택·composing·저장 필드는
  수정하지 않았다. 다섯 역할에서 다음 작업에 사용할 판단을 페르소나에 반영했다.
- `dart format`: 관련 Dart 2개 정리. `flutter analyze --no-pub`: 이슈 없음.
  전체 `flutter test --no-pub --concurrency=2` 실행 중이며 새 원음 번들/해시/길이/PCM 검사와
  글자·한글 조합 감지 2개는 이미 통과했다. 전체 및 배포 결과는 완료 후 덧붙인다.
- 실제 Chrome의 Web Audio OfflineAudioContext에서 번들 WAV를 디코드해 16초 출력으로
  두 번 이상 반복하고 15초에 정지했다. 반복 오차 0, 정지 이후 peak 0,
  peak 0.32411로 확인했다. [결과](evidence/20261124/pencil-original/browser-audio.json)는
  실제 음성 디코더/렌더 검사이며 스피커 청음·앱 UI의 신뢰된 입력 활성화·실기기 전체 검증은 아니다.
- 작업 전 여유 공간을 확인했고 도구 다운로드·디코드·Chrome 임시 폴더는 try/finally로
  정리했다. 격리 release worktree는 검증 자료 보관과 원격 반영 확인 후 정리한다.

- 로컬 전체 테스트 322개와 release 웹 빌드가 완료됐다. 음원 준비에는 DC 평균 정렬도
  포함했으며, 들리는 음높이·속도·질감을 재설계하지 않았다.
- 공개 CI [45405590143](https://github.com/namsoon00/writing-human/actions/runs/45405590143):
  포맷·분석, 전체 322개, Chrome 음성 6개·공간 38개 검사, 웹 빌드·게시 모두 통과했다.
- 2026-11-24 22:49 KST 공개 웹의 앱 JS·새 WAV·출처 JSON을 내려받아 검증 빌드와
  바이트 단위로 일치함을 확인했다. WAV는 643,464바이트이며 SHA-256은
  `10f5de0304ddfe461a19e57a5963bd7f1c973deadc3db1d5d7e632d18bb18360`이다.
  [게시 근거](evidence/20261124/pencil-original/deployment.json)를 남겼다.
- 원격 게시 트리와 로컬 트리, 저장한 최종 자료를 확인한 뒤 이번 release worktree를
  `git worktree remove`로 정리했다. 다운로드/디코드 도구·Chrome 프로필·중간 PCM·
  전송용 base64/JSON도 정리했다. 원본 WebM·적용 WAV·출처/처리 증거·검사 로그는
  `output/pencil-original-20261124/`에 보존한다. 정리 후 남은 공간은 약 82GiB다.
- 실제 iPhone/Android 스피커 청음과 앱 전체 UI에서의 입력 활성화는 이번 확인 범위와 구분한다.

## 2026-11-24 · 천천히 흐르는 빛과 나의 소리 풍경

- 사용자가 생성 시안을 보고 빛의 흐름·소리의 거리감·개인 조합 기억의 우선 구현을
  지시했다. [시안과 프롬프트](../design/cafe/20261124/return-atmosphere/concept.json)를
  실제 앱 화면으로 소개하지 않는다. 계절 식재와 개인 문장 낭독은 이번 구현 범위가 아니다.
- CafeSpace v5에 조합/빛 켜짐만 저장하고 재생 여부·진행 시간은 저장하지 않는다.
  v1~v4 이행과 v5 손상 거절, 실제 임시 SQLite 닫기/재열기, Chrome 실제 localStorage의
  복원·계정 범위·실패 보존을 확인했다. 기존 글·본문·선택·IME 리스너는 수정하지 않았다.
- 개발 중 전체 네이티브 329개가 통과했다. 마지막 그림자 가독성/오류 안내 보완과
  최신 원음 필사 소리 변경을 합친 뒤 새 기능·재질·원음 소리·캡처 묶음 16개가 통과했다.
  최종 Chrome 새 기능 9개, 앞서 시행한 실제 웹 저장소 검사 1개도 통과했다. 위 실행은
  중복을 포함하므로 합산해 고유 전체 검사 수로 보고하지 않는다.
- 밝은 램프가 잎 음영을 흰색으로 포화시키던 것을 실제 렌더에서 확인해 광량 제한 뒤에
  농담을 곱하도록 보완했다. 밝은 램프 아래서도 그림자가 보이고 움직이는 픽셀 검사를
  추가했다. 배경/비활성/TickerMode/동작 줄이기 때의 시계 중단, 지연 오디오 활성화의
  취소, 실패 후 다시 켜기, 보이는 설정 draft와 재저장을 검사했다. 오디오 출력은 단위
  검사에서 fake를 주입했으며 실제 스피커 청음 검사와 구분한다.
- [오후 창가](../design/cafe/20261124/return-atmosphere/afternoon-window.jpg),
  [빛이 기운 창가](../design/cafe/20261124/return-atmosphere/late-window.jpg),
  [잎 그림자](../design/cafe/20261124/return-atmosphere/leaf-shadow-desk.jpg),
  [빛과 소리 패널](../design/cafe/20261124/return-atmosphere/personal-sound-mix.jpg)은
  실제 번들 글꼴·13개 재질·문장 atlas를 쓴 합성 빈 라이브러리 Flutter fixture다.
  390×844, 2배 캡처이며 실제 공개 페이지나 휴대폰 화면 캡처가 아니다.
- 로컬 release를 인앱 브라우저에서 열어 직접 켜기/끄기/다시 켜기와 실제 정원 이동 중
  재생 상태 유지, 새로고침 후 재입장 시 음소거를 확인했다.
  [로컬 브라우저 재생 화면](../design/cafe/20261124/return-atmosphere/local-browser-audio.jpg)을
  보관했다. 이 조작은 마지막 미세 그림자/스위치 색 보완과 원음 소리 병합 전의 같은
  카페 오디오 백엔드에서 수행했다. 헤더 닫기는 브라우저 자동화 시간초과로 완료 여부를
  확인하지 못했으며 새로고침 경로로 재입장을 확인했다. 단위 검사의 dispose 확인과
  해당 브라우저 조작을 구분한다. 실제 청음이나 최종 공개 UI 검수라고 보고하지 않는다.
- 마지막 포맷은 199개 파일에서 수정 없음이고, 정적 분석은 no issues다. 최신 원격
  `0bf8ee6`의 원음 필사 소리 변경을 보존해 합쳤으며 로컬 Pages release 빌드도 통과했다.
  [음원·이미지 해시와 범위](../design/cafe/20261124/return-atmosphere/verification.json)를 남겼다.
- iPhone/Android 실기기 재생·터치·FPS·발열·스피커/헤드폰 음질과 실제 재방문 의향은
  미검증이다. 기존 글/공간 저장 키·계정 범위·폰트·비공개 Sites 프로젝트와 접근 범위는 유지했다.


## 2026-11-24 · 입력보다 많이 들리는 연필 소리 보정

- 사용자는 실제 쓰는 양보다 소리가 많다고 알려 주었다. 종전 배경 리듬용 3초 대기와
  850ms 페이드가 실제 연필 녹음에도 남아 있어 한 글자 뒤 최대 약 3.85초 이어졌다.
- 입력 대기 120ms·페이드 60ms로 바꿔 단발 입력의 잔여 재생 목표를 약 180ms로 줄였다.
  연속 입력만 한 소스로 이어지고, 빠르게 돌아오면 페이드를 취소해 중복 소스를 만들지 않는다.
  진입·재개는 25ms, 화면 종료는 60ms로 처리한다. 처음 600ms의 약한 준비 구간은 건너뛰어
  한 번의 짧은 입력에서도 실제 연필 획이 들리도록 했다. 원음 파일·음량 설정은 바꾸지 않는다.
- 웹은 멈출 때 실제 오디오 시간으로 위치를 저장하고 다음 입력에서 이어 간다. 설치형은
  stop 대신 pause/resume으로 녹음 위치를 보존한다. 기존 입력 감지·본문·selection·composing·
  저장/동기화 필드는 수정하지 않았다. page turn 단발 재생도 유지한다.
- PaperSoundPlayback으로 실제 컨트롤러를 구동한 단발·연속·무효 입력·화면 종료·늦은 재생
  취소 검사와 기존 원음/IME 검사 4개가 통과했다. 마지막 lead-in 보정 뒤 관련 검사를 재실행하고
  전체 회귀/게시 결과를 완료 후 덧붙인다.
- 실제 Dart 컨트롤러와 웹 출력을 `tool/writing_audio_probe.dart`로 별도 빌드하고
  `tool/check_writing_audio_probe.mjs`에서 Chrome의 신뢰된 키 이벤트로 오디오를 활성화했다.
  단발 182.2ms, 재개 위치 0.6→0.7393초, 빠른 세 입력의 소스 1개, 페이드 중 재개 시
  소스 1개, 종료 뒤 context closed와 늦은 재생 없음이 통과했다.
  [결과](evidence/20261124/pencil-timing/browser-timing.json)는 실제 컴파일한 오디오 코드의
  fixture 검사이며 제품 전체 UI, 실제 휴대폰 IME/스피커 청음과 구분한다.
- 다섯 역할에 입력량과 원음의 획 수를 따로 비교하는 기준을 반영했다. 디스크 여유를
  확인한 격리 작업 폴더를 사용하고, 최종본/근거 보관 및 원격 반영 확인 후 정리한다.
- 로컬 전체 회귀 324개가 통과했고, 600ms 시작 위치 보정 뒤 관련 4개를 다시 실행해
  모두 통과했다. 통합된 최신 main을 보존한 상태의 `flutter analyze --no-pub`도 이슈 없음이다.
  최종 공개 CI와 게시 파일 대조는 완료 후 별도로 기록한다.

## 2026-11-24 · 카페 빛과 소리 웹 게시 확인

- 소스 `6242927bbd20bb502bc259af4443a159a537cc3d`의
  [Actions 45410362801](https://github.com/namsoon00/writing-human/actions/runs/45410362801)는
  포맷·정적 분석·네이티브 331개·음성 DSP 6개·Chrome 47개·최종 빌드·배포가
  모두 success다. 로컬 release 빌드와 포맷/정적 분석도 통과했다.
- [공개 카페](https://namsoon00.github.io/writing-human/?v=6242927&check=1795529755)의
  index → versioned bootstrap → main.dart.js를 HTTP로 대조했다. main SHA-256
  `46c0f14cff2c5f6b9672db5aa776fc1f63ec68c1b18c55acdad5df6df170278a`는 로컬 release와
  바이트가 같다. 재질/서체/FontManifest·기존 동작 소리·환경음 네 개·기존 원음 필사
  WAV와 출처 JSON까지 16개 자산도 모두 같은 파일이다.
  [공개 파일 대조](../design/cafe/20261124/return-atmosphere/deployment.json)를 남겼다.
- 공유 작업 폴더에는 이번 파일만 합쳤다. 기존 전체 조명 제어를 보존해 충돌 한 곳을
  해결했고 변경 Dart 14개 포맷은 수정 없음, 앱 소스 정적 분석과 관련 검사 12개가 통과했다.
  루트 인덱스·폰트·다른 로컬 작업은 유지했다.
- 게시 확인 후의 별도 필사 소리 변경 `760c053`을 덮어쓰지 않고 이 검증 기록의
  기반으로 보존했다. 위 공개 대조는 명시한 카페 소스의 게시 시점 결과이며 이후 별도
  필사 소리 버전의 검증 결과를 대신하지 않는다. 실제 휴대폰 청음·FPS는 여전히 미검증이다.

- 최종 공개 CI [45411740708](https://github.com/namsoon00/writing-human/actions/runs/45411740708)에서
  최신 main의 다른 변경을 포함한 전체 333개, Chrome 음성 6개·공간 47개, 포맷·분석·
  웹 빌드·게시가 모두 통과했다. 로컬 마지막 관련 검사 4개와 분석도 통과했다.
- 2026-11-24 23:28 KST 공개 JS·원음 WAV·출처 JSON이 통합 검증 빌드와 바이트 단위로
  일치했다. 앱 JS SHA-256은 `717e1ca12538832115f6827aca41ab3939bd1a821944d43a0cd65228845716f3`다.
  원음 WAV SHA-256 `10f5de0304ddfe461a19e57a5963bd7f1c973deadc3db1d5d7e632d18bb18360`는
  이전과 같아 음원/음량 교체가 아닌 입력 제어 보정임을 확인했다.
  [게시 근거](evidence/20261124/pencil-timing/deployment.json)를 남겼다.
- 원격 트리·최종 자료 보관·로컬 변경 없음 확인 후 관리하던 release worktree와 빌드 캐시를
  `git worktree remove`로 정리했다. Chrome 프로필·전송용 JSON도 정리했고, 코드·검사 로그·
  프로브 결과·게시 근거는 보존했다. 정리 뒤 남은 공간은 약 82.0GiB다.
  실제 iOS/Android의 청음·전체 제품 UI 입력 검수는 이 결과와 구분한다.

## 2026-11-24 · 카페 소음 제보에 따른 음량 보정

- 범위: 전체 음량 기본20%, 두 배경음의 작은 기본 조합, 소스별 trim, 동작음 연동,
  v5→v6 조합 보존 이행. 필사 입력·연필 원음·배치는 변경하지 않았다.
- 원본 WAV의 PCM peak/RMS와 거리 감쇠 전 합산 peak 상한을
  `design/cafe/20261124/quiet-sound/signal-levels.json`에 기록했다. 새 기본값의 상한은
  -43.08 dBFS, 이전 기본 조합을 보존한 이행값은 -34.04 dBFS다. 이는 기기 음압이나
  사용자의 체감 음량 측정이 아니다.
- 실행 검사와 공개 배포 결과는 아래에 기록한다. 휴대폰 실기기 청음은 미검증이다.
- 로컬: `dart format --output=none --set-exit-if-changed lib test` 통과,
  `flutter analyze --no-pub` 문제 없음. 관련 네이티브 29개 통과(디스크 SQLite 포함),
  동작음 보완 후 카페 음량/정원 15개 재검사 통과. Chrome 음량/실제 localStorage/정원
  16개 통과. 이후 접근성 이름 보완의 최종 검사는 배포 CI에서 확인한다.
- 공개 배포 CI [45415650094](https://github.com/namsoon00/writing-human/actions/runs/45415650094):
  최종 소스의 format/analyze, 네이티브335·Chrome49·음성 DSP6개 및 웹 빌드 통과.
- 루트의 기존 전체 조명 편집 작업을 보존한 3-way 반영 후 `flutter analyze --no-pub
  lib test tool hook` 문제 없음, 음량/개별 물건 조작14개 통과. 루트 인덱스는 건드리지 않았다.
- 별도 빈 로컬 브라우저에서 초기 음소거, 기본 전체 음량20%, 두 소리만 켠 상태,
  10%로 낮춘 뒤 닫기/재열기 때 보존 및 자동 재생 없음 확인.
  `design/cafe/20261124/quiet-sound/browser-volume.jpg`는 그때의 실제 브라우저 캡처다.
  공개 UI 조작·휴대폰 청음·음압 측정과 구분한다.
- 최종 HTTP 대조에서 초기 로컬 증분 빌드가 마지막 동작음 로딩 중 음량 변경/취소
  보완 전 캐시를 남긴 것이 확인됐다. 공개 CI 빌드에는 해당 보완이 들어 있었다.
  로컬 `flutter clean` 후 순차 재빌드해 다시 대조한다. 브라우저 캡처는 변경되지 않은
  음량 UI/저장 동작의 확인이며, 마지막 취소 보완의 직접 청음 근거로 쓰지 않는다.
- clean 재빌드 후 공개 HTTP200 앱 JS가 로컬과 바이트 단위로 일치했다. SHA256:
  `c51d9e85ac984da6ef753b88f0eef68ee7610208a8e5a487cab751983cabf006`.
  음원·재질·폰트 등16개 자산도 모두 일치했다. 빌드/배포 모두 성공했으며
  `design/cafe/20261124/quiet-sound/deployment.json`에 URL·해시·범위를 기록했다.
  휴대폰 실기기 청음과 공개 UI 직접 조작은 미검증이다.
- 최종 근거는 design 경로와 루트 `output/cafe-quiet-evidence-9a9ff70/`에 보관한다.
  이번 작업의 임시 빌드·미리보기 서버·작업 폴더는 원격 보관 확인 후 정리한다.

## 2026-11-25 · 카페의 합성 배경 반복음 제거

- 요청: ‘시시시’ 반복 잡음을 빼고 기본은 고요하게 둔다. 네 배경 루프와 번들을
  제거하고 동작음/흐르는 빛만 남겼다. 과거 공간 데이터·필사 입력은 유지한다.
- 테스트: 실제 앱 번들에 네 음원이 없는지, 최대치 과거 조합으로 생산 output을
  시작/정지/재시작해도 자산 로드/오디오 자원이 필요 없는지 검사한다. UI에 없어진
  조합 슬라이더를 남기지 않으며 동작음 음량/빛의 저장 실패와 재시도를 유지한다.
- 실행 결과와 공개 배포 범위는 아래에 기록한다. 실기기 청음은 미검증이다.
- 로컬 관련 네이티브21개 통과: 실제 번들의 동작음 양성 대조와 네 반복음 부재,
  이전 최대 조합의 silent output, SQLite 디스크 재열기·저장 실패 보존, 정원/동작음
  동작을 검사했다. 초기 테스트의 동기 자산 오류 처리 방식을 보완한 뒤 전부 재실행했다.
  `dart format --output=none --set-exit-if-changed lib test`와 `flutter analyze --no-pub`를
  실행하며 최종 공개 CI 및 HTTP 대조 결과는 아래에 남긴다.
- 로컬 최종 format:196개 파일 변경 없음, analyze 문제 없음. 웹 빌드 통과.
  빌드 JS/AssetManifest 및 실제 자산 폴더에서 네 WAV가 모두 빠진 것을 확인했다.
  로컬 JS SHA256은 `c65cdb221764a615c4776d9b49ba7bfa9088bdd667134e6f8f467c9b4694f01a`다.
- 기존 루트의 조명 편집 등 미발행 작업을 보존해 반영했다. 루트 인덱스 전후 동일 확인,
  `flutter analyze --no-pub lib test tool hook` 문제 없음, 개별 물건 조작3개 통과.
  실행 로그는 `output/cafe-silence-evidence-558c43a/`에 보관한다.
- 첫 공개 검사45493155473은 새 음원 부재 테스트가 Chrome의 자산 로딩을 기다리며
  정체됐다. 제품의 제거 코드가 아니라 테스트 방식의 문제로, 직접 누락 파일을 로드하는
  대신 생산 output의 자산/플랫폼 호출0회를 검사하도록 바꿨다. 실제 번들 부재는 별도
  release JS/AssetManifest/파일 검사로 확인한다. 수정한 Chrome 단일 검사1개 통과.
  정체된 이번 검사만 교체하기 위해 다음 run의 concurrency 취소를 일시 허용하며,
  최종 검증 기록 커밋에서 기존 cancel-in-progress:false를 복원한다.
- 수정 후 로컬 `flutter analyze --no-pub` 문제 없음, 네이티브12·Chrome12개 모두
  통과했다. Chrome에서 대기하던 자산 요청은 없앴고 테스트는 생산 factory가 자원
  요청을 하지 않는지만 검사한다. 실제 번들 부재는 release/HTTP 검사와 구분한다.
  이전 실행45493155473이 취소됐고 새 실행45495455740으로 교체된 것을 확인했다.
  최종 기록과 함께 워크플로의 원래 취소 설정을 복원한다.
- 최종 공개 CI [45495455740](https://github.com/namsoon00/writing-human/actions/runs/45495455740):
  format/analyze·네이티브336·Chrome50·음성 DSP6개 및 빌드/배포 모두 성공했다.
- 공개 HTTP200 앱 JS가 로컬 release와 바이트 단위로 일치하고, manifest·동작음·
  폰트·재질 등15개 자산도 모두 일치했다. JS/manifest에서 네 반복 WAV 경로가 빠진
  것을 확인했다. SHA256은 `c65cdb221764a615c4776d9b49ba7bfa9088bdd667134e6f8f467c9b4694f01a`.
  근거는 `docs/evidence/20261125/cafe-silence/`와 로컬 output 경로에 보관한다.
  실제 휴대폰 청음과 공개 UI 직접 조작은 미검증이다.
- 최종 기록 커밋에서 임시 concurrency 설정을 원래 false로 복원한다. 근거를 원격과
  루트에 보관한 뒤 이번 작업 폴더·빌드 캐시·검사 중간 산출물을 정리한다.

## 2026-11-25 · iPhone 무음 모드의 명시적 소리 재생

- Web Audio Session playback 요청과 네이티브 iOS playback+mixWithOthers를 적용한다.
  기존 필기 원음·IME·저장·배경음 제거는 유지한다. 세션 지원/미지원/읽기 전용,
  소비자 중첩·외부 변경 보존·원래 값 복원을 검사한다.
- Chrome의 가짜 navigator/자산으로 실제 PaperSoundOutput의 요청·중단·종료와
  JS interop을 검사했다. 정책/연결10개와 카페12개 통과. 네이티브 관련30개도 통과했다.
  기존 playback 값을 다시 쓰지 않도록 정리한 뒤 재검사했다. 마지막 만료/실패 요청의
  세션 정리 보완은 최종 공개 CI에서도 검사한다. 실제 WAV 청음·iPhone의 무음 스위치
  동작을 이 모의 검사로 검증했다고 보고하지 않는다.
- 실제 iPhone 진동/무음 스위치·인앱 브라우저별 청음은 미검증이다. 구형 브라우저의
  Audio Session API 지원 차이를 숨기거나 모든 iOS에서 동작한다고 단정하지 않는다.
  최종 format/analyze·공개 CI·HTTP 반영 근거는 아래에 기록한다.
- 최종 format:203개 파일 변경 없음, analyze 문제 없음. 마지막 요청 정리 보완 후
  Chrome 출력 연결4개 재검사 통과. 웹 release 빌드 통과, 루트 scoped analyze
  (lib test tool hook) 문제 없음, 루트 정책/물건 조작9개 통과. 원래 인덱스는 보존했다.
- 공개 CI [45507690577](https://github.com/namsoon00/writing-human/actions/runs/45507690577):
  호스트 Flutter342·Chrome60·음성 DSP6개, format/analyze·빌드·배포 모두 통과했다.
  이 호스트/브라우저 검사는 실제 iOS/Android 기기의 설치·청음과 다르다.
- 공개 HTTP200 앱 JS와15개 자산이 로컬 release와 바이트 단위로 일치했다. JS에
  audioSession/playback 코드가 포함되고 배경 반복음 네 경로는 JS/manifest에서
  계속 제외됐다. SHA256: `ca7a5df9210b8bea6100507c98f743545ea4849d0026066ff9894a03cae52f6a`.
  근거는 `docs/evidence/20261125/user-audio-playback/`에, 원본 로컬 로그는
  `output/user-audio-playback-evidence-7513e4e/`에 보관한다. 공개 UI 직접 조작,
  iPhone 무음/진동 스위치와 인앱 브라우저의 실제 청음은 미검증이다.
- 근거를 원격과 루트에 보관한 뒤 이번 작업 폴더와 빌드/검사 중간 산출물을 정리한다.


## 2026-11-25 · 필사 원문을 한 쪽에만 연결

- 일반 `addPage()`에서 이전 쪽의 원문을 자동 연결하던 동작과 사용하지 않게 된
  `continuedOriginal` 생성 함수를 제거했다. 같은 글의 다음 번호로 빈 쪽을 만들며,
  원문을 명시한 연결 요청과 기존 `sourceOffset`·`continued` 읽기 호환은 유지한다.
- `dart format` 변경 Dart 파일4개 실행 완료. `flutter analyze`는 과거
  `artifacts/` 사본의 현재 코드와 맞지 않는 API 등으로 실패했다. 실제 소스 범위인
  `flutter analyze --no-pub lib test tool hook`은 문제 없이 통과했다. 과거 사본은 수정하거나 삭제하지 않았다.
- 관련 `flutter test --no-pub test/page_originals_test.dart test/writing_contents_test.dart`
  24개 통과. 미완료 원문·본문 앞의 커서·예전 guide/slip·저장된 이어 필사의 다음 쪽에
  원문이 연결되지 않고, 이전 쪽 복귀 시 JSON 전체와 본문·커서·사본이 유지됨을 검사했다.
  새 쪽 보존은 메모리 저장/JSON 복원 검사이며 실제 디스크·실기기 검증으로 보고하지 않는다.
  위젯에서 실제 ‘한 쪽 더’를 누른 뒤 하단 원문 안내가 없고 같은 글·목차 묶음이 유지됨을 확인했다.
- 제품·구조 문서와 다섯 역할의 페르소나를 점검하고 쪽 단위 연결 기준을 반영했다.
  iOS/Android 실기기·웹 브라우저 직접 조작·배포는 이번 검증에 포함하지 않는다.

- 전체 `flutter test --no-pub` 완료:347개 통과,1개 실패. 실패는
  `test/book_details_test.dart:422`의 장서표/책 상세 검사다. 이 경로는 `addPage()`를
  호출하지 않으며, 현재 `CollectionSheet`가 편·쪽 수와 지은이를 별도 Text로 표시하는데
  검사는 `1편 · 1쪽 · 지은이 김소월` 한 문장을 찾는다. 이번 변경 파일 밖의 표시/검사
  불일치로 남겼으며 전체 성공으로 보고하지 않는다.
- 이번 작업은 코드·문서 수정까지 완료했다. 공개 웹 배포와 실기기 확인은 하지 않았고,
  별도 임시 작업 폴더나 캡처·빌드 결과물은 만들지 않았다.



## 2026-11-25 · 전체 동선과 새 화면의 공통 기준

- Workspace·공통 paperPanelRoute/헤더·원문 목록/읽기·책장/목차·쪽 목록·도구·
  원문 등록/사진·꾸미기·설정/기록 관리/동기화·낭독·카페의 진입과 이탈 코드를 점검했다.
  `docs/navigation.md`에 전체 지도·화면별 진입/복귀·입력/저장 보호·새 화면 등록 항목을 작성했다.
- AGENTS.md에 신규/변경 화면에서 이 문서와 화면 표를 갱신하도록 연결하고, 제품·구조·
  다섯 역할 페르소나에 같은 기준을 반영했다. 현재 동작과 적용 목표를 구분했다.
- built-in image_gen으로 실제 앱의 종이/도구 캡처를 참고한 대표4화면 시안을 생성하고,
  첫 종이에 잘못 붙은 뒤로 제스처 주석만 편집해 제거했다. 최종 이미지와 두 프롬프트·해시는
  `design/navigation/20261125/`에 보관한다. 네 화면의 글/복귀 이름·패널 손잡이를 직접 확인했다.
  생성 서체·사진·레이아웃은 실제 Flutter 렌더가 아니며, 제스처·터치 크기·큰 글씨·실기기 검증이 아니다.
- 새 동선 문서의 로컬 링크와 프로젝트 지침 연결을 확인했다. 이번에는 문서/시안만
  변경했으므로 Dart/Flutter 검사를 다시 돌리지 않았고 앱 코드·공개 배포는 변경하지 않았다.
  이전 필사 쪽 변경의 검사 결과(관련24개 통과, 전체347개 통과/별도1개 실패)는 위 절에 유지한다.
- 디스크 여유65GiB를 확인한 뒤 이미지 생성. 임시 작업 폴더나 앱 빌드·중간 캡처는
  만들지 않았다. 프로젝트의 첫 이미지 중복본은 최종v2와 문서 연결을 확인한 뒤 제거했다.
  기본 generated_images의 원본과 기존 사용자 자료는 유지했다.



## 2026-11-25 · 이동 방식과 동선 재정리

- 기존 동선 문서와 Workspace의 탐색/작성 전환·공통 route를 다시 대조했다. 문서의
  첫 지도는 쓰는 종이의 네 진입점으로 줄이고, 목적별 실제 순서와 버튼 뜻/자리,
  보기·복귀·기존 글 열기·새로 쓰기의 작성 대상 변경 여부를 먼저 제시했다.
- 한 번에 패널 하나, 동일 목적지 버튼 중복 제거, 현재 원문 바로 열기/빈 종이의
  원문 목록 진입, 종이 넘김과 화면 뒤로의 구분, 웹 이력의 별도 구현/검증을 명시했다.
  화면별 진입/복귀 표와 새 화면 계약, 프로젝트 지침·제품·구조·페르소나도 맞췄다.
- 로컬 문서 링크와 변경 구간의 공백 오류를 확인했다. 이번 작업은 문서 재정리이며
  신규 이미지·앱 코드·Dart/Flutter 실행·배포·실기기 검증은 추가하지 않았다.
  기존 navigation-concept-v2 이미지는 대표 시안으로 유지했고 실제 구현으로 소개하지 않는다.
  임시 폴더·빌드·렌더 결과물은 만들지 않았다.



## 2026-11-25 · 공통 화면 이동 구현 완료

- 기존 대표 시안/동선의 사용자 구현 지시 뒤 앱에 적용했다. 앱 인스턴스별 observer와
  공통 뒤로/쓰던 쪽 복귀, 원문·목차·검색·꾸미기의 내부 단계, 등록/수정의 초안/조합
  가드를 연결했다. 도구·쪽 목록·필사 원문·카페 분위기는 종이/공간 위 패널로 열고,
  책 옮기기는 같은 패널 안에서 처리한다. 카페 복귀도 왼쪽으로 맞췄다.
- 글/쪽을 선택한 뒤 나가는 전환과 다른 복귀가 겹쳐도 늦은 callback이 현재 화면을
  닫지 않도록 실제 소유 route를 확인한다. 새 책 입력 취소는 호출 화면, 원문을 읽고
  돌아갈 때는 키보드를 강제로 열지 않는 기준으로 기존 회귀 검사를 갱신했다.
  기존 책 상세의 편/쪽 수와 지은이가 별도 Text인 것을 한 문장으로 찾던 검사도 맞췄다.
- 최종 dart format:208개 파일, 변경0개. 실제 소스 범위
  `flutter analyze --no-pub lib test tool hook` 문제 없음. 루트 전체 `flutter analyze --no-pub`는
  과거 artifacts 사본273건과 output 하네스8건, 총281개 진단으로 실패했다.
  lib/test/tool/hook의 진단은0개이며 과거/다른 작업 파일은 삭제하거나 수정하지 않았다.
- 최종 `flutter test --no-pub`358개 통과. iOS 방식 내부 가장자리와 네이티브 route 뒤로,
  패널 드래그/저장 실패 가드, 깊은 원문에서 복귀/다른 글 선택, 전환 중 중복 복귀를 포함한다.
  `--platform chrome test/navigation_flow_test.dart test/navigation_platform_test.dart`10개도 통과했다.
  Chrome 테스트 종료 시 Flutter가 자체 테스트 Chromium에 SIGKILL 정리를 시도한 안내가 있었고
  명령은 종료코드0이었다. 사용자의 브라우저 프로필을 사용하지 않았다.
- 실제 SQLite 파일의 앱/저장소 재열기1개와 카페/분위기 후속23개 통과.
  전체 테스트에 원문 사본·백업·동기화·입력 보존 검사도 포함한다. 메모리 fixture나
  시뮬레이션된 조합·iOS 제스처 검사를 실제 휴대폰 한글 키보드 검수로 보고하지 않는다.
- 번들 글꼴과 합성 기록으로390×844 기본/원문/목차/도구,320×640 큰 글씨의 Flutter
  렌더5장을 만들고 직접 확인했다. 공통 버튼의 글꼴과 대체 글꼴을 명시해 네모 자형을
  보완하고, 큰 글씨의 동작 줄바꿈과 도구 설정의 스크롤 도달성을 확인했다. 렌더 검사1개 통과.
- 최신 실제 앱 코드를 합성 메모리 저장소로 실행하는 `tool/navigation_probe.dart`의
  release 웹 빌드 통과. 격리된 headless Chrome에서 CDP 포인터·실제 history.back으로
  상세→원문 목록, 깊은 원문→쓰던 쪽, 도구 패널→같은 쪽을 확인했다. 본문·선택 위치·
  쪽·기록 수와 URL을 보존했다. semantics가 전환 중 잠깐 비는 구간은 목록이 실제로
  나타나는 양의 조건을 기다려 검사한다. 이 브라우저 검사는 실제 디스크/실기기 검증과 별개다.
- 동선 표·제품·구조·다섯 역할 페르소나를 갱신했고 공통 이동 검사를 CI Chrome 목록에
  추가했다. 현재 범위는 로컬 앱 코드/검증이며 공개 웹 배포와 iOS/Android 실기기 확인은 하지 않았다.
- 근거와 최종 소스/JS 해시는 [검증 메타데이터](evidence/20261125/navigation/verification.json),
  원본 로그·실제 브라우저 캡처·Flutter 렌더는 `output/navigation-implementation-20261125/`에 보관한다.
  최신 브라우저 재검사 뒤 이번 `build/navigation-probe`와 전용 Chrome 프로필, 초기 중복/실패 로그만
  정리했다. 별도 Git 작업 폴더는 만들지 않았고 기존 개발 서버·공유 캐시·사용자 기록은 유지했다.


## 2026-11-25 · A 남성 아바타와3인칭 카페 적용

- 사용자가 선택한 A 남성의 옷차림을 기존 Flutter 카페·뜰에 입체 메시로 적용했다.
  머리·얼굴·손가락·칼라·주머니와 펜·소매·바지 끝·신발을 나누고 부드러운 법선과
  옷감UV를 쓴다. 실제 이동 거리의 발·팔 동작, 착석 높이, 잔/책의 공통 손 기준점을 연결했다.
  생성 시안 자체를 배경/캐릭터 평면으로 붙이지 않았다. 앞마당·황토길 확장은 이번 범위가 아니다.
- 사람의 경로용 위치와 관찰 카메라를 분리했다. 벽·가구에서 카메라를 줄이거나 어깨
  옆으로 옮기고 화각을 투영·클릭·포털에 같이 적용한다. 가구와 아바타·들린 물건은
  같은 실제 면의BSP 가림을 사용한다. 정지 자세는 재사용하며 아바타용 상시 Ticker는 없다.
- 첫 실제 렌더에서 소매 단면의 뒤틀림과 어깨 노출을 고쳤다. 기존1인칭 테스트의
  투영/평평한 바닥 기대값을 관찰 카메라와 실제 바닥 면의 교차점 기준으로 수정했다.
  오래된 소스가 섞인 중간 실행은 최종 통과로 세지 않는다.
- 브라우저 검수에서 캔버스 전체에 합쳐진 접근성 탭이 좌표 입력을 막는 것과 창가
  장식의 연속 갱신 중 응답 지연을 확인했다. 설명을 별도 접근성 컨테이너에 두고
  좌표 제스처의 의미 없는 접근성 탭을 제외했다. 장식 그리기 완료 뒤180ms 입력
  여유를 두며 이탈·백그라운드·동작 줄이기에서 타이머를 해제한다.
- 격리된 릴리스 소스에서 format/analyze 통과. 시점·모델·가림/길찾기 관련19개,
  모델/실제 렌더6개, 입력 여유·뜰/걷기·물건 동작10개 통과. 후속 전 Chrome24개도
  통과했다. 원래 작업 폴더의 별도 변경을 보존해 반영한 뒤 scoped analyze와26개,
  후속 analyze·format과11개가 통과했다. 메모리 fixture를 디스크/실기기 검수로 세지 않는다.
- 최종 소스`1a6c258`의 CI에서 전체 native 361개, 낭독DSP Chrome 6개,
  카페·저장·동선 Chrome 86개가 통과했고 release 빌드와 GitHub Pages 배포가 성공했다.
  [최종 배포 검사](https://github.com/namsoon00/writing-human/actions/runs/45566983753)를 근거로 한다.
- 실제 로컬 release 브라우저390×844에서 바닥 클릭→걷는 중 표시→통로 도착,
  화면 끌기, 창가 착석, 노트 버튼→기존 빈 종이 복귀를 확인했다. 합성/빈 로컬 검수
  방문이며 사용자 본문을 증거에 넣지 않았다. 공개 웹에서는 최종JS·로더·글꼴/재질을
  로컬 결과와 대조하고 카페의 A 아바타 표시를 확인했다. 앱JS·글꼴·이미지·음성 모듈 등5개 자산은 바이트가
  같고, 로더는 빌드마다 생성되는 serviceWorkerVersion을 제외하면 같았다. 공개 콘솔 오류는0개였다.
- 생성 시안과 실제 Flutter 렌더9장·브라우저JPEG를 구분해
  `output/cafe-avatar-a-20261125/`에 보관한다. native 소프트웨어 paint CPU 측정은
  실제 휴대폰 FPS 측정이 아니다. iPhone/Android 실기기 조작·외형/프레임 속도는 미검증이다.
  원본 기록·저장 구조·글꼴 자산·기존 비공개 Sites project_id는 변경하지 않았다.
- 소스/번들 해시·검사 수·실제 브라우저 캡처·공개 자산 대조는
  [검증 메타데이터](evidence/20261125/cafe-avatar/verification.json)에 기록한다.
  원격 반영과 근거 보존을 확인한 뒤 이번 전용 작업 폴더·임시 probe·빌드만 정리한다.
  기존 개발 서버·다른 작업 폴더·사용자 기록과 원래 인덱스는 보존한다.

## 2026-11-25 · 카페 반응성 개선

- 가림 계산의 정적 BSP·재질/색 보간·정지 시점의 투영과 동적 면 순서를 재사용한다.
  창 너머 방은 포털의 화면 경계 안에서 계산한다. 세부 BSP는 보이는 묶음부터 준비한다.
  가까운 물건·아바타·공간의 원본 면을 줄이는 상세도 교체는 하지 않았다.
- 끌어보기·보행·물건 사용 동안 장식용 정원/빛 계산을 쉬고, 손을 놓으면 대상
  이름표를 복원한다. 관찰 카메라와 이름표 탐색도 방·시점이 같으면 유지한다.
- 렌더 캐시 검사는 면 교체/제거, 교차·반투명·근평면의 가림, 캐시된 벽 앞뒤로
  움직이는 면, 같은 시점의 재질 로딩/빛 변경을 실제 Flutter 픽셀로 확인한다.
  가림·재질 회귀를 합한 최종 집중 검사 11개가 통과했다.
  Dart 포맷 213개 파일과 Flutter 정적 분석도 통과했다. 전체 회귀·웹 검사는 게시 조건으로 실행한다.
- 선택적 CPU 측정 콜백은 제품 화면에 표시하지 않는다. 개발 전용
  `tool/cafe_response_probe.dart`는 같은 텍스처/아바타의 실제 CafeScene을 릴리스 웹으로
  빌드해 기존 순서 계산과 캐시 경로를 비교한다. `tool/benchmark_cafe_test.dart`는
  텍스처 없는 위젯 테스트 소프트웨어 CPU 측정이며 실기기 프레임 속도가 아니다.
- iPhone Safari·iOS/Android 앱 실기기의 GPU 프레임 시간·터치 지연·메모리 한계는
  이번 컴퓨터의 웹/위젯 측정과 별도다. 모든 휴대폰 60fps를 보장하는 검증으로 해석하지 않는다.

- 최종 보완본 `1ec1b6d`의 같은 릴리스 비교 화면을 390×844 인앱 브라우저에서 측정했다.
  각 자리에서 같은 yaw 증가 10회를 실행하고 첫 계산(0번)을 제외한 9개의 CPU paint
  중앙값을 비교했다. 입구 1,784.4→576.9ms(67.7% 감소), 창가 1,361.3→465.5ms(65.8%),
  중앙 1,880.6→681.1ms(63.8%)였다. 동시에 로컬 빌드/테스트를 돌리지 않았다.
  이 수치는 UI 입력부터 화면 표시까지의 지연이나 GPU FPS가 아니다.
- 최종본의 새 방 첫 계산은 입구 1,200.1→1,620.7ms, 창가 1,427.9→1,474.0ms,
  중앙 1,794.0→2,062.2ms로 초기 준비 비용이 남아 있다. 반복 조작의 개선과 구분한다.
  첫 개선본 `f486c42`의 별도 실행에서는 중앙 첫 계산이 3,537.7ms였다.
  로딩 전 식물을 계산에서 제외한 최종본은 나무/꽃 이미지의 준비 여부로 순서 캐시도
  갱신한다. 최종 픽셀 회귀 11개와 실제 Chrome 캐시 회귀 5개가 통과했다.
- 공유 작업 폴더에 기존 변경을 보존해 반영하고 정적 분석 및 캐시/끌어보기/아바타
  집중 검사 11개를 통과했다. 기존 Git 인덱스는 변경하지 않았다.
- 로컬 전체 테스트는 구현 중간본에서 176개 진행 후 최종 소스의 CI 전체 검사와
  중복 실행을 정리하기 위해 중단했다. 종료 중 임시 컴파일 파일 오류가 난 로그를
  보존했으며 전체 통과로 세지 않는다. 전체 검증은 CI의 완료 결과를 기준으로 한다.
- 첫 개선본 `f486c42`는 포맷 220개 파일, 분석, 전체 365개, 음성 Chrome 6개,
  카페/입력/동선 Chrome 90개와 웹 빌드를 통과해
  [게시 45579691895](https://github.com/namsoon00/writing-human/actions/runs/45579691895)를 완료했다.
  공개 HTML/로더 및 JS·글꼴·목재/나무 이미지·음성 모듈의 바이트 일치를 확인했고,
  실제 공개 브라우저에서 바닥 터치 보행·끌어보기·공간 안내 진입을 확인했다.

- 최종 보완본 `1ec1b6d`는 포맷 220개 파일·정적 분석·전체 테스트 366개·음성 Chrome 6개·
  브라우저 통합 91개와 릴리스 웹 빌드를 통과했다.
  [게시 45582869643](https://github.com/namsoon00/writing-human/actions/runs/45582869643)가 성공했다.
  공개 HTML/로더/실행 파일과 글꼴·이미지·음성 모듈 5개 자산을 로컬 최종 빌드와 대조했다.
  JS SHA-256은 `fb34d54fe37c4c1c0efa166c8f7180d7d39bc354593de27643f48e40954da1de`이며
  로더의 자체 해시 질의값과 JS 버전값도 실제 응답과 같았다. 생성되는 serviceWorkerVersion만
  정규화해 로더를 비교했다. 최종 공개 390×844에서 카페 진입·중앙 테이블까지 보행/착석·
  식물/재질 로딩과 콘솔 오류 없음을 확인했고 검수 뷰포트는 복원했다.
  [상세 근거](evidence/20261125/cafe-response/verification.json)와
  [원시 CPU 측정](evidence/20261125/cafe-response/browser-release-measurements.json)을 남긴다.

## 2026-11-25 · 담장 안 앞마당·황토길·명상 자리

- 승인한 `front-yard-plan/enclosed-hwangto-yard-concept-v4.png`를 구현 대상으로 사용했다.
  고정 시설과 실제 길을 Flutter 메시로 만들고 기존 카페의 유리문/창 포털에 연결했다.
  생성 시안과 실제 구현 캡처는 구분한다.
- 새 황토 순환길의 모든 중심점·구간, 석재 직행로, 입구에서 새 휴식/신발 자리와
  카페 복귀 경로, 담장 밖 이동 차단을 실제 컨트롤러/충돌 모델로 검사했다.
  새 모델 검사6개가 통과했다. 명상 앉기/일어나기·맨발 복원·산책 취소·저장 payload
  불변과 자세 전환의 유한 좌표도 포함한다.
- 실제 CafeScreen의 공간 안내→뜰→신발 벤치→명상→그늘 벤치→카페 복귀를 검사했다.
  글 생성/배경음 재생 없이 맨발과 자세만 바뀌고 메모리 fixture의 공간 payload는 유지됐다.
  이후 산책 멈추기 버튼 검사도 추가했다. 이는 디스크나 실기기 검증을 뜻하지 않는다.
- 야드/아바타/공유 정원/렌더 캐시 집중 검사20개와 실제 Flutter 렌더 도구1개가 통과했다.
  `output/cafe-yard-20261125/`에 입구·긴 길·맨발·명상·그늘 벤치 실제 렌더5장을 보관한다.
  최종 소스의 포맷과 정적 분석을 실행하며 전체 native/Chrome·배포 검사는 아래 완료 근거로 기록한다.
- 공간의 ID/기존 물건 좌표·저장 형식·필사 모델·입력 리스너·폰트 자산은 바꾸지 않았다.
  기존 작업 폴더의 변경은3방향 병합하고 Git 인덱스의 해시가 같은지 검사했다.
- iOS/Android 실제 기기의 터치·카메라 조작·메모리·GPU 프레임 속도, 실제 황토 감각은
  이번 컴퓨터의 렌더/자동 검사와 구분하며 미검증이다. 비공개 Sites project_id는 유지한다.

- 최종 소스 `6a048b9`의 포맷225개 파일·전체 정적 분석·native373개·음성 Chrome6개·
  카페/저장/동선 Chrome98개와 릴리스 빌드가 통과했고
  [게시45592550891](https://github.com/namsoon00/writing-human/actions/runs/45592550891)가 성공했다.
- 공개 웹의 JS·글꼴·목재/나무 이미지·음성 모듈5개는 최종 로컬 빌드와 바이트가 같다.
  JS SHA-256은 `baff2f658f8e3a23b897d6fd61215a96daef994d699647032239fc0057f36649`다.
  HTML의 로더 해시와 로더의 JS 버전도 실제 응답과 같고, 로더는 생성되는
  serviceWorkerVersion만 정규화하면 일치한다.
- 실제 로컬 release390×844에서 맨발 전환·바닥 클릭 보행·끌기·산책 시작/정지 상태·
  명상/그늘 벤치 착석·카페 복귀 시 신발 복원·쓰던 빈 종이 복귀를 확인했다.
  산책 멈추기 클릭 중 브라우저 제어 도구의 focus timeout이 한 번 있었으나 다음 관찰은
  정지 상태/조작 가능이었으며 자동 멈추기/취소 검사도 통과했다. 제품 콘솔 오류는 없었다.
- 최종 공개390×844에서도 책장→카페→확장 뜰→명상 자리 도착/다리 접은 자세와
  콘솔 오류0개를 확인했다. 실제 공개 캡처는 `output/cafe-yard-20261125/public-meditation-390.jpg`다.
  검수 뷰포트를 복원하고 임시 로컬/검사 탭과 전용 서버를 닫았다.
- 공유 루트의 전체 분석은 기존 output 검수 하네스까지 포함해281개 이슈를 보고했다.
  게시용 격리 소스 전체 분석과 공유 루트의 lib/test/이번 캡처 도구 범위 분석은 통과했다.
  공유 루트의 새 마당 검사7개도 통과했다. 이를 실기기나 실제 사용자 디스크 검수로 세지 않는다.
- [검사·공개 자산·실제 조작 근거](evidence/20261125/cafe-yard/verification.json)를 보관했다.
  원격 소스와 최종 근거를 보존한 뒤 이번 작업의 전용 worktree/빌드/중간 파일만 정리한다.

## 2026-11-25 · 열린 베란다·밝은 정원·GPU 움직임·A 자세 보완

- 사용자가 기존 거리 출입문 제거, 승인한 v4 방향의 열린 통로와 화사한 식재, 움직임과
  손/다리 자세 수정을 지시했다. 카페의 별도 거리 출입구를 제거하고2.3m 열린 베란다로
  뜰을 연결했다. 기존 닫힌 문 설정은 보존하며 출입할 때 설정을 자동 변경하지 않는다.
- 자연스러운 관절 간격·손바닥 축·손가락 감싸기·어깨 곡면과 낮은 가구 위의 카메라
  여유를 실제 메시로 보완했다. 통로/기존 문 설정·중립 자세·카메라 거리·산책과 저장
  불변을 포함한 최종 집중 native 검사23개 및 포맷/전체 분석이 통과했다.
- GPU 배치는 원래 두 방의 메시·법선·UV·물건 ID를 유지한다. 원래의 체적 나무도 GPU에서는
  그대로 그린다. 자체 WebGL2 깊이 버퍼/알파 컷아웃으로 매 이동의 CPU BSP 분할을 피한다.
  첫 GPU 렌더에서 외벽 치수가 실내 관찰 카메라를 가리던 문제와 빈 조명 배열의 GL 오류를
  발견해 수정했다. 실제 release 브라우저에서 그 뒤 정상 방과 GL 오류 없는 이동을 확인했다.
- 실제 로컬 release390×844에서 시선 회전과 보행을 확인했다. 구현 중간 빌드의 DOM 진단값은
  전송용 배치 준비12.8/13.6/17.8ms, GL 명령 제출0.1/0.2ms였다. 이는 아바타 메시 생성,
  Flutter UI 프레임 전체·GPU 실행 완료·입력→표시 지연이나 실기기 FPS를 포함하지 않는다.
  최종 공개 빌드의 별도 검수 근거는 완료 후 아래에 기록한다.
- Chrome 집중 검사에서 배치/자세·뜰 왕복과 이미지 수명6개가 통과했다. 실제 WebGL 셰이더·앞뒤
  순서·잡은 물건/알파 컷아웃 검사는 지원하는 브라우저에서 실행하도록 추가했다.
  Flutter headless Chrome은 --disable-gpu로 WebGL2를 제공하지 않아 이 검사1개를 명시적으로
  건너뛰었다. 이를 실제 GPU 렌더 자동 통과로 세지 않는다. release 인앱 브라우저는 GPU가
  실제로 켜진 DOM 표시와 화면·조작을 별도로 확인한다.
- 초기 Chrome 검사의 asset 메시지 대기로 진행되지 않던 시도는 중단했다. 로컬 Flutter
  테스트 서버가 제공하는 test/support의 원본 JS 심볼릭 링크로 고쳐 전체 실패/성공 로그를
  구분해 보관한다. rootBundle 대기나 컴파일 실패를 통과로 세지 않는다.
- 생성 시안과 native 메시 캡처, 실제 GPU 웹 렌더를 구분한다. 본문·조합/커서·글 저장 형식,
  계정/접근 범위·번들 글꼴 자산·기존 비공개 Sites project_id를 변경하지 않았다.
  iPhone Safari와 실제 iOS/Android 앱의 터치·GPU 프레임 속도/메모리 한계는 별도 미검증이다.

- 첫 원격 실행45606388989는375개 통과·2개 실패였다. 없앤 거리 출입문을 기대하던
  안내/복귀 검사를 실제 부모로의 뒤로가기로 고쳤고, 영향 검사2개와 Chrome 안내 검사1개가
  로컬에서 통과했다. 재실행 [45608343824](https://github.com/namsoon00/writing-human/actions/runs/45608343824)는
  전체 native377개·음성 Chrome6개·통합 Chrome103개와 빌드·게시가 모두 통과했다.
  이 원격 Chrome에서는 실제 WebGL 셰이더/깊이/잡은 물건/알파 컷아웃 검사도 통과했다.
  앞서 기록한 GPU 미지원 건너뛰기1개는 로컬 macOS headless Chrome의 결과다.
- 최종 게시 소스는 `b4f287d833ac6c80ca516c2f2c4363bdac7800e7`다. 공개 웹의 JS·GPU JS·
  글꼴·목재/나무 이미지·음성 모듈6개는 최종 로컬 빌드와 같다. HTML의 GPU/로더 버전과
  로더의 JS 버전도 실제 응답 해시와 같다. main.dart.js SHA-256은
  `795af9fca16e7f24dfda26f7d36a3ea1db780e801f3684cdf242568297f8d6ef`다.
- 최종 공개390×844와 기본1280×720에서도 카페 진입·끌기·베란다로 뜰 진입·
  명상 자리 도착과 관찰 회전을 확인했다. WebGL2 활성 상태와 콘솔 경고/오류0개를 확인했다.
  공개 회전 배치 준비17.3ms/GL 명령 제출0.2ms, 마지막 정원 관찰21.1ms/0.0ms는
  앞서 명시한 부분 작업 시간이며 실제 휴대폰 FPS나 GPU 완료 시간을 뜻하지 않는다.
  실제 공개 캡처는 `output/cafe-refinement-20261125/public-garden-desktop.jpg`와
  `public-veranda-390.jpg` 등에 보관했다. 모바일 검수 크기를 복원하고 임시 로컬 탭을 닫았다.
- [최종 검사·공개 자산·실제 조작 근거](evidence/20261125/cafe-refinement/verification.json)를
  보관했다. 공유 루트의 사용자 변경과 인덱스는 유지했고, 원격 반영과 로컬 근거 보존 뒤
  이번 작업의 전용 서버·worktree·빌드만 정리한다.

## 2026-11-25 · 작은 A와 중앙4.2m 뜰 통로

- 사용자가 작은 A와 중앙 통로/측면 책상 생성 시안을 선택하고 구현을 지시했다.
  약1.27m 표시 인물·둥근 머리 비율·짧은 사지/보폭·손 앵커와 낮아진 관찰 카메라를
  함께 적용했다. 논리적 경로 rig·필사/저장 구조와 개인 물건의 ID·부모 안의 배치값은 유지한다.
- 중앙4.2m 개구부를 같은 두 방의 기하로 만들고, 큰 책상/창가 자리·소품/등·접근/
  착석 위치를 함께 옮겼다. 중앙 돌길과 연못/금붕어를 맞추고 차양 기둥도 충돌에 등록했다.
  정원 기하35000면 한도는 유지한다. Canvas는 대체한 먼 식물의 원래 면을 BSP 생성 전에도
  제외하며 가까이 가면 원래 면으로 복원한다. 원본 world나 GPU 기하는 줄이지 않는다.
- 포맷과 전체 분석을 실행했다. 실제 native 메시 앞/뒤·착석·잔·책 캡처는 생성 시안과
  구분해 `output/cafe-small-central-20261125`에 보관한다. 실제 로컬 release390×844에서
  작은 A·중앙 개구부·측면 책상 착석/노트·잔 들기/마시기/반환을 확인했다.
- 초기 전체 로컬 검사는 옮겨진 돌길과 의자 위치를 과거 좌표로 검사하던2개 실패를
  발견했으며 렌더 구현 변경 뒤 중단했다. 영향 범위 재검사에서 남은 숯색 의자의 옛 카메라
  좌표도 새 실제 의자 위치로 수정해 단독 검사가 통과했다. 중단/실패 로그는 최종 통과와
  구분한다. 먼 대체 식물의 픽셀/접근 시 원래 면 복원과 가로 화면의 창가 노트 선택 검사도
  통과했다. 최종 전체 원격 검사·공개 자산/화면 확인은 완료 후 아래에 기록한다.
- 실제 iPhone Safari 및 iOS/Android 기기의 프레임 속도·메모리/터치 반응은 미검증이다.
  부분 CPU 준비/제출 시간, 생성 시안과 합성 자세 검사로 실기기 성능을 보장하지 않는다.

- 실제 웹에서 뜰 진입 직후 관찰 카메라가 기존 방 경계에 막혀 인물이 크게 보이던 경우를
  발견했다. 중앙 개구부의 안전한 폭 안에서 연결된 방으로 카메라만 이동하고 양쪽 가구를
  검사하도록 보완했다. 최종 인물/카메라/기하 검사15개가 통과했다. 보행 범위 불변·
  경계 통과 시 카메라 거리/화각과 통로 밖 이동 거부도 포함한다.


## 2026-11-27 · 전체 화면·중앙 제목·공통 스와이프 복귀

- 도구·쪽 목록·원문 쪽지·카페 분위기의 부분 높이/손잡이를 제거하고 전체 화면 route로
  통합했다. 뒤로/쓰던 쪽은 아이콘으로 바꾸고 목적지는 툴팁·접근성 이름으로 유지했다.
  책장·내 글과 공통 화면 제목은 좌우 조작부와 별개로 가운데에 놓았다.
- 집중 이동 검사17개가 통과했다. iOS·Android·Linux 테마의 같은 가장자리 복귀와
  원문 내부 목록, 신규 일반 MaterialPageRoute의 자동 적용, 저장 실패 거절, 짧은/반대/내용
  드래그 미복귀를 검사했다. NavigatorState가 교체되지 않고 같은 종이/커서로 복귀한다.
  390·320폭/1.6배 글씨에서 제목 자체의 중심과 도구의 전체 화면 크기를 측정했다.
- Flutter에서 실제 번들 TTF를 로드한7개 렌더가 통과했다. 결과는
  `output/navigation-fullscreen-20261127/screens/`다. 이는 기기 화면 캡처가 아니다.
- `flutter analyze --no-pub lib test tool hook`는 문제 없음이다. 전체 디렉터리 분석은
  이전 `artifacts/`·`output/`의 임시 Dart 자료에서281건이 남아 실패했다. 그 자료를
  이번 변경의 분석 성공으로 보고하거나 다른 작업 파일을 지우지 않았다.
- 전체 호스트 검사·컴파일된 웹 조작·배포의 최종 결과는 완료 후 이 절에 덧붙인다.
  iOS·Android 실기기의 가장자리/키보드 조작은 아직 검증하지 않았다.
- 포맷 검사는226파일0변경이다. 컴파일한 실제 Flutter 앱을 새 headless Chrome 프로필에서
  열고 history.back·깊은 원문에서 쓰던 쪽 복귀·도구의 전체 화면과 왼쪽 가장자리 복귀를
  확인했다. 본문·커서·현재 쪽·기록2개·URL이 그대로이며 시험 프로필은 정리했다.
  [집중 검증 근거](evidence/20261127/navigation-fullscreen/verification.json)에 범위를 남겼다.
- 기존 main1450e51의 CI45618555646도 카페5건의 pumpAndSettle 시간 초과로 실패해
  게시되지 않았음을 확인했다. 이번 UI 변경 전의 실패다. 테스트의 준비 조건과 바닥
  좌표 가정을 현재 상시 장면/카메라에 맞췄다. 걷기·선택·복귀·배치 보존의 동작은
  유지하며 카페 관련19개가 통과했다. 재검사가 끝난 뒤 최종 CI 결과를 별도로 남긴다.


### 최종 웹 배포 확인 · 2026-11-27

- [CI45916639504](https://github.com/namsoon00/writing-human/actions/runs/45916639504)의
  포맷235파일0변경·정적 분석·네이티브391개·음성 DSP6개·Chrome117개·release 빌드와
  Pages 게시가 모두 성공했다. 게시한 앱은 커밋 `b0e5f79eb229145398ebf3d2dc20cdd8d252c9ac`이며,
  순차 배포 정책은 `d9f9c30cc8d301e36647692b7d776328b62ddbd9`에서 기존 false로 복원했다.
- [공개 웹](https://namsoon00.github.io/writing-human/?v=b0e5f79)의 앱 본체는 SHA-256
  `82b45285a5b51c06e938dea9e6b0ad775f84cbff4cd46663466e32034c6bc7f5`로 검증한 로컬 정식 빌드와 같다. 본체·글꼴·소리 등을 포함한27파일을 대조했다.
  25파일은 바이트 단위로 같고 bootstrap의 serviceWorkerVersion 및 index의 그 해시만
  달랐다. 그 두 캐시 값만 정규화하면 같으며 index→bootstrap→main의 실제 해시 연결도 유효하다.
- 공개 HTTP 파일 대조와 컴파일된 실제 앱의 Chrome 조작을 구분한다. 후자는 앞선 로컬의
  시험 기록2개로 history.back·깊은 원문에서 작성 복귀·전체 화면 도구의 가장자리 복귀를
  확인한 범위다. 이번 공개 UI 추가 조작은 브라우저 연결 부재로 실행하지 않았고
  iOS·Android 실기기 터치/키보드도 미검증이다. 상세 결과는
  [최종 배포 근거](evidence/20261127/navigation-fullscreen/deployment.json)에 남겼다.
- 기존 hosting project_id/비공개 접근·기록 저장 키와 계정 범위를 유지했다. 미완성 글꼴·
  음성·카페 조명 작업을 복사하지 않고 기존 원격 main 위에 이번 변경과 검사 복구만 통합했다.

## 2026-11-27 · 포근한 니트 A / 넓은 뜰 구현

승인한 조금 슬림한 A와 낮은 옆가르마를 Flutter 메시로 옮겼다. 쉬는 손과 양손 찻잔,
짧은 보폭·착석·명상·맨발을 기존 물건 ID/저장 구조 위에서 유지했다. 뜰은 30×23.8m로
넓히고 담장·황토 순환길·식재를 함께 조정했다. 관찰 카메라가 반대편에 남았을 때
통로 면을 눌러 되돌아가던 선택 오류를 수정했다. 웹 표시용 플랫폼 뷰는 입력을
부모 Flutter 제스처에 넘긴다. GPU 아바타 배치와 typed array는 자세가 같으면 재사용한다.

- dart format: lib/test와 새 geometry probe 포함 227개 파일 변경 없음.
- flutter analyze --no-pub: No issues found.
- 최종 관련 native 검사: 31 passed, 0 failed. 머리/옷 메시 예산, 심하게 늘어나지 않는
  착석 다리, 발 지지 구간, 컵의 손 위치, 통로 3회 왕복, 뜰 경계/길/상태, 웹 배치 캐시를 검사했다.
- geometry probe 및 관련 검사: 21 passed. 최종 실내 40968면, 뜰 34879면, 아바타 3480면.
  native debug CPU 생성 시간은 릴리스 GPU FPS와 구분한다.
- node --check web/cafe_gpu.js: 통과.
- 로컬 전체 native 검사는 두 번 중단했다. 중간 통과 수와 정리 중 오류를 전체 성공으로
  보고하지 않는다. 최종 전체 검사는 원격 CI 결과로 별도 기록한다.
- 실제 iPhone/Android의 발열·장시간 조작·FPS는 미검증이다. CPU 준비 시간의 소규모
  브라우저 비교도 실제 휴대폰 프레임 속도 보장은 아니다. 기존 Sites project/access는 유지한다.

웹 빌드·직접 입력 검수·최종 게시 결과는 같은 작업의 후속 검증에 이어 기록한다.
근거: [검증 메타데이터](evidence/20261127/cafe-cozy/verification.json),
[최종 면 수](evidence/20261127/cafe-cozy/geometry.json).

추가 실웹 검수에서 도착 석재 슬랩에 남은 cafeReturn 대상을 재현했다. 바닥의 대상을
해제하고 보행 가능한 좌우 도착 지점을 회귀 검사에 추가했다. 수정 전 실패 1회와
수정 후 cozy space 검사 4개 통과를 기록한다. 연못 가장자리의 보행 금지는 유지한다.
표시 전용 HtmlElementView를 transparent로 바꾼 웹 빌드에서 실제 바닥 클릭이
「천천히 걸어가는 중」으로 이어지고 중앙 통로로 뜰에 도착하는 것을 확인했다.
최종 슬랩 수정 후 웹 확인과 배포 결과는 후속 기록으로 남긴다.

최종 웹 확인: 390×844 브라우저에서 뜰 도착 후 석재 바닥을 눌러 걷고, 정지 뒤에도
「고요한 뜰」이 유지되는 것을 확인했다. 드래그 회전으로 앞모습과 손/니트를 확인하고
[실제 웹 캡처](evidence/20261127/cafe-cozy/browser-mobile.jpg)를 남겼다. 임시 viewport는
기본값으로 복원했다. WebGL 오류는 관측되지 않았으며 최종 정적 분석도 오류 없음이다.

### 같은 작업의 최종 원격 검증·공개 배포

앱 소스 `24aac2aef2e0a0745468acacf79905d250b979f8`의
[CI / 배포 실행](https://github.com/namsoon00/writing-human/actions/runs/45932655128)이
성공했다. 포맷·정적 분석 뒤 전체 native 396개, 음성 DSP 6개, Chrome 122개 검사가
통과했다. 로컬의 중단한 전체 실행을 성공 근거로 대신하지 않았다.

공개 URL의 index/loader/main/GPU 자산은 모두 HTTP 200이었다. main.dart.js의
SHA256은 `53af53d59599a235428ff0b49b1f701134ddc66b2d508289e442e4c183533fde`로
로컬 최종 빌드와 같고, loader 쿼리 해시·GPU 자산도 일치했다.
공개 웹에서 바닥 클릭→뜰 진입→도착 바닥 클릭 후 뜰 유지→드래그 회전을 확인하고
[공개 화면 캡처](evidence/20261127/cafe-cozy/public-cafe.jpg)를 남겼다.

로컬 실웹에서 착석→컵 집기→한 모금(두 모금 남음)→제자리에 놓기, 긴 황토길
한 바퀴 완료, 쓰던 쪽 복귀를 확인했다. 이동 중 GPU 준비 샘플은 29.1/31.5/27.5ms였으며
총 프레임 시간이나 실제 휴대폰 FPS로 보고하지 않는다. 자동 산책 중 CUA 드래그로는
중단을 확인하지 못했고, controller의 look 취소 검사 통과와 실제 터치 검증을 구분한다.
실기기의 드래그 중단·FPS·발열·장시간 상태 보존은 미검증이다.

## 2026-11-27 · 계절과 작은 선율 구현

격리 작업 폴더에서 기존 공개 소스 8d171e7을 기준으로 작업했다. Flutter/Dart,
기존 GitHub Pages 배포와 Sites project/access를 유지한다.
새 계절/오디오 선택은 개인 공간 v7로 저장하며 책·글·쪽 저장은 바꾸지 않는다.

초기 설정 화면 검사에서 긴 목록의 숨은 재시도를 발견했다. 실패 안내/재시도를 상단에
두고 스크롤 가능한 본문을 유지한 뒤 관련 저장 재시도 2개 검사가 통과했다.
초기 전체 관련 실행의 실패 3개/2개를 통과 결과로 보고하지 않는다.
보행·통로·GPU 캐시 관련 14개 native 검사가 통과했고, 길게 누른 뒤 드래그하는 입력을 포함한다.
최종 소리/계절 검사, 포맷·분석·릴리스 빌드, 실제 웹 조작과 원격 CI/배포 결과는 후속 기록한다.

음악은 생성한 합성 악기 렌더, 빗방울은 CC0 녹음을 낮은 음량으로 처리한 것이다.
재생 요청이 성공하는지와 실제 스피커/헤드폰의 청음 품질은 구분한다.
실기기 무음 스위치/믹스 청음/장시간 발열과 FPS는 별도 실기기 검증 전이다.

최종 로컬 관련 검사: 계절/오디오 7개, 설정/소리 관련 17개, 필사 복귀 포함 26개,
보행/통로/GPU 관련 14개가 통과했다(서로 겹치는 범위이며 합산 고유 개수로 보고하지 않음).
음원 디코딩/레벨 검사는 새 5파일의 최대 진폭 .25 이하와 조용한 끝부분을 확인했다.
실제 웹에서 직접 재생의 성공 응답/오류 없음, 소리 끄기, 자동 산책 중 드래그 취소를 확인했다.
최종 후보 정적 분석은 오류 없음이었고 거리별 새 음량 단위 검사를 추가했다.
최종 빌드·반응형·선택 복원·원격 CI/공개 배포 확인은 계속 기록한다.

## 2026-11-27 · 소설 작품마다 여러 필사 구절

- 기존 소설 85편은 위키문헌의 지정 판본에서 구절을 보여 준다. 한국 소설 11편의 대표
  장면에 본문 위치를 지정했고, 나머지 구절은 작품의 여러 부분에서 고른다. 번역 소설
  『이상한 나라의 앨리스』·『오즈의 마법사』·『셜록 홈즈의 모험』·『크리스마스 캐럴』은
  각 다섯 구절의 본문을 Dao Consulting의 [CC BY 4.0 판본](https://lib.txid.uk/about/license)으로
  대조했다. 번역 출처와 판본·라이선스 주소를 저장한 원문에도 붙인다.
- 위키문헌 85개 응답의 문서·판본 ID와 지정된 라이선스 분류를 대조했다.
  별도 검사에서 실제 발췌 함수를 실행해 작품마다 중복 없는 원문 구절 여섯 개를
  확인했다. 일괄 요청은 HTTP 429를 받았고, 순차 요청은 85편 모두 성공했다.
- Dart 포맷 229개 파일과 정적 분석이 통과했다. 관련 Flutter 테스트 3개에서 작품 탐색,
  기존 목록 복귀, 저장 실패 후 같은 구절 재시도, 번역 출처, 시의 전문과 줄바꿈을 확인했다.
  로컬 전체 실행은 카페 이미지 테스트의 45초 제한 시간 초과 후 중단했다.
  전체 native 검사는 배포 CI의 결과로 확인했다.
- 선택한 구절만 새 빈 필사 쪽에 연결되고 기존 쪽의 글이 보존되는지 390×844 Chrome에서
  로컬·공개 웹의 합성 기록과 『운수 좋은 날』·『이상한 나라의 앨리스』로 확인했다.
  iOS Safari 및 iOS·Android 실기기는 이번 검증 범위에 포함하지 않았다.
- 앱 소스 `90e493f68266949ba10fd57ca370d9de8155e4ae`의
  [GitHub Pages 배포 45944031933](https://github.com/namsoon00/writing-human/actions/runs/45944031933)이
  완료됐다. CI의 전체 native·음성 DSP·Chrome 테스트와 웹 빌드가 통과했다.
  공개 HTML·loader·실행 파일이 HTTP 200을 반환했다. `main.dart.js` SHA-256
  `003a508420083125fff328464f40a152edb5f44b84fe43a00208fffb9646bace`가
  로컬 웹 빌드 및 공개 loader의 버전값과 일치했다.


### 계절·선율 최종 검증과 공개 반영 · 2026-11-27

- 구현 소스 `d2f74f32572b2ea4289ec2320f792723335b54c3`는 함께 반영된 입력음 수정의
  부모로 보존됐다. 최종 공개 소스 `2d59d21c55782813e70c1204853c01763413c7a1`의
  [배포 검사 45947396320](https://github.com/namsoon00/writing-human/actions/runs/45947396320)이 성공했다.
  포맷·분석, native 406개, 음성 DSP Chrome 6개, 카페·내비게이션 Chrome 130개와
  release 웹 빌드·GitHub Pages 배포가 통과했다. 중간 대기 실행은 최신 실행으로 대체됐으며
  성공한 검사로 집계하지 않는다.
- 로컬 추가 키보드 걷기 검사 1개가 통과했다. 포맷 230파일 변경 없음, 분석 문제 없음,
  `d2f74f3`와 같은 트리의 release 웹 빌드 성공(컴파일 281.9초)을 확인했다.
- 공개 HTML·loader·main·GPU 스크립트와 새 오디오/크레딧 6개가 HTTP 200을 반환했다.
  loader/main/GPU의 버전값은 해당 파일 SHA-256과 일치했고 새 오디오 파일은 소스 바이트와
  일치했다. 공개 main SHA-256은
  `e842e56e81df4ea3abb2d7d35bfc6a5b79284f089d5319a4db2b2608de075c76`이다.
  이후 입력음 수정이 포함되어 로컬 `d2f74f3` main과의 동일성은 주장하지 않는다.
- 실제 로컬 웹에서 가을·곡 선택 저장, 직접 소리 켜기/끄기, 뜰 산책 중 드래그로 즉시
  멈추기를 확인했다. 최종 재검수 때 브라우저 연결이 끊겨 최종 비·눈·모바일·공개 화면의
  시각 검수를 완료하지 못했다. 자동 Chrome 검사를 이 시각 검수나 실기기 검증으로
  대체해 보고하지 않는다. 실물 스피커/헤드폰 청음, iOS·Android 실기기 성능은 미검증이다.
- 근거: [검증 요약](evidence/20261127/cafe-seasons/verification.json),
  [공개 HTTP 확인](evidence/20261127/cafe-seasons/public-http.json),
  [실제 로컬 산책 중지 화면](evidence/20261127/cafe-seasons/stroll-drag-stop.jpg).
  기존 비공개 Sites project 설정과 사용자 기록은 변경하지 않았다.


## 2026-11-28 · 낮은 돌담·잔디·황토길 구현

[승인된 생성 시안](../design/cafe-natural-yard/20261128/approved-low-stone-concept.jpg)을 기준으로
돌담을 82cm로 낮추고 잔디·황토·돌의 재질을 분리했다. 통행과 글 저장 형식은 유지한다.
초기 기하 검사에서 37,338면으로 기존 35,000면 예산을 넘어 실패했다. 돌의 보이지 않는 면과
중복 풀잎을 덜어냈으며 예산 기준을 완화하지 않았다. 중간 소스와 최종 소스의 검사 결과를
구분한다. 최종 로컬 검사·실제 렌더·Chrome·배포 결과와 미검증 범위는 후속 기록한다.


### 자연 소재 최종 검증과 공개 반영 · 2026-11-28

- 소스 `7c6dcd9a9ba4dbcb6ba71b3de49ae3f6ebfae2f7`의
  [GitHub Pages 검사 46088956110](https://github.com/namsoon00/writing-human/actions/runs/46088956110)이
  성공했다. 포맷·분석, native 408개, 음성 DSP Chrome 6개, 카페·내비게이션 Chrome 132개,
  release 웹 빌드와 배포가 통과했다.
- 최종 로컬 관련 검사 33개가 통과했다(그중 뜰 경계·이동 검사 8개). 실제 Flutter 캡처 검사
  1개에서 7개 구도를 만들었다. 최종 분석 문제 없음, release 웹 빌드 성공(컴파일 50.8초)을
  확인했다. 중간 기하 예산 실패 실행을 최종 통과 수에 포함하지 않는다.
- 원본 뜰 기하는 34,599면, 짧은 풀잎은 454면이다. 35,000면 기준은 CafeWorld의 원본
  면 수이며 CPU 깊이 정렬에서 분할된 면이나 GPU 삼각형 수와 다르다. 기록한 native CPU
  렌더 샘플 14개와 WebGL 준비·제출 시간은 실기기 프레임 속도의 근거로 쓰지 않는다.
- 실제 로컬 Chrome의 기본 크기와 390×844 크기에서 뜰 진입, 산책, 드래그 중지,
  모바일 중지 버튼, 바닥 클릭 뒤 이동 완료를 확인했다. 화면 크기 에뮬레이션은
  iOS·Android 실기기 검증이 아니다. 새로 연 공개 Chrome에서도 뜰 진입·산책·중지를
  확인했고 WebGL2를 사용했다. 검수 중 콘솔 오류·경고가 관찰되지 않았다.
- 공개 HTML·loader·main·GPU 스크립트가 HTTP 200을 반환했고 버전값과 해당 파일의
  SHA-256이 일치했다. 공개 main은 최종 로컬 release와 동일하며 SHA-256은
  `9d0ff3c2ab3893024bef79d2b8e14facdc2da07bc4e086bd6502340af159a35a`다.
- [검증 요약](evidence/20261128/cafe-natural-yard/verification.json),
  [공개 HTTP 확인](evidence/20261128/cafe-natural-yard/public-http.json),
  [실제 공개 화면](evidence/20261128/cafe-natural-yard/public-yard.jpg),
  [로컬 모바일 화면](evidence/20261128/cafe-natural-yard/local-chrome-mobile.jpg)을 보관했다.
  생성 시안의 사실적 조명·수풀 밀도와 실제 렌더의 표현 범위를 구분한다. iOS·Android
  실기기 성능은 미검증이다. 기존 비공개 Sites project 설정과 사용자 기록은 변경하지 않았다.

## 2026-11-28 · 관절·느린 걷기·명상 자세 개선

사용자 사진의 명상 다리 겹침과 급한 걸음을 기준으로 골반·다리·발 방향, 발 접지,
몸통 굽힘·정지 정리 동작과 손/물건 접촉 단계를 수정했다. 기존 동선과 저장 형식은 유지한다.
중간 컴파일 누락과 아바타 기하 예산 초과를 수정했으며 숨은 마개를 덜어 기존 서기/앉기
3,500면 검사를 유지했다. 부동소수점 끝값 검사는 허용 오차를 적용했다.
로컬 관련 41개, 추가 관절 계약 6개가 통과했다(중복 포함 수로 합산하지 않는다).
일부 이전 소스의 빌드·검사는 새 소스 검증을 위해 중단했으며 성공한 실행으로 보고하지 않는다.
앞·옆 명상, 걷기·멈추기·마시기의 실제 Flutter 프레임을 렌더했다. 관절 프레임 미리보기는
모션 캡처·실제 기기 촬영이 아니다. 최종 포맷·분석·웹 조작·CI·배포와 미검증 범위는 후속 기록한다.

### 웹 중간 동작 추가 수정

브라우저 연결이 복구되어 기본 크기와 390×844에서 실제 로컬 웹을 조작했다. 바닥 클릭
걷기·드래그 중지, 카페→뜰→명상과 앞·옆 자세를 확인했으며 콘솔 오류·경고는 관찰되지
않았다. 일어나면서 접근점으로 미끄러지는 중간 동작을 발견해 제자리 자세 전환과 걷기를
나눴다. 높이가 바뀌는 경로에서 수평 이동이 없고, 일어서는 동안 몸이 회전하지 않는
회귀 검사를 추가했다. 앞선 0e8916a의 CI 결과와 추가 수정 이후의 검증은 구분해 기록한다.

실제 로컬 웹 의자의 측면에서 손끝이 위로 서 있는 자세도 확인해 책상 위에 손바닥을
내려놓도록 수정했다. 손가락이 상판 아래로 내려가거나 위로 서지 않는 높이 검사를 추가했다.
이 수정 이후 관절·포근한 아바타 관련 12개가 통과했다(관절 계약 8개 포함). 앞선 25개와
중복되는 검사이므로 수를 합산하지 않는다. 최종 소스의 전체 CI와 배포는 후속 기록한다.

### 최종 관절·동작 검증과 공개 배포

- 최종 소스 `55407f7b31ee325c72217ffb8ce5982dcc31d556`의
  [GitHub Pages 검사 46110597833](https://github.com/namsoon00/writing-human/actions/runs/46110597833)이
  성공했다. 포맷·분석, native 418개, 음성 DSP Chrome 6개, 카페·내비게이션 Chrome 140개,
  release 웹 빌드와 배포가 통과했다. 플랫폼별 실행 수이며 서로 다른 테스트 수로 합산하지 않는다.
- 마지막 손 자세 관련 로컬 12개(관절 계약 8개 포함), 그 전 제자리 자세 전환 관련 25개가
  통과했다. 초기 관련 41개와 중복되므로 합산하지 않는다. 최종 로컬 분석 문제 없음,
  release 웹 컴파일 47.4초를 확인했다. 최종 실제 Flutter 프레임 캡처 검사 1개가 21초에
  통과했고, 걷기 53·앉기 31·마시기 27프레임과 명상 3각도를 보관했다. 프레임 합성 GIF는
  실제 웹 촬영이나 FPS 측정이 아니며, 앉기는 2.5초의 관절 프레임 연구다.
- 앞선 소스 `0e8916a`의 전체 CI도 native 416개·DSP 6개·카페 Chrome 138개가 통과했다.
  중간 `e9ba16a` 대기 실행은 최신 손 자세 수정본으로 교체되며 취소됐고, 성공으로 세지 않는다.
- 실제 로컬 Chrome 기본 크기와 390×844에서 바닥 클릭 걷기·드래그 중지, 카페와 뜰 복귀,
  명상의 앞·옆과 제자리 일어서기, 최종 소스의 책상 위 손바닥을 확인했다. 일어서기 화면은
  `e9ba16a`에서 촬영했으며 해당 자세 전환 코드는 최종 소스와 같다. 브라우저가 처음에는
  연결되지 않았으나 이후 연결되어 직접 검수했다.
- 새 공개 Chrome의 390×844 화면에서도 바닥 클릭 걷기·드래그 중지, 뜰 진입, 명상과 정면 회전을
  확인했고 콘솔 오류·경고는 관찰되지 않았다. 초기 viewport 전환 중 canvas 크기가 두 배였던
  화면은 검수 결과로 세지 않았으며, 로딩 후 viewport를 다시 설정해 정상 크기로 확인했다.
  화면 크기 에뮬레이션은 실제 휴대폰 검증이 아니다.
- 공개 HTML·loader·main·GPU 스크립트가 HTTP 200을 반환했고, 버전값과 파일 SHA-256의
  앞 16자리가 일치했다. 공개 main은 로컬 최종 release와 같으며 SHA-256은
  `5f7aac3c2a8944103f87164106b33b5e4f68288053f883389ffd618c6c09d6a8`이다.
- [검증 요약](evidence/20261128/cafe-human-motion/verification.json),
  [CI 단계](evidence/20261128/cafe-human-motion/ci-summary.json),
  [공개 HTTP](evidence/20261128/cafe-human-motion/public-http.json),
  [실제 공개 자세](evidence/20261128/cafe-human-motion/public-meditation.jpg),
  [로컬 제자리 일어서기](evidence/20261128/cafe-human-motion/local-rise.jpg),
  [로컬 책상 위 손](evidence/20261128/cafe-human-motion/local-seated-hands.jpg),
  [native 관절 프레임](evidence/20261128/cafe-human-motion/motion-study.jpg)을 보관했다.
- iOS·Android 실기기의 체감·프레임률은 미검증이다. 관절을 직접 계산하는 방식이며 모션 캡처나
  의복·전신 물리 시뮬레이션을 구현한 것은 아니다. 저장 형식·사용자 기록·폰트와 기존 비공개
  Sites 설정을 바꾸지 않았다. 전용 worktree에서 검증하고 루트에는 이번 변경 파일만 반영했다.

## 발목 연결·보행·상단 메뉴·소리 선택 · 2026-11-28

- 최종 소스 `2f9fcf091b2db2efaf026b7003ac8b91f96082c1`의 [웹 배포 검사 46113441917](https://github.com/namsoon00/writing-human/actions/runs/46113441917)가 성공했다. Flutter 418개, 음성 Chrome 6개, 카페·내비게이션 Chrome 140개가 통과했다. 로컬 포맷·분석과 전체 Flutter 418개도 통과했다. 중간 검사에서는 짧은 경로가 최고 속도에 도달한다는 잘못된 검사 조건을 수정했다.
- 로컬 웹 390×844에서 상단 한 줄과 새로고침 뒤 소리 켜짐 복원을 확인했다. 자동 검사는 앱 복귀·재입장과 끄기 복원을 포함한다. 실제 공개 Chrome 390×844에서 걸음 시작·드래그 중지, 뜰 진입, 명상 방석을 눌러 앉은 자세와 발목을 확인했다. 검수 중 공개 탭 콘솔 오류·경고는 관찰되지 않았다.
- 공개 HTML·loader·main·GPU 파일은 HTTP 200을 반환했고 버전값은 각 파일의 SHA-256과 일치했다. 공개 main은 로컬 release와 같은 `5ce907ab924fbd73a1136a46ef4a7ff8483e71f9e3abb154d814ab905fbee385`였다. [파일 검증](evidence/20261128/cafe-comfort/public-http.json)과 [공개 웹 화면](evidence/20261128/cafe-comfort/public-meditation.jpg)을 보관했다.
- 실제 iOS·Android 기기의 동작과 음량은 미검증이다. 웹에서 자동 재생이 차단됐을 때의 첫 터치 재생은 구현했으며 이번 수동 Chrome 확인에서는 차단 상황이 발생하지 않았다.

## 명상 발 자세와 걸음의 팔 움직임 · 2026-11-28

- 최종 소스 `d9675c5b51ba9f90a6436cbedc91ccb5550707b1`의 [웹 배포 검사 46117011765](https://github.com/namsoon00/writing-human/actions/runs/46117011765)에서 포맷·분석·Flutter 421개·음성 Chrome 6개·카페 Chrome 141개와 빌드·배포가 통과했다. 로컬 분석 및 웹 빌드도 통과했다. 로컬 정원·관절 검사 17개와 두 렌더 캡처를 확인했다. 앞선 실행의 발가락 조각 조건과 캡처 도구의 예전 보행 속도 조건을 고쳤으며, 중간 실패와 중단된 실행은 통과로 세지 않는다.
- 좌우 발의 실제 표면 사이 간격과 바닥 접촉, 낮아진 발목 높이를 검사했다. 양발이 앞에 나오는 시점마다 렌더링된 손바닥의 전후 위치를 비교했다. 명상 정면과 양쪽 사선, 걷기 43프레임과 정지를 실제 Flutter 렌더에서 확인했다.
- 로컬 Chrome과 공개 Chrome에서 바닥 클릭 걷기와 드래그 정지를 확인했다. 공개 웹의 390×844 화면에서 뜰로 이동해 명상 사선 자세를 확인했으며 검수 중 콘솔 오류·경고는 관찰되지 않았다. 공개 앱 JS는 로컬 앱 소스 `2330a2d`에서 빌드한 파일과 SHA-256이 일치했다. 실제 iPhone·Android 기기에서의 체감은 미검증이다.
- [공개 명상 사진](evidence/20261128/cafe-feet/public-meditation.jpg)과 [공개 파일 검증](evidence/20261128/cafe-feet/public-http.json)을 보관했다.

## 양반다리, 책상 자세와 3인칭 보행 · 2026-11-28

- 변경 파일과 리포지토리를 포맷하고 분석했다. 전체 Flutter 검사 421개와 실제 Flutter
  렌더 캡처 검사 2개, 별도 Chrome의 관절·카메라·뜰 조작 검사 25개가 통과했다.
  GitHub Pages용 웹 빌드도 로컬에서 성공했다.
- 두 정강이가 깊이를 나누어 교차하는지, 실제 발 메시의 바깥쪽이 매트에 닿는지 확인했다.
  책상 상판에 손이 닿는 거리와 양쪽 슬리퍼의 바닥 높이를 검사했다. Flutter 캡처로
  걸음·정지·앉는 중간 프레임과 명상 정면·양쪽 사선, 창가 의자를 확인했다.
- 로컬 Chrome의 390×844 화면에서 바닥 클릭으로 걷고, 창가에 앉고, 출입 통로를 지나
  뜰의 명상 자리에 앉았다. 명상 기본 사선과 드래그로 돌린 정면을 확인했다. 반대 사선에서는
  자세에 따라 뒤쪽 발이 가려질 수 있다. 검수한 탭에 콘솔 오류와 경고가 없었다.
  실제 iPhone·Android 기기는 미검증이다.
- 최종 소스 `7f41002c21426071c89a6a8d5b72eec36bc2539b`의 [웹 배포 검사 46144777469](https://github.com/namsoon00/writing-human/actions/runs/46144777469)에서 Flutter, 음성 및 카페 Chrome 검사와 Pages 배포가 성공했다. 공개 Chrome의 390×844 화면에서 카페에서 뜰로 걸어가 명상 기본 자세와 양발을 확인했다. 공개 앱과 GPU 스크립트의 SHA-256은 로컬 웹 빌드와 일치했다. [공개 화면](evidence/20261128/cafe-posture/public-meditation.jpg)과 [파일 검증](evidence/20261128/cafe-posture/public-http.json)을 보관했다.

## 걸을 때 높아진 3인칭 시점 · 2026-11-28

- 포맷과 분석, 전체 Flutter 검사 422개와 보행 캡처 검사 1개가 통과했다. 로컬 Pages
  빌드와 Chrome의 390×844 화면에서 카페와 뜰의 실제 발걸음을 확인했다. 실내와 뜰에서
  시작·이동 중의 카메라 각도와 발 앞 바닥의 화면 위치를 검사했다. 초기 각도 제한을 더
  넓힌 시도에서 벽 모서리 화면 검사가 실패해 최종 변경에는 기존 극단 각도 범위를 적용했다.
  실제 iPhone·Android 기기는 미검증이다.
- 최종 소스 `e877fdd9506c49b76342bc1c254e2e0cb00e8170`의 [웹 배포 검사 46147776228](https://github.com/namsoon00/writing-human/actions/runs/46147776228)가 성공했다. 공개 Chrome 390×844에서 [카페 실내 보행](evidence/20261128/cafe-walking-camera/public-walking.jpg)과 [뜰 보행](evidence/20261128/cafe-walking-camera/public-yard-walking.jpg)의 높은 기본 시점을 확인했다. 이 탭에서는 콘솔 오류와 경고가 없었다. 공개 앱 JS와 GPU 스크립트는 로컬 빌드와 SHA-256이 일치했다. [파일 검증](evidence/20261128/cafe-walking-camera/public-http.json)

## 2026-11-28 · 월넛 책장과 책 배치

- Flutter의 실제 책장에 월넛 옆판·선반·다리를 연결했다. 표지·책등·눕혀 놓기를 한 책장에
  함께 그리며 쓰던 책에는 리본을 표시한다. 선반의 최근 책·다른 책 팻말은 뺐다.
- ‘책장 정리’에서 기존 선반이나 새 선반을 고르고 같은 선반의 순서도 바꿀 수 있다.
  배치 변경은 자동 저장한다. 저장 실패 알림과 재시도, 검색 전 위치와 글 복귀를 확인했다.
- 포맷과 정적 분석을 확인했다. 관련 Flutter 테스트 33개는 320·390 너비 헤더, 배치 저장·실패·재시도,
  책등의 누름 영역, 검색·복귀를 검사했다. 실제 SQLite 파일을 닫고 다시 열어 책 배치와
  기존 본문·커서·스크롤을 확인했다. 별도 Flutter 테스트 렌더에서 390×844의 책장과 정리 화면을 검토했다.
- SQLite 4·13 파일을 실제로 업그레이드해 기존 글을 보존하는 테스트를 각각 통과했다.
  전체 검사에서 발견한 기존 버전 단정 및 v13 테스트 파일 생성 절차를 새 스키마에 맞췄다.
- 로컬 웹 빌드의 Chrome 390×844·320×640에서 책을 눕히고 새 선반에 옮긴 뒤
  다시 불러와 배치·쪽·글·커서를 확인했다. 테스트를 위한 합성 기록을 사용했다.
- 최종 소스 `09b6e479d9a55135e9504d174c1f4abdda322a23`의 Flutter 전체 검사, 음성 DSP,
  Chrome 검사와 웹 빌드 통과를 확인했다.
  [GitHub Pages 배포 46156130672](https://github.com/namsoon00/writing-human/actions/runs/46156130672)가
  성공했다. 공개 HTML·로더·실행 파일 응답을 확인했고, 공개 실행 파일의 SHA-256은
  `043034b177237bc175fabede5a11dd27f124f94e127319184e26895881d0826a`다.
- 공개 웹의 Chrome 390×844에서 선반 팻말 제거, 같은 선반에서 책 순서 변경, 방향 변경,
  새 선반으로 이동, 새로고침 후 배치·기존 본문·커서 복원을 확인했다.
  휴대폰 실기기와 iOS Safari는 이번 확인 범위에서 제외했다.

## 2026-11-29 · 책장에서 꺼내고 기존 목차로 이동

- 책 꾸미기에서 사용하는 표지 재질과 장식을 책장에 적용했다. 미색 종이 위의 얇은
  월넛 선반에 표지·책등·눕힌 책을 보여 준다.
- 책을 누르면 해당 책만 240ms 동안 위와 앞으로 움직이고 종이 단면이 보인다.
  그 뒤 기존 목차나 연습장 목록을 연다. 검색 중과 동작 줄이기에서는 목록을 바로 연다.
- 관련 Flutter 테스트 26개와 실제 Flutter 화면 캡처 테스트 1개가 통과했다. 세 배치의
  꺼내는 중간 위치, 옆 책 위치, 기존 목차 진입, 검색 전환 중 취소, 동작 줄이기와
  쓰던 쪽 및 기존 글 보존을 확인했다.
- 390×844 Flutter 렌더에서 책장, 책을 꺼내는 순간, 기존 목차의 세 장면을 검토했다.
  로컬 Dart 포맷과 정적 분석이 통과했다.
- 로컬 웹 빌드에서 Chrome 390×844와 320×640의 세 책 배치를 눌러 기존 목차와
  책장 복귀를 확인했다. 합성 기록의 글과 쓰던 쪽, 커서, 책 배치가 보존됐다.
- 로컬 전체 Flutter 테스트 428개가 통과했다. 로컬 웹 빌드의 실행 파일 SHA-256은
  `33fbdbf5f95fb0ded39742aa8241519ca2d166b11f0377226cb1a3b13d331005`다.
- 소스 `d74e96b31b8e631f02de42bb6c132200711ab5fa`의 Flutter 전체 검사, 음성 검사, Chrome 검사,
  웹 빌드와 [GitHub Pages 배포 46200115799](https://github.com/namsoon00/writing-human/actions/runs/46200115799)가
  통과했다. 공개 실행 파일은 로컬 웹 빌드와 바이트 단위로 일치했다.
- 공개 Chrome 390×844에서 세 배치의 기존 목차 진입과 책장 복귀를 실제 터치 입력으로
  확인했다. 합성 기록의 기존 본문·커서·책 배치가 보존됐다. iOS Safari와 휴대폰
  실기기 검증은 남아 있다.

## 2026-11-29 · 글씨 쓰는 소리 음량 조정

- 웹과 설치형에서 사용하는 연필 마찰음 네 종류의 재생 계수를 1.0에서 0.4로 낮췄다.
  종이 넘김의 재생 계수는 0.42다.
- Dart 포맷과 `flutter analyze --no-pub`, Flutter 전체 테스트 429개가 통과했다.
  필기음·오디오 세션 관련 Flutter 테스트 11개와 Chrome 오디오 세션 테스트 4개도 통과했다.
- 변경 전 공개 웹과 변경 후 로컬 웹의 Chrome에서 실제 브라우저 입력으로 `가글다바나`를
  입력했다. 네 종류의 획 재생 요청 21건과 본문 저장을 확인했다. Web Audio의 재생 계수는
  변경 전 1.0, 변경 후 0.4였다. 로컬에서는 390×844 터치 모드에서도 같은 결과를 확인했다.
- 첫 배포의 카페 Chrome 테스트는 입력 중 숨겨진 버튼을 누르다 실패했다.
  키보드를 내린 뒤 첫 문장을 다시 보는 순서를 검사하도록 수정한 후속 소스에서
  로컬 Chrome 카페 테스트 4개와 GitHub의 전체 Flutter·Chrome 검사, 웹 빌드, 배포가
  통과했다. [첫 실행](https://github.com/namsoon00/writing-human/actions/runs/46207580169) ·
  [성공한 배포](https://github.com/namsoon00/writing-human/actions/runs/46209905482)
- 공개 웹에서도 Chrome 390×844 터치 모드로 다섯 글자를 입력했다. 네 종류의 획
  21건이 모두 0.4로 재생됐고 본문도 저장됐다. 공개 실행 파일은 로컬 빌드와 바이트 단위로
  일치했다. SHA-256은 `d7bad47e5214f22686a53edf7b9839b513f5923f7b565c97f738086f510daa8d`다.
- iOS Safari와 iOS·Android 설치형의 실기기 청음은 미검증 범위다.

## 2026-11-29 · 창가에서 차·만년필·책을 고르는 필사

- 창가 3D 장면에서 빈 찻잔에 따르기, 만년필 옆을 눌러 푸른빛 고르기, 작은 책을
  눌러 소설 구절을 카드에 펼쳐 놓고 필사하기를 확인했다. 구절을 고르는 동안 기록을
  만들지 않고, 첫 입력 후 같은 원문과 본문을 저장했다.
- Flutter 검사에서 키보드 인셋 315px를 재현했다. 출처와 원문, 노트가 키보드 위에
  있고, 키보드 전후에 같은 텍스트 입력 컨트롤러를 유지했다. 휴대폰 실기기 키보드와
  인앱 브라우저의 네이티브 입력 막대는 미검증이다.

## 2026-11-29 · 창가 책상에 집중하는 필사

- 로컬 웹 릴리스를 모바일 크기의 Chrome 390×844에서 열었다. 원목 상판,
  무지 노트, 만년필과 찻잔이 한 화면에 들어왔다. 책상 위 종이 카드를 직접
  눌러 원문을 열고, 뒤로 돌아와 노트 옆의 ‘필사하기’로 입력했다.
- 시험용 문장을 저장한 뒤 창가로 돌아와 책갈피를 확인했다. 일어나 화면 속에서
  다시 창가 자리를 선택하고 ‘필사하기’를 눌러 같은 문장을 확인했다.
- Flutter 회귀 검사에서 개인 소품의 이동과 마감 설정 복원, 지난 카페 쪽 이어쓰기,
  원문 카드 누름과 기록 보호를 확인했다. 휴대폰 실기기는 미검증이다.

## 2026-11-29 · 책상 착석 시 1인칭 카메라

- 책장 ‘필사 카페’에서 창가 책상을 앉은 사람의 눈높이로 본다. 일어서면
  3인칭으로 걷고, 실내와 뜰의 책상에 앉으면 해당 자리의 눈높이로 전환한다.
- Flutter 회귀 검사에서 카페 안팎의 자리 이동, 노트의 카페 복귀와 본문 보존,
  1인칭 시점에서 노트 클릭과 찻잔 들기를 확인했다. iOS·Android 휴대폰 실기기
  조작은 미검증이다.
- 로컬 웹 릴리스의 Chrome 390×844에서 창가 책상을 바라보는 첫 화면,
  일어선 뒤 3인칭으로 걷는 화면, 큰 책상에 앉아 노트를 직접 눌러 쓰고 돌아오는
  흐름을 확인했다.

## 2026-11-29 · 필사만 하는 3D 책상

- Chrome 웹 미리보기 390×844에서 책장 ‘필사하기’ 한 번으로 원문과 쓰는 노트를
  펼쳤다. 원문 찾기에서 제목·작가 검색이 가능한 목록을 보고, 실린 번역본
  ‘이상한 나라의 앨리스’의 구절 목록에서 ‘흰 토끼를 따라’를 골랐다.
  ‘책상에 펼치기’로 구절을 올리고 노트에 입력한 뒤 브라우저를 새로 열어 원문과 본문이
  남은 것을 확인했다. [웹 화면](../output/cafe-tabletop/desk-saved-mobile.jpg).
- 위젯 검사는 한글 조합 범위, 원문 탐색 후 같은 편집기·선택 영역, 저장 지연·실패
  및 재시도, 큰 글씨와 키보드 인셋이 있는 작은 화면, 실제 SQLite 파일 재개봉을 다룬다.
  필기 모습은 Flutter 렌더에서 한 글자 입력 도중과 입력 완료를 캡처했다.
  iOS·Android 실제 기기에서 소프트 키보드와 필기 느낌은 별도 확인이 필요하다.

## 2026-11-29 · 글씨 쓰는 소리의 음량 조절

- ‘책장 → 설정 → 소리와 효과’에서 글씨 쓰는 소리를 켜면 같은 항목 바로 아래에
  0–100% 슬라이더가 나타난다. 기본은 40%다. 조절 중 현재 값을 표시하고 손을 떼면
  저장한다. 소리를 껐다 켜도 고른 값이 유지된다.
- Dart 포맷, 정적 분석, 로컬 Flutter 전체 테스트 424개가 통과했다. 관련 검사에서
  이전 SQLite 설정의 기본값, 실제 SQLite 파일에 저장하고 다시 열었을 때의 음량,
  켜기 상태와 음량의 독립 병합, 다음 필기 획에 적용되는 재생값을 확인했다.
- 로컬 웹 Chrome 390×844에서 기존 설정으로 글을 써 40% 재생을 확인했다. 설정으로
  가서 슬라이더를 20%로 끌고 쓰던 쪽으로 돌아왔다. 바로 쓸 때와 새로고침 뒤 모두
  20%로 재생됐다. 0%로 낮췄을 때는 재생 요청 없이 입력한 글이 저장됐다.
- Chrome 오디오 세션 테스트 4개와 공식 웹 빌드·배포가 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46217206297)
- 공개 웹 Chrome 390×844에서 같은 슬라이더 동선과 40% → 20% → 0% 재생값,
  재실행 시 음량과 기존 글 보존을 확인했다. 공개 실행 파일은 로컬 빌드와 바이트 단위로
  일치했다. SHA-256은 `b55c62e08387ba3a6f8262a2a712e9eeb167d6da126e80be22aad611b62da8f1`다.
- iOS Safari와 설치형 iOS·Android의 실제 기기 청음은 미검증 범위다.

## 2026-11-29 · 선택한 노트가 책장에서 살짝 빠져나오는 동작

- 누른 노트는 표지·책등·눕힌 책의 비율을 유지하며 선반 앞쪽으로 살짝 나온다.
  옆 책과 선반은 제자리에 있다. 종이 단면과 그림자가 잠깐 보이고 240ms 안에
  기존 목차나 연습장 목록으로 이어진다.
- 변경 전 공개 Chrome에서는 상시 접근성 트리가 켜져 목차가 바로 열리는 것을
  확인했다. 접근성 트리를 쓰는 웹 탭과 브라우저의 동작 줄이기 신호를 각각 처리했다.
- Dart 포맷과 정적 분석이 통과했다. Flutter 전체 테스트 427개와 Chrome 책장
  테스트 7개가 통과했다. 배포 검사에서 카페 선반의 기존 34권과 창가 책상의
  원문 책을 각각 세도록 테스트를 고쳤고 카페 물건 테스트 5개가 통과했다.
- Flutter 390×720 렌더에서 책장·선택 중·목차를 확인했다. 로컬 Chrome 390×720에서
  실제 터치 이벤트로 표지·책등·눕힌 책의 목차와 복귀를 확인했다. 책등의 중간 프레임은
  12px 위에 있었다. 동작 줄이기를 에뮬레이션하면 목차가 바로 열렸다. 합성 기록의
  본문·커서와 기존 책 배치를 보존했다.
- 로컬 Flutter·Chrome 검사와 웹 빌드에 이어 배포 워크플로의 전체 Flutter·Chrome 검사,
  빌드·게시가 통과했다. [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46252319638)
- 공개 Chrome 390×720에서 책등 노트가 중간 프레임에 12px 위로 움직인 뒤 목차가
  열렸다. 동작 줄이기에서는 중간 동작 없이 목차가 열렸다. 세 배치에서 기존 목차·복귀와
  본문·커서·책 배치 보존을 확인했다. 공개 JS의 SHA-256은 로컬 빌드와 같은
  `5e98b8e353e361c8b9279beb76212e8843ba54db5a76d8bd3db234fc68bf98fd`였다.
- iOS Safari와 설치형 iOS·Android 실기기 움직임은 미검증 범위다.

## 2026-11-29 · 창가 책상 도구와 노트의 입력 위치

- Flutter 위젯 검사에서 390×844 화면의 키보드 인셋 315px과 뷰포트 높이 529px을
  각각 재현했다. 원문과 노트 윗부분, 첫 글줄의 좌표와 입력 컨트롤러를 비교하고
  한글 조합 범위·선택과 필사를 진행한 본문 및 원문을 확인했다.
- Chrome 기반 웹 미리보기에서 높이를 844px에서 529px로 줄였다가 되돌렸다.
  입력 영역 상단의 좌표는 세 번 모두 화면 왼쪽에서 34px, 위에서 141.90px였다.
  3D 노트를 직접 눌러 쓴 시험 문장과 원문을 새로고침 후 같은 노트에서 확인했다.
- 만년필 옆을 눌러 푸른빛 잉크를 적용했고, 작은 책을 눌러 작품 목록을 열었다.
  주전자를 기울여 잔을 채운 다음 한 모금 마시고 같은 받침으로 돌아오는 동작을
  확인했다. 위젯 검사에서 잔량 저장을, 기하 검사에서 중간 찻물 높이와 마지막
  높이·색이 저장된 잔과 이어지는 것을 확인했다.
- Dart 포맷과 Flutter 정적 분석을 통과했다. 전체 Flutter 테스트 428개와
  창가·소품의 Chrome 테스트 15개가 통과했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46258533930)가
  성공했다. 공개 앱의 버전 지정 실행 파일과 3D 모듈이 로컬 빌드와 바이트 단위로
  일치했다. 앱 JS의 SHA-256은
  `4b176b01bd5efdc5f3dd9152a2a9467aa64587a0469236519f2b5aa817aebeb0`다.
- 휴대폰 실기기의 소프트 키보드, 기기별 프레임 속도와 인앱 브라우저 UI는
  별도 확인 범위다.

## 2026-11-29 · 창가 노트의 리본과 종이색

- 리본이 노트 등 위쪽에서 시작해 종이를 지나 아래쪽으로 이어지는지 기하 검사로 확인했다.
  열린 상태와 펼치는 3D 동작의 리본 형상과 바탕에 같은 데이터를 적용했다.
- 390×844 Chrome 기반 웹 미리보기에서 시험 글 저장 후 창가에 다시 앉아 리본을
  확인했다. 3D 종이의 한 영역에서 중앙 RGB가 (254, 255, 239)에서 (239, 223, 197)로
  바뀌었다. 노트를 눌러 따뜻한 미색의 원문과 필사면에서 저장한 글을 다시 열었다.
- Dart 포맷, Flutter 분석, 전체 Flutter 테스트 429개와 웹 빌드가 통과했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46261750759)가
  성공했고, 공개 앱 실행 파일과 WebGL 모듈은 로컬 빌드와 일치했다.
  휴대폰 실기기의 색 재현은 별도 확인 범위다.

## 2026-11-29 · 쓰는 화면에 따른 원문 위치

- 카페 책상에서 필사할 때 원문을 위에 둔다. 책장·연습장·내 글에서 선택한 글은 일반
  노트에 열고, 원문을 쓰는 자리 아래에 둔다. ‘오늘의 문장’으로 시작한 글도 같은 규칙을
  따르며, 일반 노트에서 키보드 없이 글 끝을 보는 경우 남은 원문을 밑글씨로 표시한다.
- Dart 포맷, Flutter 정적 분석·전체 테스트 428개와 Chrome의 카페 재열기 테스트가
  통과했다. 카페에서 저장한 글을 같은 실행에서 책장 → 연습장으로 열어 원문 위치를
  검사한 뒤 카페에서 같은 쪽을 다시 열었다. 본문·커서·원문 구간이 보존됐다.
- 로컬 웹 Chrome 390×844에서 실제 터치로 일반 노트 → 필사 카페 → 연습장을 이동했다.
  같은 쪽의 원문이 아래 → 위 → 아래로 표시됐고 쪽 ID·본문·커서·원문 본문을 유지했다.
- 배포 워크플로의 Flutter·Chrome 전체 검사, 웹 빌드와 게시가 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46259595653)
- 공개 Chrome 390×844에서 같은 카페 글을 일반 노트 → 필사 카페 → 연습장 순서로
  열어 아래 → 위 → 아래 배치와 쪽 ID·본문·커서·원문 보존을 확인했다. 공개 실행 파일은
  로컬 웹 빌드와 바이트 단위로 일치했다. SHA-256은
  `c0c7daede6424b37957c505a3fef6004c1cb23b0518bb36664265cc575e5259d`다.
- 휴대폰 실기기의 iOS Safari와 설치형 앱은 미검증 범위다.

## 2026-11-29 · 카페의 Android 화면 반응성

- 390×844에서 같은 카메라와 입력으로 두 경로를 번갈아 CPU에서 그렸다. 두 차례의
  중앙값에서 첫 그리기 비용은 창가 52%, 뜰 28%, 실내 15% 줄었다. 이어서 시점을
  돌리거나 걸을 때의 중앙값은 창가 30%, 뜰 11%, 실내 13% 줄었다.
  macOS Flutter 테스트의 그리기 비용이며 Android 실기기 FPS와 구분한다.
- Android Canvas 정원에 다가가거나 돌아설 때 렌더 트리를 재사용하고 식물이 보이는지,
  책상과 노트를 같은 위치에서 누를 수 있는지, 양쪽 공간의 장애물과 배치가 유지되는지
  Flutter 검사로 확인했다. Android 웹은 WebGL2 3D 화면에 최대 1.45 배율을 쓴다.
- [웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46264489532)가
  성공했고, 공개 실행 파일과 WebGL 모듈이 로컬 빌드와 일치했다.
- Dart 포맷, Flutter 분석, 전체 테스트 430개와 웹 빌드가 통과했다. Android ARM64
  디버그 APK를 빌드하고 연못 동작의 회귀를 확인했다.
  Flutter가 설치 대상으로 지원하는 Android 테스트 기기가 없어 휴대폰 실기기의
  조작, 표시 프레임 속도와 발열은 별도 확인 범위다.

## 2026-11-29 · 카페 음소거와 여유로운 차 동작

- 차 마시기, 따르기, 물 주기가 바로 시작되고 각각 1.6초, 2.8초, 3.2초에 끝나는지
  위젯으로 검사했다. 동작 중 앱을 나가면 취소하며 잔량 저장과 재시도 검사도 통과했다.
- 음악과 환경음을 크게 켰던 예전 방을 열고 뜰로 이동한 뒤, 백그라운드 복귀와
  재입장에서도 오디오 호출이 없었다. 날씨와 빛 저장 및 재시도 후에도 기존
  공간 설정을 보존했다.
- Dart 포맷, Flutter 분석, 관련 테스트 33개와 전체 Flutter 테스트 428개가
  통과했다. Chromium에서 동작 진행과 예전 소리 설정의 음소거 테스트 2개가 통과했다.
- [웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46266552479)가
  성공했고, 공개 실행 파일과 WebGL 모듈이 로컬 빌드와 바이트 단위로 일치했다.
  휴대폰에서 소리와 실제 동작 시간을 직접 확인하는 검사는 별도 범위다.

## 2026-11-29 · 책을 꺼낼 때 옆 표지를 가리는 현상 수정

- 움직이는 영역에서 덧그린 종이 띠와 직사각형 그림자를 제거했다. 책 자체를 투명한
  영역에 그려 원래 가로 중심에서 들어 올리고, 폭의 증가는 최대 4 논리 픽셀로 제한했다.
- Dart 포맷·정적 분석, 로컬 Flutter 전체 테스트 428개와 Chrome 책장 테스트 7개가
  통과했다. 표지·책등·눕힌 책의 비율, 이동 중심, 기존 목차 진입과 기록 보존을 확인했다.
- 실제 터치로 캡처한 Chrome 390×720 화면에서 옆 책 가장자리의 같은 영역을 비교했다.
  RGB 채널 차이가 2보다 큰 픽셀은 변경 전 공개 웹에서 364/364, 변경 후 로컬 웹에서
  0/364였다. 변경 후에도 선택한 책은 중간 프레임에서 위로 10px 이동했다.
- 배포 워크플로의 전체 Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다.
  [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46267433554)
- 공개 Chrome 390×720에서 고른 책이 움직이는 동안 옆 책 가장자리의 검수 영역
  364픽셀에 색 변화가 없었다. 기존 목차로 열렸고 쪽·글·커서·책 배치를 보존했다.
  공개 실행 파일의 SHA-256은 로컬 웹 빌드와 같은
  `a9630b4bfacf78fe450d112f38141cb1a0127032fd2ce02cf686fbaa14f77279`다.
- iOS Safari와 설치형 iOS·Android 실기기는 미검증 범위다.

## 2026-11-29 · 창가 책상의 소품

- 화병의 도자기 입구와 받침, 개별 가지와 잎, 스탠드의 목과 갓 안쪽, 만년필
  펜촉과 원문 책의 쪽 단면에 입체 면을 추가했다. 좁은 화면에서는 노트를 가운데 두고
  화병과 찻잔이 함께 들어오도록 기본 배치와 착석 카메라를 조정했다.
- 저사양 렌더링을 쓴 390×844 투영에서 화병, 갓, 펜촉, 찻잔을 각각 누를 수
  있었다. 좌표를 따로 보관한 화병, 가지를 비운 화병, 꺼진 조명도 확인했다.
- 로컬 웹의 390×844 미리보기에서 책장으로 입장해 화병과 스탠드를 실제로 눌렀다.
  가지 색과 스탠드 상태가 바뀌었으며 책상과 노트를 한 화면에서 확인했다.
- Dart 포맷 검사, Flutter 분석, 전체 로컬 테스트 429개, 웹 빌드가 통과했다.
  iOS와 Android 휴대폰 실기기에서의 조작감과 표시 속도는 확인하지 않았다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46271654171)에서
  Flutter·Chrome 검사, 웹 빌드와 게시가 통과했다. 공개 실행 파일과 WebGL 모듈은
  동일한 소스의 로컬 웹 빌드와 바이트 단위로 일치했다.

## 2026-11-30 · 같은 카페 책상과 느긋한 차 동작

- 390×844 로컬 웹에서 종이 카드를 읽고 돌아온 뒤 3D 노트를 눌러 글을 썼다.
  돌아온 창가에 책갈피가 보였고 같은 노트에서 저장된 글을 다시 읽었다.
  푸른 볼펜을 놓고 조명 켜기와 끄기, 잔을 들어 마시고 돌려놓는 동작, 빈 잔에
  주전자로 차를 따르는 중간 장면을 확인했다. 스탠드와 창가 잔을 누를 때
  큰 안내판 없이 동작하는 것을 확인했다.
- 따르기는 4.8초, 창가에서 잔을 들고 입가에 머물고 내려놓는 전체 동작은
  약 5초로 설정했다. 정해진 시간이 되기 전에는 동작이 완료되지 않고,
  입가에 머무는 구간의 위치가 일정한 것을 자동 테스트로 확인했다.
- 테스트 시계를 바꾼 위젯 검사에서 낮과 밤, 화면 비활성화와 복귀를 확인했다.
  실제 밤의 웹 화면에서 창밖 건물과 창에 들어오는 빛을 확인했다. 도시 건물은
  기존 산책 범위 밖에 두었으며 뜰 기하 면 수 제한과 통행 검사가 통과했다.
- Dart 포맷 검사, Flutter 분석과 로컬 웹 빌드가 통과했다. 휴대폰 실기기의
  입력과 네이티브 렌더링 성능은 별도 확인 범위다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46282965008)에서
  Flutter 전체 테스트, Chrome 검사와 게시가 통과했다. 공개 버전의 해시를
  확인했고 WebGL 모듈은 로컬 웹 빌드와 일치했다.

## 2026-11-30 · 남색 하늘과 창가의 야간 조명

- 390×844 로컬 웹 미리보기의 시계를 23시 10분으로 맞춰 창가 책상을
  열었다. 스탠드를 눌러 빛의 변화를 확인한 뒤 창밖으로 시야를 올려
  남색 하늘, 별, 건물 창과 가로등, 연못가 조명을 확인했다. 일어나서
  실내 펜던트 조명과 창밖 야경이 한 화면에 들어오는 것도 확인했다.
- 카페 전용 자동 테스트 25개로 야간 구름 감쇠, 실내외의 별 좌표 공유,
  비 오는 날 별 숨김, 연못 반사와 뜰 면 수 제한을 확인했다.
- Dart 포맷 검사, JavaScript 구문 검사, Flutter 분석, 로컬 전체 테스트
  439개와 웹 빌드가 통과했다. 모바일 크기의 브라우저에서 확인했으며
  iOS·Android 휴대폰 실기기는 이번 검증 범위에 포함하지 않았다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46314167852)에서
  Flutter와 Chrome 테스트, 웹 빌드와 게시가 통과했다. 공개 웹의
  `main.dart.js`와 `cafe_gpu.js`는 로컬 미리보기에 사용한 파일과
  바이트 단위로 일치했다.

## 2026-11-30 · 빠른 카페 입장과 비 오는 도시 전망

- 390×844 웹에서 비와 오전 10시 15분을 설정했다. 책장에서 ‘필사 카페’를
  열어 준비 문구를 본 뒤 창가에 앉았다. 시야를 올려 정원 뒤 새 건물들과
  스카이라인을 확인하고, 작은 화분을 눌러 하단의 ‘물 주기’와 ‘물 주는 중’을
  확인했다. WebGL2를 사용했고 이 세션에서 보고된 GL 오류는 없었다.
- 카페 관련 테스트 52개가 통과했다. 지연된 저장 공간에서도 입장 버튼이
  즉시 바뀌고 요청은 한 건만 진행됐다. 창가의 화분 선택, 물주기 결과
  저장과 하단 표시, 건물을 가리는 날씨 면이 없는 것을 검사했다.
- 창가의 테스트 메시를 기준으로 기존 일반 프로필 정적 정점 482,088개,
  변경된 휴대폰 프로필 344,250개를 기록했다. 같은 장면에서 식물 텍스처
  사각형은 300개에서 126개로 줄었다. 이 수치는 CPU 준비량이며 FPS나
  물리적 iOS·Android 기기에서의 실측을 뜻하지 않는다.
- 변경 파일의 포맷, Flutter 분석, JavaScript 구문 검사, 웹 빌드가 통과했다.
- 실제 SQLite 파일을 다시 열어 필사 기록과 연결된 원문을 확인했다.
  로컬 전체 테스트 중 이미지 수명 검사가 제한 시간을 넘겼고, 해당
  검사는 로컬에서 단독으로 실행하자 22초에 통과했다. 로컬의 중복 전체
  검사는 배포 서버의 전체 Flutter 테스트가 통과한 뒤 중단했다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46322222856)에서
  전체 Flutter 테스트, Chrome 테스트, 웹 빌드와 게시가 통과했다.
  공개 페이지가 불러오는 앱과 WebGL 모듈은 최종 로컬 빌드와 일치했다.

## 2026-11-30 · 카페에서 펼쳐 보는 원문

- 390×844 웹 화면에서 창가의 종이 카드와 작은 책을 각각 눌러 주변의
  3D 카페가 보이는 원문과 서가를 열었다. 서시를 카페에서 읽고
  ‘책상에 펼치기’를 눌러 창가 카드가 고른 작품으로 바뀌는 것을 확인했다.
- 카페와 일반 원문 찾기 자동 테스트 68개가 통과했다. 추천 서가에서
  외부 검색을 거치지 않고 작품을 고르는 경로, 같은 카메라로 돌아오기,
  읽기로 새 기록을 만들지 않는 동작, 쓰던 글과 커서의 복귀를 검사했다.
- 최종 390×844 웹 빌드에서 짧은 오늘의 문장 아래 카페 책상이 보이는
  화면을 확인했다. 원문의 ‘필사하기’로 같은 문장이 있는 노트를 열고
  책상을 다시 찾아갔다. 화면 검증은 모바일 크기의 브라우저에서 진행했다.
- Dart 포맷 검사와 Flutter 분석, 로컬 전체 테스트 440개, 웹 빌드가
  통과했다. iOS와 Android 휴대폰 실기기 검증은 진행하지 않았다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46326872967)에서
  Flutter와 Chrome 테스트, 웹 빌드와 게시가 통과했다. 공개 웹의 앱과
  WebGL 파일은 최종 로컬 미리보기에 사용한 파일과 바이트 단위로 일치했다.

## 2026-11-30 · 창가의 원문 쪽지와 필사 노트

- 390×844 웹 미리보기에서 원목 받침의 원문 카드와 스탠드 사이 공간, 왼쪽
  바닥 화초와 작은 화병을 확인했다. 둘의 종류를 각각 고르고 새로 열어도
  유지되는 것을 확인했다. 왼쪽 잎을 눌러 물을 주고 하단의 완료 표시를 확인했다.
- 같은 웹 미리보기에서 종이의 커서와 아래 원문을 확인했다. 오늘의 문장을
  모두 옮겨 쓴 뒤 ‘내 글 쓰기’를 눌러 다음 쪽에 글을 썼다. 쪽 목록으로
  원래 필사 쪽을 여는 동안 카페 노트가 유지됐으며, ‘내 글 쓰기’를 다시
  눌렀을 때 같은 쪽이 열렸다. 창가로 돌아와 3D 노트의 글과 원문 카드가
  각각의 내용을 보여 주는 것을 확인했다. 브라우저 콘솔 오류는 없었다.
- 자동 검사로 잔의 안쪽에 손잡이 메시가 들어가지 않는지, 내려놓는 시간 및
  손을 놓는 시점, 왼쪽 식물의 터치와 상판 간격, 두 식물의 개별 옵션을
  검사했다. 모바일 크기의 브라우저와 모의 키보드 인셋은 검증했다.
  iOS·Android 휴대폰 실기기 검증은 진행하지 않았다.
- 로컬에서 Dart 포맷, Flutter 분석과 웹 빌드가 통과했다. 최종 쪽 이동,
  원문 배치와 화초 터치는 개별 테스트를 통과했다. 원문에서 내 글로 가는
  전체 흐름은 로컬 Chrome에서도 자동 검사로 확인했다. 로컬 전체 실행과
  단독 재실행에서 이미지 수명 검사가 45초 제한에 걸렸다. 같은 커밋의
  전체 Flutter 검사는 배포 서버에서 통과했다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46343464036)에서
  포맷, Flutter 분석·전체 테스트, Chrome 테스트, 웹 빌드와 게시가 모두
  통과했다. 공개 페이지에서 내려받은 앱과 WebGL 파일은 확인한 로컬 빌드의
  파일과 바이트 단위로 일치했다.

## 2026-11-30 · 창가 글씨와 의자 동선

- 390×844 웹 미리보기에서 시험 문장을 썼다가 책상에 돌아와 원문 카드와
  펼친 노트의 획을 확인했다. 창가의 ‘둘러보기’를 눌러 일어난 뒤 ‘창가 자리’를
  눌러 아바타가 의자 옆을 거쳐 앉는 흐름을 확인했다.
- 일반 보행과 착석 전환은 별도로 검사한다. 창가·안쪽·공용 의자에서 좌판
  앞쪽의 경유점과 착석 후 퇴로를 확인했고, 보행 중 지지하는 발의 실제 공간
  위치를 확인했다. Dart 포맷, Flutter 분석, WebGL 구문 검사도 실행했다.
- 브라우저 화면은 휴대폰 크기로 확인했다. 물리적 iOS·Android 기기의
  렌더링과 프레임률은 측정하지 않았다.
- 최종 웹 빌드에서 소품 점으로 화병 메뉴를 열고 창가로 돌아왔다.
  콘솔 오류는 없었다. 이전 고정 좌표를 검사하던 테스트는 새 옆 통로가
  보행 가능한 출구인지 검사하도록 갱신했고 로컬에서 단독 통과했다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46360759827)에서
  전체 Flutter 테스트, Chrome 테스트, 웹 빌드와 게시가 모두 통과했다.
  로컬에서 중복 실행한 전체 검사는 배포 서버의 통과 후 중단했다.
  공개 앱과 WebGL 파일은 확인한 로컬 빌드 파일과 바이트 단위로 일치했다.

## 2026-11-30 · 창가 소품의 은은한 테두리

- Flutter 위젯 검사에서 처음 보이는 노트와 원문 카드의 외곽 두 개,
  스탠드를 눌렀을 때의 외곽 하나, 빛이 사라지는 시점과 첫 안내가
  다시 나오지 않는 것을 확인했다. 동작 줄이기를 켜도 소품이 반응했다.
- Dart 포맷, Flutter 분석과 WebGL 자바스크립트 구문 검사를 통과했다.
- 390×844 웹 미리보기에서 처음 보이는 창가 책상의 노트와 원문 카드,
  스탠드를 눌렀을 때의 가장자리를 촬영했다. 빛이 사라진 뒤에도
  같은 책상이 보였고 콘솔 오류는 없었다. iOS·Android 실기기는 확인하지 않았다.
- 테두리 전용 Chrome 검사를 통과했다. [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46383943981)에서
  Flutter 전체 테스트, Chrome 테스트, 웹 빌드와 게시가 모두 통과했다.
  서버의 Flutter 전체 테스트 통과 뒤 로컬 중복 실행을 중단했다.
  공개 사이트의 앱과 WebGL 파일이 확인한 로컬 빌드와 바이트 단위로 일치했다.

## 2026-11-30 · 물건 테두리와 이어지는 보행

- 390×844 웹 미리보기의 창가에서 노트, 원문 카드, 책, 펜, 잔, 스탠드,
  화병과 큰 화분의 테두리를 확인했다. 만년필 자체를 눌러 선택 화면을
  열고 카페로 돌아왔다. 아바타가 물건 앞에 서면 뒤의 테두리가 가려졌다.
- 바닥을 눌러 출발하고 걸음을 이어서 멈추는 모습을 확인했다. 보행
  검사에서 발이 지지와 공중 구간을 오갈 때 속도와 골반 높이가
  부드럽게 이어지는지 확인했다. 소품과 보행의 집중 검사 21개,
  Dart 포맷, Flutter 분석, 로컬 웹 빌드를 통과했다.
- 브라우저 검수 중 콘솔 오류가 없었다. iOS·Android 실기기 프레임률과
  터치 반응은 측정하지 않았다.
- [공개 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46397803683)에서
  전체 Flutter 테스트, Chrome 테스트, 웹 빌드와 게시가 모두 통과했다.
  서버 전체 검사 통과 후 로컬 중복 실행을 중단했다. 공개 페이지의 앱과
  WebGL 스크립트가 확인한 로컬 웹 빌드와 바이트 단위로 일치했다.

## 2026-12-01 · 카페 노트 고르기와 원문 읽기

- 격리된 GitHub Pages 소스에서 Dart 포맷과 `flutter analyze --no-pub`를 통과했다.
  필사·카페 전용 Flutter 호스트 검사 17개를 실행했고, 최종 원문 화면 변경 뒤
  원문 상황 8개와 노트 선택부터 복귀까지의 시나리오 1개를 다시 통과했다.
  기존 작업 폴더에서 변경한 Dart 소스도 별도로 정적 분석했다.
- 최종 GitHub Pages용 웹 번들을 로컬에서 빌드했다. 390×844 Chrome의 별도
  브라우저 프로필에서 검증용 노트를 고르고, 상황·삽화 확인 → 원문 읽기 → 같은
  쪽 복귀 → 한국어 입력 저장 → 창가 복귀를 실행했다. 두 번째 노트의 내용도
  읽고 돌아올 때 보존했다. 창가 띠는 시간대에 따라 밝기를 조정한 이미지다.
  실제 화면은 `output/cafe-notebook-context-20261201/`에 보관했다.
- 로컬 전체 Flutter 실행의 이미지 수명 검사 한 건이 45초 제한에 걸렸고, 해당
  전체 실행은 중단했다. 키보드가 올라온 작은 화면과 한글 조합은 Flutter 위젯
  테스트의 입력 값으로 확인했다. iOS·Android 실기기는 확인하지 않았다.

- [GitHub Pages 실행 46521395072](https://github.com/namsoon00/writing-human/actions/runs/46521395072)의
  소스 `3d1fd65a30`에서 Dart 포맷, 정적 분석, Flutter 호스트 469개, 음성 DSP Chrome
  6개, Flutter Chrome 164개, 웹 빌드와 배포가 통과했다.
- 공개 앱의 HTML, 로더, JS, 창가·삽화·글꼴 자산은 모두 HTTP 200이었다. 로컬 최종
  JS와 공개 JS의 SHA-256은 `9063139d15228f747f100bc2d8c8418136bbe4296bb675370038f6373bc41650`로
  일치했다. 공개 Chrome 390×844에서도 노트 선택, 상황·삽화, 원문 읽기, 본문 입력 저장,
  창가 복귀를 확인했다. 공개 화면 캡처, `public-browser.json`, `public-http.json`은
  위 검증 폴더에 있다.

## 2026-12-01 · 원문 찾기 목록과 제목 아래 조작부

- 추천 작품의 일반 목록 행과 작품·웹 검색 결과에 같은 목록 위젯을 사용했다.
  Flutter에서 폭 320과 글씨 160%로 렌더링해 ‘원문 찾기’가 한 줄로 가운데에 있고,
  보기 전환 → 검색 → 갈래가 순서대로 있으며 설명과 삽화가 같은 행에서 열리는지 확인했다.
- 제목 호출부 38곳을 검토했다. 노트·책장·원문 등 12개 화면은 폭 320·글씨 160%와
  폭 390·기본 글씨로 각각 렌더링해 제목, 버튼의 위치와 순서를 측정했다.
- 변경 후 Dart 포맷, Flutter 정적 분석과 전체 테스트 466개, 로컬 웹 빌드가 통과했다.
  로컬 Chrome 320×700에서 제목, 오른쪽 삽화와 ‘별 헤는 밤’ 검색 및 작품 열기를 확인했다.
  [원문 찾기 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46514811567) 후
  기존 확인 주소의 Chrome에서도 제목, 검색 결과와 작품 열기를 확인했다.

## 2026-12-01 · 공통 화면 구성

- 책장·내 글·쪽 목록과 원문 찾기의 제목 아래 조작을 공통 위젯으로 맞추고, 원문 담기와
  수정에 입력 완료 영역을 공유했다. 화면 유형별 기준은 [디자인 시스템](design-system.md)에 기록했다.
- 같은 12개 화면을 두 화면 폭에서 다시 검수했다. ‘원문 담기’는 폭 320·글씨 160%에서
  가운데 한 줄로 보였다. 쪽 목록·책장 설정·기록 관리의 제목은 두 화면 폭의 가운데에
  왔다. ‘새 책’·‘새 글’은 좁은 화면에서 아래 줄 오른쪽을 유지했다.
- 로컬 웹 빌드의 Chrome 320×700과 390×844에서 ‘원문 담기’와 ‘원문 찾기’ 제목이 각 높이
  29px 한 줄이고 가운데에 있으며, ‘새 책’과 ‘새 글’의 가로 중심이 일치했다.
  ‘별 헤는 밤’의 검색 결과는 높이 61px이고
  작품을 직접 열 수 있었다. iOS·Android의 실기기와 보조 기술은 이번 검증 범위에 포함하지 않았다.
- 합쳐진 버전에서 Dart 포맷과 Flutter 정적 분석, 전체 테스트 469개가 통과했다.
  여러 구절을 고르는 화면에서는 ‘판본과 출처’까지 스크롤하고 다시 그린 뒤 눌려야 하는
  동작과 작품 본문을 담을 수 있는 상태를 함께 검사했다.
- [최종 웹 배포](https://github.com/namsoon00/writing-human/actions/runs/46521395072)에
  포함된 전체 Flutter 테스트, Chrome 검사, 웹 빌드와 게시가 통과했다. 기존 GitHub Pages
  확인 주소의 Chrome 320×700과 390×844에서 두 원문 제목의 중앙 한 줄 배치,
  새 항목 버튼 위치, ‘별 헤는 밤’ 검색과 열기를 다시 확인했다. 게시된 `main.dart.js`의
  SHA-256이 검증한 로컬 웹 빌드와 일치했다.

## 2026-12-01 · 원문 목록 제목 줄의 담기

- 원문 목록 제목 오른쪽에 더하기 아이콘과 ‘담기’ 글자를 함께 표시한다.
  접근성 이름과 툴팁은 ‘원문 담기’다. 제목 가운데 정렬과 48 논리 픽셀 이상의
  누름 영역을 확보하고, 폭이 부족할 때에는 버튼 전체를 아래 오른쪽으로 옮긴다.
- 쓰는 인간체를 불러온 Flutter 위젯 검사에서 폭 390·기본 글씨와 폭 320·글씨 160%에
  제목과 버튼이 같은 줄을 쓰는 것을 확인했다. 320·250%에서는 아이콘과 글자가 모두
  다음 줄에 남았고, ‘담기’를 누르면 기존 등록 동작이 한 번 호출됐다.
- 로컬 웹 빌드의 Chrome 320×700과 390×844에서 제목과 버튼이 같은 높이에 있었다.
  ‘담기’로 첫 화면을 열고 뒤로 원문 목록에 돌아왔다. 각 브라우저의 임시 프로필에서
  예시 문장을 직접 입력해 저장하고 목록에서 새 항목과 ‘담기’가 함께 보임을 확인했다.
  iOS·Android 실기기는 확인하지 않았다.
- Dart 포맷, Flutter 정적 분석과 전체 테스트 473개가 로컬에서 통과했다.
  GitHub Pages용 로컬 웹 빌드를 생성한 뒤 브라우저에서 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46547687053)의
  전체 Flutter 검사, Chrome 검사, 웹 빌드와 게시가 통과했다. 확인 주소에서 Chrome
  320×700과 390×844의 제목과 버튼, 등록으로 이동하고 돌아오는 동작을 다시 확인했다.
  390×844에서는 임시 프로필에서 원문을 담아 새 항목이 목록에 나오는 것까지 확인했다.

## 2026-12-01 · ACCAD 동작을 적용한 카페 보행

- ACCAD 원본 Male 1 BVH에서 추출한 값을 재생성해 앱에 쓰이는 수치와
  비교했다. 변환 범위와 출처는 [보행 데이터](cafe-motion-credits.md)에 기록했다.
- Flutter 호스트의 아바타·보행·전환 검사 25개를 통과했다. 좌우 회전 시
  실제 경로 입력이 해당 촬영 구간의 어깨와 골반 값을 선택하는지,
  지면을 딛는 발이 직선 이동에서 제자리를 지키는지, 출발과 정지가 같은
  최고 속도와 도착 위치를 사용하는지 확인했다.
- Chrome의 같은 검사 25개, Dart 포맷, Flutter 정적 분석과 로컬 웹 릴리스
  빌드가 통과했다.
- 첫 배포 검사에서 딛고 있는 신발의 중심이 1.5cm 허용 범위를 넘었다.
  아바타의 신발 길이에 맞게 발목 회전 폭을 줄인 뒤 Flutter 호스트와 Chrome에서
  다리, 보행, 의자, 뜰 회귀 검사 각각 29개를 다시 통과했다.
- 최종 로컬 웹 빌드를 Chrome 940×704와 390×844에서 열었다. 책장에서 카페로
  들어가 첫걸음, 방향 전환, 정지, 뜰 도착을 확인했다. 좁은 화면에서는 터치로
  걸으며 목적지를 바꿨다. 브라우저 오류는 없었다. 캡처와 검사 로그는
  `output/cafe-accad-20261201/`에 있다.
- [GitHub Pages 실행 46566091897](https://github.com/namsoon00/writing-human/actions/runs/46566091897)에서
  전체 Flutter 검사, Chrome 165개, 웹 빌드와 배포가 통과했다. 공개 앱의 HTML,
  로더, JS가 HTTP 200으로 열렸으며 JS의 SHA-256은 최종 로컬 웹 빌드와
  일치했다. 공개 Chrome에서 실내 보행·좌우 전환·정지·뜰 도착과 출처 링크를
  확인했다. 390×844 터치 에뮬레이션에서 목적지 변경도 확인했다. 실기기 브라우저와
  설치형 앱의 동작은 이번 검증 범위에 포함하지 않았다.

## 2026-12-02 · 작품 전문에서 밑줄로 구절 고르기

- ‘구절 긋기’를 켜고 문장 밑을 따라 그으면 글자 경계에 연필색 선이 생긴다.
  손을 뗀 다음 화면 하단에서 복사하거나 담는다. 다시 그으면 선택을 바꾸고
  밑줄을 누르면 지운다. 평소 읽을 때에는 기존 쪽·장 넘김을 사용한다.
- 전문 읽기 집중 테스트 5개가 통과했다. 역방향으로 두 줄에 걸쳐 긋기,
  드래그 취소와 기존 밑줄 유지, 키보드 문장 선택, 정확한 발췌 복사,
  판본과 발췌 저장, 실패 뒤 같은 범위로 재시도를 확인했다.
- 로컬 웹 빌드의 Chrome 320×700과 390×844에서 ‘날개’ 전문을 열어
  긋는 중과 손을 뗀 밑줄을 확인하고 ‘원문만 담기’가 성공하는 것을 확인했다.
  iOS·Android 실기기와 실제 스크린리더는 검수 범위에 포함하지 않았다.
- Dart 포맷과 Flutter 정적 분석을 통과했고 로컬 전체 테스트 503개를 통과했다.
  GitHub Pages용 로컬 웹 빌드를 생성한 뒤 화면과 담기 동작을 확인했다.
- [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/46786489337)의
  Flutter 검사, Chrome 검사, 웹 빌드와 게시가 통과했다. 확인 주소의 Chrome
  390×844에서 ‘날개’ 전문을 열어 두 줄에 걸쳐 밑줄을 그은 뒤 원문만 담았다.
  게시된 앱 스크립트의 SHA-256은 로컬 검증 빌드와 일치했다.

## 2026-12-02 · 카페 첫 필사와 완료한 원문 다시 읽기

- Dart 포맷, Flutter 정적 분석과 전체 테스트 504개를 통과했다. 빈 책장에서 창가 원문의
  ‘책 만들고 필사하기’를 누르면 책 이름 입력이 바로 열린다. 취소 시
  책과 필사 기록을 만들지 않고, 입력 후에는 같은 원문을 펼친다.
- 로컬 웹 릴리스의 새 Chrome 프로필에서 390×844 터치 화면으로
  첫 책을 만들고 한 문장을 썼다. ‘저장됨’과 ‘이 원문 보기’에서 같은 본문과
  출처가 열리는 것을 확인했다. 〈별 헤는 밤〉의 목록과 본문 한자, 독음 전환을
  확인했고 브라우저 실행 예외는 없었다.
- 대체 글꼴은 검토한 판본의 한자를 포함해 4,889자에 매핑된다. 독음 비교는
  검토한 판본에만 적용하며 한자 원형으로 쓴 경우도 인정한다.
  실제 iOS·Android에서 보는 화면과 조합 입력은 이번 검증 범위에 포함하지 않았다.
- [GitHub Pages 실행 46809319481](https://github.com/namsoon00/writing-human/actions/runs/46809319481)의
  Flutter 검사, Chrome 검사, 웹 빌드, 게시가 통과했다. 공개 웹을 새 390×844
  Chrome 터치 세션에서 다시 열어 첫 책 이름 입력, 완료한 원문 다시 읽기,
  〈별 헤는 밤〉의 한자와 독음 전환, 한글 독음으로 첫 줄을 써서 저장하는 과정을
  확인했다. 공개 한자 글꼴의 SHA-256은 로컬 소스와 일치했다.

## 2026-12-02 · 원어 전문과 본문 삽화

- 작품 둘러보기의 세계문학 15편을 장 순서대로 불러와 마지막 대목까지 대조했다.
  15편의 삽화 25곳에서 문단 번호와 번들 파일을 확인했다. 네 개의 장면 삽화가
  실린 〈행복한 왕자〉와 1·2부를 이어 읽는 〈하이디〉의 판본 출처를 점검했다.
- Dart 포맷, Flutter 정적 분석과 전체 테스트 507개를 통과했다. 390px 폭
  위젯 검사에서 〈비밀의 화원〉의 영어 전문을 열어 첫 문장을 읽고, 뒤로 갔을 때
  보던 목록이 유지되는 것을 확인했다. 〈어린 왕자〉 작품 화면에는 프랑스어
  발췌와 작가 원고·삽화 링크가 보인다.
- 로컬 웹 릴리스의 390×844 Chrome에서 〈행복한 왕자〉의 첫 영어 본문,
  찰스 로빈슨의 삽화가 나오는 9쪽과 다음 쪽을 확인했다. 같은 크기에서
  〈나는 고양이로소이다〉의 일본어 첫 쪽을 읽고, 〈어린 왕자〉에서 갈리마르판
  발췌를 브라우저 탭으로 열었다. 모건 도서관의 원고 이미지는 자동 접속에서
  확인 화면이 나와 앱 안의 링크까지 확인했다.
- Chrome에서 WebGL을 강제로 끈 별도 실행에서는 기존 종이 재질과 함께
  삽화가 표시되지 않았다. 삽화 화면은 WebGL이 켜진 Chrome에서 확인했다.
  iOS·Android 실기기의 글꼴과 삽화 렌더링은 이번 검증 범위에 포함하지 않았다.
- 〈키다리 아저씨〉의 본문 1,004문단을 글자 단위로 대조한 뒤 서장과 편지
  구간 88개로 나눴다. 같은 390×844 Chrome에서 첫 편지로 이동하는 데
  약 169초가 걸리던 경우를 약 0.5초로 줄였다. 시뮬레이션의 클릭 대기 시간을
  포함한 비교다.
- 장 전체의 모든 줄에서 글자 위치를 찾는 대신 줄 높이로 쪽 경계를 먼저 구한 뒤
  필요한 위치만 찾도록 바꿨다. 390×844 Chrome에서 가장 긴 장의 시작을 불러오는
  데 걸린 시간은 〈나는 고양이로소이다〉 약 116초에서 7초, 〈하이디〉 약
  14초에서 1초였다. 긴 본문의 글자와 장면 삽화가 쪽 경계에서 보존되는
  회귀 검사도 통과했다.
- [최종 GitHub Pages 실행 46829938848](https://github.com/namsoon00/writing-human/actions/runs/46829938848)의
  Flutter 검사, Chrome 검사, 웹 빌드와 게시가 통과했다. 공개 HTML과 로더가 가리키는
  앱 스크립트의 SHA-256이 로컬 빌드와 일치했고 원어 전문 15개와 출간 판본 삽화 파일
  10개의 바이트도 일치했다. 공개 390×844 Chrome에서 〈행복한 왕자〉의 삽화 쪽과
  다음 쪽, 〈어린 왕자〉의 원문 발췌·원고 메뉴를 확인했다. 공개 웹에서
  〈키다리 아저씨〉의 첫 편지를 약 0.5초, 〈나는 고양이로소이다〉의 가장 긴 장을
  약 9초에 열었다. 측정에는 네트워크와 시뮬레이션의 클릭 대기 시간이 포함된다.

## 2026-12-02 · 필사 카페 추천 서가의 전문

- Dart 포맷과 Flutter 정적 분석을 통과했다. 추천 서가 17권의 표지와 물체 ID가
  같은 판본을 가리키고 모든 장의 본문을 앱 번들에서 읽는 것을 확인했다. 기존 Flutter
  테스트 512개와 분리한 판본 본문 검사를 통과했다. Chrome 집중 검사 3개도 통과했다.
- 로컬 릴리스의 390×844 Chrome 터치 화면에서 3D 서가의 〈진달래꽃〉을 직접 눌렀다.
  공간 안내의 서가에서는 〈마지막 잎새〉 전문을 열고 다음 쪽으로 이동한 뒤 같은 읽기
  위치를 복원했다. 320×680에서도 〈서시〉의 마지막 연을 읽고 선택한 구절을 창가에
  펼쳤다. 책을 읽거나 구절을 고른 상태에서 기존 필사 기록 수가 유지됐다.
- iOS·Android 실기기 확인은 이번 검증 범위에 포함하지 않았다.
- [GitHub Pages 실행 46888738575](https://github.com/namsoon00/writing-human/actions/runs/46888738575)의
  Flutter 검사, Chrome 검사, 웹 빌드와 게시가 통과했다. 공개 페이지가 불러오는
  앱 스크립트와 전문 JSON 15개의 SHA-256이 로컬 검증본과 일치했다. 두 한국 시의
  전문은 앱 스크립트에 포함된다.
- 공개 390×844 Chrome에서 3D 표지를 눌러 〈진달래꽃〉을 펼치고, 추천 서가 목록에서
  〈마지막 잎새〉를 넘긴 뒤 다시 열어 같은 쪽을 확인했다. 〈서시〉의 구절을 골라
  창가에 펼쳤으며 기존 기록 수가 유지됐다. 실제 공개 화면은
  `output/cafe-recommended-books-20261202/`에 보관했다.

## 2026-12-03 · 카페 공간 둘러보기 카드

- Dart 포맷과 Flutter 정적 분석을 통과했다. 기존 카페 관련 검사와 새 좁은 화면
  검사를 실행했다. 320×680 논리 픽셀에서 글씨를 160%로 키우면 보조 카드가
  한 열로 바뀌고 탭을 바꿔도 가까운 카페 물건이 뜰에 표시되지 않는다.
- 390×844 로컬 Chrome 터치 화면에서 창가의 스탠드·펜·노트 바로가기, 반대편 탭
  미리보기, 공간 설정을 닫은 뒤 보던 탭 복귀를 확인했다. 명상을 고르면 뜰까지
  걸어 앉고, 뜰에서 추천 서가를 고르면 카페로 걸어 돌아가 책을 꺼낼 수 있었다.
  기존 필사 기록 수를 확인했고 브라우저 실행 예외는 없었다.
- 사진 카드 WebP 6개는 기존 카페 렌더를 사용하며 합계 약 55KB다.
  iOS·Android 실기기 설치와 터치 검사는 이번 범위에 포함하지 않았다.
- [GitHub Pages 실행 47006531382](https://github.com/namsoon00/writing-human/actions/runs/47006531382)의
  네이티브 Flutter 테스트 515개와 Chrome 카페 검사 186개, 웹 빌드·게시가 통과했다.
  새 화면 아래의 안쪽 자리는 테스트에서도 실제로 스크롤한 다음 선택했다.
  로컬의 기존 재질 반복 검사 45초 제한은 시간 초과가 났고, 제한만 늘린 임시 재실행에서
  24프레임의 원래 검사가 모두 통과했다.
- 공개 390×844 Chrome에서 카페·뜰 탭, 가까운 물건, 설정 뒤로, 뜰의 명상과 카페의
  추천 서가까지 이동하는 흐름을 검증했다. 기존 필사 기록 수가 유지됐고 브라우저
  실행 예외는 없었다. 공개 앱 스크립트 SHA-256과 카드 WebP 6개의 바이트가 로컬
  릴리스와 일치했다. 실제 공개 화면은 `output/cafe-guide-20261203/`에 보관했다.

## 2026-12-03 · 서가 전문 지면과 구절 담기

- Dart 포맷과 Flutter 정적 분석을 통과했다. 390×668 논리 픽셀의 카페
  전문에서 9줄 이상이 종이 안에 들어오고, 정보 아이콘으로 출처를 펼쳤다가
  닫으면 원래 읽던 본문이 돌아오는 것을 확인했다.
- Flutter 위젯 검사에서 손끝을 글자보다 10px 아래에 두고 여러 줄을 역방향으로
  그었을 때의 범위, 선택 중단, 정확한 복사 및 저장 실패 후 재시도를 확인했다.
  작품 탭과 320×680 카페 화면에서 ‘원문 담기’를 한 번 눌러 구절과 출처가
  책에 담기고 기존 쪽·기록이 이어지는 흐름을 확인했다. 카페의 ‘책상에 펼치기’도
  함께 검사했다. 위젯 검사는 테스트 저장소를 사용했다.
- 320×640에서 글씨 160%로 ‘책 만들고 담기’를 확인했다. 이름 입력을 취소하면
  선택한 구절이 남고, 첫 책에 담으면 원문만 저장된 상태로 시가 펼쳐져 있다.
  이번 변경의 iOS·Android 실기기 설치와 터치 검사는 실행하지 않았다.
- [GitHub Pages 실행 47120274640](https://github.com/namsoon00/writing-human/actions/runs/47120274640)의
  Flutter 테스트 522개와 Chrome 카페 검사 186개, 웹 빌드·게시가 통과했다.
- 공개 390×668 Chrome 터치 화면에서 책장의 ‘작품 보기’와 카페의 ‘추천 서가’로
  〈마지막 잎새〉를 읽었다. 두 화면에서 글 아래를 그어 고른 구절과 출처를 담고
  읽던 화면이 유지되는 것을 확인했다. 책이 없는 테스트 저장소에서는 먼저
  책 이름을 정했고, 필사 기록을 만들지 않은 상태에서 새로고침해 두 구절을
  다시 확인했다. 공개 앱 스크립트의 SHA-256 접두사 `34e29aeebaf4c14d`가
  로더에 지정된 값과 일치했다.

## 2026-12-03 · 카페에서 하던 일 복귀

- Dart 포맷 검사와 Flutter 정적 분석을 통과했다. Flutter 위젯 검사 3개에서
  두 번째 노트 쪽과 커서 복원 및 키보드 비활성, 추천 서가의 책 복원과 뒤로가기,
  뜰의 위치·시선·맨발 상태·남은 산책 복원을 확인했다. 위젯은 테스트 저장소를
  사용했다. iOS·Android 실기기 설치와 터치 검사는 실행하지 않았다.
- 로컬 Flutter 테스트 525개와 Chrome의 카페 복귀 3개 및 웹 저장소 검사 1개가 통과했다.
  SQLite 파일을 닫고 다시 열어 명상 자리와 계정별 분리를 확인했다. 웹 저장소는
  새 인스턴스에서 열려 있던 책과 다른 계정 범위를 확인했다.
- 릴리스 빌드를 390×844 Chrome 터치 화면에서 새로고침했다. 카페로 다시 들어가
  펼친 원문, 노트의 글과 커서, 뜰의 명상 자리로 각각 돌아왔고 기존 기록이 유지됐다.
- [GitHub Pages 실행 47121973974](https://github.com/namsoon00/writing-human/actions/runs/47121973974)에서
  정적 분석, Flutter 테스트, Chrome 카페 회귀 검사, 웹 빌드와 게시가 통과했다.
  공개 앱 스크립트 SHA-256 `d2ae2dc5916e67e1d72163c863ba1e45a4a1f34695d38b38d36c151875a804eb`은
  로컬 릴리스와 일치했다.
- 공개 웹의 390×844 Chrome 터치 화면에서도 새로고침 후 카페에 다시 들어갔다.
  펼친 원문과 노트의 쪽·커서, 뜰의 명상 자리로 돌아왔고 기존 기록과 글이 유지됐다.
  브라우저 실행 예외는 없었다. 화면은 `output/cafe-resume-20261203/`에 보관했다.

## 2026-12-04 · 카페 창빛·연못과 렌더 준비

- Dart 포맷과 Flutter 정적 분석을 통과했다. 집중 검사에서 투명한 수면을 눌러
  연못을 선택할 수 있고, 반사가 연못 경계 안에 머무르며 물고기가 수면 아래에
  놓이는 것을 확인했다. 식물의 상세 거리 기준을 왕복해도 정적 장면 트리를 재사용한다.
- 실제 Chrome WebGL에서 창가 그림자에 따른 픽셀의 밝기와 동일한 동적 버퍼를
  갱신한 뒤 새 물체 색이 반영되는 것을 확인했다. WebGL 오류는 없었다.
- 390×844 Chrome 터치 화면에서 낮과 밤의 책상과 연못을 확인했다. 시선을 돌리고
  뜰까지 걸은 뒤 산책을 시작해 걷는 동안 다시 시선을 돌렸다. 기존 글이 유지됐다.
- 같은 환경의 걷기 표본을 순차로 측정했다. 배포 전 21프레임의 WebGL 제출 전 준비
  중앙값은 30ms, 마지막 로컬 릴리스 22프레임은 22.5ms였다. 측정값의 범위는
  Chrome에서의 정점 준비와 제출 요청까지다. iOS·Android 실기기의 표시 프레임과
  체감 성능은 측정하지 않았다.
- 마지막 변경의 Flutter 전체 검사 529개와 정적 분석이 통과했다.
- [GitHub Pages 실행 47238620546](https://github.com/namsoon00/writing-human/actions/runs/47238620546)의
  빌드는 성공했고 게시 작업의 종료 기록은 취소로 표시됐다. 공개 주소가 제공한
  Flutter 앱과 WebGL 파일의 SHA-256은 준비한 최종 빌드와 각각 일치했다.
- 공개 웹의 390×844 Chrome 터치 화면에서 낮의 창가, 뜰로 걷기, 산책 중 시선
  전환과 멈추기, 밤의 연못을 확인했다. 기존 글은 보존됐고 브라우저 실행이나
  WebGL 오류가 없었다. 화면과 측정 표본은 `output/cafe-render-20261204/`에 보관했다.

## 2026-12-04 · 종이와 필사 음악의 음량, 웹 미디어 세션

- Flutter 집중 검사 21개에서 한글 자모·원음의 파형, 획별 최대 진폭 차이, 연속 입력,
  완료된 쪽 넘김 요청, 네 곡의 반복 순서, 낭독 음성 처리와 세션 복원을 확인했다.
  브라우저 오디오 정책은 기능별 모의 검사와 공개 웹의 재생 요청으로 구분해 기록한다.
- 3D 카페와 뜰은 첫 입장을 조용하게 유지한다. 작은 종, 컵받침, 연못과 황톳길의
  소리는 비교 후보로 정리했다. 실제 iPhone의 무음 스위치와 외부 음악 동시 재생,
  휴대폰 스피커의 청음은 실기기 확인 범위다.
- [GitHub Pages 실행 47249441874](https://github.com/namsoon00/writing-human/actions/runs/47249441874)에서
  Flutter 테스트 532개, 낭독 처리 검사 6개, Chrome 회귀 검사 189개, 웹 빌드와 게시가
  통과했다. SQLite 회귀 검사에는 책을 만들기 전의 첫 글과 4·13 버전 파일의 이전도 포함했다.
- 로컬 릴리스와 공개 390×844 Chrome의 별도 저장소에서 ‘ㄱ’을 입력하고 연달아 두 쪽을
  넘겼다. 실제 Web Audio 노드의 꺾는 획 이득은 0.22, 종이 넘김은 0.42였다.
  이전 넘김의 18ms 감쇠 종료 요청을 관찰했다. 브라우저 세션 API 모의 값은
  ambient로 바뀌고 마지막 소리 뒤 auto로 복원됐다.
- 카페 입장은 소리 없이 열렸다. 노트에서 음악을 켜고 곡의 끝으로 이동해 네 곡의
  순서와 다음 첫 곡, 0.13·0.142·0.30·0.33의 실재생 이득, 끄기 뒤의 세션 복원을
  확인했다. 공개 자산 목록에는 재생 음원 9개가 있었고 공개 앱 스크립트 SHA-256의
  접두사 `b87472b8bb1eee94`가 로더 값과 일치했다.

## 2026-12-04 · 나침반에서 고른 보행 경로

- Dart 포맷과 정적 분석을 통과했다. Flutter 집중 검사 11개에서 석재 길과
  황토길을 따라 신발 벤치에 도착하는 경로, 통로의 충돌, 시선 회전 중 보행을
  확인했다. 나침반으로 뜰에 들어가 명상한 뒤 한 번 골라 신발을 바꾸고 종을
  울릴 수 있다. 종까지 걷던 동작을 중단한 경우 도착 동작도 취소됐다.
- iOS·Android 실기기에서는 검증을 실행하지 않았다.
- Flutter 전체 검사 533개를 통과했다.
  [GitHub Pages 실행 47256156761](https://github.com/namsoon00/writing-human/actions/runs/47256156761)에서
  Chrome 회귀 검사, 웹 빌드, 게시가 성공했다. 공개 웹 앱과 로컬 릴리스의
  SHA-256 접두사 `ce7ece3c0749b676d`를 확인했다.
- 390×844 Chrome 터치 화면에서 나침반으로 창가를 출발해 카페 통로와 뜰의
  석재 길을 지나 명상 자리에 앉았다. 나침반에서 창가를 골라 같은 연결 통로를
  지나 다시 앉은 뒤 기존 글이 그대로 남아 있음을 확인했다. 실행 중 브라우저 및
  WebGL 오류가 없었다. 공개 웹 화면과 이동 좌표 64개는
  `output/cafe-guide-walk-20261204/`에 보관했다.

## 2026-12-05 · 카페 물건 가까이 보기와 행동 조작

- 좁은 화면에서 뜰의 필사 테이블을 찾아 가까이 보는 동작과, 대상을 가리지 않는
  3D 표시 영역, 재질 변경의 미리보기와 되돌리기를 검사한다.
- 저장 취소와 복구는 공간 배치만 다룬다. iOS·Android 실기기는 이번 검증에
  포함하지 않았다.
- Dart 포맷·분석과 카페 집중 검사 16개를 통과했다. 390×504 조작부 위 화면을
  기준으로 가구·조명·식물을 포함한 실내 124개, 뜰 168개의 물건에 가까이 보기
  시점을 계산할 수 있는지 점검했다. 큰 글씨와 키보드가 함께 켜졌을 때 버튼이
  화면 폭을 넘치던 경우를 수정하고 다시 검사했다.
- [GitHub Pages 실행 47444445093](https://github.com/namsoon00/writing-human/actions/runs/47444445093)에서
  Flutter 전체 검사, Chrome 회귀 검사, 웹 빌드와 게시가 통과했다. 공개 웹 앱과
  로컬 릴리스의 SHA-256 접두사는 `f1cf3b293efcc44d`로 일치했다.
- 공개 390×720 Chrome 터치 화면에서 뜰의 책상에 앉았을 때 장면 높이 720px,
  가까이 보기에서 장면 높이 504px을 확인했다. 이름 검색, 공간 보기로 복귀,
  모양·배치 전환, 재질 되돌리기, 저장·변경 취소를 확인했다. 기존 글이 보존됐고
  브라우저 실행과 WebGL 오류가 없었다. 화면과 검사 결과는
  `output/cafe-decoration-20261205/`에 보관했다.


## 2026-12-06 · 창가의 오늘의 한 권과 이어 읽기

- 창가의 책 선택, 추천 서가와 전문 읽기의 복귀, 출처 링크 복사, 구절 펼치기,
  닫은 책 이어 읽기를 검증 대상으로 삼았다. iOS·Android 실기기 검증은 포함하지 않았다.
- Dart 포맷·정적 분석을 통과했다. 키보드 높이가 바뀌는 쓰기 흐름을 최종 소스에서
  Chrome으로 따로 실행해 통과했다.
- [GitHub Pages 실행 47590550385](https://github.com/namsoon00/writing-human/actions/runs/47590550385)의
  Flutter 전체 검사, Chrome 회귀 검사, 웹 빌드와 게시가 성공했다. 공개 Flutter
  로더와 실제 스크립트의 SHA-256 접두사 `0afb1bd6433ef125`를 확인했다.
- 공개 390×760 Chrome 터치 화면에서 날짜를 고정해 오늘의 ‘마지막 잎새’를 펼쳤다.
  책 선택과 필사 버튼은 겹치지 않았고, 출처 링크 복사 후에도 같은 탭과 카페 시야가
  남았다. 2쪽을 읽고 책을 덮은 뒤 다시 입장해 같은 판본과 장의 글자 위치 313을
  열었다. ‘책상에 펼치기’로 구절을 가져와도 기존 글이 보존되고 새 기록이 생기지
  않았다. 브라우저·WebGL 오류는 없었고
  `output/cafe-daily-book-20261206/`에 화면과 검사 결과를 보관했다.
## 2026-12-06 · 카페 재입장 후 같은 쪽 이어 쓰기

- 서가 원문과 연결된 글을 쓴 뒤 저장된 카페 방문을 불러오면, 창가에 기존 글이
  보이면서도 ‘필사하기’가 새 초안을 열었다. 창가에 표시한 쪽과 원문 사본을
  함께 확인해 ‘이어서 쓰기’가 같은 쪽을 열도록 했다.
- Dart 포맷과 Flutter 정적 분석을 통과했다. 책에 담은 글과 낱장 모두에서
  저장된 본문과 커서가 돌아오고, 추가 입력이 기존 쪽에 저장되는 회귀 테스트를 통과했다.
- 카페 관련 로컬 테스트 25개와 웹 릴리스 빌드가 통과했다. 390×844 Chrome
  터치 화면에서 〈별 헤는 밤〉을 저장해 책장까지 나갔다 다시 들어왔다. 낱장은
  창가에서, 책에 담은 쪽은 원문 카드의 ‘이어서 쓰기’에서 같은 글을 열고 추가로
  입력해 저장했다. 다른 작품을 골랐을 때는 새 초안이 열렸다.
- [GitHub Pages 실행 47611022308](https://github.com/namsoon00/writing-human/actions/runs/47611022308)의
  전체 Flutter 검사와 Chrome 검사, 빌드와 게시가 통과했다. 공개 JavaScript는
  검증한 로컬 빌드와 SHA-256이 일치했다. 공개 웹을 새 Chrome 프로필로 다시 열어
  낱장과 책에 담은 쪽에서 각각 이어 쓰고 저장되는 것을 확인했다.

## 2026-12-07 · 카페 보행의 접지와 마지막 발걸음

기본 이동 속도 0.64m/s와 뜰 산책 속도 0.58m/s에서 한 보행 주기를 0.60m로
맞췄다. 일반 보행은 분당 128걸음, 뜰 산책은 116걸음이다. 창가 자리에서
추천 서가까지 같은 경로·카메라·시간으로 변경 전후 Flutter 렌더러의 258프레임을
각각 기록했다. 비교 영상은 접지가 보이도록 바닥만 남긴 검수 장면이다.
곡선 구간의 지지발, 양발이 닿았을 때의 정지, 중간 재출발, 뼈 길이와 무릎
굽힘을 테스트한다. iPhone·Android 설치 앱의 보행과 기기별 프레임 시간은 미검증이다.

Dart 포맷 304개 파일과 Flutter 정적 분석, Flutter 전체 테스트 549개를 통과했다.
Chrome에서도 보행·관절 테스트 17개를 통과했다. [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47700574097) 후 공개 웹의 390×844 Chrome에서 창가 자리, 추천 서가로 걷기, 도착 후 책 펼치기 버튼을 확인했다. 브라우저가 요청한 앱은 `56be7d5b5dc47215`이며 해당 동선의 JavaScript 실행 오류는 없었다.

## 2026-12-07 · 걷는 상체와 남녀 캐릭터의 실루엣

프로젝트에 기록된 SHA-256과 일치하는 ACCAD Male1 BVH에서 등·머리 기울기와
어깨·골반의 상대 회전을 다시 추출했다. 기존 걸음의 착지 세 주기에 맞춘 다섯
채널만 앱에 더했다. 보행과 정지에서 목의 연결, 가슴과 밑단 회전의 차이,
머리 기울기의 크기와 연속성을 검사했다. Chrome에서 관절·외형 테스트 25개 통과.
두 캐릭터를 같은 카메라와 보행 위상으로 각각 정면·측면·뒤에서 28프레임씩
렌더링했다. 영상은 바닥과 인물만 남긴 Flutter 검수 장면이다. 카디건 밑단,
뒷목에서 이어지는 옷깃, 이마 옆 머리카락 안쪽을 확인했다. iPhone·Android
설치 앱에서의 모양과 프레임 시간은 미검증이다.

Dart 포맷과 정적 분석, Flutter 전체 테스트 550개를 통과했다.
공개 웹 [Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47705916404) 후 390×844 Chrome에서 캐릭터 선택 화면의 두 모델, 여성 캐릭터로 바꾸기, 창가에서 걸어 추천 서가 도착을 확인했다. 앱 스크립트 `bdcf16c7fafe374a`의 SHA-256을 대조했고 이 동선에서 JavaScript 실행 오류는 없었다.

## 2026-12-07 · 창가 원문의 작품명과 작가

Dart 포맷과 Flutter 정적 분석, 카페·원문·전체 화면 이동 테스트 82개를
통과했다. 로컬 웹의 390×844 Chrome에서 서가의 〈서시〉에 있는 ‘판본과 출처’를
펼쳐 위키문헌 판본을 확인했다. 책상에 펼친 뒤 원문을 열면 상단에 제목과
윤동주가 표시되고 본문에 출처 링크가 없다. ‘필사하기’로 같은 시의 필사 책상이
열렸다. 이 동선에서 JavaScript 실행 오류는 없었다. 카페 필사 중 원문을
열 때도 글의 상황과 작품명·작가가 보이고 출처가 숨겨지는지 검사했다.
이 검사를 포함한 원문 상황 테스트 8개와 Flutter 전체 테스트 563개가
통과했다. iOS·Android 설치 앱은 검증하지 않았다.

[Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47750222267)
후 공개 웹의 390×844 Chrome에서도 〈서시〉의 제목·작가와 서가의
‘판본과 출처’를 확인했다. 공개 앱 스크립트 `5204246a51c2483b`의 SHA-256이
로컬 빌드와 일치했고 이 동선에서 JavaScript 실행 오류는 없었다.

## 2026-12-08 · 카페 서가 검색과 빈 종이

Dart 포맷과 Flutter 정적 분석을 통과했다. 카페 동선 테스트에서 작품명과
작가를 두 순서로 검색해 〈서시〉를 찾고, 서로 다른 작품과 작가의 조합은
제외되는지 확인했다. 세계문학도 작품명과 작가를 함께 넣어 열었다.
새 필사 쪽에서 안내 원문을 누르면 읽는 화면이 열렸다. 원문 아래의 빈 곳을
누르면 첫 줄에 커서가 놓이고, 첫 글자를 입력한 뒤에만 필사 기록이 저장됐다.
관련 Flutter 테스트 28개가 통과했다.

[Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/47959509232)의
전체 Flutter·Chrome 테스트가 통과했다. 공개 웹의 390×844 Chrome에서
‘윤동주 서시’와 ‘서시 윤동주’로 각각 〈서시〉를 찾고, 안내 원문 아래 빈 곳을 눌러
첫 줄을 저장한 뒤 책장으로 나갔다 다시 들어가 같은 쪽에 둘째 줄을 썼다.
스크립트 `0f800e9570051737`의 SHA-256은 로컬 웹 빌드와 일치했고
이 흐름에서 JavaScript 실행 오류는 없었다. iOS·Android 설치 앱은 미검증이다.

## 2026-12-09 · 카페 원문 표기와 글의 상황

Dart 포맷과 Flutter 정적 분석을 통과했다. 읽기 화면을 다시 만들 때 같은
판본의 한글 독음 또는 원래 표기를 복원하고, 저장에 실패하면 기존 표기를
유지한 채 재시도할 수 있는지 검사했다. 일반 노트와 카페 노트에서 상황 설명에
‘글의 상황’ 제목이 표시되고, 카페 노트에서는 안내 원문 아래에 여백이 있는지
확인했다. 키보드가 열린 동안에는 상황 설명을 접는 동작도 확인했다.
관련 Flutter 테스트 34개가 통과했다.

[Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48207777264)의
전체 Flutter·Chrome 테스트가 통과했다. 공개 웹의 390×844 Chrome에서
〈별 헤는 밤〉을 서가에서 한글 독음으로 바꿔 창가와 노트에서 읽었다.
노트에서 원래 표기를 다시 고른 뒤 열었을 때도 선택이 유지됐다.
브라우저를 새로고침한 뒤 서가에서 마지막 표기를 복원했고, 읽기 전후에
기록 ID와 필사 본문이 같았다. 스크립트 `283f5f6a525b5f6e`의 SHA-256은
로컬 빌드와 일치했고 이 동선에서 JavaScript 실행 오류는 없었다.
iOS·Android 설치 앱은 미검증이다.

## 2026-12-11 · 카페 원문의 읽던 위치와 전문 진입

창가와 노트에서 같은 원문을 열어 읽던 줄을 복원하는 테스트를 추가했다.
소설 전문은 저장한 책갈피가 우선이며, 첫 진입은 선택한 대목의 장에서
시작하는지 확인했다. 〈피노키오의 모험〉의 3장과 35장, 〈80일간의 세계 일주〉,
〈알프스 소녀 하이디〉는 번들 판본을 직접 읽어 대응하는 장을 확인했다.
카페 소설 대목의 ‘판본과 출처’를 펼치면 기존 출처와 링크 복사가 보인다.
Dart 포맷, 정적 분석, 관련 Flutter 테스트 106개가 통과했다.

[Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/48692948280)의
전체 Flutter·Chrome 테스트가 통과했다. 공개 웹의 390×844 Chrome에서
〈별 헤는 밤〉의 보던 줄을 창가와 노트에서 복원했고, 읽고 돌아온 뒤 같은
필사 쪽과 글이 남았다. 〈피노키오의 모험〉의 ‘나무 인형의 첫걸음’에서
3장을 처음 열고, 2쪽으로 넘겼다가 전문을 다시 열었을 때 같은 2쪽을 확인했다.
소설 대목의 접힌 출처와 펼친 주소 및 복사 버튼도 확인했다. 공개 스크립트
`491607bf290d7f6e`의 SHA-256은 로컬 빌드와 일치했고 이 동선에서
JavaScript 실행 오류는 없었다. iOS·Android 설치 앱은 미검증이다.

## 2026-12-20 · 한국 시 전문 확충

[한국 시 67편 전문 확충과 판본 확인](verification/2026-12-20-korean-poems.md)
문서에 수록 범위, 출처, 미확인 작품과 검증 결과를 기록한다.

## 2026-12-20 · 한국 시 67편 작품 삽화

[한국 시 삽화 검수](verification/2026-12-20-korean-poem-illustrations.md)에
작품별 생성, 판본 연결, 앱 내 확인 범위를 기록한다.

## 2026-12-21 · 일일 실사용 검수

별도 iPhone 17 Pro 시뮬레이터(iOS 26.2, 402×874pt)에 최신 main `bd8307ef`를 빌드했다. 개발 드라이버와 XCTest 실제 화면·iOS 두벌식 키 조작으로 글쓰기, 원문, 책장, 책 꾸미기의 기본 경로를 확인했다. 큰 글씨에서 내장 시 〈봄비〉를 검색·미리 읽고 뒤로 돌아온 뒤 필사했다. 저장한 원문을 열고 스크롤한 뒤 같은 쪽·본문·커서가 재실행 후에도 같았다. 기본 글씨와 큰 글씨를 비교해 시 원문의 어절 중간 자동 줄바꿈을 가독성 개선 항목으로 기록했다. 전날 좁은 공개 웹의 ‘작품 둘러보기’ 줄바꿈 수정도 확인했다. 앱 코드와 배포 변경 없이 검수 전용 앱·자료를 정리하고 시뮬레이터 Shutdown을 확인했다. [상세 보고서](../output/user-review-20261221/README.md) · [글씨 크기 비교](../output/user-review-20261221/poem-text-size-comparison.jpg)

## 2026-12-23 · 1안 펜 드로잉 삽화 적용

- 승인한 1안의 가는 갈색 펜선과 옅은 채색을 내장 문학 삽화·카페 장식 이미지 238개 파일에 적용했다. 작품별 연결 경로와 원래 이미지 표시 크기를 유지했다. 큰 카페 벽화 3점과 뜰 식물 그림 2점은 별도 고해상도로 제작하고, 차 산지 12장면의 아틀라스도 같은 스타일로 교체했다. 작품 원본 삽화 및 목재·종이·필기구 등 실제 소재 데이터는 각 용도에 맞게 보존했다.
- 교체한 WebP 238개의 실제 디코딩, 원래 크기, SHA-256 체크섬 및 고유 경로를 확인했다. 기존 장면과 새 삽화의 대응, 투명 바탕과 종이 위 표시를 접촉 시트로 검수했다. 불투명 바탕이 남은 셀은 바탕색을 제거해 다시 확인했다.
- `flutter analyze --no-pub` 성공. 작품 삽화·원문 장면·작품 목록·시 확장·노트 문맥 관련 테스트 65개 통과. 로컬 전체 Flutter 테스트 870개 통과, 기존 조건부 테스트 7개 건너뜀. 최종 소스 `e6ae458c202f8b35aeba0e342b72a4d2970f9c75`의 [GitHub Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/51212690796)는 빌드와 6개 Chrome 검사, 배포까지 성공했다. 공개 앱의 교체 이미지 URL 238개를 직접 다운로드해 응답 200과 로컬 SHA-256 일치를 확인했다.
- [사용자가 선택한 1안](evidence/approved-pen-drawing-20261223.webp)을 디자인 시스템과 영상 제작 기준에 기록했다. 기존 공개 쇼츠는 그대로 두고 다음 작품부터 적용한다.

## 2026-12-23 · 논어 5편 펜 드로잉 쇼츠 등록

- 채널에서 논어 1~4편의 공개 상태와 5편의 미등록을 대조했다. 5편 〈평생 지킬 한마디〉에 승인된 1안의 섬세한 갈색 펜선을 적용했다. 쓰는 인간체 0.010, 1080×1920·24fps 1180프레임, 49.2초와 필기 280회 접촉을 검수했다. 기존 완성 음향을 다시 인코딩하지 않고 영상에 담아 AAC 스트림 SHA-256 일치, 실제 전체 영상 디코딩과 썸네일을 확인했다.
- 채널 `쓰는인간`에 기존 등록 도구로 [논어 5편](https://studio.youtube.com/video/lK4Rkw5tG84/edit)을 비공개 업로드했다. 제목·설명·태그·비공개 상태 및 영상 처리 완료, 제목 썸네일 등록을 확인했다. 합성 콘텐츠 표시 플래그를 업로드 입력에 포함했으며 조회 응답에는 해당 필드가 반환되지 않았다. 기존 공개 1~4편은 편집하지 않았다. [등록 검수](../output/youtube-analects-05-pen-20261223/youtube-upload-verification.json)
- 기존 비공개 Drive 5편 파일을 새 삽화가 포함된 영상으로 갱신하고 같은 ID, 크기, 체크섬과 공유 상태를 확인했다. [완성본](https://drive.google.com/file/d/1QKLOfluYH24-V9NZXc6YqT1tRgSq-2vW/view) · [영상 검수](../output/youtube-analects-05-pen-20261223/verification.json)

## 2026-12-23 · 태블릿 손글씨와 인식한 글 함께 보존

- 세로 768×1024·가로 1024×768 위젯 테스트에서 스타일러스 획을 모으고, 손가락 터치는 획으로 남기지 않으며, 한국어 인식 채널의 모의 결과를 기존 커서에 삽입했다. 저장한 획과 당시 확인한 텍스트를 다시 펼쳤다. 실제 SQLite 저장·재개봉과 백업 파일 인코딩·복원으로 원본 획의 보존을 확인했다.
- 기본 글자 크기 23, 명시적으로 선택한 20, 휴대폰에서 손글씨 입력 버튼이 숨겨지는 동작을 확인했다. SQLite 21의 고정 스키마 자료를 생성했다. 기존 전체 테스트에서 과거 스키마를 흉내 내는 두 테스트의 새 열 제거와 V4 마이그레이션의 현행 버전 기대값을 고쳤다. 최종 `dart format`, `flutter analyze --no-pub`와 손글씨·저장 호환성·글자 도구·목차·읽기 상세 관련 66개 테스트가 통과했다.
- iOS 디바이스용 Debug 빌드(`--no-codesign`)에서 ML Kit 디지털 잉크 플러그인의 네이티브 연결과 앱 컴파일을 확인했다. 실제 태블릿 펜과 한국어 인식률은 실기기에서 확인해야 한다. 웹 미리보기에서는 획 그리기와 직접 텍스트 확인을 제공하며, 네이티브 인식 모델은 설치형 앱에 적용한다.
