class_name Career
extends RefCounted
## 구단 운영 규칙 전부 (화면과 무관 — 봇이 그대로 플레이해 본다). d = 저장되는 상태
const XP := [0, 0, 100, 250, 470, 780]       # 레벨이 되는 데 필요한 누적 경험치
const PRICE := [0.0, 1.0, 1.75, 2.9, 4.6, 7.0]   # 레벨별 몸값 배율
const WAGE := [0, 9, 16, 27, 42, 62]
const MAX_ROSTER := 9
const ROUNDS := 5
var d := {}
var rng := RandomNumberGenerator.new()

func start(name_: String, club: String, cls: String, seed_: int) -> Career:
	rng.seed = seed_
	d = {"name": name_, "club": club, "money": 210, "fans": 20, "league": 0, "season": 1, "round": 0, "hearts": 3, "roster": [], "market": [], "relics": {}, "demand": {},
		"stance": "even", "aim": "near", "captain": 0, "uid": 1, "table": [], "rivals": [], "log": [], "stats": {"win": 0, "loss": 0, "best": 0.0}, "over": "", "event": "", "bet": 0, "seen": [], "scout": 0, "boss": false, "tut": {}, "titles": []}
	for c in Classes.HIRE: d.demand[c] = snappedf(rng.randf_range(0.85, 1.15), 0.01)
	var cap := make(cls, 1, 1.04); add(cap); d.captain = cap.uid
	var rest: Array = ["guard", "archer", "sword", "spear", "priest"].filter(func(c): return c != cls); add(make(rest[0], 1, 0.98)); add(make(rest[1 + rng.randi() % 2], 1, 0.98))
	auto_slots(); new_season(); return self

# ---------------------------------------------------------------- 용병
func make(cls: String, level: int, talent := 0.0) -> Dictionary:
	var used: Array = d.roster.map(func(m): return m.name) + d.market.map(func(m): return m.name); var names := (Clubs.NAMES_M if cls in Classes.MEN else Clubs.NAMES).filter(func(n): return not n in used)
	var m := {"uid": d.uid, "cls": cls, "name": names[rng.randi() % names.size()], "level": level, "xp": XP[level], "perks": [], "talent": talent if talent > 0.0 else snappedf(rng.randf_range(0.92, 1.1), 0.01), "cond": 80, "slot": -1, "look": {}, "wins": 0, "kills": 0, "mvp": 0}
	d.uid += 1
	# 같은 직업도 머리·눈·피부 색을 달리해 저마다 다른 사람으로 보이게
	if rng.randf() < 0.65: var h: Array = Art.J.hair.keys(); m.look.hair = h[rng.randi() % h.size()]
	if rng.randf() < 0.5: var e: Array = Art.J.eye.keys(); m.look.eye = e[rng.randi() % e.size()]
	if rng.randf() < 0.35: m.look.skin = ["light", "tan", "dark", "light"][rng.randi() % 4]
	for l in range(2, level + 1): m.perks.append(pick(Perks.draw(rng, cls, m.perks, l)))
	return m

func pick(a: Array) -> Variant: return a[rng.randi() % a.size()]
func by_id(uid: int) -> Dictionary:
	for m in d.roster: if m.uid == uid: return m
	return {}
func add(m: Dictionary) -> void: d.roster.append(m)

func value(m: Dictionary) -> int:
	return int(Classes.LIST[m.cls].price * PRICE[m.level] * pow(m.talent, 3.0) * d.demand[m.cls])
func sell_price(m: Dictionary) -> int: return int(value(m) * 0.7)
func wage(m: Dictionary) -> int: return WAGE[m.level]
func wages() -> int: return d.roster.reduce(func(a, m): return a + wage(m), 0)

func buy(i: int) -> bool:
	var m: Dictionary = d.market[i]; var p := value(m)
	if d.money < p or d.roster.size() >= MAX_ROSTER: return false
	d.money -= p; d.market.remove_at(i); add(m)
	if lineup().size() < size(): _place(m)
	return true
