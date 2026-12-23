# 첨부 이미지 기반 UI 소재

## 펜 드로잉 문학 삽화 · 2026-12-23

사용자가 선택한 가는 갈색 펜선, 절제된 수채 채색, 넉넉한 여백을 중심으로 기존 내장 삽화·장식 이미지 238점을 다시 제작했다. 작품 목록·구절·대표 서가·챕터·카페 편집 문장·차 산지 그림·책등 장식의 기존 파일 이름과 작품별 장면 연결을 유지했다. 투명 WebP로 변환해 기존 표시 크기의 종이 위에 올린다. 작품의 원본 삽화 스캔과 실제 종이·가구·필기구 재질 자료는 기존 목적에 맞게 사용한다.


## 세계문학 10편의 삽화 · 2026-11-30

새 대목과 감상 글마다 내장 imagegen으로 수채 삽화를 만들었다. 각 그림은
투명 배경의 폭 448px WebP로 묶었다. [삽화 10장](../output/world-shelf-20261130/illustrations.jpg) ·
[프롬프트와 번들 경로](../output/world-shelf-20261130/illustration-prompts.json)

## 대표 서가 31편의 삽화 · 2026-11-30

기존 삽화 20장을 사용하고, 〈알 수 없어요〉의 오동잎, 〈동백꽃〉의 봄 감자,
〈운수 좋은 날〉의 설렁탕 등 11장에 내장 imagegen으로 전용 그림을 더했다.
투명 원본을 폭 448px WebP로 변환하고, 판본과 선택한 본문을 대조해 카드와
원문 읽기에 같은 그림을 붙였다. [대표작 삽화 31장](../output/representative-shelf-20261130/illustrations.jpg) ·
[최종 프롬프트와 번들 경로](../output/representative-shelf-20261130/illustration-prompts.json)

## 카페 문장·고전 시·번역 소설 발췌 삽화 · 2026-11-30

‘오늘의 문장’ 23장, 카페 기분별 문장 6장, 고전 시 15편, 번역 소설 발췌문
20개의 수채 삽화를 내장 imagegen으로 만들었다. ‘오늘의 문장’의 나머지 한 편과
‘하루 한 줄 필사’ 다섯 편은 먼저 만든 전용 그림을 사용한다. 새 그림 64장의
최종 프롬프트, 생성 원본 이름, 번들 경로는 [삽화 제작 목록](../output/catalog-illustrations-20261130/illustration-prompts.json)에 있다.
높이가 작은 원문 카드에서도 소재가 선명하도록 투명 원본을 폭 448px WebP로
변환했다. 그림은 앱 안의 읽기와 등록 화면에서만 사용한다.

원문 제목이 아닌 실제 문장이나 발췌문의 장면을 골랐다. 예를 들어 〈자화상〉은
논가 우물의 반사, 〈초혼〉은 서산에 걸린 붉은 해, 〈푸른 카벙클〉은
의자에 걸린 낡은 모자를 그렸다. 나머지 내장 원문의 삽화는 별도 제작 대상이다.

## 원문별 수채화 삽화

내장 imagegen으로 구절별 투명 PNG를 한 장씩 만든 뒤 알파가 있는 448px WebP로
줄였다. 파일은 `assets/images/passage-*.webp`에 둔다. 필사 카페와 일반 원문
읽기에서 같은 본문에 같은 파일을 쓴다.

공통 프롬프트는 투명 바탕에 수채화 삽화 한 장, 부드러운 붓자국, 작은 크기에서도
읽히는 중앙 구도, 글자·테두리·워터마크 없이 그리는 것이다. 각 파일의 소재는 아래와 같다.

| 파일 | 프롬프트의 장면 |
| --- | --- |
| `passage-counting-stars.webp` | 어두운 남색 가을 하늘의 수많은 별과 아래쪽의 마른 풀이 있는 낮은 언덕 |
| `passage-green-grapes.webp` | 은쟁반에 놓인 청포도와 접은 흰 모시 수건에 닿는 따뜻한 빛 |
| `passage-return-to-heaven.webp` | 풀잎에 매달린 이슬 한 방울을 비추는 새벽빛 |
| `passage-buckwheat-moon.webp` | 둥근 달 아래 소금처럼 하얗게 보이는 메밀꽃 언덕 |
| `passage-white-rabbit.webp` | 조끼를 입고 황동 회중시계를 든 채 풀밭을 서두르는 흰 토끼 |
| `passage-unwritten-lines.webp` | 창틀 그림자가 닿은 빈 줄 노트와 내려놓은 펜 |

