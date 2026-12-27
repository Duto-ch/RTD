extends Node
## 게임 데이터 + 설명 문구 생성. 문구는 늘 수치에서 만들어 실제 효과와 어긋나지 않게 한다.

const GRADE := ["", "커먼", "언커먼", "레어", "유니크"]
const GRADE_COL := [Color.WHITE, Color("a9b0bd"), Color("6fce6a"), Color("5aa9f2"), Color("ffcc3d")]
const COST := [0, 2, 3, 5, 8]
const TIER_MUL := [0.0, 1.0, 1.22, 1.55, 2.05]
const STAR_MUL := [0.0, 1.0, 1.75, 3.0]
const LINK_MUL := [0.0, 1.0, 1.5, 2.2]

## 계열: 체력·공격력·초당 공격·사거리·속도·방어%·마나
const CLS := {
	"w": {n = "전사", hp = 150, atk = 11, asp = 0.75, rng = 28, spd = 62, arm = 15, mana = 70},
	"a": {n = "암살자", hp = 95, atk = 14, asp = 0.95, rng = 27, spd = 95, arm = 5, mana = 55, crit = 20},
	"r": {n = "사수", hp = 78, atk = 14, asp = 0.80, rng = 175, spd = 48, arm = 0, mana = 60},
	"g": {n = "포격수", hp = 80, atk = 10, asp = 0.62, rng = 145, spd = 46, arm = 0, mana = 55},
	"h": {n = "주술사", hp = 92, atk = 9, asp = 0.68, rng = 140, spd = 48, arm = 5, mana = 55},
	"s": {n = "지원가", hp = 98, atk = 7, asp = 0.68, rng = 130, spd = 48, arm = 5, mana = 55},
}

## 파벌: 서로 다른 용병 2·4·6명
const FAC := {
	"north": {n = "북방 부족", s = "북방", col = Color("e0664a"), t = "잃은 체력만큼 공격력 최대 +%d%%", v = [30, 65, 120]},
	"knight": {n = "왕국 기사단", s = "왕국", col = Color("6f9be8"), t = "아군 모두 시작 보호막 체력의 %d%%", v = [9, 18, 32]},
	"tower": {n = "마탑", s = "마탑", col = Color("b07af0"), t = "마탑 시작 마나·스킬 위력 +%d", v = [15, 30, 55]},
	"grove": {n = "숲의 일족", s = "숲", col = Color("6cc95a"), t = "아군 모두 초당 체력 %.1f%% 회복", v = [0.9, 1.8, 3.2]},
	"lake": {n = "호수 성역", s = "호수", col = Color("58c8dc"), t = "호수 공격에 2초 감속 %d%%", v = [14, 26, 42]},
	"guild": {n = "황금 길드", s = "길드", col = Color("f0bd3e"), t = "의뢰 성공 때 +%dG", v = [1, 3, 6]},
}
const FAC_AT := [2, 4, 6]

## 인연 효과: 문구(%s = 수치)
const LINK := {
	"atk": "공격력 +%s%%", "asp": "공격 속도 +%s%%", "hp": "최대 체력 +%s%%", "crit": "치명타 +%s%%", "ls": "흡혈 %s%%",
	"shield": "시작 보호막 %s%%", "regen": "초당 회복 %s%%", "mana": "시작 마나 +%s", "mgain": "마나 획득 +%s%%", "skill": "스킬 위력 +%s%%",
	"arm": "방어 +%s%%", "guard": "피해 %s%% 대신", "assist": "협공 %s%%", "echo": "마나 메아리 +%s",
	"thorns": "반사 %s%%", "revive": "부활 (체력 %s%%)", "bounty": "처치 %s%% +1G", "burn": "불길 %s%%",
	"frost": "감속 %s%%", "cleave": "주변 피해 %s%%", "exec": "처형 %s%% 이하", "double": "스킬 두 번 %s%%",
}

## 이름만으로 모를 효과의 풀이
const LINK_HELP := {
	"guard": "동료가 받는 피해 일부를 내가 받음", "assist": "동료가 때릴 때 나도 함께 때림", "echo": "내 스킬마다 동료의 마나를 채움", "revive": "쓰러진 동료가 한 번 되살아남",
	"burn": "때린 적이 계속 불탐 (공격력 비율)", "frost": "때린 적이 느려짐", "exec": "약해진 적을 바로 쓰러뜨림", "double": "스킬을 한 번 더 쓸 확률", "bounty": "적을 쓰러뜨리면 그 확률로 1G 챙김",
}

const F := [[1, 0]]
const FF := [[1, 0], [2, 0]]
const B := [[-1, 0]]
const BB := [[-1, 0], [-2, 0]]
const U := [[0, -1]]
const D := [[0, 1]]
const UD := [[0, -1], [0, 1]]
const FB := [[1, 0], [-1, 0]]
const VF := [[1, -1], [1, 1]]
const VB := [[-1, -1], [-1, 1]]
const PLUS := [[1, 0], [-1, 0], [0, -1], [0, 1]]
const DIAG := [[1, -1], [1, 1], [-1, -1], [-1, 1]]
const COL := [[0, -1], [0, 1], [0, -2], [0, 2], [0, -3], [0, 3]]
const ROW := [[1, 0], [2, 0], [-1, 0], [-2, 0]]