func sell(uid: int) -> bool:
	if d.roster.size() <= size(): return false       # 경기에 나갈 인원은 남긴다
	var m := by_id(uid); d.money += sell_price(m); d.roster.erase(m)
	if d.captain == uid: d.captain = lineup()[0].uid if not lineup().is_empty() else d.roster[0].uid
	fill_lineup(); return true
func restock(cost := 0) -> bool:
	if d.money < cost: return false
	d.money -= cost; d.market = []; var n := 5 + (2 if d.relics.has("lens") else 0); var base: float = Clubs.LEAGUES[d.league].level
	for i in n:
		var lv := clampi(int(base + rng.randf_range(-0.4, 0.75)), 1, 5); var c: String = pick(Classes.HIRE)
		while d.market.filter(func(m): return m.cls == c).size() > 0: c = pick(Classes.HIRE)
		var m := make(c, lv); if d.relics.has("lens"): m.talent = snappedf(minf(1.14, m.talent + 0.03), 0.01)
		d.market.append(m)
	return true

## 훈련: 한 라운드에 한 번
func train_cost(m: Dictionary) -> int: return 25 * int(m.level * m.level) + 15
func train(uid: int) -> bool:
	var m := by_id(uid)
	if d.get("trained", false) or d.money < train_cost(m) or m.level >= 5: return false
	d.money -= train_cost(m); d.trained = true; give_xp(m, 55); m.cond = maxi(0, m.cond - 8); return true
func give_xp(m: Dictionary, n: float) -> void: m.xp = mini(XP[5], m.xp + int(n * (1.2 if d.relics.has("scroll") else 1.0)))
func can_level(m: Dictionary) -> bool: return m.level < 5 and m.xp >= XP[m.level + 1]
func draw_perks(m: Dictionary) -> Array: return Perks.draw(rng, m.cls, m.perks, m.level + 1)
func level_up(m: Dictionary, perk: String) -> void: m.level += 1; m.perks.append(perk)

# ---------------------------------------------------------------- 편성
func size() -> int: return Clubs.LEAGUES[d.league].size
func lineup() -> Array: return d.roster.filter(func(m): return m.slot >= 0)
func _place(m: Dictionary) -> void:
	var used := lineup().map(func(o): return o.slot); var col: int = {"front": 0, "dive": 1, "support": 2, "back": 2}[Classes.LIST[m.cls].role]
	for k in 12:
		@warning_ignore("integer_division") var s = ((col + k / 4) % 3) * 4 + [1, 2, 0, 3][k % 4]
		if not s in used: m.slot = s; return
func fill_lineup() -> void:
	var rest: Array = d.roster.filter(func(m): return m.slot < 0); rest.sort_custom(func(a, b): return power(a) > power(b))
	while lineup().size() < size() and not rest.is_empty(): _place(rest.pop_front())
	while lineup().size() > size(): var l := lineup(); l.sort_custom(func(a, b): return power(a) < power(b)); l[0].slot = -1
	if by_id(d.captain).get("slot", -1) < 0 and not lineup().is_empty(): var l := lineup(); l.sort_custom(func(a, b): return power(a) > power(b)); d.captain = l[0].uid
func auto_slots() -> void:
	for m in d.roster: m.slot = -1
	fill_lineup()
static func cond_mul(c: float) -> float: return 1.05 if c >= 80 else (1.0 if c >= 45 else (0.92 if c >= 20 else 0.84))
func power(m: Dictionary) -> float: return (1.0 + 0.09 * (m.level - 1)) * (1.0 + 0.05 * m.perks.size()) * m.talent * cond_mul(m.cond)

func my_team() -> Dictionary:
	var us := []
	for m in lineup(): var c: Dictionary = m.duplicate(true); c.captain = m.uid == d.captain; c.hp_mul = cond_mul(m.cond); c.atk_mul = cond_mul(m.cond); us.append(c)
	return {"units": us, "stance": d.stance, "aim": d.aim, "relics": d.relics, "name": d.name}