## 장식을 분리한 린넨 표지 · 2026-11-13

녹색, 아이보리, 푸른 린넨 세 원본에서 금박 식물 문양을 지웠다. 이미지 생성 도구에
각 원본을 전달했고, 투명 WebP로 변환해 번들에 넣었다. Flutter에서 압화, 천 책갈피,
글자를 그린다.

> Precisely edit the supplied transparent front-facing linen book cover for a production app. Remove only the little metallic gold botanical branch on the lower half of the front panel, seamlessly filling its location with matching neighboring woven linen. Keep the exact original cover color, grain, light, thin rectangular inset border, outline, aspect ratio, rounded corners, scuffs, spine on left, camera angle, dimensions and clear transparent perimeter, with the cover occupying the same bounds. No text, embellishment, plant, symbol or extra element. Return just the same single isolated cover, now blank, on transparent background.

## 현재 화면 · 종이 한 면 / 2026-11-10

최근 종이 시안을 실제 Flutter 작성 화면에 반영했다. 상단·본문·하단은 같은
PaperBackdrop을 공유한다. 기본 종이는 #F7F2E8, 브랜드 잉크는 #70472F,
본문은 #302C27이다. 면지 강도 24%, 작은 번짐 잉크 표식, 얕은 왼쪽 음영을
사용한다. 금박 식물 표식과 찢어진 입력 카드의 처리는 이전 디자인 이력이다.
저장 상태 색은 기본 종이색에 대해 계산한 명암비 약 4.71:1의 #776A5B다.

`assets/images/ink-mark.png`는 내장 imagegen 편집으로 만든 128×128 RGBA
소재다. 종이 시안의 작은 잉크 자국을 참조해 투명 배경으로 재현했다. 원본은
Codex generated_images의 `exec-f867c256-feff-4053-93dc-cac35c2fee98.png`에
보존하고 sips로 화면용 크기만 최적화했다. 알파 범위 0–255를 확인했다.
텍스트·조작부를 이미지로 굳히지 않으며 기본 본문은 쓰는 인간체이며 선택한 본문 글꼴을 적용한다.

새 화면은 `flutter test tool/capture_preview_test.dart --no-pub`로 재현한다.
`artifacts/paper-v1-{blank,writing,pen-stroke,keyboard,resting,tools,collection,desktop}.png`
8개는 현재 제품 위젯을 합성 예시 데이터로 Flutter 테스트 런타임에서 렌더한
결과다. 실제 브라우저·실기기 캡처나 영구 저장 검증은 아니다. keyboard는
키보드 높이만 모사한 화면이며 OS 키보드 이미지가 아니다.
별도의 `test/data/editor_disk_test.dart`가 실제 호스트 SQLite 파일과
작성 화면을 연결한 저장·재열기 검증을 담당한다.

### 번짐 잉크 표식의 최종 프롬프트 · 내장 imagegen

Use case: background-extraction / precise-object-edit. Supporting reference: the supplied ivory paper page. Extract and faithfully recreate ONLY the tiny organic burnt-umber ink stain at the top center of that page as an isolated high-resolution production brand mark. Keep the naturally irregular almost-round ink blot with softly feathered capillary bleeding edges, dark translucent center and subtle warmer thin ink toward the perimeter. Deep warm ink brown #70472F. This is a flat ink stain soaked into paper, not a falling droplet silhouette, not wax, not a burn mark, not embossing, no hard circular rim, no highlights, no cast shadow. No leaf, no lettering, no UI, no paper rectangle. Genuine transparent alpha background including irregular soft translucent perimeter. One centered compact stain, occupying about 70 percent of a square canvas, ample clear margin. The mark must remain legible and natural at 16 pixels wide in a minimalist premium writing app.

## 이전 룩앤필 · 기획 이미지 재정렬

단순화한 작성 UX를 유지하면서 최초 이미지의 따뜻한 종이빛·브라운 잉크·포도빛 버튼·금박 식물 표식을 다시 맞췄다. 작성지의 cotton-paper.jpg 강도는 48%, 주변 바탕은 18%다. 종이 끝은 가늘고 불규칙하게 표시한다. 린넨 표지는 보관함에서 그대로 사용하며, 사진 배경과 휴대폰 프레임은 추가하지 않았다. 새 소재를 생성하거나 사용자 이미지를 수정하지 않고 기존 소재의 Flutter 표시만 조정했다.