## 용병 48명. sk: t 대상 · d 피해(공격력 배) · r 반경 · k 대상 수 · hits 연타 …, fx = [이펙트, 위치(t 대상 c 중심 s 자신 e 아군마다)]
const UNITS := {
	# ── 북방 부족 ──
	"stein": {n = "하겐", f = "north", c = "w", t = 1, l = [B, "shield", 18], sk = {n = "빙하 붕괴", t = "self", r = 46, d = 1.4, stun = 1.0, fx = ["spikes", "s"]}},
	"ylva": {n = "일바", f = "north", c = "h", t = 1, l = [UD, "ls", 10], sk = {n = "늑대 무리", t = "near", k = 3, d = 0.8, dot = 0.6, ddur = 4, fx = ["claw", "t"]}},
	"einar": {n = "에이나르", f = "north", c = "w", t = 2, l = [UD, "asp", 14], sk = {n = "끝없는 분노", t = "me", b = {asp = 70, ls = 30}, bdur = 4.0, fx = ["firering", "s"]}},
	"leif": {n = "비다르", f = "north", c = "a", t = 2, l = [VF, "burn", 25], sk = {n = "맹독 연격", t = "near", k = 1, d = 0.7, hits = 3, dot = 0.7, ddur = 4, fx = ["slash2", "t"]}},
	"ulf": {n = "울프", f = "north", c = "a", t = 3, l = [UD, "crit", 18], sk = {n = "달빛 사냥", t = "weak", k = 1, d = 3.0, reset = 1, fx = ["claw", "t", "slash2", "t"], tint = "a8c8ff"}},
	"halvard": {n = "할바르드", f = "north", c = "w", t = 3, l = [BB, "guard", 22], sk = {n = "라그나 숲", t = "self", r = 56, d = 1.7, heal = 2.5, fx = ["espike", "s", "leafstorm", "s"]}},
	"ragnar": {n = "라그나르", f = "north", c = "w", t = 4, l = [PLUS, "atk", 20], sk = {n = "왕의 처형", t = "near", k = 1, d = 4.5, exec = 25, fx = ["cleave", "t", "crit", "t"]}},
	"bjorn": {n = "비요른", f = "north", c = "r", t = 4, l = [FF, "asp", 28], sk = {n = "불새 강림", t = "line", d = 2.6, dot = 0.5, ddur = 4, fx = ["fireball", "l"]}},
	# ── 왕국 기사단 ──
	"gareth": {n = "가레스", f = "knight", c = "w", t = 1, l = [B, "arm", 14], sk = {n = "떡갈나무 방패", t = "me", shield = 3.2, taunt = 2.5, r = 70, fx = ["block", "s"]}},
	"lucy": {n = "루시", f = "knight", c = "a", t = 1, l = [F, "assist", 25], sk = {n = "질풍 연격", t = "near", k = 1, d = 0.9, hits = 3, fx = ["slash", "t"]}},
	"claire": {n = "클레어", f = "knight", c = "s", t = 2, l = [COL, "shield", 9], sk = {n = "일출", t = "allies", b = {atk = 22}, bdur = 5.0, heal = 0.8, fx = ["bless", "e"]}},
	"henrik": {n = "헨릭", f = "knight", c = "w", t = 2, l = [UD, "hp", 14], sk = {n = "기병 돌격", t = "far", k = 1, d = 2.4, stun = 1.2, leap = 1, fx = ["slam", "t"]}},
	"kristin": {n = "크리스틴", f = "knight", c = "r", t = 3, l = [F, "exec", 10], sk = {n = "절대 영도 저격", t = "strong", k = 1, d = 4.0, stun = 1.5, fx = ["freeze", "t", "snowburst", "t"]}},
	"adel": {n = "아델", f = "knight", c = "w", t = 3, l = [BB, "thorns", 28], sk = {n = "창의 벽", t = "self", r = 58, d = 1.8, push = 34, shield = 2.0, fx = ["spin", "s", "block", "s"], tint = "9fc4ff"}},
	"arthur": {n = "아서", f = "knight", c = "w", t = 4, l = [PLUS, "shield", 26], sk = {n = "아발론", t = "allies", shield = 2.2, b = {atk = 25}, bdur = 6.0, fx = ["hpillar", "s", "bless", "e"]}},
	"eleanor": {n = "엘리너", f = "knight", c = "s", t = 4, l = [ROW, "asp", 22], sk = {n = "불굴의 깃발", t = "allies", heal = 1.8, b = {asp = 35, arm = 15}, bdur = 6.0, fx = ["rune", "s", "bless", "e"], tint = "ffd9a0"}},
	# ── 마탑 ──
	"helga": {n = "헬가", f = "tower", c = "h", t = 1, l = [UD, "burn", 22], sk = {n = "대화재", t = "cluster", r = 38, d = 0.6, dot = 0.9, ddur = 4, fx = ["firering", "c"]}},
	"bridget": {n = "브리짓", f = "tower", c = "g", t = 1, l = [F, "mana", 20], sk = {n = "메테오", t = "cluster", r = 38, d = 2.6, fx = ["meteor", "c"]}},
	"greta": {n = "그레타", f = "tower", c = "h", t = 2, l = [VB, "skill", 20], sk = {n = "불타는 묘지", t = "cluster", r = 44, d = 0.8, vuln = 25, vdur = 5, dot = 0.6, ddur = 4, fx = ["sigil", "c"]}},
	"celeste": {n = "셀레스트", f = "tower", c = "g", t = 2, l = [UD, "echo", 14], sk = {n = "대폭풍", t = "chain", k = 5, d = 1.7, fx = ["zap", "t"]}},
	"elva": {n = "엘바", f = "tower", c = "g", t = 3, l = [B, "skill", 45], sk = {n = "용염 강림", t = "cluster", r = 50, d = 2.7, dot = 0.5, ddur = 3, fx = ["pillar", "c", "firering", "c"]}},
	"aidan": {n = "아이단", f = "tower", c = "h", t = 3, l = [PLUS, "mgain", 18], sk = {n = "현자의 돌", t = "all", d = 0.6, vuln = 16, vdur = 6, gold = 1, fx = ["mcircle", "s", "sigil", "t"]}},
	"isolde": {n = "이졸데", f = "tower", c = "g", t = 4, l = [ROW, "skill", 32], sk = {n = "초신성", t = "all", d = 2.4, dot = 0.4, ddur = 3, fx = ["starfall", "c", "boom", "c"], tint = "ffd0c0"}},
	"solveig": {n = "솔베이그", f = "tower", c = "g", t = 4, l = [COL, "double", 22], sk = {n = "영원한 겨울", t = "all", d = 1.3, stun = 1.5, fx = ["nova", "c", "snowburst", "t"]}},
	# ── 숲의 일족 ──
	"elin": {n = "엘린", f = "grove", c = "r", t = 1, l = [U, "asp", 16], sk = {n = "숲의 일제 사격", t = "near", k = 4, d = 1.2, fx = ["spark", "t"], tint = "b8ff8a"}},
	"marit": {n = "마리트", f = "grove", c = "a", t = 1, l = [D, "crit", 16], sk = {n = "폭풍의 춤", t = "self", r = 48, d = 1.6, b = {asp = 30}, bdur = 3.0, fx = ["spin", "s"]}},
	"thea": {n = "테아", f = "grove", c = "s", t = 2, l = [UD, "regen", 1.4], sk = {n = "정령왕 강림", t = "ally", k = 2, heal = 4.2, fx = ["bloom", "e"]}},
	"thorn": {n = "토른", f = "grove", c = "h", t = 2, l = [F, "thorns", 30], sk = {n = "대지의 분노", t = "cluster", r = 40, d = 1.1, stun = 1.6, fx = ["root", "t"]}},
	"elias": {n = "엘리아스", f = "grove", c = "r", t = 3, l = [VB, "atk", 20], sk = {n = "천 개의 잎", t = "near", k = 6, d = 1.4, fx = ["leafstorm", "t"]}},
	"gwen": {n = "그웬", f = "grove", c = "s", t = 3, l = [PLUS, "mana", 16], sk = {n = "전설의 서사시", t = "allies", b = {asp = 28}, bdur = 5.0, mana = 10, fx = ["rune", "e"], tint = "b8ffb0"}},
	"oberon": {n = "오베론", f = "grove", c = "g", t = 4, l = [DIAG, "double", 25], sk = {n = "요정 왕국", t = "cluster", r = 66, d = 2.0, slow = 40, sdur = 4, heal = 1.4, team = 1, fx = ["starfall", "c", "bloom", "c"], tint = "b6ffb0"}},
	"freydis": {n = "프레이디스", f = "grove", c = "s", t = 4, l = [FB, "revive", 35], sk = {n = "봄의 귀환", t = "fallen", heal = 2.4, fx = ["resurrect", "e"]}},
	# ── 호수 성역 ──
	"emma": {n = "엠마", f = "lake", c = "s", t = 1, l = [F, "regen", 1.8], sk = {n = "만능 해독제", t = "ally", k = 1, heal = 5.0, fx = ["heal", "e"]}},
	"sigrid": {n = "시그리드", f = "lake", c = "r", t = 1, l = [U, "frost", 18], sk = {n = "눈보라 화살비", t = "cluster", r = 40, d = 1.6, slow = 35, sdur = 3, fx = ["snowburst", "c"]}},
	"haakon": {n = "하콘", f = "lake", c = "w", t = 2, l = [B, "hp", 20], sk = {n = "해신의 분노", t = "self", r = 52, d = 1.7, push = 30, slow = 30, sdur = 2, fx = ["nova", "s", "slam", "s"], tint = "7ab4ff"}},
	"aud": {n = "모이라", f = "lake", c = "h", t = 2, l = [D, "exec", 9], sk = {n = "정해진 파멸", t = "strong", k = 1, d = 5.0, delay = 2.5, vuln = 15, vdur = 3, fx = ["darkboom", "t"]}},
	"vivian": {n = "비비안", f = "lake", c = "s", t = 3, l = [F, "atk", 34], sk = {n = "성검 하사", t = "ally_strong", b = {atk = 70, crit = 20}, bdur = 6.0, shield = 3.0, fx = ["smite", "e"], tint = "c8e0ff"}},
	"theodore": {n = "테오도르", f = "lake", c = "g", t = 3, l = [UD, "mgain", 24], sk = {n = "크라켄의 촉수", t = "cluster", r = 54, d = 1.9, pull = 26, stun = 1.0, fx = ["tendril", "c"]}},
	"asta": {n = "아스타", f = "lake", c = "h", t = 4, l = [COL, "regen", 1.6], sk = {n = "하늘의 커튼", t = "all", d = 0.9, slow = 45, sdur = 4, shield = 1.6, team = 1, fx = ["beam", "t"], tint = "8affd8"}},
	"william": {n = "윌리엄", f = "lake", c = "r", t = 4, l = [FF, "cleave", 32], sk = {n = "해일 관통", t = "line", d = 3.2, push = 30, fx = ["lance", "l"]}},
	# ── 황금 길드 ──
	"karsten": {n = "카르스텐", f = "guild", c = "w", t = 1, l = [U, "atk", 16], sk = {n = "명검 단조", t = "me", b = {atk = 60}, bdur = 6.0, shield = 1.6, fx = ["collect", "s"]}},
	"nix": {n = "닉스", f = "guild", c = "a", t = 1, l = [F, "bounty", 30], sk = {n = "처형", t = "weak", k = 1, d = 2.4, kgold = 1, fx = ["thrust", "t"]}},
	"siri": {n = "셀마", f = "guild", c = "a", t = 2, l = [UD, "crit", 14], sk = {n = "불새의 춤", t = "near", k = 3, d = 1.6, fx = ["slash_red", "t"]}},
	"oscar": {n = "오스카", f = "guild", c = "r", t = 2, l = [F, "cleave", 26], sk = {n = "대포 일제사격", t = "cluster", r = 44, d = 2.3, fx = ["boom", "c"]}},
	"cecilia": {n = "세실리아", f = "guild", c = "r", t = 3, l = [FF, "atk", 18], sk = {n = "불사조 강하", t = "far", k = 1, r = 46, d = 2.8, dot = 0.5, ddur = 3, fx = ["meteor", "t"]}},
	"thorsten": {n = "토르스텐", f = "guild", c = "w", t = 3, l = [UD, "guard", 20], sk = {n = "부단장의 일갈", t = "allies", b = {arm = 25}, bdur = 5.0, taunt = 2.5, r = 90, shield = 0.8, fx = ["slam", "s", "collect", "e"]}},
	"richard": {n = "리처드", f = "guild", c = "w", t = 4, l = [VB, "exec", 14], sk = {n = "최후의 사냥", t = "strong", k = 1, d = 5.0, leap = 1, kgold = 2, fx = ["slash_gold", "t"]}},
	"ivar": {n = "이바르", f = "guild", c = "a", t = 4, l = [PLUS, "assist", 26], sk = {n = "천 개의 칼날", t = "self", r = 62, d = 0.9, hits = 4, fx = ["spin", "s", "slash2", "t"]}},
}