# ---------------------------------------------------------------- 시즌
func new_season() -> void:
	d.round = 0; d.boss = false; d.rivals = []; d.table = [{"name": d.name, "club": d.club, "me": true, "w": 0, "l": 0, "diff": 0}]
	for i in 5:
		var c: Dictionary = Clubs.LIST[d.league][i]; var col: String = c.club if c.club != d.club else ("teal" if d.club != "teal" else "slate")
		d.rivals.append(_rival(c, col, Clubs.LEAGUES[d.league].level + (i - 1.5) * 0.22)); d.table.append({"name": c.name, "club": col, "me": false, "w": 0, "l": 0, "diff": 0})
	d.trained = false; fill_lineup(); restock(); _next_event()

func _rival(c: Dictionary, col: String, lv: float) -> Dictionary:
	var us := []; var pool: Array = c.pool.duplicate(); var n := size(); var names: Array = Clubs.NAMES.duplicate(); var men: Array = Clubs.NAMES_M.duplicate()
	while pool.size() > n: pool.remove_at(1 + rng.randi() % (pool.size() - 1))
	for i in n:
		var l := clampi(int(floorf(lv + (0.75 if i == 0 else 0.0) + rng.randf())), 1, 5); var m := make(pool[i % pool.size()], l, snappedf(rng.randf_range(0.93, 1.03) + d.league * 0.012, 0.01)); m.captain = i == 0; var pick_: Array = men if m.cls in Classes.MEN else names; m.name = pick_.pop_at(rng.randi() % pick_.size()); us.append(m)
	return {"name": c.name, "club": col, "motto": c.motto, "stance": c.stance, "aim": c.aim, "units": Bots.formation(us)}

func boss_team() -> Dictionary:
	var L: Dictionary = Clubs.LEAGUES[d.league]; var lv: int = [1, 2, 3, 4][d.league]; var tune: Array = BOSS[d.league]
	var us := [{"cls": L.boss, "name": L.boss_name, "level": lv, "perks": [], "talent": 1.0, "slot": 1 if L.boss != "queen" else 5, "look": {}, "hp_mul": tune[0], "atk_mul": tune[1], "captain": true}]
	var i := 0
	for c in tune[2]: us.append({"cls": c, "name": Classes.LIST[c].name, "level": lv, "perks": [], "talent": 1.0, "slot": [0, 2, 9, 10][i] if L.boss != "queen" else [0, 1, 2, 3][i], "look": {}, "hp_mul": 0.8, "atk_mul": 0.8}); i += 1
	return {"name": L.boss_name, "club": ["violet", "coral", "royal", "gold"][d.league], "motto": "승격을 가로막는 문지기", "stance": "even", "aim": "near", "units": us}
## 우두머리: [체력 배율, 공격 배율, 부하]
const BOSS := [[1.75, 1.35, ["skeleton", "skeleton"]], [2.9, 1.95, ["skeleton", "skeleton", "necro"]], [5.6, 2.9, ["guard", "guard", "cryo"]], [2.0, 1.35, ["guard", "spear", "priest", "archer"]]]

func opponent() -> Dictionary: return boss_team() if d.boss else d.rivals[d.round]
func arena() -> String: return Clubs.LEAGUES[d.league].arena
func ranks() -> Array: var t: Array = d.table.duplicate(); t.sort_custom(func(a, b): return a.w * 1000 + a.diff > b.w * 1000 + b.diff); return t
func my_rank() -> int:
	var t := ranks()
	for i in t.size(): if t[i].me: return i + 1
	return 6

func make_battle(seed_ := -1) -> BattleSim:
	var a := my_team(); var b := opponent().duplicate(true)
	if d.scout > 0: for u in b.units: u.hp_mul = u.get("hp_mul", 1.0) * 0.92
	return BattleSim.new().setup(a, b, seed_ if seed_ >= 0 else rng.randi())

