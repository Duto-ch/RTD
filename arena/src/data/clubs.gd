class_name Clubs
## 리그 네 개와 상대 구단. pool = 좋아하는 직업, 전술 성향이 뚜렷해야 대비하는 재미가 있다
const LEAGUES := [
	{"name": "마을 리그", "arena": "village", "size": 3, "level": 1.1, "boss": "puppet", "boss_name": "태엽 기사", "prize": 110, "line": "건초 더미 관중석, 첫걸음"},
	{"name": "항구 리그", "arena": "harbor", "size": 4, "level": 2.9, "boss": "beast", "boss_name": "뿔가면", "prize": 170, "line": "등불 아래 밤 경기"},
	{"name": "모래 리그", "arena": "sand", "size": 5, "level": 3.6, "boss": "queen", "boss_name": "서리여왕", "prize": 240, "line": "이름난 용병단이 모이는 곳"},
	{"name": "왕관 리그", "arena": "crown", "size": 5, "level": 4.4, "boss": "king", "boss_name": "사자왕", "prize": 330, "line": "단 하나의 왕관"},
]
const LIST := [
	[{"name": "건초더미단", "club": "gold", "pool": ["spear", "archer", "guard", "bard"], "stance": "even", "aim": "near", "motto": "농사 끝나고 모인 마을 친구들"},
	 {"name": "초록 두건", "club": "leaf", "pool": ["archer", "trapper", "crossbow", "rogue"], "stance": "hold", "aim": "back", "motto": "멀리서 쏘고 뒤를 노린다"},
	 {"name": "종탑 수도회", "club": "slate", "pool": ["monk", "priest", "guard", "hammer"], "stance": "hold", "aim": "near", "motto": "버티고 또 버틴다"},
	 {"name": "붉은 이빨", "club": "coral", "pool": ["berserk", "sword", "duelist", "spear"], "stance": "charge", "aim": "near", "motto": "앞만 보고 달려온다"},
	 {"name": "떠돌이 서커스", "club": "rose", "pool": ["bomber", "bard", "duelist", "pyro"], "stance": "even", "aim": "weak", "motto": "펑펑 터지는 한바탕 쇼"}],
	[{"name": "밤고양이", "club": "violet", "pool": ["rogue", "duelist", "trapper", "necro", "bard"], "stance": "charge", "aim": "captain", "motto": "대장부터 노리는 암살단"},
	 {"name": "닻과 사슬", "club": "royal", "pool": ["trapper", "hammer", "guard", "crossbow", "priest"], "stance": "hold", "aim": "near", "motto": "끌어와서 내려친다"},
	 {"name": "불꽃 상단", "club": "coral", "pool": ["pyro", "bomber", "guard", "spear", "bard"], "stance": "even", "aim": "near", "motto": "뭉쳐 있으면 모두 태운다"},
	 {"name": "갈매기 사격단", "club": "slate", "pool": ["archer", "crossbow", "archer", "guard", "cryo"], "stance": "hold", "aim": "weak", "motto": "다가가기 전에 끝난다"},
	 {"name": "부두 주먹", "club": "gold", "pool": ["monk", "berserk", "hammer", "sword", "priest"], "stance": "charge", "aim": "near", "motto": "말보다 주먹이 빠르다"}],
	[{"name": "모래 전갈", "club": "gold", "pool": ["rogue", "trapper", "spear", "necro", "archer", "duelist"], "stance": "charge", "aim": "back", "motto": "뒤쪽부터 찌르고 빠진다"},
	 {"name": "번개 학회", "club": "violet", "pool": ["storm", "pyro", "cryo", "guard", "guard", "priest"], "stance": "hold", "aim": "weak", "motto": "방패 뒤에서 하늘을 부른다"},
	 {"name": "무쇠 행진", "club": "slate", "pool": ["guard", "hammer", "spear", "priest", "bard", "crossbow"], "stance": "hold", "aim": "near", "motto": "느리지만 멈추지 않는다"},
	 {"name": "장미 검무단", "club": "rose", "pool": ["duelist", "sword", "bard", "rogue", "monk", "priest"], "stance": "even", "aim": "captain", "motto": "춤추듯 대장을 벤다"},
	 {"name": "뼈의 합창", "club": "leaf", "pool": ["necro", "necro", "guard", "bard", "cryo", "priest"], "stance": "hold", "aim": "near", "motto": "쓰러뜨려도 수가 줄지 않는다"}],
	[{"name": "백금 근위대", "club": "slate", "pool": ["guard", "spear", "priest", "archer", "sword", "bard"], "stance": "hold", "aim": "near", "motto": "빈틈없는 정석"},
	 {"name": "용의 숨", "club": "coral", "pool": ["pyro", "berserk", "bomber", "hammer", "storm", "priest"], "stance": "charge", "aim": "weak", "motto": "한순간에 태워 버린다"},
	 {"name": "그림자 궁정", "club": "violet", "pool": ["rogue", "necro", "duelist", "cryo", "trapper", "bard"], "stance": "charge", "aim": "back", "motto": "어디서 나올지 모른다"},
	 {"name": "푸른 사자단", "club": "royal", "pool": ["sword", "guard", "berserk", "priest", "crossbow", "bard"], "stance": "even", "aim": "captain", "motto": "사자왕의 직속 부대"},
	 {"name": "태양 성가대", "club": "gold", "pool": ["priest", "bard", "monk", "hammer", "storm", "guard"], "stance": "even", "aim": "near", "motto": "쓰러지지 않는 노래"}],
]
const NAMES := ["하루", "미나", "보리", "세나", "토토", "니코", "엘", "아토", "비비", "가온", "라임", "모모", "단비", "소피", "나래", "버들", "코코", "포포", "슈슈", "리브", "하늬", "두리", "솔", "유자", "체리", "오르카", "로로", "다온", "메이", "릴리", "우주", "호두", "제나", "콩이", "아라", "망고", "시루", "누리", "달래", "올가", "캐시", "봄", "율", "키키", "리나", "소라", "유나", "노엘", "세라", "마리", "하나", "이슬", "로제", "아리아", "민트", "사샤", "유리", "벨라", "피오나", "모란"]
const NAMES_M := ["제롬", "휴고", "테오", "잭", "바론", "벤", "레오", "펠릭스", "지노", "이든", "핀", "카이", "루카", "도치", "타미", "마루"]
const COLORS := {"teal": "청록", "coral": "산호", "royal": "파랑", "gold": "금빛", "violet": "보라", "leaf": "초록", "rose": "분홍", "slate": "은빛"}
const RELICS := {
	"drum": {"name": "전장의 북", "desc": "모두 기력 25로 시작", "icon": "horn"}, "iron": {"name": "무쇠 부적", "desc": "모두 최대 체력 +10%", "icon": "shield"},
	"whet": {"name": "숫돌", "desc": "모두 공격력 +8%", "icon": "swords"}, "herald": {"name": "전령의 뿔피리", "desc": "환호 +25%", "icon": "whistle"},
	"banner": {"name": "낡은 깃발", "desc": "환호 70으로 시작", "icon": "tent"}, "salve": {"name": "수호 연고", "desc": "체력 12%만큼 보호막을 두르고 시작", "icon": "potion"},
	"boots": {"name": "바람 장화", "desc": "모두 이동 속도 +12%", "icon": "boot"}, "purse": {"name": "두둑한 지갑", "desc": "상금 +20%", "icon": "coins"},
	"inn": {"name": "단골 여관", "desc": "경기 뒤 컨디션 회복 +8", "icon": "heart"}, "scroll": {"name": "교관의 책", "desc": "경험치 +20%", "icon": "scroll"},
	"lens": {"name": "감정 돋보기", "desc": "시장 후보 +2명, 재능이 더 좋음", "icon": "lens"},
}
## 경기 사이에 생기는 일. 고르기마다 [글자, 효과]. 효과 키는 Career.apply 가 처리
const EVENTS := [
	{"id": "brawl", "title": "술집 싸움", "text": "%s 이(가) 술집에서 시비가 붙었다. 상대는 다른 구단 팬들이다.", "a": ["말린다", {"cond_one": -8}], "b": ["같이 싸운다", {"fans": 12, "cond_all": -8}]},
	{"id": "merchant", "title": "떠돌이 상인", "text": "수상한 상인이 반짝이는 물건을 내민다. \"진짜인지는… 사 보면 알지.\"", "a": ["120골드에 산다", {"money": -120, "relic_chance": 0.6}], "b": ["지나친다", {}]},
	{"id": "press", "title": "신문 기자", "text": "기자가 %s 을(를) 취재하고 싶어 한다. 훈련 시간을 빼앗길 것이다.", "a": ["취재에 응한다", {"fans": 18, "cond_one": -10}], "b": ["훈련이 먼저다", {"xp_one": 30}]},
	{"id": "kid", "title": "꼬마 팬", "text": "꼬마 팬이 모은 용돈을 내밀며 응원 깃발을 사고 싶다고 한다.", "a": ["그냥 준다 (-20)", {"money": -20, "fans": 14}], "b": ["제값에 판다", {"money": 15}]},
	{"id": "master", "title": "은퇴한 검투사", "text": "전설의 검투사가 %s 의 자세를 보더니 고개를 젓는다. \"하루만 맡겨 보게.\"", "a": ["맡긴다", {"xp_one": 70, "cond_one": -20}], "b": ["사양한다", {"cond_one": 6}]},
	{"id": "feast", "title": "마을 잔치", "text": "이웃 마을에서 잔치에 초대했다. 음식은 공짜지만 밤이 길어질 것 같다.", "a": ["모두 간다", {"cond_all": 14, "money": -30}], "b": ["일찍 재운다", {"cond_all": 5}]},
	{"id": "sponsor", "title": "후원 제안", "text": "지역 상단이 단복에 광고를 새기는 조건으로 돈을 내놓겠다고 한다.", "a": ["받는다", {"money": 90, "fans": -10}], "b": ["거절한다", {"fans": 10}]},
	{"id": "storm", "title": "비바람", "text": "밤새 비바람에 천막이 날아갔다.", "a": ["새로 산다 (-60)", {"money": -60, "cond_all": 6}], "b": ["그냥 잔다", {"cond_all": -10}]},
	{"id": "duel", "title": "거리의 도전장", "text": "어느 떠돌이가 %s 에게 결투를 청한다. 구경꾼이 모여든다.", "a": ["받아들인다", {"xp_one": 45, "fans": 10, "cond_one": -14}], "b": ["무시한다", {"fans": -4}]},
	{"id": "bath", "title": "온천 발견", "text": "길목에서 김이 오르는 온천을 찾았다.", "a": ["푹 쉰다", {"cond_all": 16}], "b": ["손님을 받는다", {"money": 70}]},
	{"id": "recruit", "title": "당돌한 지망생", "text": "앳된 지망생이 막사 앞에서 꿈쩍도 하지 않는다. \"저, 뭐든지 할 수 있어요!\"", "a": ["받아 준다", {"recruit": 1}], "b": ["차비를 쥐여 준다", {"money": -10, "fans": 8}]},
	{"id": "bet", "title": "내기꾼의 귀띔", "text": "내기꾼이 다음 상대의 약점을 안다며 손을 비빈다.", "a": ["50골드에 듣는다", {"money": -50, "scout": 1}], "b": ["실력으로 이긴다", {"xp_all": 8}]},
]
