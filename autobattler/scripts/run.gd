class_name Run
extends RefCounted
## 판 규칙: 상점·의뢰·정산·수금·유물. 화면과 봇이 같은 함수를 쓴다.
## 흐름(phase): start(창단 고르기) → contract(의뢰) → prep(배치) → [전투] → settle(정산) → … 3일마다 collect(수금) → relic(담보물) → 다음 주 … → clear / over

const WEEKS := 7
const COLS := 3
const ROWS := 4
const BENCH := 8
const DEBT := [0, 9, 16, 26, 37, 50, 65, 300]  # 7주차는 갚을 수 없는 액수 — 대공을 이겨야 끝난다
const PAY := [0, 8, 10, 12, 15, 18, 21, 25]
const LEVEL_COST := {3: 5, 4: 8, 5: 12, 6: 18, 7: 26}
const ODDS := {3: [75, 25, 0, 0], 4: [58, 34, 8, 0], 5: [42, 38, 18, 2], 6: [30, 36, 27, 7], 7: [20, 32, 33, 15], 8: [13, 26, 36, 25], 9: [8, 20, 37, 35]}
const RISK := [{n = "안전", pay = 0.7, pow = 0.84}, {n = "보통", pay = 1.0, pow = 1.0}, {n = "위험", pay = 1.4, pow = 1.17}]

var rng := RandomNumberGenerator.new()
var phase := "start"
var week := 1
var day := 1
var gold := 6
var slots := 3
var units: Array = []  # {uid, id, star, c, r}  c = -1 이면 대기석 r 번
var shop: Array = []   # 용병 id 또는 ""
var locked := false
var rerolls := 0  # 오늘 돌린 횟수
var relics: Array = []
var offers: Array = []  # 창단 후보 또는 유물 후보
var contracts: Array = []
var contract: Dictionary = {}
var rate := 0  # 이자율(난이도)
var next_uid := 1
var owed := 0       # 지난주에 외상한 몫 (이번 주 빚에 더해짐)
var guest := {}     # 오늘 찾아온 손님 {k, cost, n, id}
var met: Array = []  # 이번 판에 만난 손님
var lent := ""      # 이번 주만 빌린 유물
var bet := 0        # 오늘 전투에 건 돈
var owed_next := 0  # 이번 주에 외상한 몫 (다음 주 빚에 더해짐)
var log_ := {wins = 0, losses = 0, earned = 0, paid = 0, best = "", kills = 0, spent = 0}
var last := {}  # 마지막 정산
var encored := 0  # 마지막으로 연장전을 치른 주
var bonuses := 0  # 이번 전투에서 성과급을 준 횟수

static func create(seed_: int, rate_ := 0) -> Run:
	var r := Run.new()
	r.rng.seed = seed_; r.rate = rate_
	var t2: Array = DB.ids_by_tier(2); r._shuffle(t2)
	for i in 3:
		var a: String = t2[i]
		var mates := DB.ids_by_tier(1).filter(func(k): return DB.UNITS[k].f == DB.UNITS[a].f)
		r.offers.append([a, mates[r.rng.randi() % mates.size()]])
	return r

func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1); var x = a[i]; a[i] = a[j]; a[j] = x

func has(relic: String) -> bool: return relic in relics or relic == lent
func active_relics() -> Array: return relics + [lent] if lent else relics
func battle_no() -> int: return (week - 1) * 3 + day - 1
func max_slots() -> int: return slots + (1 if has("estate_deed") else 0)
func board() -> Array: return units.filter(func(u): return u.c >= 0)
func bench() -> Array: return units.filter(func(u): return u.c < 0)
func unit_at(c: int, r: int):
	for u in units: if u.c == c and u.r == r: return u
	return null

func pick_start(i: int) -> void:
	for id in offers[i]: add_unit(id)
	auto_place()
	offers = []; new_day()