## 예상 승률 — 같은 조건으로 실제 모의전을 돌려 센다 (내기 배당의 근거)
static func odds(a: Dictionary, b: Dictionary, n: int, seed_: int) -> float:
	var w := 0
	for i in n: var s := Bots.fight(a, b, seed_ + i * 77); w += 1 if s.winner == 0 else 0; s.close()
	return float(w) / n
static func payout(p: float) -> float: return snappedf(clampf(0.92 / clampf(p, 0.08, 0.95), 1.05, 6.0), 0.05)

## 경기 끝. 화면에 보여 줄 정산표를 돌려준다
func settle(s: BattleSim, pay := 1.9) -> Dictionary:
	var win := s.winner == 0; var L: Dictionary = Clubs.LEAGUES[d.league]; var purse := 1.2 if d.relics.has("purse") else 1.0; var boss: bool = d.boss
	var r := {"win": win, "boss": boss, "time": s.time, "money": [], "units": [], "fans": 0, "promoted": false, "season_end": false}
	var prize := int(L.prize * (1.0 if win else 0.45) * (1.6 if boss and win else 1.0) * purse); r.money.append(["상금", prize])
	r.money.append(["입장료", int(d.fans * (0.55 + 0.1 * d.league))]); var ch := int(minf(s.teams[0].total, 500.0) * 0.12 * (1.0 + d.league * 0.4)); r.money.append(["환호 보너스", ch])
	if d.bet > 0: r.money.append(["내기 (%.2f배)" % pay, int(d.bet * pay) - d.bet if win else -d.bet])
	r.money.append(["주급", -wages()])
	for m in r.money: d.money += m[1]
	r.fans = int((6 if win else -4) + s.teams[0].total * 0.02); d.fans = maxi(5, d.fans + r.fans); d.bet = 0; d.scout = 0
	var best: BUnit = null; var mine := s.units.filter(func(u): return u.team == 0 and u.info.has("uid"))
	for u in mine: if best == null or _score(u) > _score(best): best = u
	for m in d.roster:
		var u: BUnit = null
		for q in mine: if q.info.get("uid", 0) == m.uid: u = q
		var was := [m.xp, m.level, m.cond]
		if u != null:
			give_xp(m, 48.0 + (18.0 if win else 0.0) + u.kills * 9.0 + (18.0 if u == best else 0.0)); m.cond = maxi(0, m.cond - (12 if u.alive() else 26)); m.kills += u.kills; if win: m.wins += 1
			if u == best: m.mvp += 1
			r.units.append({"uid": m.uid, "dealt": int(u.dealt), "healed": int(u.healed), "taken": int(u.taken), "kills": u.kills, "alive": u.alive(), "mvp": u == best, "was": was})
		else: give_xp(m, 16.0); m.cond = mini(100, m.cond + 26)
		m.cond = mini(100, m.cond + 6 + (8 if d.relics.has("inn") else 0))
	d.stats["win" if win else "loss"] += 1; d.trained = false
	for c in d.demand: d.demand[c] = snappedf(clampf(d.demand[c] + rng.randf_range(-0.09, 0.09) + (1.0 - d.demand[c]) * 0.12, 0.7, 1.4), 0.01)
	for u in s.units: if u.team == s.winner and d.demand.has(u.cls): d.demand[u.cls] = snappedf(minf(1.4, d.demand[u.cls] + 0.03), 0.01)
	if boss: _after_boss(win, r)
	else:
		var me: Dictionary = d.table[0]; var op: Dictionary = d.table[d.round + 1]; var df := roundi((s.team_ratio(0) - s.team_ratio(1)) * 100.0); me.diff += df; op.diff -= df
		if win: me.w += 1; op.l += 1
		else: me.l += 1; op.w += 1
		_others(d.round); d.round += 1
		if d.round >= ROUNDS:
			if my_rank() <= 3: d.boss = true; restock(); _next_event()
			else: r.season_end = true; _fail(r)
		else: restock(); _next_event()
	return r
static func _score(u: BUnit) -> float: return u.dealt + u.healed * 0.8 + u.kills * 300.0 + u.taken * 0.25