## 적. spr: "pfx:<시트>" 생물 또는 "char:<id>" 사람. p = 전력 점수(의뢰 구성에 쓰는 값), at = 서는 열(0 뒤 1 중간 2 앞)
const FOES := {
	"slime": {n = "슬라임", spr = "pfx:m_slime", c = "w", p = 8, at = 2, m = {hp = 0.95, atk = 0.7, spd = 0.6}, tr = "split", d = "쓰러지면 둘로 나뉨"},
	"slimelet": {n = "꼬마 슬라임", spr = "pfx:m_slime", c = "w", p = 3, at = 2, sc = 0.6, m = {hp = 0.32, atk = 0.45, spd = 0.7}},
	"rslime": {n = "용암 슬라임", spr = "pfx:m_slime_red", c = "w", p = 12, at = 2, m = {hp = 1.15, atk = 0.9, spd = 0.6}, tr = "boom", d = "쓰러지면 폭발"},
	"bat": {n = "박쥐", spr = "pfx:m_bat", c = "a", p = 9, at = 1, fly = 1, m = {hp = 0.7, atk = 0.75}, tr = "ls", d = "뒷줄을 습격 · 흡혈"},
	"frog": {n = "독개구리", spr = "pfx:m_frog", c = "r", p = 10, at = 1, m = {hp = 1.35, atk = 0.75, rng = 0.55}, sk = {n = "혀 채기", t = "far", k = 1, d = 1.4, pull = 120, stun = 0.6, fx = ["blunt", "t"]}, d = "맨 뒤 용병을 끌어옴"},
	"ghost": {n = "유령", spr = "pfx:m_ghost", c = "h", p = 11, at = 1, fly = 1, m = {hp = 0.95, atk = 1.0}, tr = "dodge", d = "공격을 35% 확률로 피함"},
	"eye": {n = "눈알 마물", spr = "pfx:m_eye", c = "r", p = 12, at = 0, fly = 1, m = {hp = 1.0, atk = 0.9}, sk = {n = "마비 광선", t = "strong", k = 1, d = 1.6, stun = 1.8, fx = ["zap", "t"]}, d = "가장 센 용병을 마비"},
	"jelly": {n = "해파리", spr = "pfx:m_jelly", c = "g", p = 13, at = 0, fly = 1, m = {hp = 1.05, atk = 1.0}, sk = {n = "방전", t = "chain", k = 4, d = 1.4, fx = ["zap", "t"]}, d = "번개가 옆으로 튐"},
	"snake": {n = "독사", spr = "pfx:m_snake", c = "w", p = 9, at = 2, m = {hp = 0.75, atk = 0.8, spd = 1.3}, tr = "venom", d = "물면 독이 쌓임"},
	"skull": {n = "불타는 해골", spr = "pfx:m_skull", c = "g", p = 13, at = 1, fly = 1, m = {hp = 1.0, atk = 0.95}, tr = "boom", d = "쓰러지면 폭발"},
	"wisp": {n = "도깨비불", spr = "pfx:m_wisp", c = "s", p = 11, at = 0, fly = 1, m = {hp = 0.8, atk = 0.9}, sk = {n = "혼불", t = "ally", k = 2, heal = 5.0, fx = ["heal", "e"]}, d = "동료를 치료"},
	"butterfly": {n = "환각 나비", spr = "pfx:m_butterfly", c = "s", p = 11, at = 0, fly = 1, m = {hp = 0.8, atk = 0.9}, sk = {n = "인분", t = "allies", b = {asp = 35, atk = 20}, bdur = 5.0, fx = ["bless", "e"]}, d = "동료를 흥분시킴"},
	# 사람
	"thug": {n = "산적", spr = "char:bart", c = "w", p = 9, at = 2, m = {hp = 0.95, atk = 0.95}},
	"brute": {n = "산적 두목", spr = "char:sven", c = "w", p = 15, at = 2, m = {hp = 1.4, atk = 1.15}, sk = {n = "내려찍기", t = "self", r = 44, d = 1.6, stun = 0.8, fx = ["hammer", "s"]}, d = "주변을 기절시킴"},
	"cutpurse": {n = "소매치기", spr = "char:kit", c = "a", p = 9, at = 1, m = {hp = 0.8, atk = 0.85}, tr = "purse", d = "쓰러뜨리면 +1G"},
	"poacher": {n = "밀렵꾼", spr = "char:robin", c = "r", p = 10, at = 0, m = {hp = 0.95, atk = 0.9}},
	"gunman": {n = "총잡이", spr = "char:gunnar", c = "r", p = 13, at = 0, m = {hp = 1.0, atk = 1.0}, sk = {n = "저격", t = "weak", k = 1, d = 2.6, fx = ["crit", "t"]}, d = "가장 약한 용병을 저격"},
	"deserter": {n = "탈영 기사", spr = "char:harald", c = "w", p = 13, at = 2, m = {hp = 1.3, atk = 0.85}, sk = {n = "방패 벽", t = "me", shield = 3.0, taunt = 2.5, r = 80, fx = ["block", "s"]}, d = "시선을 끌며 버팀"},
	"lancer": {n = "탈영 창병", spr = "char:karl", c = "w", p = 11, at = 2, m = {hp = 1.05, atk = 1.0}},
	"archer": {n = "탈영 궁수", spr = "char:percy", c = "r", p = 11, at = 0, m = {hp = 1.0, atk = 0.95}},
	"witch": {n = "화염 마녀", spr = "char:toby", c = "g", p = 14, at = 0, m = {hp = 1.05, atk = 1.05}, sk = {n = "불덩이", t = "cluster", r = 38, d = 2.2, fx = ["boom", "c"]}, d = "모여 있으면 함께 맞음"},
	"shaman": {n = "뿔 주술사", spr = "char:astrid", c = "s", p = 12, at = 0, m = {hp = 1.05, atk = 1.0}, sk = {n = "피의 북", t = "allies", b = {atk = 30}, bdur = 5.0, heal = 1.2, fx = ["bless", "e"]}, d = "동료 공격력을 올림"},
	# 우두머리
	"kingslime": {n = "슬라임 왕", spr = "pfx:m_slime_gold", c = "w", p = 60, at = 2, sc = 1.9, boss = 1, m = {hp = 6.0, atk = 1.5, spd = 0.6}, tr = "split4", sk = {n = "내리누르기", t = "self", r = 64, d = 1.5, stun = 0.8, fx = ["slam", "s"]}, d = "쓰러지면 슬라임 넷으로 나뉨"},
	"warlord": {n = "산적왕 브록", spr = "char:molly", c = "w", p = 60, at = 2, sc = 1.7, boss = 1, m = {hp = 5.0, atk = 1.8}, sk = {n = "쇠공 휘두르기", t = "self", r = 60, d = 1.8, push = 40, stun = 0.6, fx = ["hammer", "s"]}, d = "주변을 쓸어버림"},
	"queen": {n = "마녀 여왕", spr = "char:verona", c = "g", p = 60, at = 0, sc = 1.7, boss = 1, m = {hp = 4.6, atk = 1.6}, sk = {n = "유성우", t = "cluster", r = 60, d = 2.0, dot = 0.4, ddur = 3, fx = ["starfall", "c"]}, d = "모인 자리에 유성우"},
	"lichking": {n = "해골 군주", spr = "pfx:m_skull", c = "h", p = 60, at = 1, sc = 1.7, boss = 1, fly = 1, m = {hp = 5.2, atk = 1.7}, sk = {n = "망자 소환", t = "summon", s = "skull", k = 2, fx = ["portal", "s"]}, d = "불타는 해골을 계속 소환"},
	"baron": {n = "빚쟁이 대공", spr = "img:baron", c = "g", p = 90, at = 0, sc = 3.0, boss = 1, m = {hp = 8.5, atk = 2.1}, sk = {n = "이자 폭탄", t = "all", d = 1.1, vuln = 12, vdur = 4, fx = ["collect", "t"]}, d = "이자가 붙듯 모두에게 피해"},
}