# ── 하루 시작 ──
func new_day() -> void:
	phase = "contract"; rerolls = 0
	if not locked: _fill_shop()
	else:
		for i in shop.size(): if shop[i] == "": shop[i] = _roll_id()
	locked = false
	_make_contracts()
	if day == 2 and week in range(2, WEEKS) and rng.randf() < 0.75: _invite()

# ── 술집 손님 ──
func _invite() -> void:
	var ks := DB.GUESTS.keys().filter(func(k): return k not in met); _shuffle(ks)
	for k in ks:
		var g := {k = k, cost = 0, n = 0, id = ""}
		match k:
			"gambler": g.cost = 4 + week; g.n = int(g.cost * 2.25)
			"scout":
				if free_bench() < 0: continue
				g.cost = 3
			"trainer":
				var us := board().filter(func(u): return u.star == 1 and DB.UNITS[u.id].t <= 2)
				if us.is_empty(): continue
				us.sort_custom(func(a, b): return power(a) > power(b)); g.id = us[0].id; g.n = us[0].uid; g.cost = 5
			"seer", "drunk": g.cost = 2
			"pawn": g.id = DB.RELICS.keys().filter(func(r): return r not in relics and r not in ["guild_ledger", "contract", "estate_deed"])[rng.randi() % 20]; g.cost = 2 + week / 2
			"forger": g.n = maxi(3, roundi(due() * 0.2))
			"noble": g.n = 3 + week
		guest = g; met.append(k); phase = "guest"; return

func guest_text() -> String:
	var t: String = DB.GUESTS[guest.k].t
	match guest.k:
		"gambler": return t % guest.n
		"trainer": return t % [DB.UNITS[guest.id].n, 2]
		"pawn": return t % [DB.RELICS[guest.id].n, DB.RELICS[guest.id].d]
		"forger", "noble": return t % [guest.n, guest.n]
	return t

## 거래를 받아들인다. 결과 글을 돌려준다 (돈이 모자라면 "")
func guest_take() -> String:
	if gold < guest.cost: return ""
	gold -= guest.cost; phase = "contract"
	match guest.k:
		"gambler":
			if rng.randf() < 0.5: gold += guest.n; return "앞면! +%dG" % guest.n
			return "뒷면... %dG 날림" % guest.cost
		"scout":
			var ids: Array = DB.ids_by_tier(3); var id: String = ids[rng.randi() % ids.size()]; add_unit(id); return "%s 합류" % DB.UNITS[id].n
		"trainer":
			for u in units: if u.uid == guest.n: u.star += 1; _merge(u); break
			return "%s ★2" % DB.UNITS[guest.id].n
		"seer":
			for i in shop.size(): var ids: Array = DB.ids_by_tier(4 if rng.randf() < 0.2 else 3); shop[i] = ids[rng.randi() % ids.size()]
			return "상점에 귀한 얼굴들"
		"pawn": lent = guest.id; return "%s 대여" % DB.RELICS[lent].n
		"drunk": rerolls = -5; return "왁자지껄 — 리롤 5번 무료"
		"forger":
			var caught := rng.randf() < 1 / 3.0; owed += guest.n if caught else -guest.n
			return "들켰다! 빚 +%dG" % guest.n if caught else "감쪽같다 — 빚 -%dG" % guest.n
		"noble": bet = guest.n; return "내기 성립"
	return ""

func guest_refuse() -> void: phase = "contract"

func shop_size() -> int: return 5 + (1 if has("contract") else 0)

func _roll_id() -> String:
	var lv := mini(9, slots + (1 if has("royal_seal_box") else 0))
	var x := rng.randi() % 100
	var tier := 1
	for t in 4:
		x -= ODDS[lv][t]
		if x < 0: tier = t + 1; break
	var ids: Array = DB.ids_by_tier(tier)
	return ids[rng.randi() % ids.size()]

func _fill_shop() -> void:
	shop = []
	for i in shop_size(): shop.append(_roll_id())

# ── 상점 ──
func reroll_cost() -> int: return 0 if rerolls < (2 if has("lucky_coin") else 0) else 1