이번 버전 렌더는 artifacts/brand-{blank,writing,pen-stroke,keyboard,resting,tools,collection,desktop}.png다. Flutter 테스트 런타임/예시 데이터로, 실제 브라우저 캡처와 구분한다. 아래 회백색/16% 소재 사용 기록은 직전 버전의 이력이다.

## 이전 화면 · 2026-11-10

작성 우선 UX로 개편하며 면지 이미지는 16% 강도로만 사용한다. 찢어진 끝과 큰 정지 펜 장식은 작성 화면에서 제거했고 입력 중 추적 펜은 120×80 논리 픽셀이다. 사진 배경과 휴대폰 모형은 현재 레이아웃에 사용하지 않는다. sunlit-desk.jpg는 이전 브랜드 소재로 저장소에 보관하며 로딩하지 않는다. 표지 이미지는 보관함의 작은 책 표시에서만 쓴다. 새 이미지를 생성하지 않고 기존 소재의 표시 방식을 Flutter 코드에서 조정했다.

새 화면 확인 결과는 artifacts/calm-{blank,writing,pen-stroke,keyboard,resting,tools,collection,desktop}.png다. 실제 번들 폰트/소재로 테스트 런타임에서 렌더했으며 브라우저·실기기 캡처와 구별한다. 아래 소재 생성 기록과 과거 사용 위치는 이 개편 전의 이력이다.

2026-11-09. 내장 ImageGen 도구로 생성했다. 첨부한 브랜드 이미지가 시각 참조이며, 화면 전체를 이미지로 대체하지 않았다. 텍스트·버튼·입력은 실제 Flutter 위젯이다.

- assets/images/linen-cover.webp: 녹색 천 표지. 앱에서 책 이름을 별도 렌더링한다.
- assets/images/fountain-pen.png: 검정·금색 만년필 투명 이미지. 쉬는 화면의 장식과 입력 중 커서를 따르는 펜에 함께 사용한다. 입력 중에는 펜촉을 커서에 맞추고 몸체를 아래 오른쪽으로 돌린다. 포인터·접근성 트리에서 제외하며 펼친 선택 영역에서는 추적 펜을 숨긴다.
- 프로젝트 복사본은 화면용 크기로 축소했다. 생성 원본은 Codex generated_images에 유지했다.
- 초기에는 종이의 미세한 결, 종이 끝, 아이보리·블루 표지를 Flutter CustomPainter로 표현했다. 아래 재료 보강에서 종이와 표지에 실제 래스터 소재를 추가했다.
- 본문과 UI에 실제 나눔명조 Regular/Bold, 선택 글꼴에 나눔고딕을 번들했다. assets/fonts/의 각 SIL OFL 문서를 함께 보관한다.

## 2026-11-09 · 종이 재료와 빛 보강

내장 image_gen 도구의 새 소재 4개를 사용했다. 원본은 Codex generated_images에 남기고, 프로젝트 안에 화면용 파일을 복사했다. 이미지 전체를 앱 화면으로 사용하지 않는다. 책장·입력·도구는 실제 Flutter 위젯이다.

- assets/images/cotton-paper.jpg: 1024px 정방형 면지. 종이·바탕·원문 메모에 사용한다. 종이색은 별도 값이며 재료 이미지와 혼합한다.
- assets/images/ivory-linen-cover.webp: 1024px 높이의 투명 아이보리 린넨 표지. 책 이름은 코드로 표시한다.
- assets/images/blue-linen-cover.webp: 1024px 높이의 투명 블루 린넨 표지. 기존 절차적 격자 패턴을 교체했다.
- assets/images/sunlit-desk.jpg: 1536×1024 햇빛과 잎 그림자 배경. 넓은 화면에서만 사용하고 모바일 입력 위에 얹지 않는다.
- 종이 소재는 IgnorePointer/ExcludeSemantics 및 RepaintBoundary로 편집과 분리한다. 타이핑에 따른 움직임은 추가하지 않았다.
- 작은 이미지와 배경의 전송량을 줄이기 위해 sips로 크기·JPEG 형식을 최적화했다. 기존 녹색 표지와 만년필 원본은 유지했다.
- tool/capture_preview_test.dart는 실제 위젯을 예시 데이터로 렌더하는 재실행 가능한 화면 확인 도구다. 브라우저·실기기 캡처와 구별한다.

### 면지

