part of 'work_illustrations.dart';

// Artwork is keyed by the stable work ID, since several local editions have
// revision ID zero. Each illustration belongs to one complete poem.
const _bundledPoemArt = <int, String>{
  -1: 'assets/images/catalog-poem-local-1.webp', // 김영랑 · 돌담에 속삭이는 햇발
  -2: 'assets/images/catalog-poem-local-2.webp', // 김명순 · 유언
  -3: 'assets/images/catalog-poem-local-3.webp', // 나혜석 · 인형의 가
  -4: 'assets/images/catalog-poem-local-4.webp', // 정지용 · 향수
  1970: 'assets/images/catalog-poem-1970.webp', // 김소월 · 가는 길
  34425: 'assets/images/catalog-poem-34425.webp', // 김영랑 · 끝없는 강물이 흐르네
  2925: 'assets/images/catalog-poem-2925.webp', // 김영랑 · 내 마음을 아실 이
  2927: 'assets/images/catalog-poem-2927.webp', // 김영랑 · 오-매 단풍 들것네
  37840: 'assets/images/catalog-poem-37840.webp', // 김영랑 · 청명
  37828: 'assets/images/catalog-poem-37828.webp', // 김영랑 · 황홀한 달빛
  2929: 'assets/images/catalog-poem-2929.webp', // 김영랑 · 독을 차고
  2926: 'assets/images/catalog-poem-2926.webp', // 김영랑 · 오월
  -107: 'assets/images/catalog-poem-local-107.webp', // 김영랑 · 거문고
  2402: 'assets/images/catalog-poem-2402.webp', // 정지용 · 유리창 1
  2096: 'assets/images/catalog-poem-2096.webp', // 정지용 · 호수 1
  2062: 'assets/images/catalog-poem-2062.webp', // 정지용 · 고향
  2086: 'assets/images/catalog-poem-2086.webp', // 정지용 · 카페 프란스
  2437: 'assets/images/catalog-poem-2437.webp', // 정지용 · 춘설
  2427: 'assets/images/catalog-poem-2427.webp', // 정지용 · 인동차
  2419: 'assets/images/catalog-poem-2419.webp', // 정지용 · 장수산 1
  2421: 'assets/images/catalog-poem-2421.webp', // 정지용 · 백록담
  2812: 'assets/images/catalog-poem-2812.webp', // 윤동주 · 병원
  19223: 'assets/images/catalog-poem-19223.webp', // 윤동주 · 눈감고 간다
  45962: 'assets/images/catalog-poem-45962.webp', // 윤동주 · 흰 그림자
  45963: 'assets/images/catalog-poem-45963.webp', // 윤동주 · 사랑스런 추억
  45964: 'assets/images/catalog-poem-45964.webp', // 윤동주 · 흐르는 거리
  45965: 'assets/images/catalog-poem-45965.webp', // 윤동주 · 쉽게 씌어진 시
  45966: 'assets/images/catalog-poem-45966.webp', // 윤동주 · 봄
  1875: 'assets/images/catalog-poem-1875.webp', // 김소월 · 개여울
  34669: 'assets/images/catalog-poem-34669.webp', // 김소월 · 나는 세상 모르고 살았노라
  1943: 'assets/images/catalog-poem-1943.webp', // 김소월 · 첫치마
  1968: 'assets/images/catalog-poem-1968.webp', // 김소월 · 강촌
  34636: 'assets/images/catalog-poem-34636.webp', // 김소월 · 집생각
  3549: 'assets/images/catalog-poem-3549.webp', // 김소월 · 꽃촉불 켜는 밤
  34664: 'assets/images/catalog-poem-34664.webp', // 김소월 · 꿈길
  24548: 'assets/images/catalog-poem-24548.webp', // 박인환 · 목마와 숙녀
  24549: 'assets/images/catalog-poem-24549.webp', // 박인환 · 세월이 가면
  -132: 'assets/images/catalog-poem-local-132.webp', // 박인환 · 살아 있는 것이 있다면
  -133: 'assets/images/catalog-poem-local-133.webp', // 박인환 · 밤의 미매장
  -134: 'assets/images/catalog-poem-local-134.webp', // 박인환 · 태평양에서
  5712: 'assets/images/catalog-poem-5712.webp', // 김상용 · 남으로 창을 내겠소
  -140: 'assets/images/catalog-poem-local-140.webp', // 이장희 · 봄은 고양이로다
  -141: 'assets/images/catalog-poem-local-141.webp', // 이장희 · 실바람 지나간 뒤
  -142: 'assets/images/catalog-poem-local-142.webp', // 이장희 · 새 한 마리
  -143: 'assets/images/catalog-poem-local-143.webp', // 이장희 · 봄철의 바다
  -144: 'assets/images/catalog-poem-local-144.webp', // 이장희 · 하일소경
  6139: 'assets/images/catalog-poem-6139.webp', // 노천명 · 사슴
  99884: 'assets/images/catalog-poem-99884.webp', // 노천명 · 조그만 정거장
  36854: 'assets/images/catalog-poem-36854.webp', // 노천명 · 푸른 오월
  36844: 'assets/images/catalog-poem-36844.webp', // 노천명 · 이름 없는 여인 되어
  36845: 'assets/images/catalog-poem-36845.webp', // 노천명 · 별을 쳐다보며
  115809: 'assets/images/catalog-poem-115809.webp', // 이상 · 거울
  2710: 'assets/images/catalog-poem-2710.webp', // 이상 · 꽃나무
  10195: 'assets/images/catalog-poem-10195.webp', // 이상 · 이런 시
  -153: 'assets/images/catalog-poem-local-153.webp', // 이상 · 오감도 시 제1호
  91343: 'assets/images/catalog-poem-91343.webp', // 박용철 · 밤기차에 그대를 보내고
  4625: 'assets/images/catalog-poem-4625.webp', // 박용철 · 싸늘한 이마
  91345: 'assets/images/catalog-poem-91345.webp', // 박용철 · 비 나리는 날
  2914: 'assets/images/catalog-poem-2914.webp', // 박용철 · 비에 젖은 마음
  91344: 'assets/images/catalog-poem-91344.webp', // 박용철 · 고향
  -159: 'assets/images/catalog-poem-local-159.webp', // 심훈 · 그날이 오면
  -160: 'assets/images/catalog-poem-local-160.webp', // 심훈 · 봄의 서곡
  -161: 'assets/images/catalog-poem-local-161.webp', // 심훈 · 봄비
  21785: 'assets/images/catalog-poem-21785.webp', // 변영로 · 논개
  -163: 'assets/images/catalog-poem-local-163.webp', // 변영로 · 꿈만은 나에게
  -164: 'assets/images/catalog-poem-local-164.webp', // 변영로 · 나의 꿈은
  1516: 'assets/images/catalog-poem-1516.webp', // 이육사 · 광야
  35635: 'assets/images/catalog-poem-35635.webp', // 김명순 · 내 가슴에
  34087: 'assets/images/catalog-poem-34087.webp', // 김명순 · 꿈
  35644: 'assets/images/catalog-poem-35644.webp', // 김명순 · 위로
  35640: 'assets/images/catalog-poem-35640.webp', // 김명순 · 사랑하는 이의 이름
  35650: 'assets/images/catalog-poem-35650.webp', // 김명순 · 바람과 노래
};