func reroll() -> bool:
	if gold < reroll_cost(): return false
	gold -= reroll_cost(); rerolls += 1; locked = false; _fill_shop(); return true

func can_buy(i: int) -> String:
	if shop[i] == "": return "품절"
	if gold < DB.COST[DB.UNITS[shop[i]].t]: return "골드 부족"
	if free_bench() < 0 and units.filter(func(u): return u.id == shop[i] and u.star == 1).size() < 2: return "대기석 가득"
	return ""

## 사면 {uid, merged} 을 돌려준다 (못 사면 {})
func buy(i: int) -> Dictionary:
	if can_buy(i) != "": return {}
	var id: String = shop[i]
	gold -= DB.COST[DB.UNITS[id].t]; log_.spent += DB.COST[DB.UNITS[id].t]; shop[i] = ""
	return add_unit(id)

func free_bench() -> int:
	for r in BENCH: if unit_at(-1, r) == null: return r
	return -1

func add_unit(id: String) -> Dictionary:
	var u := {uid = next_uid, id = id, star = 1, c = -1, r = maxi(0, free_bench())}
	next_uid += 1; units.append(u)
	return _merge(u)

## 같은 용병 셋이 모이면 별 승급 (이어서 또 모이면 한 번 더)
func _merge(u: Dictionary) -> Dictionary:
	var res := {uid = u.uid, merged = 0}
	while true:
		var same := units.filter(func(v): return v.id == u.id and v.star == u.star)
		if same.size() < 3 or u.star >= 3: break
		same.sort_custom(func(a, b): return a.c > b.c)  # 필드에 있는 쪽이 남는다
		var keep: Dictionary = same[0]
		for v in same.slice(1, 3): units.erase(v)
		keep.star += 1; u = keep; res = {uid = keep.uid, merged = keep.star}
	return res

func sell_value(u: Dictionary) -> int:
	var full: int = DB.COST[DB.UNITS[u.id].t] * int(pow(3, u.star - 1))
	return full if has("merchant_seal") else maxi(1, int(ceil(full * 0.6)))

func sell(uid: int) -> int:
	for u in units:
		if u.uid == uid:
			var v := sell_value(u); gold += v; units.erase(u); return v
	return 0

func level_cost() -> int: return LEVEL_COST.get(slots, 0)

func level_up() -> bool:
	if level_cost() == 0 or gold < level_cost(): return false
	gold -= level_cost(); slots += 1; return true

## 옮기기: 비었으면 이동, 있으면 자리 바꿈. 안 되면 이유
func move(uid: int, c: int, r: int) -> String:
	var u = null
	for v in units: if v.uid == uid: u = v
	if u == null: return "없음"
	var o = unit_at(c, r)
	if c >= 0 and u.c < 0 and o == null and board().size() >= max_slots(): return "출전 인원 가득 (%d명)" % max_slots()
	if o: o.c = u.c; o.r = u.r
	u.c = c; u.r = r
	return ""

## 빈자리를 계열에 맞게 채움 (봇·'자동 배치' 버튼)
func auto_place() -> void:
	var wait := bench()
	wait.sort_custom(func(a, b): return power(a) > power(b))
	for u in wait:
		if board().size() >= max_slots(): return
		var want: int = {"w": 2, "a": 1, "r": 0, "g": 0, "h": 1, "s": 0}[DB.UNITS[u.id].c]
		var best := Vector2i(-1, -1); var bs := -INF
		for c in COLS: for r in ROWS:
			if unit_at(c, r) != null: continue
			u.c = c; u.r = r
			var s := formation_score() - absi(c - want) * 9.0 - absf(r - 1.5) * 0.5
			if s > bs: bs = s; best = Vector2i(c, r)
		u.c = best.x; u.r = best.y

func power(u: Dictionary) -> float: return DB.TIER_MUL[DB.UNITS[u.id].t] * DB.STAR_MUL[u.star]

