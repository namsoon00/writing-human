# 2026-12-20 · 노트 달력 실제 화면

- 390×844 별도 Chrome 프로필에서 합성 노트 본문을 보존하며 날짜 2개 발견, 확인·담기, 달력의 날짜점, 기존 노트 복귀 및 책장 진입을 실행했다. 브라우저 localStorage에서 일정 2개와 원문 문자열을 확인했다. [실행 화면과 검수 기록](../../output/note-calendar-20261220/README.md)
- 개인 사진 노트 가져오기 변경과 병합한 뒤, 인식하여 저장한 본문이 있는 사진 노트도 같은 일정 후보를 반환했다. 텍스트가 없는 사진 기록은 달력에서 작성일의 기록으로 나타나고 해당 쪽을 열 수 있다. 신규 사진 기록 검사를 포함한 달력 검사 4개 통과. 실제 이미지 OCR 정확도와 설치형 기기는 미검증이다.
- 인쇄된 글자 줄바꿈 변경 뒤 큰 글씨 탐색 검사(320·390 Chrome)와 긴 표지 제목·압화의 위치 검사가 통과했다. 두 조작의 테스트 수정은 main에 별도로 반영됐다.
- [공개 Pages 배포](https://github.com/namsoon00/writing-human/actions/runs/50611159925) 커밋 `a4632809`에서 Flutter 전체 754개 통과·1개 건너뜀, 별도 6개와 Chrome 6개 배치 및 웹 빌드·Pages 배포가 성공했다. 공개 390×844 Chrome 별도 프로필로 일정 2개 발견·담기, 원래 글 복귀, 책장 진입, 사진 기록의 날짜 표시와 페이지 문자열 보존을 직접 확인했다. [공개 달력 화면](../../output/note-calendar-20261220/public/03-calendar.png) · [책장 진입](../../output/note-calendar-20261220/public/04-shelf-calendar.png) · [사진 기록](../../output/note-calendar-20261220/public/05-shelf-calendar-opened.png)
