part of 'representative_shelf.dart';

// 2026-12-22 editorial review: all 291 existing passages were assessed.
// Keep retired source excerpts available for existing notes and their artwork.
// A selected text is an exact contiguous part of the reviewed source.
const _catalogEditorial = <(String, String), _PassageEditorial>{
  ("translated-novel-23000", "흰 토끼를 따라"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "그런데 그 토끼가 정말로 조끼 주머니에서 시계 하나를 꺼내 들여다보고는 서둘러 지나가자, 앨리스는 벌떡 일어섰다. 머릿속에 조끼 주머니를 달고 있고 거기에서 시계를 꺼내는 토끼라는 건 여태껏 본 적이 없다는 생각이 번뜩 스쳤기 때문이다.",
    scene: "토끼가 조끼 주머니에서 시계를 꺼내자 앨리스의 호기심이 깨어나요.",
    illustration: "assets/images/passage-white-rabbit.webp",
  ),
  ("translated-novel-23000", "작은 병의 쪽지"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "“나를 마셔.”라고 말하는 건 다 좋지만, 현명한 꼬마 앨리스는 그렇게 서둘러 행동하지는 않을 참이었다. “아니, 먼저 살펴봐야지.” 그녀는 말하였다. “‘독’이라 표시되었는지 아닌지부터.”",
    scene: "작은 병의 쪽지를 본 앨리스는 호기심과 신중함을 함께 느껴요.",
    illustration: "assets/images/catalog-novel-23000-1.webp",
  ),
  ("translated-novel-23000", "체셔 고양이에게 길을 묻다"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "“부탁인데요, 여기서 어느 쪽 길로 가야 하는지 알려 주시겠어요?”\n\n“그건 네가 어디로 가고 싶은지에 많이 달렸지.” 고양이가 말하였다.\n\n“어디든 그리 상관없어요—” 앨리스가 말하였다.\n\n“그럼 어느 길로 가든 상관없겠구나.” 고양이가 말하였다.\n\n“—어딘가에 다다르기만 한다면요.” 앨리스가 설명하듯 덧붙였다.\n\n“아, 그건 확실히 그리 될 거다.” 고양이가 말하였다. “충분히 오래 걷기만 한다면.”",
    scene: "앨리스가 어느 길로 가야 할지 묻자 체셔 고양이는 어디로 가고 싶은지 되물어요.",
    illustration: "assets/images/catalog-novel-23000-2.webp",
  ),
  ("translated-novel-23000", "모자장수의 다과회"): _sceneOnly,
  ("translated-novel-23000", "여왕의 크로케 경기"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "앨리스는 평생 이렇게 기이한 크로케 경기장을 본 적이 없다고 생각하였다. 온통 두둑과 고랑이고, 공은 살아 있는 고슴도치이고, 채는 살아 있는 홍학이고, 병사들은 자기 몸을 두 겹으로 접고 손과 발로 서서 아치를 만들어야 했다.",
    scene: "여왕의 크로케 경기장에서 홍학과 고슴도치가 경기 도구가 되는 기묘한 광경을 만나요.",
    illustration: "assets/images/catalog-novel-23000-4.webp",
  ),
  ("shorts-novel-wizard-of-oz", "집만 한 곳은 없으니까"): _recommend,
  ("shorts-novel-wizard-of-oz", "회오리바람에 떠오른 집"): _sceneOnly,
  ("shorts-novel-wizard-of-oz", "두뇌와 심장"): _recommend,
  ("shorts-novel-wizard-of-oz", "두려움과 용기"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "위험에 맞닥뜨렸을 때 두렵지 않은 생명은 세상에 없단다. 진정한 용기란 두려우면서도 위험에 맞서는 것이고, 바로 그런 용기라면 너는 넘치도록 가지고 있어.",
    scene: "용기를 달라는 사자에게 오즈는 그가 두려움 속에서도 해 온 일을 돌아보게 해요.",
    illustration: "assets/images/catalog-novel-23178-3.webp",
  ),
  ("shorts-novel-wizard-of-oz", "여행에서 얻은 것"): _sceneOnly,
  ("translated-novel-23022", "푸른 카벙클 · 낡은 모자"): _retired,
  ("translated-novel-23022", "보헤미아의 스캔들 · 그 여자"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "관찰자에게 감정은 훌륭한 재료였다. 사람들이 왜 그런 행동을 하는지 들여다보기에 그만이었다. 하지만 예민하게 조율된 자기 기질에 감정이 끼어들게 두면, 그렇게 훈련된 추리가도 제 판단을 믿을 수 없게 될 터였다. 정밀한 기계에 모래 한 알이 끼거나 고배율 렌즈에 금이 가도, 그의 마음에 강한 감정이 이는 것만큼 거슬리지는 않았을 것이다.",
    scene:
        "왓슨은 감정을 관찰의 재료로 바라보는 홈즈의 성격을 이야기해요. 그에게 아이린 애들러는 특별한 호칭으로 남은 사람이었어요.",
    illustration: "assets/images/catalog-novel-23022-0.webp",
  ),
  ("translated-novel-23022", "보헤미아의 스캔들 · 보는 것과 관찰하는 것"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "자네는 보지만, 관찰하지는 않지. 둘 사이에는 분명한 차이가 있네.",
    scene: "홈즈는 왓슨에게 늘 오르던 계단의 수를 묻고, 보는 일과 세심하게 관찰하는 일의 차이를 짚어요.",
    illustration: "assets/images/catalog-novel-23022-1.webp",
  ),
  ("translated-novel-23022", "보헤미아의 스캔들 · 가설과 사실"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "자료를 얻기도 전에 가설부터 세우면 큰 실수를 하게 되네. 그러다 보면 자기도 모르게 가설에 맞춰 사실을 비틀지. 사실에 맞춰 가설을 고쳐야 하는데 말이야.",
  ),
  ("translated-novel-23022", "보헤미아의 스캔들 · 창가의 왓슨"): _recommend,
  ("translated-novel-23022", "붉은 머리 연맹 · 기이한 공고"): _retired,
  ("translated-novel-23022", "붉은 머리 연맹 · 백과사전을 쓰는 일"): _retired,
  ("translated-novel-23022", "붉은 머리 연맹 · 평범한 사건"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "정작 풀기 어려운 건 이렇다 할 특징이 없는 평범한 사건이야. 평범한 얼굴일수록 알아보기 어렵듯이.",
  ),
  ("translated-novel-23022", "신원 확인 사건 · 소설보다 기이한 삶"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "“왓슨, 세상에서 실제로 일어나는 일은 사람이 지어낼 수 있는 어떤 이야기보다도 기이하네.”",
    scene: "홈즈는 왓슨에게 평범한 삶에도 소설이 상상하기 어려운 일들이 숨어 있다고 말해요.",
  ),
  ("translated-novel-23022", "신원 확인 사건 · 손으로 쓴 편지"): _PassageEditorial(
    CatalogPassageKind.scene,
    text: "손으로 쓴 편지에서는 제가 느껴지지만, 타자로 치면 기계가 우리 사이에 끼어드는 것 같다고요.",
    scene: "의뢰인은 약혼자의 말을 다정하게 받아들여요. 그러나 그가 타자로 편지를 쓴 이유는 사건의 신원을 확인하는 단서가 돼요.",
  ),
  ("translated-novel-23022", "신원 확인 사건 · 작은 일의 단서"): _PassageEditorial(
    CatalogPassageKind.scene,
    text: "왓슨, 첫인상에 기대지 말고 눈앞의 세부를 살피게.",
    scene: "홈즈는 첫인상보다 옷과 몸에 남은 작은 흔적을 살피라고 왓슨에게 알려줘요.",
  ),
  ("translated-novel-23022", "보스콤 계곡의 미스터리 · 기차 안의 신문"): _retired,
  ("translated-novel-23022", "보스콤 계곡의 미스터리 · 보는 각도를 바꾸면"): _recommend,
  ("translated-novel-23022", "보스콤 계곡의 미스터리 · 햇빛이 드는 창"): _retired,
  ("translated-novel-23022", "다섯 개의 오렌지 씨앗 · 창문을 두드리는 비바람"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "9월 하순, 추분을 전후해 불어오는 바람이 그해는 유난히 거셌다. 온종일 바람이 울부짖고 빗줄기가 창문을 때렸다. 사람이 세운 거대한 도시 런던의 한복판에서도 잠시 일상의 습관을 잊고, 문명이라는 쇠창살 너머로 사나운 짐승처럼 포효하는 자연의 힘을 느낄 수밖에 없었다. 저녁이 깃들자 폭풍은 더 거칠고 시끄러워졌다. 굴뚝 안에서는 아이가 흐느끼듯 바람이 울었다.",
    scene: "추분 무렵 폭풍이 런던을 지나며 익숙한 도시 안에 거칠고 낯선 자연의 소리가 스며들어요.",
  ),
  ("translated-novel-23022", "다섯 개의 오렌지 씨앗 · 난로 앞의 푸른 연기"): _sceneOnly,
  ("translated-novel-23022", "다섯 개의 오렌지 씨앗 · 머릿속 작은 다락"): _recommend,
  ("translated-novel-23022", "입술 비뚤어진 사나이 · 등대를 향하는 새들"): _recommend,
  ("translated-novel-23022", "입술 비뚤어진 사나이 · 함께 가는 사람"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "사실, 함께 이야기 나눌 사람이 있다는 건 내게 큰 일이야. 내 생각만 하고 있으면 그리 즐겁지가 않거든.",
    scene: "함께 길을 가는 홈즈는 왓슨의 침묵을 칭찬하고 이야기를 나눌 동행의 소중함을 털어놓아요.",
  ),
  ("translated-novel-23022", "입술 비뚤어진 사나이 · 마른 잉크와 압지"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "사소한 일로 보입니다만, 사소한 것만큼 중요한 것도 없습니다.",
    scene: "홈즈는 이름과 주소의 잉크 빛깔을 살피며 사소해 보이는 흔적도 중요하다고 말해요.",
  ),
  ("translated-novel-23022", "푸른 카벙클 · 본 것에서 생각하기"): _sceneOnly,
  ("translated-novel-23022", "푸른 카벙클 · 추운 밤의 발소리"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "살을 에는 밤이었다. 우리는 두툼한 얼스터 외투를 걸치고 목에 천을 둘렀다. 밖은 구름 한 점 없었고 별빛은 차가웠다. 행인들의 입에서는 권총을 한 발씩 쏠 때처럼 흰 입김이 뿜어 나왔다.",
    scene: "두 사람이 걸어가는 런던의 밤은 별빛이 차갑고 행인들의 흰 입김이 또렷해요.",
  ),
  ("translated-novel-23022", "얼룩무늬 띠 · 서리의 봄길"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "햇살이 환하고 양털 같은 구름이 몇 점 떠 있는 더없이 맑은 날이었다. 나무와 길가의 산울타리에는 막 푸른 순이 돋았고, 공기에는 물기 밴 흙냄새가 가득했다.",
    scene: "홈즈와 왓슨이 향하는 길에 새순과 물기 밴 흙냄새가 가득해요.",
  ),
  ("translated-novel-23022", "얼룩무늬 띠 · 사건의 단서"): _retired,
  ("translated-novel-23022", "얼룩무늬 띠 · 같은 것을 보고도"): _recommend,
  ("translated-novel-23022", "기술자의 엄지손가락 · 진실에 닿는 한 걸음"): _recommend,
  ("translated-novel-23022", "기술자의 엄지손가락 · 말 한 마리"): _retired,
  ("translated-novel-23022", "기술자의 엄지손가락 · 복도의 시계"): _recommend,
  ("translated-novel-23022", "귀족 독신자 · 신문에 둘러싸인 오후"): _sceneOnly,
  ("translated-novel-23022", "귀족 독신자 · 우유 속의 송어"): _sceneOnly,
  ("translated-novel-23022", "귀족 독신자 · 종이의 뒷면"): _retired,
  ("translated-novel-23022", "녹주석 보관 · 눈 덮인 베이커가"): _sceneOnly,
  ("translated-novel-23022", "녹주석 보관 · 눈 위의 이야기"): _recommend,
  ("translated-novel-23022", "녹주석 보관 · 남은 것이 진실"): _recommend,
  ("translated-novel-23022", "구릿빛 너도밤나무 · 안개 낀 베이커가"): _sceneOnly,
  ("translated-novel-23022", "구릿빛 너도밤나무 · 햄프셔의 봄"): _recommend,
  ("translated-novel-23022", "구릿빛 너도밤나무 · 손수건 속 거울"): _retired,
  ("shorts-novel-christmas-carol", "마음에 간직한 크리스마스"): _recommend,
  ("shorts-novel-christmas-carol", "말리의 죽음"): _sceneOnly,
  ("shorts-novel-christmas-carol", "스크루지와 조카"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "\"진심이에요,\" 스크루지가 말했다. \"즐거운 크리스마스라! 당신이 즐거울 권리가 뭐가 있어요? 즐거울 이유가 뭐가 있냐고요? 당신은 가난하잖아요.\"\n\n\"자, 그러면요,\" 조카가 명랑하게 되받았다. \"삼촌이 우울할 권리가 뭐가 있습니까? 침울할 이유가 뭐가 있어요? 삼촌은 부자잖아요.\"",
    scene: "스크루지가 가난한 조카에게 기뻐할 이유를 묻자 조카는 부유한 삼촌이 우울해야 할 이유를 되물어요.",
    illustration: "assets/images/catalog-novel-22996-1.webp",
  ),
  ("shorts-novel-christmas-carol", "현재의 크리스마스 유령"): _retired,
  ("shorts-novel-christmas-carol", "과거와 현재와 미래"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "\"과거와 현재와 미래 속에서 살겠소!\" 스크루지가 침대에서 기어 나오며 되뇌었다.",
    scene: "세 유령을 만난 스크루지는 지나온 삶과 앞으로의 삶을 새 마음으로 살겠다고 결심해요.",
    illustration: "assets/images/catalog-novel-22996-3.webp",
  ),
  ("shorts-novel-christmas-carol", "밥에게 건넨 크리스마스 인사"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "자네에게 여태 준 것보다 더 즐거운 크리스마스를, 밥, 내 좋은 친구! 자네 월급을 올리고, 자네의 고생하는 가족을 도울 방도를 궁리하겠네.",
    scene: "변화한 스크루지가 밥에게 성탄 인사를 건네며 가족을 도울 방법을 찾겠다고 말해요.",
    illustration: "assets/images/catalog-novel-22996-4.webp",
  ),
  ("shorts-novel-secret-garden", "다가오는 봄"): _recommend,
  ("shorts-novel-secret-garden", "심술궂은 얼굴의 아이"): _retired,
  ("shorts-novel-secret-garden", "울새에게 말을 걸다"): _recommend,
  ("shorts-novel-secret-garden", "담쟁이 뒤의 비밀"): _sceneOnly,
  ("shorts-novel-little-women", "내 배를 모는 법"): _recommend,
  ("shorts-novel-little-women", "선물이 없는 크리스마스"): _recommend,
  ("shorts-novel-little-women", "우리 앞에 놓인 길"): _recommend,
  ("shorts-novel-little-women", "새벽에 펼친 책"): _recommend,
  ("shorts-novel-little-women", "작은 꾸러미에 담긴 마음"): _recommend,
  ("shorts-novel-little-women", "그냥 조, 그냥 로리"): _sceneOnly,
  ("shorts-novel-little-women", "아무도 없는 복도"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "복도에는 아무도 없었다. 둘은 신나게 폴카를 췄다. 춤에 능숙한 로리가 독일식 스텝을 가르쳐 주었는데, 몸을 흔들고 뛰어오르는 동작이 많아 조는 무척 즐거웠다.",
    scene: "드레스가 신경 쓰이던 조는 로리와 아무도 없는 복도에서 마음껏 춤을 춰요.",
  ),
  ("shorts-novel-little-women", "힘있고 뜻이 분명한 말"): _recommend,
  ("shorts-novel-little-women", "모퉁이를 돌기 전에"): _recommend,
  ("shorts-novel-little-women", "창문 너머의 식탁"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "등불이 켜진 뒤에 난롯불하고 식탁에 어머니와 둘러앉은 식구들을 보면 꼭 그림 같아요. 바로 맞은편에 앉으신 어머니 얼굴이 꽃 너머로 어찌나 다정해 보이는지, 자꾸 바라보게 돼요. 나는 어머니가 안 계시거든요.",
    scene: "혼자 지내던 로리는 조의 가족이 식탁에 둘러앉는 모습을 바라보며 어머니를 그리워해요.",
  ),
  ("shorts-novel-little-women", "우린 서로 이웃이잖아요"): _recommend,
  ("shorts-novel-little-women", "마음껏 두드리렴"): _recommend,
  ("shorts-novel-little-women", "겁이 나기 전에"): _recommend,
  ("shorts-novel-little-women", "라임으로 갚는 빚"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "다들 돌아가면서 한턱씩 내는데 나는 엄청 많이 받아먹고 한 번도 못 돌려줬어. 꼭 갚아야 해. 체면이 걸린 빚이란 말이야.",
    scene: "학교 친구들이 라임을 주고받는 풍습에서 에이미는 받은 것을 돌려주지 못한 일이 마음에 걸려요.",
  ),
  ("shorts-novel-little-women", "재주를 빛내는 말과 태도"): _recommend,
  ("shorts-novel-little-women", "화를 품은 채 해를 넘기지 마렴"): _recommend,
  ("shorts-novel-little-women", "사십 년을 애썼는데"): _recommend,
  ("shorts-novel-little-women", "장미를 나누고 난 뒤"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "다들 조그만 정성에 환한 얼굴이었다. 그렇게 정성을 나누고 나니 메그에게도 침울한 기분이 남지 않았다. 모두 차림을 보여 드리러 모팻 부인에게 간 뒤, 메그는 물결치는 머리에 고사리 잎을 대 보고 드레스에 장미를 달았다. 거울에는 눈이 반짝이는 즐거운 얼굴이 비쳤다. 드레스도 이제는 그리 초라해 보이지 않았다.",
    scene: "메그는 꽃을 나누어 준 뒤 거울에 비친 자신의 모습마저 밝아진 것을 느껴요.",
  ),
  ("shorts-novel-little-women", "화려하지 않아도 좋은 곳"): _recommend,
  ("shorts-novel-little-women", "함께 걷는 문학의 길"): _recommend,
  ("shorts-novel-little-women", "우리가 내어 줄 자리"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "우리는 로리에게 해 줄 수 있는 게 얼마 없는데 로리는 우리에게 참 많은 걸 해 주잖아요. 우리가 할 수 있는 최소한의 일은 여기에 그 애 자리 하나를 마련해 주고, 와 준다면 반갑게 맞아 주는 거라고 생각해요.",
    scene: "자매들의 작은 문학 모임에서 조는 친구 로리에게도 자리를 마련해 주자고 해요.",
  ),
  ("shorts-novel-little-women", "웃음으로 끝난 점심"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "얼굴이 붉게 달아올라 막 울음을 터뜨리려던 순간, 조는 로리와 눈이 마주쳤다. 로리는 참으려고 얼마나 애를 썼던지, 그런데도 눈에는 웃음기가 가득했다. 그 모든 일이 얼마나 우스운지 문득 깨달은 조는 두 뺨으로 눈물이 흐르도록 웃었다. 모두가 따라 웃었다. 자매들이 ‘불평쟁이 크로커(Croaker)’라 부르던 손님마저도. 그렇게 망쳐 버린 점심 모임은 버터 바른 빵과 올리브, 그리고 웃음으로 즐겁게 끝났다.",
    scene: "점심 준비에 실수한 조는 친구의 웃음기를 보며 울음 대신 함께 웃기 시작해요.",
  ),
  ("shorts-novel-little-women", "하루를 보람 있고 즐겁게"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "일할 시간과 놀 시간을 규칙적으로 정하고, 하루하루를 보람 있고 즐겁게 지내렴. 시간을 소중히 써서 그 가치를 안다는 것을 보여 주거라. 그러면 젊은 날은 즐거울 것이고 나이 들어 후회할 일은 적어지며, 가난하더라도 일생을 아름답게 이루어 갈 수 있단다.",
    scene: "어머니는 자매에게 일과 놀이의 균형, 하루의 시간을 소중히 하는 법을 이야기해요.",
  ),
  ("shorts-novel-little-women", "끈기 있고 용감하게"): _recommend,
  ("shorts-novel-little-women", "남을 즐겁게 하려는 마음"): _recommend,
  ("shorts-novel-little-women", "잊히지 않을 꿈"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "마법의 잉크병에 펜을 찍어 글을 써서 내 작품이 로리의 음악만큼 유명해지는 거야. 난 내 누각에 들어가기 전에 정말 근사한 일을 하고 싶어. 내가 죽은 뒤에도 잊히지 않을 용감하거나 놀라운 일을. 그게 뭔지는 모르지만 열심히 찾고 있어.",
    scene: "자매와 친구들이 장래의 꿈을 이야기하자 조는 쓰고 싶은 글과 오래 기억될 일을 꿈꿔요.",
  ),
  ("shorts-novel-little-women", "곁에 머물자"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "“내 누각은 내려놓고, 할아버지께서 나를 필요로 하시는 동안 곁에 머물자. 사랑하는 할아버지께는 나밖에 없으니까.”",
    scene: "베스의 연주를 듣는 할아버지를 바라본 로리는 자신의 꿈을 잠시 미루고 곁에 남겠다고 다짐해요.",
  ),
  ("shorts-novel-little-women", "믿어 주는 기쁨"): _recommend,
  ("shorts-novel-little-women", "행복을 향한 첫걸음"): _recommend,
  ("shorts-novel-little-women", "다시 그럴 거야"): _PassageEditorial(
    CatalogPassageKind.scene,
    text: "할 수만 있다면 내일이라도 다시 그렇게 할 거야. 그저 내 안의 허영심 많고 이기적인 마음이 이렇게 바보같이 우는 거야.",
    scene: "가족을 위해 머리카락을 내놓은 조는 선택을 후회하지 않으면서도 잃어버린 것에 슬퍼해요.",
  ),
  ("shorts-novel-little-women", "구름 뒤의 빛"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "부인이 쓸쓸한 밤을 내다보려고 커튼을 들어 올렸을 때, 갑자기 구름 뒤에서 달이 모습을 드러냈다. 밝고 자애로운 얼굴처럼 부인을 비추며 고요 속에서 속삭이는 듯했다. “사랑하는 이여, 위안을 얻으렴! 구름 뒤에는 언제나 빛이 있단다.”",
    scene: "잠든 딸들에게 입맞춤을 한 어머니는 밤하늘의 구름 사이로 나타난 달을 바라봐요.",
  ),
  ("shorts-novel-little-women", "하루하루 힘써 할 일"): _recommend,
  ("shorts-novel-little-women", "팬지꽃을 보내며"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "이제 종이에 제 사랑과 눌러 말린 팬지꽃 몇 송이를 보낼 자리만 남았어요. 아버지께 보여 드리려고 집 안에 잘 간직해 둔 팬지 화분에서 딴 꽃이에요. 저는 매일 아침 책을 읽고 하루 종일 착하게 지내려 하고 아버지의 곡을 부르며 잠든답니다. 이제 〈충직한 이들의 땅〉은 부를 수 없어요. 부르면 눈물이 나거든요.",
    scene: "베스는 멀리 있는 아버지에게 눌러 말린 팬지꽃을 보내며 그리움을 표현해요.",
  ),
  ("shorts-novel-pride-and-prejudice", "지난 일을 떠올릴 때"): _recommend,
  ("shorts-novel-pride-and-prejudice", "누구나 아는 진리"): _recommend,
  ("shorts-novel-pride-and-prejudice", "참아 오던 마음"): _sceneOnly,
  ("shorts-novel-pride-and-prejudice", "나 자신을 알게 된 순간"): _recommend,
  ("world-last-leaf", "밤새 버틴 잎"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "그런데 밤새 비가 들이치고 바람이 사납게 몰아쳤는데도 벽돌담에는 담쟁이 잎 하나가 남아 있었다. 줄기에 남은 마지막 잎이었다. 잎자루 가까이는 아직 짙은 초록이었지만, 톱니처럼 패인 가장자리는 시들어 노랗게 물들어 있었다. 그 잎은 땅에서 스무 피트쯤 높이의 가지에 꿋꿋이 매달려 있었다.",
    scene: "존시는 밤새 비바람을 견딘 담쟁이 잎을 창밖에서 발견해요.",
    illustration: "assets/images/world-shelf-last-leaf.webp",
  ),
  ("world-last-leaf", "떨어지는 잎을 세다"): _sceneOnly,
  ("world-last-leaf", "다시 일어나 앉다"): _retired,
  ("world-last-leaf", "베어먼의 걸작"): _sceneOnly,
  ("world-happy-prince", "제비가 나른 금박"): _recommend,
  ("world-happy-prince", "금빛으로 빛나는 동상"): _sceneOnly,
  ("world-happy-prince", "납으로 된 마음"): _recommend,
  ("world-happy-prince", "도시에서 가장 귀한 두 가지"): _sceneOnly,
  ("world-anne-of-green-gables", "기차역에서 만난 앤"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "그래서 오늘 밤 아무도 안 오시면 저기 모퉁이에 있는 커다란 벚나무에 올라가 밤을 보낼 생각이었어요. 조금도 무섭지 않을 것 같아요. 달빛 아래 하얗게 핀 벚나무에서 잠들면 근사하지 않을까요? 대리석으로 지은 넓은 방에서 자는 기분일 거예요.",
    scene: "홀로 기차역에서 기다리는 앤은 아무도 오지 않을 경우에도 달빛 아래 벚나무에서 잠드는 모습을 상상해요.",
    illustration: "assets/images/world-shelf-anne-of-green-gables.webp",
  ),
  ("world-anne-of-green-gables", "아직 알아갈 것들"): _recommend,
  ("world-anne-of-green-gables", "시월이 있는 세상"): _recommend,
  ("world-anne-of-green-gables", "굽이를 도는 길"): _recommend,
  ("world-i-am-a-cat", "이름 없는 고양이"): _recommend,
  ("world-i-am-a-cat", "인간의 얼굴을 처음 보다"): _recommend,
  ("world-i-am-a-cat", "고양이가 본 선생님"): _sceneOnly,
  ("world-i-am-a-cat", "고양이의 일기"): _recommend,
  ("world-i-am-a-cat", "미케코에게 가는 길"): _recommend,
  ("world-i-am-a-cat", "고양이 앞으로 온 선물"): _retired,
  ("world-i-am-a-cat", "말 못 하는 고양이"): _recommend,
  ("world-i-am-a-cat", "가네다 저택은 내 담배다"): _recommend,
  ("world-i-am-a-cat", "금박을 입혀 주고 싶은 마음"): _PassageEditorial(
    CatalogPassageKind.scene,
    scene: "제자의 앞날에 기대를 건 구샤미는 자신을 깎다 만 나무상에, 가능성 있는 제자를 금박을 입혀 주고 싶은 조각에 빗대요.",
  ),
  ("world-i-am-a-cat", "활자로 만든 수면제"): _recommend,
  ("world-i-am-a-cat", "일하기 위해 쉬는 시간"): _recommend,
  ("world-i-am-a-cat", "스스로 피워 놓은 불"): _recommend,
  ("world-i-am-a-cat", "서쪽으로 기우는 해"): _recommend,
  ("world-i-am-a-cat", "처음 보는 것의 즐거움"): _recommend,
  ("world-i-am-a-cat", "옷을 벗어도 남는 차이"): _recommend,
  ("world-i-am-a-cat", "지루함을 견디는 일"): _recommend,
  ("world-i-am-a-cat", "제 빵을 자르는 법"): _recommend,
  ("world-i-am-a-cat", "너무 가까이 보면"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "역시 너무 가까우면 안 돼. 얼굴뿐 아니라 뭐든 다 그런 법이야.",
    scene: "구샤미는 거울을 멀리 두고 얼굴을 바라보며 무엇이든 너무 가까이서 보면 다르게 보인다고 생각해요.",
  ),
  ("world-i-am-a-cat", "이겼다고 여길 때"): _recommend,
  ("world-i-am-a-cat", "기대를 확인하는 일"): _recommend,
  ("world-i-am-a-cat", "한밤의 산책"): _recommend,
  ("world-i-am-a-cat", "한밤의 수정 궁전"): _sceneOnly,
  ("world-i-am-a-cat", "마음 밑바닥의 소리"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "태평해 보이는 사람들도 마음 밑바닥을 두드려 보면 어디선가 슬픈 소리가 난다.",
    scene: "손님들이 돌아간 밤, 고양이는 태평해 보이는 사람들의 속마음을 헤아려요.",
  ),
  ("world-i-am-a-cat", "뜻밖에 찾아온 평온"): _retired,
  ("world-what-men-live-by", "마지막 빵 한 조각"): _recommend,
  ("world-what-men-live-by", "첫 번째로 깨달은 말"): _recommend,
  ("world-what-men-live-by", "일 년을 신을 장화"): _sceneOnly,
  ("world-what-men-live-by", "사람을 살게 하는 것"): _recommend,
  ("world-eighty-days", "팔십 일에 건 내기"): _sceneOnly,
  ("world-eighty-days", "시계 같은 주인"): _sceneOnly,
  ("world-eighty-days", "지구를 도는 궤도"): _recommend,
  ("world-eighty-days", "여행에서 얻은 것"): _sceneOnly,
  ("world-treasure-island", "선원의 궤짝"): _retired,
  ("world-treasure-island", "럼주 한 병과 선원의 노래"): _sceneOnly,
  ("world-treasure-island", "지도에 그린 붉은 십자"): _retired,
  ("world-treasure-island", "다시 돌아가고 싶지 않은 섬"): _recommend,
  ("world-jane-eyre", "제인이 자기 뜻을 밝힐 때"): _recommend,
  ("world-jane-eyre", "거짓말쟁이는 제가 아니에요"): _sceneOnly,
  ("world-jane-eyre", "고요만으로는"): _recommend,
  ("world-jane-eyre", "조용한 결혼식"): _sceneOnly,
  ("world-metamorphosis", "달라진 몸으로 눈뜬 아침"): _PassageEditorial(
    CatalogPassageKind.scene,
    text: "어느 날 아침, 불안한 꿈에서 깨어난 그레고르 잠자는 자기가 침대에서 거대한 벌레로 변해 있음을 알아차렸다.",
    scene: "평범한 아침, 그레고르는 침대에서 전혀 낯설게 변한 몸으로 눈을 떠요.",
    illustration: "assets/images/world-shelf-metamorphosis.webp",
  ),
  ("world-metamorphosis", "날이면 날마다 출장"): _recommend,
  ("world-metamorphosis", "바이올린이 들릴 때"): _recommend,
  ("world-metamorphosis", "새벽 세 시가 울릴 때"): _sceneOnly,
  ("world-gift-of-the-magi", "두 사람의 선물"): _sceneOnly,
  ("world-gift-of-the-magi", "1달러 87센트"): _recommend,
  ("world-gift-of-the-magi", "머리카락을 내놓다"): _sceneOnly,
  ("world-gift-of-the-magi", "선물을 주는 지혜"): _recommend,
  ("world-daddy-long-legs", "십월, 대학이 좋아져요"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "하지만 처음 겪는 일이 하나같이 신이 나서 누군가에게 꼭 이야기해야겠어요. 그런데 제게는 아저씨밖에 없거든요.",
    scene: "대학에서 처음 겪는 일들이 하나같이 신나는 주디에게 편지는 그 기쁨을 나누는 시간이에요.",
    illustration: "assets/images/world-shelf-daddy-long-legs.webp",
  ),
  ("world-daddy-long-legs", "대학에서 보낸 첫 편지"): _retired,
  ("world-daddy-long-legs", "모르는 것을 배워 가는 일"): _recommend,
  ("world-daddy-long-legs", "눈 내리는 창가에서"): _recommend,
  ("world-daddy-long-legs", "한숨도 못 잔 목요일"): _retired,
  ("world-heidi", "저녁빛에 물든 알프스"): _recommend,
  ("world-heidi", "건초 다락의 달빛"): _recommend,
  ("world-heidi", "전나무 꼭대기의 소리"): _recommend,
  ("world-heidi", "할아버지가 앉은 벤치"): _recommend,
  ("world-snow-queen", "얼음 궁전에서 만난 카이"): _sceneOnly,
  ("world-snow-queen", "산산이 부서진 거울"): _sceneOnly,
  ("world-snow-queen", "강에 띄운 빨간 구두"): _recommend,
  ("world-snow-queen", "게르다가 이미 가진 힘"): _recommend,
  ("world-snow-queen", "장미가 피어 있는 집"): _sceneOnly,
  ("world-night-on-the-galactic-railroad", "은하를 달리는 작은 열차"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "정신을 차려 보니 조반니를 태운 작은 열차가 아까부터 덜컹덜컹 달리고 있었다. 조반니는 정말로 밤을 달리는 작은 열차 안, 노란 전등이 줄지어 있는 객실에 앉아 창밖을 보고 있었다.",
    scene: "정신을 차린 조반니는 작은 열차를 타고 밤을 달리며 창밖을 내다봐요.",
    illustration:
        "assets/images/world-shelf-night-on-the-galactic-railroad.webp",
  ),
  ("world-night-on-the-galactic-railroad", "언덕 아래 반짝이는 마을"): _recommend,
  ("world-night-on-the-galactic-railroad", "창가에서 돌아본 친구"): _retired,
  ("world-night-on-the-galactic-railroad", "물결치는 은빛 억새"): _recommend,
  ("world-night-on-the-galactic-railroad", "진짜 행복은 뭘까"): _sceneOnly,
  ("world-hometown-lu-xun", "달빛 아래 어린 룬투"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "그때 내 머릿속에 신비로운 그림 한 폭이 문득 떠올랐다. 짙푸른 하늘에는 금빛 둥근 달이 걸려 있었다. 그 아래 바닷가 모래밭에는 초록빛 수박이 끝없이 자라고 있었다.",
    scene: "오랜만에 듣는 룬투의 이름에 어린 시절 달빛 아래 수박밭이 한 폭의 그림처럼 떠올라요.",
    illustration: "assets/images/world-shelf-hometown-lu-xun.webp",
  ),
  ("world-hometown-lu-xun", "한겨울에 돌아온 고향"): _recommend,
  ("world-hometown-lu-xun", "입 밖으로 나오지 못한 말"): _recommend,
  ("world-hometown-lu-xun", "사람들이 걸어 만든 길"): _recommend,
  ("world-pinocchio", "나무 인형의 첫걸음"): _sceneOnly,
  ("world-pinocchio", "나무토막에서 들린 말"): _sceneOnly,
  ("world-pinocchio", "외투 한 벌과 글자책"): _recommend,
  ("world-pinocchio", "아버지의 손을 잡고"): _sceneOnly,
  ("world-the-last-lesson", "칠판에 남긴 마지막 말"): _sceneOnly,
  ("world-the-last-lesson", "일요일처럼 고요한 교실"): _sceneOnly,
  ("world-the-last-lesson", "교과서가 오랜 친구처럼"): _recommend,
  ("world-the-last-lesson", "종이 위에 펜 소리만"): _recommend,
  ("world-don-quixote", "풍차와 거인"): _PassageEditorial(
    CatalogPassageKind.scene,
    scene:
        "돈키호테는 눈앞의 풍차를 거인으로 믿고 달려들려 해요. 산초는 실제로 보이는 것을 설명하지만 두 사람의 관점은 다르게 남아요.",
  ),
  ("world-don-quixote", "라만차 어느 마을"): _sceneOnly,
  ("world-don-quixote", "네 것과 내 것"): _recommend,
  ("world-don-quixote", "자유롭게 태어났어요"): _recommend,
  ("world-don-quixote", "눈앞에 보이는 것"): _retired,
  ("world-don-quixote", "어디에서 왔는가"): _recommend,
  ("world-don-quixote", "하늘이 준 선물"): _recommend,
  ("world-don-quixote", "지난날의 둥지"): _sceneOnly,
  ("world-don-quixote", "풍차의 팔"): _retired,
  ("world-don-quixote", "바다에 숨은 보물"): _retired,
  ("world-zhuangzi", "나비의 꿈"): _recommend,
  ("world-zhuangzi", "북쪽 바다의 물고기"): _recommend,
  ("world-zhuangzi", "쓸모없는 큰 나무"): _recommend,
  ("world-zhuangzi", "솜씨를 넘어"): _PassageEditorial(
    CatalogPassageKind.scene,
    scene:
        "문혜군이 솜씨에 감탄하자 포정은 소를 손질하는 기술을 넘어 도를 따르게 된 배움의 첫 단계를 들려줘요. 양생주에서 이어지는 설명을 함께 읽을 수 있어요.",
  ),
  ("world-zhuangzi", "마음을 비워 듣다"): _recommend,
  ("world-zhuangzi", "강과 호수의 물고기"): _recommend,
  ("world-zhuangzi", "물고기의 즐거움"): _recommend,
  ("world-zhuangzi", "계절이 바뀌듯"): _recommend,
  ("world-mencius", "어찌 이익을 말씀하십니까"): _recommend,
  ("world-mencius", "오십 보와 백 보"): _PassageEditorial(
    CatalogPassageKind.scene,
    scene:
        "왕이 다른 나라보다 백성을 잘 돌본다고 자부하자 맹자는 전쟁에서 달아난 오십 보와 백 보를 비유로 삼아 두 경우의 본질이 같은지 물어요.",
  ),
  ("world-mencius", "싹을 잡아당긴 사람"): _recommend,
  ("world-mencius", "우물가의 아이"): _recommend,
  ("world-mencius", "마음과 제도의 자리"): _recommend,
  ("world-mencius", "두 가지를 함께 얻을 수 없다면"): _recommend,
  ("world-mencius", "세 가지 즐거움"): _recommend,
  ("world-mencius", "백성이 가장 귀하다"): _recommend,
  ("world-odyssey", "귀를 막고 바다를 건너다"): _retired,
  ("world-odyssey", "그 사람의 이야기를 들려다오"): _retired,
  ("world-odyssey", "날마다 돌아가고 싶다"): _recommend,
  ("world-odyssey", "한마음으로 집을 꾸릴 때"): _recommend,
  ("world-odyssey", "내 이름은 아무도 아니오"): _sceneOnly,
  ("world-odyssey", "아르고스가 알아보다"): _recommend,
  ("world-odyssey", "뜰의 올리브나무"): _PassageEditorial(
    CatalogPassageKind.scene,
    scene:
        "페넬로페는 침상을 옮기라는 말로 남편의 신원을 시험해요. 오디세우스는 뿌리내린 올리브나무를 침상 기둥으로 삼아 두 사람의 공간을 만들었다는 기억으로 답해요.",
  ),
  ("world-odyssey", "아버지가 주신 나무"): _PassageEditorial(
    CatalogPassageKind.scene,
    scene:
        "아버지를 다시 만난 오디세우스는 어린 시절 약속받은 과수원을 하나하나 기억해요. 두 사람만의 기억이 오랜 이별 뒤 자신을 증명하는 증거가 돼요.",
  ),
  ("world-odyssey", "그 사람을 노래해 주소서"): _recommend,
  ("world-odyssey", "살아 있는 침상 기둥"): _retired,
  ("world-nanjung-ilgi", "촛불을 밝히고 홀로 앉다"): _recommend,
  ("world-nanjung-ilgi", "새해 첫날의 손님"): _recommend,
  ("world-nanjung-ilgi", "바람과 비가 몰아치다"): _retired,
  ("world-nanjung-ilgi", "함께 맞은 새해"): _recommend,
  ("world-nanjung-ilgi", "어머니께 하직하다"): _recommend,
  ("world-nanjung-ilgi", "돌아온 밤에"): _sceneOnly,
  ("world-nanjung-ilgi", "새벽의 어지러운 꿈"): _recommend,
  ("world-nanjung-ilgi", "잠깐 눈이 내리다"): _retired,
  ("world-daodejing", "빈 곳의 쓰임"): _recommend,
  ("world-daodejing", "발아래서 시작되는 길"): _recommend,
  ("world-analects", "말과 낯빛"): _recommend,
  ("world-analects", "옛것을 다시 익히는 일"): _recommend,
  ("world-dhammapada", "원한이 가라앉는 자리"): _recommend,
  ("world-dhammapada", "한 덩이 바위"): _PassageEditorial(
    CatalogPassageKind.recommended,
    scene: "지혜로운 이는 비난과 칭찬을 듣더라도 바람 속에 굳게 서 있는 바위처럼 마음을 지켜요.",
  ),
  ("world-meditations", "자기 안으로 돌아갈 때"): _recommend,
  ("world-meditations", "닮지 않는 일"): _recommend,
  ("world-aesops-fables", "목테의 값"): _PassageEditorial(
    CatalogPassageKind.recommended,
    scene:
        "윤이 나는 털과 배부른 개를 본 늑대는 목테를 발견해요. 먹을 것을 얻는 대가로 자유를 잃는 삶을 어떻게 생각하는지 이야기해요.",
  ),
  ("world-aesops-fables", "물에 비친 뿔"): _PassageEditorial(
    CatalogPassageKind.recommended,
    scene:
        "물에 비친 뿔은 자랑스러워하고 다리는 못마땅해하던 사슴은 사냥꾼을 피해 달려요. 다리는 사슴을 살리지만 뿔은 숲의 가지에 걸리고 말아요.",
  ),
  ("world-frankenstein", "기쁨을 나눌 사람"): _recommend,
  ("world-frankenstein", "창조주에게 건네는 말"): _recommend,
  ("world-bible", "잔잔한 물가"): _recommend,
  ("world-bible", "발의 등불"): _recommend,
  ("world-bible", "부드러운 대답"): _recommend,
  ("world-heosaeng", "살구나무를 향한 문"): _sceneOnly,
  ("world-heosaeng", "칠 년째 덮은 책"): _recommend,
  ("world-heosaeng", "빈 섬에서"): _recommend,
  ("wikisource-1923", "점순이가 내민 감자"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "\"너 봄 감자가 맛있단다.\"\n\n\"난 감자 안 먹는다. 너나 먹어라.\"\n\n나는 고개도 돌리지 않고 일하던 손으로 그 감자를 도로 어깨 너머로 쑥 밀어 버렸다.",
    scene: "점순이가 마음을 담아 건넨 봄 감자를 소년은 뜻도 모르고 사양해요.",
    illustration: "assets/images/catalog-work-465103.webp",
  ),
  ("wikisource-1923", "또 닭싸움이 벌어졌다"): _sceneOnly,
  ("wikisource-1923", "싸움을 붙이는 점순이"): _retired,
  ("wikisource-1923", "고추장을 내민 소년"): _retired,
  ("wikisource-1923", "노란 꽃 속으로"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "그리고 뭣에 떠다밀렸는지 나의 어깨를 짚은 채 그대로 퍽 쓰러진다. 그 바람에 나의 몸뚱이도 겹쳐서 쓰러지며, 한창 피어 퍼드러진 노란 동백꽃 속으로 폭 파묻혀 버렸다.\n\n알싸한, 그리고 향긋한 그 냄새에 나는 땅이 꺼지는 듯이 온 정신이 고만 아찔하였다.",
  ),
  ("wikisource-2036", "논에서 벌어진 일"): _retired,
  ("wikisource-2036", "점순이의 키"): _sceneOnly,
  ("wikisource-2036", "모를 붓다가 든 생각"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "모를 붓다가 가만히 생각을 해보니까 또 싱겁다. 이 벼가 자라서 점순이가 먹고 좀 큰다면 모르지만 그렇지도 못한 걸 내 심어서 뭘하는 거냐. 해마다 앞으로 축 불거지는 장인님의 아랫배(가 너무 먹는 걸 모르고 냇병이라나, 그 배)를 불리기 위하여 심곤 조금도 싶지 않다.",
  ),
  ("wikisource-2036", "밭머리의 밥그릇"): _sceneOnly,
  ("wikisource-2036", "점순이는 누구 편일까"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "그러나 점순이는 내 편을 들어서 속으로 고수해 하겠지---. 대체 이게 웬 속인지(지금까지도 난 영문을 모른다) 아버질 혼내 주기는 제가 내래 놓고 이제 와서는 달겨들며,\n\n\"에그머니! 이 망할 게 아버지 죽이네!\"\n\n하고, 귀를 뒤로 잡아댕기며 마냥 우는 것이 아니냐. 그만 여기에 기운이 탁 꺾이어 나는 얼빠진 등신이 되고 말았다.",
    scene: "자기 편을 들어 주리라 생각했던 점순이가 아버지를 감싸자 주인공은 어리둥절해요.",
  ),
  ("wikisource-2370", "설렁탕을 들고 집으로"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "만일 김 첨지가 주기를 띠지 않았던들 한 발을 대문에 들여놓았을 제 그곳을 지배하는 무시무시한 정적(靜寂) — 폭풍우가 지나간 뒤의 바다 같은 정적에 다리가 떨렸으리라.",
    scene: "아내에게 줄 설렁탕을 사서 돌아온 김 첨지가 문 앞에서 폭풍우 뒤의 바다 같은 정적을 마주해요.",
    illustration: "assets/images/catalog-work-468924.webp",
  ),
  ("wikisource-2370", "추적추적 내리는 비"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "새침하게 흐린 품이 눈이 올 듯하더니 눈은 아니 오고 얼다가 만 비가 추적추적 내리었다.\n\n이날이야말로 동소문 안에서 인력거꾼 노릇을 하는 김 첨지에게는 오래간만에도 닥친 운수 좋은 날이었다.",
    scene: "얼다 만 비가 내리는 아침, 인력거꾼 김 첨지에게 모처럼 손님이 이어지는 날이 시작돼요.",
  ),
  ("wikisource-2370", "집 앞에서 무거워진 발"): _recommend,
  ("wikisource-2370", "웃음이 울음으로"): _sceneOnly,
  ("wikisource-2370", "먹지 못한 설렁탕"): _sceneOnly,
  ("wikisource-2369", "한밤중의 웃음소리"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "쌀벌레 같은 그들의 발가락은 가장 조심성 많게 소리나는 곳을 향해서 곰실곰실 기어간다. 컴컴한 복도에 자다가 일어난 세 처녀의 흰 모양은 그림자처럼 소리없이 움직였다.\n\n소리나는 방은 어렵지 않게 찾을 수 있었다. 찾고는 나무로 깎아 세운 듯이 주춤 걸음을 멈출 만큼 그들은 놀래었다. 그런 소리의 출처야말로 자기네 방에서 몇 걸음 안 되는 사감실일 줄이야!",
    scene: "세 학생이 소리를 따라 어두운 복도를 지나 사감실 앞에서 걸음을 멈춰요.",
    illustration: "assets/images/catalog-work-470248.webp",
  ),
  ("wikisource-2369", "사감이 싫어하는 편지"): _retired,
  ("wikisource-2369", "밤에 스며든 소리"): _recommend,
  ("wikisource-2369", "들여다본 사감실"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "“정 말씀이야요? 나를 그렇게 사랑하셔요? 당신의 목숨같이 나를 사랑하셔요? 나를, 이 나를.”\n\n하고 몸을 추수리는데 그 음성은 분명 울음의 가락을 띠었다.\n\n“에그머니 저게 웬일이냐!”\n\n첫째 처녀가 소곤거렸다.\n\n“아마 미쳤나보아, 밤중에 혼자 일어나서 왜 저리고 있을꾸.”\n\n둘째 처녀가 맞방망이를 친다…\n\n“에그 불쌍해!”\n\n하고, 세째 처녀는 손으로 고인 때 모르는 눈물을 씻었다.",
    scene: "학생들은 혼자 사랑의 대사를 흉내 내는 사감을 봐요. 처음에는 놀라다가 한 학생은 그 외로움을 보고 눈물을 흘려요.",
  ),
  ("wikisource-2584", "달빛 아래 메밀밭"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "밤중을 지난 무렵인지 죽은 듯이 고요한 속에서 짐승 같은 달의 숨소리가 손에 잡힐 듯이 들리며, 콩 포기와 옥수수 잎새가 한층 달에 푸르게 젖었다. 산허리는 온통 메밀 밭이어서 피기 시작한 꽃이 소금을 뿌린 듯이 흐붓한 달빛에 숨이 막힐 지경이다. 붉은 대공이 향기같이 애잔하고 나귀들의 걸음도 시원하다.",
  ),
  ("wikisource-2584", "봉평의 여름장"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "여름장이란 애시당초에 글러서, 해는 아직 중천에 있건만 장판은 벌써 쓸쓸하고 더운 햇발이 벌여놓은 전 휘장 밑으로 등줄기를 훅훅 볶는다.",
    scene: "한낮의 더위에 벌써 한산해진 봉평 장터의 모습을 그려요.",
  ),
  ("wikisource-2584", "장터가 가까워질 때"): _PassageEditorial(
    CatalogPassageKind.recommended,
    illustration: 'assets/images/passage-buckwheat-market-road.webp',
    text:
        "장에서 장으로 가는 길의 아름다운 강산이 그대로 그에게는 그리운 고향이었다. 반날 동안이나 뚜벅뚜벅 걷고 장터 있는 마을에 거지 반 가까왔을 때, 거친 나귀가 한바탕 우렁차게 울면, 더구나 그것이 저녁녘이어서 등불들이 어둠 속에 깜박거릴 무렵이면, 늘 당하는 것이건만 허 생원은 변치 않고 언제든지 가슴이 뛰놀았다.",
  ),
  ("wikisource-2584", "달 밝은 물방앗간"): _sceneOnly,
  ("wikisource-2584", "동이의 왼손"): _sceneOnly,
  ("wikisource-1884", "칠성문 밖 빈민굴"): _sceneOnly,
  ("wikisource-1884", "팔십 원으로 올린 혼인"): _sceneOnly,
  ("wikisource-1884", "달라진 살림"): _retired,
  ("wikisource-1884", "사흘이 지나고"): _retired,
  ("wikisource-17174", "화염 속에서 들린 음악"): _sceneOnly,
  ("wikisource-17174", "이야기가 시작되는 곳"): _sceneOnly,
  ("wikisource-17174", "기회를 축복해야 할까"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "\"또 한 가지―---사람의 천재라 하는 것도 경우에 따라서는 어떤 '기회'가 없으면 영구히 안 나타나고 마는 일이 있는데, 그 '기회'란 것이 어떤 사람에게서 그 사람의 '천재'와 '범죄 본능'을 한꺼번에 끄을어내었다면 우리는 그 '기회'를 저주하여야겠습니까 축복하여야겠습니까?\"",
  ),
  ("wikisource-17174", "한밤의 피아노"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "그것은 순전한 야성적 음향이었습니다. 음악이라 하기에는 너무 힘있고 무기교(無技巧)이었습니다. 그러나 음악이 아니라기에는 거기는 너무 괴롭고도 무겁고 힘있는 '감정'이 들어 있었습니다.",
    scene: "한밤의 피아노 연주를 듣는 사람은 기술보다 강렬한 감정에 먼저 사로잡혀요.",
  ),
  ("wikisource-1889", "불길 속으로"): _retired,
  ("wikisource-1889", "삼룡이라는 사람"): _PassageEditorial(
    CatalogPassageKind.scene,
    text: "눈치로만지내가는 벙어리지만은 말하고듯는사람보다 슬기러울ᄶᅥᆨ이잇고 평생 조심성이잇서서 결코 실수할ᄶᅥᆨ이업다.",
    scene: "삼룡이의 세심함과 슬기를 이야기하는 대목이에요. 고정 원전의 옛 자형과 표기를 그대로 담았어요.",
  ),
  ("wikisource-1889", "새댁을 향한 마음"): _PassageEditorial(
    CatalogPassageKind.scene,
    text: "삼룡이의가슴은 주인앗시를 동정하는마음으로 가득찻다. ᄯᅩ는 그를 위하야서는 자긔의목숨이라도 앗기지안켓다는 의분의넘첫섯다.",
    scene: "삼룡이는 새댁의 처지에 마음 아파하고 그를 돕고 싶어 해요. 고정 원전의 옛 표기를 그대로 담았어요.",
  ),
  ("wikisource-1889", "비단 조각으로 만든 쌈지"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "그ᄯᅢ에 아무도 안에잇지안코 다만 새색시혼자방에서 바누질을하고잇다가 이ᄭᅩᆯ을보고 벙어리의충성된마음이 고마워서 그후에 쓰든비단헌겁조각으로 부시쌈지하나를하야준일이잇섯다.",
    scene:
        "술에 취해 쓰러진 어린 주인을 업어 온 삼룡이를 본 새댁이 고마운 마음으로 비단 쌈지를 지어 줘요. 원전의 옛 표기예요.",
  ),
  ("wikisource-1370", "정오의 사이렌"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text: "날개야 다시 돋아라.\n\n날자. 날자. 한 번만 더 날자꾸나.\n\n한 번만 더 날아 보자꾸나.",
    scene: "정오의 사이렌을 듣고 잃어버린 희망과 날개를 떠올린 화자는 다시 날고 싶다고 외쳐요.",
    illustration: "assets/images/catalog-work-221326.webp",
  ),
  ("wikisource-1370", "박제가 되어 버린 천재"): _sceneOnly,
  ("wikisource-1370", "전등불이 켜지면"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "조용한 것은 낮뿐이다. 어둑어둑하면 그들은 이부자리를 걷어 들인다. 전등불이 켜진 뒤의 18가구는 낮보다 훨씬 화려하다. 저물도록 미닫이 여닫는 소리가 잦다. 바빠진다. 여러 가지 냄새가 나기 시작한다. 비웃 굽는 내, 탕고도오랑내, 뜨물내, 비눗내.",
  ),
  ("wikisource-1370", "말 없는 저녁"): _PassageEditorial(
    CatalogPassageKind.recommended,
    text:
        "우리 부부는 이야기하는 법이 없었다. 밥을 먹은 뒤에도 나는 말이 없이 부스스 일어나서 내 방으로 건너가 버렸다. 아내는 나를 붙잡지 않았다. 나는 벽에 기대어 앉아서 담배를 한 대 피워 물고 그리고 벼락이 떨어질 테거든 어서 떨어져라 하고 기다렸다.",
  ),
  ("wikisource-17185", "아주머니가 돌보던 날들"): _PassageEditorial(
    CatalogPassageKind.scene,
    text:
        "그래 다 죽어 가는 반송장을 업어 오다시피 해다가 뉘어 놓고, 그날부터 아주머니는 불철주야로, 할짓 못할짓 다 해가면서 부스대고 납뛴 덕에 병도 차차로 차도가 있고, 그러더니 인제는 완구히 살아는 났지요.",
    scene:
        "아주머니는 병든 남편을 정성껏 돌봤어요. 화자는 시종 아저씨를 비꼬며 말하므로 작품의 풍자적인 말투와 그 안의 돌봄을 함께 읽을 수 있어요.",
    illustration: "assets/images/catalog-work-120247.webp",
  ),
  ("wikisource-17185", "우리 아저씨 말이지요"): _retired,
  ("wikisource-17185", "아주머니에게 갚을 마음"): _sceneOnly,
  ("wikisource-17185", "누워서 바쁘다는 아저씨"): _retired,
};