## 이어진 인연의 대략적인 값
func formation_score() -> float:
	var team := board(); var s := 0.0
	for l in Battle.links_of(team): s += 6.0 + minf(12.0, l[3] * 0.3)
	return s

# ── 의뢰 ──
func _make_contracts() -> void:
	contracts = []
	if week == WEEKS and day == 3:
		contracts = [_boss_contract("baron", 2)]
		return
	var themes := DB.THEMES.filter(func(t): return t.w <= week)
	_shuffle(themes)
	for risk in 3:
		if risk == 2 and day == 3 and DB.BOSS_WEEK.has(week): contracts.append(_boss_contract(DB.BOSS_WEEK[week], 2)); continue
		contracts.append(_contract(themes[risk % themes.size()], risk))

func _scale(risk: int) -> Vector2:
	var n := battle_no()
	var p: float = RISK[risk].pow * (1 + 0.01 * rate)
	return Vector2((1.0 + n * 0.12) * p, (1.0 + n * 0.08) * p)  # 체력, 공격력

func pay_of(risk: int) -> int:
	return int(round(PAY[week] * RISK[risk].pay)) + (4 if risk == 2 and has("treasure_map") else 0)

func _contract(theme: Dictionary, risk: int) -> Dictionary:
	var n := battle_no()
	var budget: float = (25.0 + n * 3.1) * [0.88, 1.0, 1.14][risk]
	var pool: Array = theme.foes.slice(0, mini(5, 2 + (n + risk * 2) / 3))
	var foes := []; var taken := {}
	var sc := _scale(risk)
	while budget > 4 and foes.size() < 10:
		var k: String = pool[rng.randi() % pool.size()]
		var p: float = DB.FOES[k].p
		if p > budget + 3 and foes.size() >= 2: break
		budget -= p; _put(foes, taken, k, sc)
	var c := {n = theme.n, risk = risk, foes = foes, pay = pay_of(risk), clause = "", extra = "", sky = "", map = theme.get("map", ""), spots = _spots()}
	if rng.randf() < 0.65:
		c.clause = ["fast", "clean", "few"][rng.randi() % 3]
	if risk == 2 and rng.randf() < 0.45:
		var ids: Array = DB.ids_by_tier(clampi(1 + week / 2, 2, 4)); c.extra = ids[rng.randi() % ids.size()]
	elif week > 1 and rng.randf() < 0.4: c.sky = DB.SKIES.keys()[rng.randi() % DB.SKIES.size()]  # 덤과 날씨는 카드 한 줄을 나눠 씀
	return c

func _boss_contract(boss: String, risk: int) -> Dictionary:
	var sc := _scale(1); var foes := []; var taken := {}
	_put(foes, taken, boss, sc, 1)
	var minions: Array = {"kingslime": ["slime"], "warlord": ["thug", "poacher"], "queen": ["witch", "butterfly"], "lichking": ["ghost", "wisp"], "baron": ["deserter", "gunman", "shaman"]}[boss]
	for i in mini(6, 1 + week / 2 + (2 if boss == "baron" else 0)): _put(foes, taken, minions[i % minions.size()], sc)
	return {n = "현상수배: %s" % DB.FOES[boss].n if boss != "baron" else "마지막 담판", risk = risk, foes = foes, pay = int(PAY[week] * 1.7), clause = "", extra = "relic" if boss != "baron" else "", boss = boss,
		map = {"kingslime": "swamp", "warlord": "canyon", "queen": "witch", "lichking": "grave", "baron": "vault"}[boss], spots = _spots()}

## 명당 칸: 전장마다 두 자리. 거기 선 용병만 그 장소의 힘을 받음
func _spots() -> Array:
	var cells := range(COLS * ROWS); var a: int = cells.pop_at(rng.randi() % cells.size()); var z: int = cells[rng.randi() % cells.size()]
	return [[a / ROWS, a % ROWS], [z / ROWS, z % ROWS]]

func map_key(c: Dictionary) -> String: return c.get("map", "")
func spot_value(c: Dictionary) -> float: return DB.MAPS[map_key(c)].v * (2 if has("compass") else 1)
func on_spot(c: int, r: int) -> bool: return [c, r] in contract.get("spots", [])