## 다른 구단끼리의 경기 (원형 대진: 라운드마다 두 경기). 힘 차이 + 운
func _others(r: int) -> void:
	var rest := range(5).filter(func(i): return i != r)
	for k in 2:
		var a: int = rest[k]; var b: int = rest[3 - k]; var pa := _team_power(d.rivals[a]); var pb := _team_power(d.rivals[b]); var w: bool = rng.randf() < 1.0 / (1.0 + exp((pb - pa) * 3.0))
		var A: Dictionary = d.table[a + 1]; var B: Dictionary = d.table[b + 1]; var df := rng.randi_range(8, 45); if w: A.w += 1; B.l += 1; A.diff += df; B.diff -= df
		else: B.w += 1; A.l += 1; B.diff += df; A.diff -= df
func _team_power(t: Dictionary) -> float: return t.units.reduce(func(a, m): return a + power(m), 0.0)

func _after_boss(win: bool, r: Dictionary) -> void:
	r.season_end = true
	if not win: _fail(r); return
	r.promoted = true; d.titles.append({"league": d.league, "season": d.season}); d.hearts = mini(3, d.hearts + 1); d.season += 1; d.money += 80 + 70 * d.league
	if d.league >= 3: d.over = "win"; return
	d.league += 1; r.relics = relic_choices(); new_season()
func _fail(r: Dictionary) -> void:
	d.hearts -= 1; d.season += 1; r.failed = true
	if d.hearts <= 0: d.over = "lose"; return
	new_season()
func relic_choices() -> Array:
	var k: Array = Clubs.RELICS.keys().filter(func(x): return not d.relics.has(x)); var o := []
	while o.size() < 3 and not k.is_empty(): o.append(k.pop_at(rng.randi() % k.size()))
	return o

# ---------------------------------------------------------------- 사건
func _next_event() -> void:
	d.event = ""; if d.round == 0 and d.season == 1: return
	if rng.randf() < 0.3: return
	var k: Array = Clubs.EVENTS.filter(func(e): return not e.id in d.seen and (e.id != "recruit" or d.roster.size() < MAX_ROSTER))
	if k.is_empty(): d.seen = []; return
	var e: Dictionary = pick(k); d.event = e.id; d.event_who = pick(d.roster).uid; d.seen.append(e.id)
func event() -> Dictionary:
	for e in Clubs.EVENTS: if e.id == d.event: return e
	return {}
func apply(ef: Dictionary) -> Array:
	## 고른 일의 결과. 화면에 보여 줄 줄들을 돌려준다
	var out := []; var one := by_id(d.get("event_who", 0)); if one.is_empty(): one = d.roster[0]
	for k in ef:
		var v: float = ef[k]
		match k:
			"money": d.money += int(v); out.append("골드 %+d" % v)
			"fans": d.fans = maxi(5, d.fans + int(v)); out.append("팬 %+d" % v)
			"cond_one": one.cond = clampi(one.cond + int(v), 0, 100); out.append("%s 컨디션 %+d" % [one.name, v])
			"cond_all": for m in d.roster: m.cond = clampi(m.cond + int(v), 0, 100)
			"xp_one": give_xp(one, v); out.append("%s 경험치 +%d" % [one.name, v])
			"xp_all": for m in d.roster: give_xp(m, v)
			"scout": d.scout = 1; out.append("다음 상대의 체력 -8%")
			"recruit":
				var m := make(pick(Classes.HIRE), 1, 1.06); add(m); out.append("%s %s 합류" % [Classes.LIST[m.cls].name, m.name])
			"relic_chance":
				var c := relic_choices()
				if rng.randf() < v and not c.is_empty(): d.relics[c[0]] = true; out.append("진짜 유물: %s" % Clubs.RELICS[c[0]].name)
				else: out.append("가짜였다…")
		if k == "cond_all": out.append("모두 컨디션 %+d" % v)
		if k == "xp_all": out.append("모두 경험치 +%d" % v)
	d.event = ""; return out