## 의뢰 종류: 이름·적 후보(앞이 기본, 뒤로 갈수록 어려운 주에)·전장
## 싸우는 곳. s = 명당 칸 이름, e·v = 그 칸에 선 용병이 받는 힘(LINK 와 같은 종류), x = 의뢰 그림에 보일 자리, l = 불빛 [x, y, 색, 크기]
const MAPS := {
	"": {n = "성 앞 들판", s = "꽃밭", e = "hp", v = 25, x = 330, l = []},
	"cave": {n = "수정 동굴", s = "수정", e = "skill", v = 35, x = 196, l = [[222, 222, "ff7af0", 0.8], [288, 222, "6af4ff", 0.8], [390, 240, "6affd8", 0.4]]},
	"swamp": {n = "안개 늪", s = "연꽃", e = "regen", v = 2.5, x = 250, l = [[330, 246, "c8ffb0", 1.6]]},
	"canyon": {n = "붉은 협곡", s = "깃발", e = "atk", v = 20, x = 372, l = [[463, 224, "ffb04a", 1.1]]},
	"grave": {n = "달빛 묘지", s = "묘비", e = "revive", v = 25, x = 200, l = [[230, 232, "b07aff", 1.3], [430, 232, "b07aff", 1.3]]},
	"witch": {n = "버섯 숲", s = "룬", e = "mana", v = 40, x = 300, l = [[190, 196, "ffd070", 0.5], [242, 208, "ffd070", 0.5], [487, 188, "7affa0", 0.9], [465, 303, "a88aff", 1.0]]},
	"beach": {n = "노을 해변", s = "조개", e = "shield", v = 30, x = 380, l = [[250, 226, "ffd0a0", 1.5]]},
	"vault": {n = "대금업자 금고", s = "금화", e = "bounty", v = 40, x = 236, l = [[275, 208, "ffa03a", 1.0], [350, 236, "ffe27a", 0.9], [200, 232, "ffe27a", 0.9]]},
}