func _put(foes: Array, taken: Dictionary, k: String, sc: Vector2, row := -1) -> void:
	var at: int = DB.FOES[k].at
	for c in [at, 1, 0 if at == 2 else 2, 2 - at if at != 1 else 0]:
		var rows := range(ROWS).filter(func(r): return not taken.has(Vector2i(c, r)))
		if rows.is_empty(): continue
		var r: int = row if row >= 0 else rows[rng.randi() % rows.size()]
		taken[Vector2i(c, r)] = 1
		if DB.FOES[k].has("boss"): taken[Vector2i(c, r + 1)] = 1
		foes.append({k = k, c = c, r = r, hp = sc.x, atk = sc.y})
		return

func choose(i: int) -> void:
	contract = contracts[i]; phase = "prep"

func clause_text(c: Dictionary) -> String:
	if c.clause == "": return ""
	var d: Dictionary = DB.CLAUSES[c.clause]
	var v: int = few_limit() if c.clause == "few" else d.v
	return (d.t % v if "%" in d.t else d.t)

func few_limit() -> int: return maxi(2, max_slots() - 1)

# ── 전투·정산 ──
func make_battle(seed_ := -1) -> Battle:
	var b := Battle.new(); bonuses = 0
	var m: Dictionary = DB.MAPS[map_key(contract)]
	var team := board().map(func(u): return u.merged({spot = [m.e, spot_value(contract)]}) if on_spot(u.c, u.r) else u)
	b.setup(team, contract.foes, active_relics() + [contract.get("sky", "")], seed_ if seed_ >= 0 else rng.randi(), max_slots())
	return b

## 성과급: 전투 중 돈을 주면 그 용병이 바로 스킬을 쓴다. 한 전투에서 줄 때마다 1G씩 비싸짐
func bonus_cost() -> int: return 1 + bonuses
func pay_bonus(u: Battle.U) -> String:
	if u.side != 0 or not u.alive: return "우리 용병만"
	if u.mana >= u.mmax or u.cast >= 0: return "이미 스킬 준비됨"
	if gold < bonus_cost(): return "골드 부족"
	gold -= bonus_cost(); log_.spent += bonus_cost(); bonuses += 1; u.mana = u.mmax
	return ""

## 전투 결과를 돈으로. 줄마다 [이름, 금액]
func settle(b: Battle) -> Dictionary:
	var lines := []
	var win := b.win
	if win: lines.append(["의뢰 보수", contract.pay])
	elif contract.has("encore"): lines.append(["연장전 패배", 0])
	else: lines.append(["선금 (처치 %d%%)" % roundi(b.kill_ratio() * 100), int(contract.pay * 0.5 * b.kill_ratio())])
	if win:
		log_.wins += 1
		var ok := false
		match contract.clause:
			"fast": ok = b.t <= DB.CLAUSES.fast.v
			"clean": ok = b.fallen() == 0
			"few": ok = board().size() <= few_limit()
		if ok: lines.append(["조건 달성", DB.CLAUSES[contract.clause].g + week / 2])
		var g := Battle.fac_tier(Battle.factions_of(board()).get("guild", 0))
		if g >= 0: lines.append(["길드 배당", DB.FAC.guild.v[g]])
		if has("golden_grail"): lines.append(["황금 성배", 2])
	else: log_.losses += 1
	if b.gold > 0: lines.append(["전리품", b.gold])
	if bet: lines.append(["귀족과 내기", bet if win else -bet]); bet = 0
	if b.fallen() > 0 and not has("mason_hammer"): lines.append(["치료비 (%d명)" % b.fallen(), -b.fallen()])
	var sum := 0
	for l in lines: sum += l[1]
	sum = maxi(0, sum)
	gold += sum; log_.earned += sum
	for u in b.us: if u.side == 0: log_.kills += u.kills
	last = {win = win, lines = lines, sum = sum, extra = contract.extra if win else "", time = b.t}
	phase = "settle"
	if last.extra != "" and last.extra != "relic" and free_bench() >= 0: add_unit(last.extra)
	return last

