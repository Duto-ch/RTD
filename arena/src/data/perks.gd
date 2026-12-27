class_name Perks
## 특성: 레벨이 오를 때 셋 중 하나. 효과는 sim.gd 가 unit.has("이름") 으로 읽는다. cls 가 있으면 그 직업 전용(비기)
const LIST := {
	"tough": {"name": "강철 체력", "desc": "최대 체력 +22%", "icon": "heart"},
	"sharp": {"name": "날 세우기", "desc": "공격력 +16%", "icon": "swords"},
	"quick": {"name": "빠른 손", "desc": "공격 속도 +16%", "icon": "spark"},
	"leech": {"name": "피의 맛", "desc": "준 피해의 14% 회복", "icon": "potion"},
	"opener": {"name": "선제 일격", "desc": "첫 공격이 세 배로 들어감", "icon": "star"},
	"execute": {"name": "마무리꾼", "desc": "체력 35% 아래 적에게 피해 +45%", "icon": "target"},
	"giant": {"name": "거인 사냥", "desc": "나보다 체력이 많은 적에게 피해 +24%", "icon": "fist"},
	"avenger": {"name": "복수심", "desc": "아군이 쓰러질 때마다 공격력 +22%", "icon": "swords"},
	"undying": {"name": "불굴", "desc": "한 번, 쓰러질 피해를 버티고 1.5초 무적", "icon": "shield"},
	"thorns": {"name": "가시 갑옷", "desc": "맞은 근접 피해의 25%를 되돌려 줌", "icon": "shield"},
	"ready": {"name": "예열", "desc": "기력 60으로 시작", "icon": "spark"},
	"flow": {"name": "흐름", "desc": "기력이 30% 빨리 참", "icon": "spark"},
	"hunter": {"name": "사냥꾼의 발", "desc": "이동 속도 +25%, 쓰러뜨리면 기력 +50", "icon": "boot"},
	"regen": {"name": "재생", "desc": "매초 최대 체력의 1.3% 회복", "icon": "potion"},
	"burst": {"name": "마지막 불꽃", "desc": "쓰러질 때 크게 폭발", "icon": "spark"},
	"guardian": {"name": "수호", "desc": "가까운 아군이 받는 피해 -14%", "icon": "shield"},
	"star": {"name": "인기인", "desc": "환호를 두 배로 얻고 치명타 +10%", "icon": "horn"},
	"chill": {"name": "얼음 손끝", "desc": "공격이 적을 느리게 만듦", "icon": "spark"},
	# 비기 (직업 전용)
	"x_guard": {"cls": "guard", "name": "비기: 철옹성", "desc": "도발 범위 +50%, 도발 중 피해 절반", "icon": "crown"},
	"x_sword": {"cls": "sword", "name": "비기: 태풍의 눈", "desc": "회오리가 적을 끌어당기고 오래감", "icon": "crown"},
	"x_berserk": {"cls": "berserk", "name": "비기: 광기", "desc": "포효 중 쓰러지지 않음", "icon": "crown"},
	"x_spear": {"cls": "spear", "name": "비기: 되돌이 창", "desc": "돌격 후 한 번 더 돌격", "icon": "crown"},
	"x_hammer": {"cls": "hammer", "name": "비기: 여진", "desc": "강타 뒤 땅이 한 번 더 울림", "icon": "crown"},
	"x_monk": {"cls": "monk", "name": "비기: 무아지경", "desc": "백열권 중 무적", "icon": "crown"},
	"x_rogue": {"cls": "rogue", "name": "비기: 연쇄 암살", "desc": "도약으로 쓰러뜨리면 바로 다시 도약", "icon": "crown"},
	"x_duelist": {"cls": "duelist", "name": "비기: 완벽한 응수", "desc": "응수 피해가 두 배", "icon": "crown"},
	"x_archer": {"cls": "archer", "name": "비기: 폭풍 화살", "desc": "화살비 범위와 시간 +50%", "icon": "crown"},
	"x_crossbow": {"cls": "crossbow", "name": "비기: 못 박기", "desc": "대철시에 맞으면 1초 기절", "icon": "crown"},
	"x_bomber": {"cls": "bomber", "name": "비기: 불꽃놀이", "desc": "폭탄 네 개 더", "icon": "crown"},
	"x_trapper": {"cls": "trapper", "name": "비기: 쌍갈고리", "desc": "두 명을 한꺼번에 끌어옴", "icon": "crown"},
	"x_pyro": {"cls": "pyro", "name": "비기: 용암 지대", "desc": "운석 자리가 4초 동안 불탐", "icon": "crown"},
	"x_cryo": {"cls": "cryo", "name": "비기: 절대 영도", "desc": "눈보라가 끝날 때 다시 얼림", "icon": "crown"},
	"x_storm": {"cls": "storm", "name": "비기: 뇌신", "desc": "낙뢰 네 번 더", "icon": "crown"},
	"x_priest": {"cls": "priest", "name": "비기: 부활", "desc": "경기마다 한 번, 성역이 쓰러진 아군을 일으킴", "icon": "crown"},
	"x_bard": {"cls": "bard", "name": "비기: 열광의 무대", "desc": "앙코르가 환호도 60 채움", "icon": "crown"},
	"x_necro": {"cls": "necro", "name": "비기: 군단", "desc": "해골 한 명 더, 해골 체력 +50%", "icon": "crown"},
}

static func pool(cls: String, owned: Array) -> Array:
	return LIST.keys().filter(func(k): return not k in owned and LIST[k].get("cls", cls) == cls)

## 셋 뽑기. 4레벨부터 비기가 후보에 섞이고, 5레벨은 비기 확정
static func draw(rng: RandomNumberGenerator, cls: String, owned: Array, level: int) -> Array:
	var own: Array = ["x_" + cls].filter(func(k): return LIST.has(k) and not k in owned)
	var p: Array = pool(cls, owned).filter(func(k): return not k in own)
	# 원거리에게 쓸모없는 가시 갑옷은 후보에서 뺀다
	if Classes.LIST[cls].kind != "melee": p.erase("thorns")
	var out: Array = []
	if level >= 5 or (level == 4 and rng.randf() < 0.5): out.append_array(own)
	while out.size() < 3 and p.size() > 0:
		out.append(p.pop_at(rng.randi() % p.size()))
	return out