const THEMES := [
	{n = "슬라임 소탕", foes = ["slime", "slime", "rslime", "butterfly", "frog"], w = 1},
	{n = "산적단 토벌", map = "canyon", foes = ["thug", "cutpurse", "poacher", "brute", "gunman"], w = 1},
	{n = "박쥐 동굴", map = "cave", foes = ["bat", "bat", "snake", "eye", "ghost"], w = 1},
	{n = "늪지 정화", map = "swamp", foes = ["frog", "snake", "slime", "jelly", "butterfly"], w = 1},
	{n = "탈영병 추적", foes = ["lancer", "archer", "deserter", "shaman", "gunman"], w = 2},
	{n = "묘지 야경", map = "grave", foes = ["ghost", "skull", "wisp", "bat", "rslime"], w = 2},
	{n = "마녀 집회", map = "witch", foes = ["witch", "butterfly", "wisp", "thug", "shaman"], w = 3},
	{n = "심해의 손님", map = "beach", foes = ["jelly", "frog", "eye", "snake", "wisp"], w = 3},
]
const BOSS_WEEK := {2: "kingslime", 4: "warlord", 5: "queen", 6: "lichking", 7: "baron"}

## 의뢰 조건(보너스): 문구·보너스 골드
## 의뢰 날씨: 양쪽 모두에게 걸린다 (적용은 Battle._sky)
const SKIES := {
	"fog": {n = "안개", d = "원거리 사거리 -35%"},
	"frost": {n = "혹한", d = "공격 속도 -20%"},
	"moon": {n = "보름달", d = "치명타 +25%"},
	"fest": {n = "마나 바람", d = "마나 획득 +50%"},
}