Use case: photorealistic-natural. Asset type: seamless paper material for a functional Korean reading/writing app, not a UI mockup. Make a full bleed square 1024x1024 macro photograph/scan of warm natural ivory handmade cotton rag stationery paper. Dense fine interlocking cotton fibers, tiny irregular pulp flecks, gently uneven soft pressed surface and very subtle cloudy warm variations. Exquisite tactile fine art paper like the cream paper in the supplied brand reference, refined and clean, no heavy dirt. Even diffuse lighting, no directional shadows, no edges or folds, no objects, no text, no vignette, no ruled lines. Close enough that the fibers remain discernible when displayed at 390px. Low contrast appropriate behind dark Korean prose. The material fills every pixel, seamless tileable edges. Warm ivory #F7F2E8 overall. Do not make a collage or any app screen.

### 햇빛 배경

Use case: photorealistic-natural. Asset type: wide atmospheric backdrop behind a live writing app UI. A quiet sunlit writing room evoked entirely by a warm creamy plaster wall meeting a pale oak desk near the very bottom. Photorealistic editorial stationery photography, warm afternoon sunlight from left, soft beautiful shadows of olive leaves across upper left and upper right corners, gentle architectural window shadow diagonally from top left. Center 75 percent is luminous warm ivory negative space so live UI will be readable. A small softly defocused stack of worn dark moss green and tan linen books at the extreme lower left edge, partially cropped; a little amber ink bottle near them. Restrained vintage Korean bookstore atmosphere, tender natural fibers and light. No people, no phone, no computer, no stationery in center, no writing, no text, no logos. Landscape 3:2 composition. Similar light and warm cream palette to the header photograph in the reference brand board, not the full collage. The desk is only bottom 18 percent of image.

### 아이보리 린넨 표지

Use case: product-mockup. Asset type: transparent book cover for a functional app; one isolated book. A straight-on flat front view of a closed slender ivory linen hardback notebook, accurately rectangular portrait 0.72 width/height, with a narrow subtly raised spine on left and tactile natural undyed cream woven cloth, tiny weave and occasional darker fibers. Delicate blind embossed single frame inset along edges, very fine subtle gold botanical olive sprig below center at 65 percent height. Upper 45 percent completely blank for separately rendered Korean title. Warm soft studio light from upper left and natural small contact shadow lower right. Edges slightly worn but premium, restrained quiet Japanese/Korean stationery craft. Front cover only, no perspective tilt, no visible readable text, no letters, no logos, no strap, no pen, no hands, no extra books. Fill canvas with object with just 3 percent clear margins. Genuine transparent background, no white backdrop, no checkerboard.

### 블루 린넨 표지