func due(w := week) -> int:
	return int(round(DEBT[w] * (1 + 0.02 * rate) * (0.88 if has("guild_ledger") else 1.0))) + (owed if w == week else owed_next if w == week + 1 else 0)

## 외상: 한 주에 한 번, 지금 돈을 받고 다음 주 빚에 이자까지 얹는다. 갚을 날이 없는 6주차부터는 안 됨
func loan() -> int: return 4 + week * 2
func loan_owed() -> int: return ceili(loan() * 1.35)
func can_borrow() -> bool: return owed_next == 0 and week < WEEKS - 1 and phase == "prep"
func borrow() -> bool:
	if not can_borrow(): return false
	owed_next = loan_owed(); gold += loan(); return true

## 정산 화면을 닫을 때
## 연장전: 이긴 날, 받은 돈을 통째로 걸고 더 세진 같은 적과 한 번 더. 지면 0G, 한 주에 한 번
func can_encore() -> bool: return phase == "settle" and last.win and last.sum > 0 and last.extra != "relic" and encored != week and not contract.has("boss")
func encore_pay() -> int: return ceili(last.sum * 1.5)
func encore_foes() -> Array: return contract.foes.map(func(f): return f.merged({hp = f.hp * 1.4, atk = f.atk * 1.4}, true))
func encore() -> bool:
	if not can_encore(): return false
	encored = week; gold -= last.sum; log_.earned -= last.sum
	contract = contract.merged({pay = encore_pay(), foes = encore_foes(), clause = "", extra = "", encore = true, n = "연장전"}, true)
	phase = "prep"; return true

func after_settle() -> void:
	if contract.get("boss", "") == "baron" and last.win: phase = "clear"; return
	if last.extra == "relic": _relic_offers(); phase = "relic"; return
	_next_day()

func _next_day() -> void:
	if day >= 3: phase = "collect"
	else: day += 1; new_day()

func worth() -> int:
	var v := gold
	for u in units: v += sell_value(u)
	return v

func pay_debt() -> bool:
	if gold < due(): return false
	gold -= due(); log_.paid += due(); owed = owed_next; owed_next = 0; lent = ""
	if week >= WEEKS: phase = "clear"; return true  # 대공에게 지고도 돈으로 갚은 경우
	_relic_offers(); phase = "relic"; week += 1; day = 0
	return true

func bankrupt() -> void: phase = "over"

func _relic_offers() -> void:
	var ids := DB.RELICS.keys().filter(func(k): return k not in relics); _shuffle(ids)
	offers = ids.slice(0, 3)

func pick_relic(i: int) -> void:
	relics.append(offers[i])
	if offers[i] == "contract": shop.append(_roll_id())
	offers = []
	_next_day()

# ── 저장 ──
const KEYS := ["phase", "week", "day", "gold", "slots", "units", "shop", "locked", "rerolls", "relics", "offers", "contracts", "contract", "rate", "owed", "owed_next", "guest", "met", "lent", "bet", "next_uid", "log_", "last", "encored"]

func to_dict() -> Dictionary:
	var d := {seed = str(rng.seed), state = str(rng.state)}
	for k in KEYS: d[k] = get(k)
	return d

static func from_dict(d: Dictionary) -> Run:
	var r := Run.new()
	for k in KEYS: if d.has(k): r.set(k, _ints(d[k]))  # 예전 저장에 없는 값은 기본값
	r.rng.seed = int(d.seed); r.rng.state = int(d.state)
	return r

## JSON 은 정수를 실수로 읽는다 — 정수인 값은 되돌림
static func _ints(v):
	if v is float and v == floorf(v): return int(v)
	if v is Array: return v.map(_ints)
	if v is Dictionary:
		var o := {}
		for k in v: o[k] = _ints(v[k])
		return o
	return v