const CLAUSES := {
	"fast": {t = "%d초 안 승리", v = 14, g = 3},
	"clean": {t = "전원 생존", v = 0, g = 4},
	"few": {t = "%d명 이하 출전", v = 0, g = 4},
}

## 술집 손님: 2~6주 둘째 날에 찾아와 거래를 건다. 효과는 Run.guest_take 가 처리
const GUESTS := {
	"gambler": {n = "떠돌이 도박꾼", spr = "char:jonathan", say = "동전 한 번 던져 보겠나?", t = "절반 확률로 %dG 받음"},
	"scout": {n = "용병 소개꾼", spr = "char:finn", say = "쓸 만한 녀석을 하나 아는데.", t = "무작위 레어 용병 합류"},
	"trainer": {n = "은퇴한 교관", spr = "char:brynhild", say = "저 녀석, 싹수가 보이는군.", t = "%s ★%d 승급"},
	"seer": {n = "점쟁이", spr = "char:olaf", say = "귀한 얼굴들이 보인다네...", t = "오늘 상점 전부 레어 이상"},
	"pawn": {n = "전당포 주인", spr = "char:leo", say = "이번 주만 빌려주지.", t = "%s — %s"},
	"drunk": {n = "술 취한 손님", spr = "char:atle", say = "한 잔 사면 친구들을 불러 주지!", t = "오늘 리롤 5번 무료"},
	"forger": {n = "장부 위조꾼", spr = "char:edda", say = "숫자 하나쯤 고쳐도 모를걸.", t = "이번 주 빚 -%dG · 들키면 +%dG (셋 중 하나)"},
	"noble": {n = "심심한 귀족", spr = "char:winston", say = "오늘 전투에 걸겠네. 자네는?", t = "오늘 이기면 +%dG · 지면 -%dG"},
}