Use case: product-mockup. Asset type: one transparent front book cover for a live app. A perfectly straight-on orthographic full front view of a slender slate blue (#5B6F8E) linen hardback book, accurately rectangular portrait 0.72 width/height. A narrow raised darker spine on left, premium tightly woven natural linen cloth with realistic visible small irregular fiber weave, subtle worn edges and slight cloth grain. Delicate thin debossed frame near edges and a small restrained antique gold foil botanical twig at lower center, 70 percent down. Upper 45 percent completely blank so app can overlay its own title. Soft warm natural studio light from upper left, tiny soft contact shadow lower right. No perspective tilt, no other objects, no lettering, no text, no logos, no watermark, no pen or straps, no decorative corner pieces. Canvas just 3 percent transparent margin. Genuine alpha transparent background, no white background, no checkerboard. Match refined quiet vintage Korean literary stationery.

## 초기 소재에 사용한 생성 프롬프트

### 표지

Use case: product-mockup. Asset type: front-cover material for the actual '쓰는 인간' Flutter typing app, NOT a UI screenshot. The supplied image is a visual reference only: recreate just the green cloth hardcover seen in the second phone screen. A single perfectly straight-on orthographic front cover, portrait 2:3 proportions, forest/olive green (#4e5a42) fine-woven linen texture, subtle wear, narrow dark spine fold at left, discreet fine gold inner rectangular border and delicate small gold-foil botanical twig at the lower center. Keep upper 40% BLANK so the app overlays its own book title. No letters, no words, no lettering, no watermark, no phone, no UI, no environment. Frame entire cover almost filling canvas with small even transparent margin; alpha background. Soft natural light from upper left. This is a tangible refined vintage literary clothbound book, restrained and realistic, matching the reference.

### 펜

Use case: product-mockup. Asset type: small decorative fountain pen cutout for a working typing app UI. Single elegant black lacquer fountain pen with polished antique-gold nib and gold rings, seen directly from above, uncapped, full pen visible. Long slim body runs diagonally from bottom-left nib tip to top-right rounded black barrel end at a 45-degree angle, echo the pen entering the third mobile screen in the reference. Realistic fine materials, soft warm studio highlights. Transparent alpha background, isolated pen only, no cap, no hand, no paper, no lettering, no watermark. Do not render an app, page, or phone.


## 1인칭 카페의 재질과 창밖 풍경 · 2026-11-22

내장 `image_gen`으로 두 비트맵을 생성하고 아래 경로에 원본을 복사했다. CLI나
별도 이미지 API는 사용하지 않았다. 목재는 실제 3D 면에 반복 매핑하는 색상 재질,
정원은 창문 뒤의 평면에 원근 투영하는 장식용 외부 풍경이다. 전체 카페 화면을
이미지 한 장으로 대체하지 않는다. 코덱에서 표시용 크기로 읽으며 원본 파일은 유지한다.

- `assets/images/cafe-oak-albedo.png`: 생성 원본
  `exec-7575882c-85dc-4101-9a6f-6d92039043ee.png`.
- `assets/images/cafe-garden-view.png`: 생성 원본
  `exec-65d6ac65-8446-4af1-8f6e-e76eac502705.png`.
- 벽의 ‘쓰는 인간 / 오늘도, 한 문장’ 표지판은 번들 쓰는 인간체와 Flutter
  TextPainter로 그린다. 가구·책·잔·펜·실내 식물은 Dart의 3D 기하다.
- `assets/audio/cafe-rain.wav`는 `python3 tool/generate_cafe_rain.py`로 만드는
  8초·22,050Hz·16비트·모노 합성 잡음 기반 빗소리다. 외부 녹음은 사용하지 않았다.

### 목재 · 최종 프롬프트 · 내장 imagegen

Use case: photorealistic-natural. Asset type: seamless PBR base-color texture for real-time 3D cafe wooden tables and oak floor, NOT a scene render. Generate a perfectly top-down orthographic square photograph of one continuous light warm smoked oak wood surface. Fine realistic straight wood grain running vertically, subtle natural long grain lines and understated knots, rich honey tan and warm medium brown, matte oiled natural wood. Completely flat even diffuse illumination, no highlights, no cast shadows, no perspective, no objects, no furniture, no text, no border. Seamless tileable edges in both directions. This is a raw albedo map that will be mapped onto actual 3D geometry.

### 창밖 정원 · 최종 프롬프트 · 내장 imagegen

Use case: photorealistic-natural. Asset type: exterior garden color texture seen beyond a real-time 3D cafe window. Wide landscape photograph of a quiet leafy courtyard on a softly rainy overcast day, eye level, weathered low stone garden wall, layered lush green broad-leaved shrubs and Japanese maple trees, pale mist and delicate raindrops. Natural photographic detail, muted sage and blue-green tones, soft diffuse daylight. No cafe interior, no furniture, no people, no window frames, no lettering, no watermark. Compose foliage and the courtyard at human eye level with pale sky in top quarter, suitable as an outdoor view through tall cafe windows.


## 승인한 아이보리 석재와 별도 원목 재질 · 2026-11-22

사용자는 아이보리 석재 A안을 선택했다. [선택 이미지](../design/cafe/20261122/material-study/selected-stone-concept.jpg)는
인테리어 목표이며 실행 화면이 아니다. 구현에는 내장 imagegen으로 생성한 albedo 세 장을
실제 기하에 매핑한다. 별도 CLI/API는 사용하지 않았다. 생성 PNG 원본은 generated_images에
보존하고 프로젝트용 JPEG(품질 90)로 인코딩해 전송 크기를 약 7.1MB에서 1.51MB로 줄였다.
색·구도 보정이나 크롭은 하지 않았다. 좌판의 반복 짜임은 코드로 그린다.

- `assets/images/cafe-limestone-albedo.jpg`: 미세 기공이 있는 무광 아이보리 석회석.
- `assets/images/cafe-oak-longgrain.jpg`: 오크 상판·선반의 긴 결.
- `assets/images/cafe-walnut-longgrain.jpg`: 의자·서가·창틀의 월넛 긴 결.

원본 이름·최종 프롬프트 전문·번들 파일 SHA-256은
[재질 생성 기록](../design/cafe/20261122/material-study/implementation-materials.json)에 있다.
카페 전체 이미지를 배경으로 사용하지 않으며 실제 재질·기하·조명 검수 범위는
[검증 기록](verification.md)을 따른다. 이전 `cafe-oak-albedo.png`는 과거 재질 이력이며
현재 CafeScene은 새 오크와 월넛을 구분해서 읽는다.


## 고요한 뜰의 실제 기하와 합성 소리 · 2026-11-22

정원·연못·금붕어·종·차와 벤치는 Dart 메시로 만든다. 기존 오크·월넛·석재 재질을
재사용하며 생성 이미지를 배경으로 사용하지 않는다. `tool/generate_cafe_calm.py`는
고정 시드로 원본 합성 소리를 만든다. 외부 녹음·음원은 사용하지 않았다.
`assets/audio/cafe-bell.wav`(5초), `cafe-tea.wav`(2.2초), `cafe-water.wav`(8초)는
22,050Hz·16bit·mono WAV다. 종과 차는 직접 누를 때, 물소리는 직접 켤 때만 재생한다.

## 작품 둘러보기 삽화

기본 ImageGen 도구에서 만든 투명 그림을 288px 이내 WebP로 줄여 번들에 넣었다.
〈별 헤는 밤〉은 남빛 하늘에 별과 가을 언덕을, 〈봄봄〉은 봄 밭과 초가를 그렸다.

- [별 헤는 밤](../assets/images/source-starry-night.webp)
- [봄봄](../assets/images/source-spring-farm.webp)

도구에 입력한 프롬프트

> An original miniature watercolor vignette for Yun Dong-ju’s Korean poem 별 헤는 밤. A small crescent of dusty indigo night sky with tiny uneven gold and ivory stars and the vague silhouette of an autumn hill below. Three or four stars must remain visible at tiny 44px UI display. Translucent rough-edged watercolor wash softens out into real transparent alpha from all four edges. Quiet Korean literary pocket anthology printed illustration, a restrained pigment palette matching an ivory paper screen. No solid rectangle or painted label, no neon, no typography, no words, no frame, no photographed paper. Single isolated vignette centered with a little transparent margin, nearly square silhouette.

> An original miniature watercolor vignette for Kim Yu-jeong's Korean rural novella 봄봄. Small 1930s Korean spring farm scene in muted watercolor: sloping ridges of freshly worked earth, one tiny straw-roof farmhouse among pale apricot blossoms, hazy low green hills. No people, no modern objects. Earthy cream, faded olive and ochre, decorative pocket-book marginal illustration that reads even at 44px. Rough natural brush edges taper to actual transparent alpha around a compact nearly square silhouette. Single isolated vignette centered, with transparent space around it, no background field, no text, no frame, no photographed paper.

### 세계문학 대표 장면 · 2026-12-01

아래 여덟 장은 내장 ImageGen에서 각 작품의 대표 대목을 바탕으로 만들었다.
번들에는 투명 여백을 살린 448×299 WebP를 넣었다.

| 그림 | 프롬프트의 장면 |
| --- | --- |
| [동방박사의 선물](../assets/images/world-shelf-gift-of-the-magi.webp) | 작은 선물 상자 위 보석 장식 머리빗과 백금 시곗줄 |
| [키다리 아저씨](../assets/images/world-shelf-daddy-long-legs.webp) | 가을 단풍이 보이는 대학의 창가에 놓인 편지와 펜 |
| [알프스 소녀 하이디](../assets/images/world-shelf-heidi.webp) | 저녁빛에 물든 알프스와 초원 위 작은 나무 오두막 |
| [눈의 여왕](../assets/images/world-shelf-snow-queen.webp) | 얼음 조각이 흩어진 궁전에서 다시 만난 두 아이 |
| [은하철도의 밤](../assets/images/world-shelf-night-on-the-galactic-railroad.webp) | 남빛 별밭을 달리는 작은 열차와 노란 객실 불빛 |
| [고향](../assets/images/world-shelf-hometown-lu-xun.webp) | 보름달이 뜬 바닷가 수박밭과 쇠스랑을 든 아이 |
| [피노키오의 모험](../assets/images/world-shelf-pinocchio.webp) | 작은 나무 인형과 제페토가 있는 옛 목공방 |
| [마지막 수업](../assets/images/world-shelf-the-last-lesson.webp) | 알자스 마을 교실의 나무 책상과 칠판 앞 선생님 |

공통 프롬프트는 옛 책에 실릴 작은 수채화, 옅은 흑연선과 낮은 채도의 황토색·갈색·
청록색, 액자와 글씨가 없는 투명 배경, 가장자리가 부드럽게 번지는 작은 장면을 요청했다.