const RELICS := {
	"war_drum": {n = "전쟁 북", d = "첫 6초 공격 속도 +30%"},
	"hero_sword": {n = "용사의 검", d = "앞줄 공격력 +22%"},
	"hawk_eye": {n = "매의 눈", d = "뒷줄 치명타 +20%"},
	"golden_grail": {n = "황금 성배", d = "의뢰 성공 때 +2G"},
	"stone_heart": {n = "돌 심장", d = "모두 체력 +15%"},
	"frost_crown": {n = "서리 왕관", d = "첫 8초 적 공격 속도 -25%"},
	"lucky_coin": {n = "행운의 동전", d = "날마다 첫 리롤 2번 무료"},
	"guild_ledger": {n = "이중 장부", d = "앞으로 갚을 빚 -12%"},
	"treasure_map": {n = "보물 지도", d = "위험 의뢰 보수 +4G"},
	"merchant_seal": {n = "상인의 인장", d = "용병을 산 값 그대로 팜"},
	"mana_chalice": {n = "마나 성배", d = "시작 마나 +18"},
	"star_dust": {n = "별가루", d = "스킬 위력 +25%"},
	"aegis": {n = "이지스", d = "용병마다 첫 3번 피해 절반"},
	"royal_seal_box": {n = "왕실 추천장", d = "상점 등급이 한 레벨 높게 나옴"},
	"estate_deed": {n = "막사 증축", d = "출전 인원 +1"},
	"contract": {n = "고용 계약서", d = "상점 칸 +1"},
	"mason_hammer": {n = "튼튼한 붕대", d = "치료비 없음"},
	"assassin_mask": {n = "암살자 가면", d = "처치하면 마나 +25"},
	"knight_shield": {n = "기사의 방패", d = "앞줄 시작 보호막 20%"},
	"ranger_quiver": {n = "사냥꾼 화살통", d = "4번째 공격마다 2배"},
	"hexer_doll": {n = "저주 인형", d = "지속 피해·감속 +60%"},
	"gunner_keg": {n = "화약통", d = "스킬 범위 +25%"},
	"support_harp": {n = "치유의 하프", d = "회복·보호막 +40%"},
	"warrior_banner": {n = "맹세의 깃발", d = "켜진 인연마다 모두 공격력 +3%"},
	"north_horn": {n = "북방 뿔피리", d = "동료가 쓰러질 때마다 공격력 +15%"},
	"lake_pearl": {n = "호수의 진주", d = "체력 절반 아래로 처음 떨어지면 18% 회복"},
	"red_orb": {n = "외톨이 구슬", d = "인연을 못 받은 용병 공격력·체력 +25%"},
	"green_orb": {n = "소수 정예", d = "빈 자리 하나마다 모두 공격력 +10%"},
	"compass": {n = "지관의 나침반", d = "명당 칸 효과 2배"},
	"blue_orb": {n = "거울 구슬", d = "인연 효과 +30%"},
}

var chars: Dictionary
var pfx: Dictionary

func _init() -> void:
	chars = _json("res://data/chars.json")
	pfx = _json("res://data/pfx.json")

func _json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))

func ids_by_tier(t: int) -> Array:
	return UNITS.keys().filter(func(k): return UNITS[k].t == t)

# ── 문구 ──
func num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v

func link_value(id: String, star: int, mul := 1.0) -> float:
	var v: float = UNITS[id].l[2] * LINK_MUL[star] * mul
	return snappedf(v, 0.1) if v < 10 else roundf(v)

func link_text(id: String, star: int, mul := 1.0) -> String:
	return LINK[UNITS[id].l[1]] % num(link_value(id, star, mul))

const _WHO := {
	"near": "가까운 적", "far": "가장 먼 적", "weak": "가장 약한 적", "strong": "가장 튼튼한 적", "cluster": "적이 모인 곳", "chain": "적",
	"self": "주변 적", "all": "모든 적", "line": "한 줄의 적", "me": "자신", "ally": "가장 다친 동료", "ally_strong": "가장 센 동료", "allies": "모든 아군",
	"fallen": "쓰러진 동료 1명 부활(체력 50%)", "summon": "",
}

## 스킬 설명 — atk 를 주면 실제 수치로
func skill_text(sk: Dictionary, atk := 0.0, power := 1.0) -> String:
	var o: Array[String] = []
	var val := func(m: float) -> String: return num(roundf(m * atk * power)) if atk > 0 else "공격력 ×%s" % num(m)
	var who: String = _WHO[sk.t]
	if sk.get("k", 1) > 1 and sk.t in ["near", "ally", "chain"]:
		who += " %d명" % sk.k
	var team: bool = sk.has("team")
	if sk.has("leap"): o.append("%s에게 돌진" % who)
	if sk.has("d"):
		var hit := "%s 피해" % val.call(sk.d)
		if sk.get("hits", 1) > 1: hit += " %d번" % sk.hits
		if sk.has("delay"): hit = "%s초 뒤 %s" % [num(sk.delay), hit]
		o.append(hit if sk.has("leap") else "%s에 %s" % [who, hit])
	if sk.has("exec"): o.append("체력 %d%% 이하면 처형" % sk.exec)
	if sk.has("dot"): o.append("%d초간 초당 %s" % [sk.ddur, val.call(sk.dot)])
	if sk.has("stun"): o.append("기절 %s초" % num(sk.stun))
	if sk.has("slow"): o.append("감속 %d%% %d초" % [sk.slow, sk.sdur])
	if sk.has("vuln"): o.append("받는 피해 +%d%% %d초" % [sk.vuln, sk.vdur])
	if sk.has("push"): o.append("밀쳐냄")
	if sk.has("pull"): o.append("끌어당김")
	var mine := "아군 모두 " if team else ("" if sk.has("d") else who + " ")
	if sk.t == "fallen": o.append(_WHO.fallen + " · 없으면 아군 모두 %s 회복" % val.call(sk.heal))
	elif sk.has("heal"): o.append("%s%s 회복" % [mine if team or not sk.has("d") else "자신 ", val.call(sk.heal)])
	if sk.has("shield"): o.append("%s보호막 %s" % [mine if o.is_empty() or team else "", val.call(sk.shield)])
	if sk.has("b"):
		var names := {atk = "공격력", asp = "공격 속도", ls = "흡혈", crit = "치명타", arm = "방어"}
		var bs: Array[String] = []
		for k in sk.b: bs.append("%s +%d%%" % [names[k], sk.b[k]])
		o.append("%s%s초간 %s" % [mine if o.is_empty() else "", num(sk.bdur), "·".join(bs)])
	if sk.has("mana"): o.append("마나 +%d" % sk.mana)
	if sk.has("taunt"): o.append("주변 적 도발 %s초" % num(sk.taunt))
	if sk.has("gold"): o.append("+%dG (전투마다 최대 3G)" % sk.gold)
	if sk.has("kgold"): o.append("처치하면 +%dG" % sk.kgold)
	if sk.has("reset"): o.append("처치하면 마나 가득")
	if sk.t == "summon": o.append("%s %d마리 소환" % [FOES[sk.s].n, sk.k])
	return " · ".join(o)

func faction_text(f: String, tier: int) -> String:
	return FAC[f].t % FAC[f].v[tier]
