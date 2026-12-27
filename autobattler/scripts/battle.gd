class_name Battle
extends RefCounted
## 화면과 분리된 결정적 전투. 0.05초 틱마다 상태를 바꾸고 사건(ev)을 쌓는다 — 화면은 사건을 연출하고, 봇·테스트는 화면 없이 돌린다.

const DT := 0.05
const W := 340.0
const H := 118.0
const LIMIT := 60.0
const RAGE_AT := 28.0

class U extends RefCounted:
	var i: int
	var id: String  # 용병 id 또는 적 종류
	var uid := 0
	var side: int  # 0 용병단, 1 적
	var cls: String
	var fac := ""
	var star := 1
	var sk: Dictionary = {}
	var tr := ""
	var sc := 1.0
	var boss := false
	var pt := 0.0
	var x: float
	var y: float
	var col := 0
	var row := 0
	# 능력치
	var hp: float
	var mhp: float
	var sh := 0.0
	var atk: float
	var asp: float
	var rng: float
	var spd: float
	var arm := 0.0
	var crit := 5.0
	var ls := 0.0
	var regen := 0.0
	var mana := 0.0
	var mmax := 60.0
	var mgain := 1.0
	var power := 1.0
	var thorns := 0.0
	var burn := 0.0
	var frost := 0.0
	var cleave := 0.0
	var exec := 0.0
	var bounty := 0.0
	var double := 0.0
	var revive := 0.0
	var dodge := 0.0
	var guards: Array = []   # [U, %] 대신 맞아 주는 동료
	var assists: Array = []  # [U, %] 내가 때리면 함께 때리는 동료
	var echoes: Array = []   # [U, 마나] 내가 스킬을 쓰면 마나를 받는 동료
	# 상태
	var alive := true
	var tgt: U = null
	var cd := 0.0
	var wind := -1.0
	var cast := -1.0
	var stun := 0.0
	var slow := 0.0
	var slow_t := 0.0
	var vuln := 0.0
	var vuln_t := 0.0
	var taunt: U = null
	var taunt_t := 0.0
	var dots: Array = []  # [초당 피해, 남은 초, 건 사람]
	var buffs: Array = []  # [{atk,asp,ls,crit,arm}, 남은 초]
	var b := {atk = 0.0, asp = 0.0, ls = 0.0, crit = 0.0, arm = 0.0}
	var rage := 0.0  # 북방: 잃은 체력 비례 공격력 최대치
	var lake := 0.0
	var n_atk := 0
	var guard_hits := 0
	var pearl := false
	var face := 1
	var moving := false
	# 기록
	var s_dmg := 0.0
	var s_taken := 0.0
	var s_heal := 0.0
	var s_link := 0.0
	var kills := 0

	func atk_now() -> float:
		return atk * (1.0 + b.atk / 100.0 + (rage * (1.0 - hp / mhp) / 100.0 if rage > 0 else 0.0))

	func asp_now() -> float:
		return maxf(0.15, asp * (1.0 + b.asp / 100.0) * (1.0 - (slow / 100.0 if slow_t > 0 else 0.0)))

var us: Array[U] = []
var ev: Array = []
var t := 0.0
var over := false
var win := false
var gold := 0
var rng := RandomNumberGenerator.new()
var relics: Array = []
var links: Array = []  # [준 사람, 받은 사람, 효과, 수치]
var _proj: Array = []  # [남은 초, 쏜 사람, 맞을 사람, 피해, 치명]
var _late: Array = []  # [남은 초, Callable] 연타·지연 피해
var _pt_total := 0.0
var _skill_gold := 0

# ── 시작 배치 ──
static func ally_pos(c: int, r: int) -> Vector2:
	return Vector2(52 + 38 * c, 14 + 30 * r)

static func foe_pos(c: int, r: int) -> Vector2:
	return Vector2(W - 52 - 38 * c, 14 + 30 * r)

## 진형에서 이어진 인연 목록. team = [{id, star, c, r}] → [[준 번호, 받은 번호, 효과, 수치]]
static func links_of(team: Array, mul := 1.0) -> Array:
	var at := {}
	for i in team.size(): at[Vector2i(team[i].c, team[i].r)] = i
	var out := []
	for i in team.size():
		var l: Array = DB.UNITS[team[i].id].l
		for d in l[0]:
			var j: int = at.get(Vector2i(team[i].c + d[0], team[i].r + d[1]), -1)
			if j >= 0: out.append([i, j, l[1], DB.link_value(team[i].id, team[i].star, mul)])
	return out

static func factions_of(team: Array) -> Dictionary:
	var seen := {}
	for m in team: seen[m.id] = DB.UNITS[m.id].f
	var n := {}
	for f in seen.values(): n[f] = n.get(f, 0) + 1
	return n

static func fac_tier(n: int) -> int:
	return 2 if n >= 6 else 1 if n >= 4 else 0 if n >= 2 else -1

func setup(team: Array, foes: Array, relic_ids: Array, seed_: int, slots := 99) -> void:
	rng.seed = seed_
	relics = relic_ids
	for m in team:
		var d: Dictionary = DB.UNITS[m.id]
		var c: Dictionary = DB.CLS[d.c]
		var u := _make(d.c, m.id, 0, DB.TIER_MUL[d.t] * DB.STAR_MUL[m.star], DB.TIER_MUL[d.t] * DB.STAR_MUL[m.star])
		u.uid = m.get("uid", 0); u.star = m.star; u.fac = d.f; u.sk = d.sk; u.col = m.c; u.row = m.r
		u.mmax = c.mana
		var p := ally_pos(m.c, m.r); u.x = p.x; u.y = p.y
	var n_ally := us.size()
	links = links_of(team, 1.3 if "blue_orb" in relics else 1.0)
	var linked := {}
	for l in links:
		_apply_link(us[l[0]], us[l[1]], l[2], l[3]); linked[l[1]] = true
	for i in n_ally: if team[i].has("spot"): _apply_link(us[i], us[i], team[i].spot[0], team[i].spot[1])
	_relics_start(n_ally, linked, slots)
	var fac := factions_of(team)
	for f in fac:
		var tier := fac_tier(fac[f])
		if tier < 0: continue
		var v: float = DB.FAC[f].v[tier]
		for u in us:
			match f:
				"north": if u.fac == f: u.rage = v
				"knight": u.sh += u.mhp * v / 100.0
				"tower": if u.fac == f: u.mana += v; u.power += v / 100.0
				"grove": u.regen += v
				"lake": if u.fac == f: u.lake = v
	if "support_harp" in relics: for u in us: u.sh *= 1.4
	for u in us: _sky(u)
	for e in foes: _spawn_foe(e.k, e.c, e.r, e.hp, e.atk)
	for u in us:
		u.hp = u.mhp; u.mana = minf(u.mana, u.mmax - 1)
		u.cd = rng.randf_range(0.0, 0.35)
		if u.side == 1: _pt_total += u.pt
	for u in us:
		if u.cls == "a": _late.append([0.35 + rng.randf() * 0.2, _dive.bind(u)])

func _make(cls: String, id: String, side: int, hp_mul: float, atk_mul: float) -> U:
	var c: Dictionary = DB.CLS[cls]
	var u := U.new()
	u.i = us.size(); u.id = id; u.side = side; u.cls = cls
	u.mhp = c.hp * hp_mul; u.hp = u.mhp; u.atk = c.atk * atk_mul; u.asp = c.asp; u.rng = c.rng; u.spd = c.spd; u.arm = c.arm
	u.crit = 5.0 + c.get("crit", 0); u.mmax = c.mana; u.face = 1 if side == 0 else -1
	us.append(u)
	return u

func _spawn_foe(k: String, c: int, r: int, hp: float, atk: float, at = null) -> U:
	var d: Dictionary = DB.FOES[k]
	var m: Dictionary = d.m
	var u := _make(d.c, k, 1, m.get("hp", 1.0) * hp, m.get("atk", 1.0) * atk)
	u.rng *= m.get("rng", 1.0); u.spd *= m.get("spd", 1.0); u.sk = d.get("sk", {}); u.tr = d.get("tr", ""); u.sc = d.get("sc", 1.0); u.boss = d.has("boss"); u.pt = d.p
	_sky(u); u.col = c; u.row = r
	if u.boss: u.rng += 14; u.mmax = 70
	if u.tr == "dodge": u.dodge = 35
	if u.tr == "ls": u.ls = 30
	var p: Vector2 = at if at != null else foe_pos(c, r)
	u.x = p.x; u.y = p.y
	return u

func _apply_link(a: U, b: U, e: String, v: float) -> void:
	match e:
		"atk": b.atk *= 1 + v / 100
		"asp": b.asp *= 1 + v / 100
		"hp": b.mhp *= 1 + v / 100
		"crit": b.crit += v
		"ls": b.ls += v
		"shield": b.sh += b.mhp * v / 100
		"regen": b.regen += v
		"mana": b.mana += v
		"mgain": b.mgain += v / 100
		"skill": b.power += v / 100
		"arm": b.arm += v
		"guard": b.guards.append([a, v])
		"assist": b.assists.append([a, v])
		"echo": a.echoes.append([b, v])
		"thorns": b.thorns += v
		"revive": b.revive = maxf(b.revive, v)
		"bounty": b.bounty += v
		"burn": b.burn += v
		"frost": b.frost = maxf(b.frost, v)
		"cleave": b.cleave += v
		"exec": b.exec = maxf(b.exec, v)
		"double": b.double += v

## 날씨는 유물과 같은 목록으로 들어온다
func _sky(u: U) -> void:
	if "fog" in relics and u.rng > 60: u.rng *= 0.65
	if "frost" in relics: u.asp *= 0.8
	if "moon" in relics: u.crit += 25
	if "fest" in relics: u.mgain *= 1.5

func _relics_start(n: int, linked: Dictionary, slots: int) -> void:
	for i in n:
		var u := us[i]
		var front := u.col == 2
		for r in relics:
			match r:
				"hero_sword": if front: u.atk *= 1.22
				"hawk_eye": if u.col == 0: u.crit += 20
				"stone_heart": u.mhp *= 1.15
				"mana_chalice": u.mana += 18
				"star_dust": u.power += 0.25
				"aegis": u.guard_hits = 3
				"knight_shield": if front: u.sh += u.mhp * 0.2
				"warrior_banner": u.atk *= 1 + 0.03 * links.size()
				"red_orb": if not linked.has(i): u.atk *= 1.25; u.mhp *= 1.25
				"green_orb": u.atk *= 1 + 0.10 * maxi(0, slots - n)

# ── 한 틱 ──
func tick() -> void:
	if over: return
	t += DT
	for p in _proj.duplicate():
		p[0] -= DT
		if p[0] <= 0:
			_proj.erase(p)
			if p[2].alive: _attack_land(p[1], p[2], p[3], p[4])
	for l in _late.duplicate():
		l[0] -= DT
		if l[0] <= 0: _late.erase(l); l[1].call()
	for u in us:
		if u.alive: _step(u)
	_separate()
	_check_end()

func run() -> void:
	while not over: tick(); ev.clear()

func _check_end() -> void:
	var a := 0; var b := 0
	for u in us:
		if u.alive:
			if u.side == 0: a += 1
			else: b += 1
	if b == 0 or a == 0 or t >= LIMIT:
		over = true; win = b == 0 and a > 0
		ev.append(["end", win])

## 처치 비율 (졌을 때 보수에 씀)
func kill_ratio() -> float:
	var left := 0.0
	for u in us: if u.side == 1 and u.alive: left += u.pt * u.hp / u.mhp
	return clampf(1.0 - left / maxf(1.0, _pt_total), 0.0, 1.0)

func fallen() -> int:
	var n := 0
	for u in us: if u.side == 0 and not u.alive: n += 1
	return n

func _step(u: U) -> void:
	# 상태
	if u.slow_t > 0: u.slow_t -= DT
	if u.vuln_t > 0: u.vuln_t -= DT
	if u.taunt_t > 0: u.taunt_t -= DT
	for bf in u.buffs.duplicate():
		bf[1] -= DT
		if bf[1] <= 0:
			u.buffs.erase(bf)
			for k in bf[0]: u.b[k] -= bf[0][k]
	if u.regen > 0 and u.hp < u.mhp: _heal(u, u, u.mhp * u.regen / 100 * DT, true)
	for dt in u.dots.duplicate():
		dt[1] -= DT
		_hurt(dt[2], u, dt[0] * DT, false, "dot")
		if dt[1] <= 0: u.dots.erase(dt)
		if not u.alive: return
	if u.stun > 0:
		u.stun -= DT; u.wind = -1; u.moving = false
		return
	u.cd -= DT
	if u.cast >= 0:
		u.cast -= DT
		if u.cast < 0: _cast(u)
		return
	if u.wind >= 0:
		u.wind -= DT
		if u.wind < 0: _release(u)
		return
	if u.taunt_t > 0 and u.taunt and u.taunt.alive: u.tgt = u.taunt
	elif u.tgt == null or not u.tgt.alive or int(t / DT) % 20 == u.i % 20: u.tgt = _pick(u)
	if u.tgt == null: u.moving = false; return
	if not u.sk.is_empty() and u.mana >= u.mmax:
		u.mana = 0; u.cast = 0.35; u.moving = false
		ev.append(["cast", u])
		return
	var dx := u.tgt.x - u.x; var dy := u.tgt.y - u.y
	u.face = 1 if dx > 0 else -1
	var reach := u.rng + (8.0 if u.tgt.boss else 0.0)
	var melee := u.rng < 60
	if dx * dx + dy * dy * (2.4 if melee else 1.6) <= reach * reach:
		u.moving = false
		if u.cd <= 0:
			var gap := 1.0 / u.asp_now() * (1.0 / _start_aura(u))
			u.cd = gap; u.wind = clampf(gap * 0.42, 0.1, 0.6)
			ev.append(["atk", u, gap])
	else:
		u.moving = true
		var s := u.spd * (1.0 - (u.slow / 100 if u.slow_t > 0 else 0.0)) * DT
		if melee: dx -= signf(dx) * minf(absf(dx), 23.0)  # 겹치지 않게 옆자리로 붙는다
		var d := maxf(1, sqrt(dx * dx + dy * dy))
		u.x = clampf(u.x + dx / d * s, 4, W - 4); u.y = clampf(u.y + dy / d * s, 0, H)

## 전투 초반에만 걸리는 유물
func _start_aura(u: U) -> float:
	if u.side == 0 and t < 6 and "war_drum" in relics: return 1.3
	if u.side == 1 and t < 8 and "frost_crown" in relics: return 0.75
	return 1.0

func _pick(u: U) -> U:
	var best: U = null; var bd := INF
	for v in us:
		if not v.alive or v.side == u.side: continue
		var d := (v.x - u.x) ** 2 + (v.y - u.y) ** 2 * 1.6
		if d < bd: bd = d; best = v
	return best

func _separate() -> void:
	for i in us.size():
		var a := us[i]
		if not a.alive: continue
		for j in range(i + 1, us.size()):
			var c := us[j]
			if not c.alive: continue
			var need := (25.0 if a.side == c.side else 21.0) + (10.0 if a.boss or c.boss else 0.0)
			var dx := c.x - a.x; var dy := (c.y - a.y) * 1.5
			var d2 := dx * dx + dy * dy
			if d2 >= need * need: continue
			var d := sqrt(d2)
			if d < 0.1: dx = 0.1 * (1 if a.i % 2 else -1); dy = 1.0; d = 1.0
			var push := (need - d) * 0.28
			var ka := 0.15 if a.boss else 1.0
			var kc := 0.15 if c.boss else 1.0
			a.x = clampf(a.x - dx / d * push * ka, 4, W - 4); a.y = clampf(a.y - dy / d * push * ka, 0, H)
			c.x = clampf(c.x + dx / d * push * kc, 4, W - 4); c.y = clampf(c.y + dy / d * push * kc, 0, H)

func _dive(u: U) -> void:
	if not u.alive or u.stun > 0: return
	var far: U = null
	for v in us:
		if v.alive and v.side != u.side and (far == null or absf(v.x - u.x) > absf(far.x - u.x)): far = v
	if far: _leap_to(u, far)

func _leap_to(u: U, v: U) -> void:
	var from := Vector2(u.x, u.y)
	u.x = clampf(v.x + (16.0 if u.side == 0 else -16.0), 4, W - 4); u.y = v.y + rng.randf_range(-3, 3)
	u.tgt = v; u.cd = 0.3; u.wind = -1
	ev.append(["leap", u, from])

# ── 때리기 ──
func _release(u: U) -> void:
	var v := u.tgt
	if v == null or not v.alive: u.cd = 0.05; return
	u.n_atk += 1
	var crit: bool = rng.randf() * 100 < u.crit + u.b.crit
	var dmg := u.atk_now() * (1.8 if crit else 1.0) * rng.randf_range(0.92, 1.08)
	if u.side == 0 and "ranger_quiver" in relics and u.n_atk % 4 == 0: dmg *= 2
	u.mana += 11 * u.mgain
	if u.rng > 60:
		var d := Vector2(v.x - u.x, v.y - u.y).length()
		var tm := maxf(0.08, d / 430.0)
		ev.append(["proj", u, v, tm])
		_proj.append([tm, u, v, dmg, crit])
	else:
		_attack_land(u, v, dmg, crit)
	for a in u.assists:
		if a[0].alive:
			ev.append(["assist", a[0], v])
			var h := _hurt(a[0], v, a[0].atk_now() * a[1] / 100, false, "assist")
			a[0].s_link += h

func _attack_land(u: U, v: U, dmg: float, crit: bool) -> void:
	if v.dodge > 0 and rng.randf() * 100 < v.dodge:
		ev.append(["miss", v]); return
	_hurt(u, v, dmg, crit, "hit")
	if u.cleave > 0:
		for w in _around(v.x, v.y, 34, 1 - u.side): if w != v: _hurt(u, w, dmg * u.cleave / 100, false, "cleave")
		ev.append(["cleave", v])
	if not v.alive: return
	if u.burn > 0: _dot(u, v, u.atk_now() * u.burn / 100, 3)
	if u.tr == "venom": _dot(u, v, u.atk * 0.35, 4)
	var fr := maxf(u.frost, u.lake)
	if fr > 0: _slow(v, fr, 2)
	if u.exec > 0 and not v.boss and v.hp / v.mhp * 100 <= u.exec: _hurt(u, v, v.hp + v.sh + 1, true, "exec")

func _dot(u: U, v: U, dps: float, sec: float) -> void:
	if u.side == 0 and "hexer_doll" in relics: dps *= 1.6
	for d in v.dots:
		if d[2] == u and d[0] >= dps * 0.99: d[1] = sec; return
	if v.dots.size() < 6: v.dots.append([dps, sec, u])

func _slow(v: U, p: float, sec: float) -> void:
	if v.side == 1 and "hexer_doll" in relics: p *= 1.6
	if v.boss: p *= 0.5
	if v.slow_t <= 0 or p >= v.slow: v.slow = minf(p, 75); v.slow_t = maxf(v.slow_t, sec)

func _stun(v: U, sec: float) -> void:
	if v.boss: sec *= 0.4
	if v.stun <= 0: ev.append(["stun", v, sec])
	v.stun = maxf(v.stun, sec); v.cast = -1.0

## 피해. 돌려주는 값 = 실제로 준 피해
func _hurt(u: U, v: U, dmg: float, crit: bool, kind: String) -> float:
	if not v.alive or dmg <= 0: return 0.0
	if t > RAGE_AT: dmg *= 1.0 + (t - RAGE_AT) * 0.08
	if kind != "exec":
		if v.vuln_t > 0: dmg *= 1 + v.vuln / 100
		if kind != "dot": dmg *= 1.0 - clampf(v.arm + v.b.arm, 0, 75) / 100
		if v.guard_hits > 0 and kind in ["hit", "skill"]: v.guard_hits -= 1; dmg *= 0.5
		if kind != "guard":
			for g in v.guards:
				if g[0].alive and g[0] != v:
					var part: float = dmg * g[1] / 100
					dmg -= part
					g[0].s_link += part
					_hurt(u, g[0], part, false, "guard")
					if not v.alive: return 0.0
	var full := dmg
	if v.sh > 0:
		var ab := minf(v.sh, dmg)
		v.sh -= ab; dmg -= ab
		if v.sh <= 0: ev.append(["shieldbreak", v])
	v.hp -= dmg
	v.s_taken += full
	if u: u.s_dmg += full
	if kind != "dot":
		v.mana += minf(9.0, full / v.mhp * 45.0) * v.mgain
		ev.append(["hurt", v, full, crit, kind, u])
	if u and u.alive:
		var lsv: float = u.ls + u.b.ls
		if lsv > 0 and kind in ["hit", "skill", "cleave"]: _heal(u, u, full * lsv / 100, true)
		if v.thorns > 0 and kind == "hit" and u.rng < 60:
			ev.append(["thorns", v, u]); _hurt(v, u, full * v.thorns / 100, false, "thorns")
	if v.hp <= 0: _die(v, u)
	elif v.side == 0 and not v.pearl and v.hp < v.mhp * 0.5 and "lake_pearl" in relics:
		v.pearl = true; _heal(v, v, v.mhp * 0.18)
	return full

func _heal(u: U, v: U, amt: float, quiet := false) -> void:
	if not v.alive: return
	if v.side == 0 and "support_harp" in relics: amt *= 1.4
	var a := minf(amt, v.mhp - v.hp)
	v.hp += a
	if u: u.s_heal += a
	if not quiet and a >= 1: ev.append(["heal", v, a])

func _shield(u: U, v: U, amt: float) -> void:
	if v.side == 0 and "support_harp" in relics: amt *= 1.4
	v.sh = minf(v.sh + amt, v.mhp * 1.5); u.s_heal += amt
	ev.append(["shield", v, amt])

func _die(v: U, u: U) -> void:
	if v.revive > 0:
		v.hp = v.mhp * v.revive / 100; v.revive = 0; v.dots.clear(); v.stun = 0
		ev.append(["revive", v]); return
	v.alive = false; v.hp = 0
	ev.append(["die", v, u])
	if u and u.side != v.side:
		u.kills += 1
		if u.side == 0:
			if u.bounty > 0 and rng.randf() * 100 < u.bounty: _gold(1, v)
			if "assassin_mask" in relics: u.mana += 25
	if v.side == 0 and "north_horn" in relics:
		for w in us: if w.alive and w.side == 0: w.atk *= 1.15; ev.append(["buff", w])
	match v.tr:
		"split": for k in 2: _foe_child(v, "slimelet", Vector2(v.x + (k * 2 - 1) * 9, v.y + rng.randf_range(-6, 6)), 1.0)
		"split4": for k in 4: _foe_child(v, "slime", Vector2(v.x + (k % 2 * 2 - 1) * 16, v.y + (k / 2 * 2 - 1) * 12), 0.8)
		"boom":
			ev.append(["fx", "boom", v.x, v.y, 0.7])
			for w in _around(v.x, v.y, 40, 1 - v.side): _hurt(v, w, v.atk * 1.7, false, "skill")
		"purse": _gold(1, v)

func _foe_child(v: U, k: String, at: Vector2, mul: float) -> void:
	var c: Dictionary = DB.CLS["w"]
	var m: Dictionary = DB.FOES[v.id].m
	var hp: float = v.mhp / (c.hp * m.get("hp", 1.0)) * mul
	var atk: float = v.atk / (c.atk * m.get("atk", 1.0)) * mul
	at.x = clampf(at.x, 4, W - 4); at.y = clampf(at.y, 0, H)
	var n := _spawn_foe(k, 0, 0, hp, atk, at)
	n.side = v.side; n.cd = 0.5; n.pt = 0.0
	ev.append(["spawn", n])

func _gold(n: int, at: U) -> void:
	gold += n; ev.append(["gold", at, n])

# ── 스킬 ──
func _around(x: float, y: float, r: float, side: int) -> Array[U]:
	var out: Array[U] = []
	for v in us:
		if v.alive and v.side == side and (v.x - x) ** 2 + ((v.y - y) * 1.4) ** 2 <= r * r: out.append(v)
	return out

func _foes(u: U) -> Array[U]:
	return us.filter(func(v): return v.alive and v.side != u.side)

func _allies(u: U) -> Array[U]:
	return us.filter(func(v): return v.alive and v.side == u.side)

func _cluster(u: U, r: float) -> U:
	var best: U = null; var bn := -1
	for v in _foes(u):
		var n := _around(v.x, v.y, r, v.side).size() * 10 + (3 if v == u.tgt else 0)
		if n > bn: bn = n; best = v
	return best

func _cast(u: U, again := false) -> void:
	var s := u.sk
	var r: float = s.get("r", 40) * (1.25 if u.side == 0 and "gunner_keg" in relics else 1.0)
	var foes := _foes(u)
	if foes.is_empty(): return
	var k: int = s.get("k", 1)
	var hit: Array[U] = []
	var c := Vector2(u.x, u.y)
	match s.t:
		"near":
			foes.sort_custom(func(a, b): return absf(a.x - u.x) + absf(a.y - u.y) < absf(b.x - u.x) + absf(b.y - u.y))
			hit = foes.slice(0, k)
		"far":
			foes.sort_custom(func(a, b): return absf(a.x - u.x) > absf(b.x - u.x))
			hit = foes.slice(0, k)
			if s.has("r"): hit = _around(foes[0].x, foes[0].y, r, foes[0].side); c = Vector2(foes[0].x, foes[0].y)
		"weak": foes.sort_custom(func(a, b): return a.hp + a.sh < b.hp + b.sh); hit = foes.slice(0, k)
		"strong": foes.sort_custom(func(a, b): return a.hp > b.hp); hit = foes.slice(0, k)
		"cluster": var v := _cluster(u, r); c = Vector2(v.x, v.y); hit = _around(v.x, v.y, r, v.side)
		"self": hit = _around(u.x, u.y, r, 1 - u.side)
		"all": hit = foes; c = Vector2(_mean(foes))
		"line":
			var ty: float = u.tgt.y if u.tgt and u.tgt.alive else u.y
			c = Vector2(u.x, ty)
			hit = foes.filter(func(v): return absf(v.y - ty) < 16 and (v.x - u.x) * u.face > -10)
		"chain":
			foes.sort_custom(func(a, b): return absf(a.x - u.x) + absf(a.y - u.y) < absf(b.x - u.x) + absf(b.y - u.y))
			hit = foes.slice(0, k)
			ev.append(["chain", u, hit])
	if not hit.is_empty(): c = c if s.t in ["cluster", "all", "self", "line", "far"] else Vector2(hit[0].x, hit[0].y)
	if s.has("leap") and not hit.is_empty(): _leap_to(u, hit[0])
	# 연출: 어디에 무슨 이펙트를
	var allies: Array[U] = []
	match s.t:
		"me": allies = [u]
		"allies": allies = _allies(u)
		"ally":
			allies = _allies(u); allies.sort_custom(func(a, b): return a.hp / a.mhp < b.hp / b.mhp); allies = allies.slice(0, k)
		"ally_strong":
			allies = _allies(u); allies.sort_custom(func(a, b): return a.atk > b.atk); allies = allies.slice(0, 1)
		"fallen": allies = _revive_one(u)
	ev.append(["skill", u, c, hit, allies, r])
	var p := u.atk_now() * u.power
	if s.has("d"):
		for h in s.get("hits", 1):
			var delay: float = s.get("delay", 0.0) + h * 0.13
			for v in hit:
				if delay > 0: _late.append([delay, _skill_hit.bind(u, v, p, h == 0)])
				else: _skill_hit(u, v, p, true)
	if s.has("pull"): for v in hit: _shove(v, c if s.t == "cluster" else Vector2(u.x + u.face * 24, u.y), s.pull)
	if s.has("push"): for v in hit: _shove(v, Vector2(v.x + u.face * 80, v.y), s.push)
	if s.has("taunt"):
		for v in _around(u.x, u.y, r, 1 - u.side): v.taunt = u; v.taunt_t = s.taunt
	var team: Array[U] = _allies(u) if s.has("team") else ([u] as Array[U] if allies.is_empty() and s.t != "fallen" else allies)
	if s.t == "fallen" and allies.is_empty(): team = _allies(u)
	if s.has("heal") and not (s.t == "fallen" and not allies.is_empty()): for v in team: _heal(u, v, p * s.heal)
	if s.has("shield"): for v in team: _shield(u, v, p * s.shield)
	if s.has("b"):
		for v in team:
			v.buffs.append([s.b, float(s.bdur)])
			for key in s.b: v.b[key] += s.b[key]
			ev.append(["buff", v])
	if s.has("mana"): for v in team: if v != u: v.mana += s.mana
	if s.has("gold") and u.side == 0 and _skill_gold < 3: _skill_gold += 1; _gold(s.gold, u)
	if s.t == "summon":
		if us.filter(func(v): return v.alive and v.side == u.side).size() < 9:
			for q in k: _foe_child(u, s.s, Vector2(u.x + u.face * 26, clampf(u.y + (q * 2 - 1) * 26, 0, H)), 0.55)
	if again: return
	for e in u.echoes:
		if e[0].alive: e[0].mana += e[1]; u.s_link += e[1]; ev.append(["echo", u, e[0]])
	if u.double > 0 and rng.randf() * 100 < u.double:
		_late.append([0.45, func(): if u.alive: ev.append(["double", u]); _cast(u, true)])

func _mean(a: Array[U]) -> Vector2:
	var s := Vector2.ZERO
	for v in a: s += Vector2(v.x, v.y)
	return s / a.size()

func _skill_hit(u: U, v: U, p: float, first: bool) -> void:
	if not v.alive: return
	var s := u.sk
	_hurt(u, v, p * s.d, false, "skill")
	if not v.alive:
		if s.has("reset") and u.alive: u.mana = u.mmax
		if s.has("kgold") and u.side == 0 and _skill_gold < 4: _skill_gold += s.kgold; _gold(s.kgold, v)
		return
	if s.has("exec") and not v.boss and v.hp / v.mhp * 100 <= s.exec: _hurt(u, v, v.hp + v.sh + 1, true, "exec"); return
	if not first: return
	if s.has("dot"): _dot(u, v, p * s.dot, s.ddur)
	if s.has("stun"): _stun(v, s.stun)
	if s.has("slow"): _slow(v, s.slow, s.sdur)
	if s.has("vuln"): v.vuln = maxf(s.vuln, v.vuln if v.vuln_t > 0 else 0.0); v.vuln_t = maxf(v.vuln_t, s.vdur)

func _shove(v: U, to: Vector2, dist: float) -> void:
	if v.boss: dist *= 0.2
	var d := to - Vector2(v.x, v.y)
	var m := minf(dist, d.length())
	if m < 1: return
	d = d.normalized() * m
	v.x = clampf(v.x + d.x, 4, W - 4); v.y = clampf(v.y + d.y, 0, H)

func _revive_one(u: U) -> Array[U]:
	var dead: Array[U] = us.filter(func(v): return not v.alive and v.side == u.side)
	if dead.is_empty(): return []
	dead.sort_custom(func(a, b): return a.atk * a.mhp > b.atk * b.mhp)
	var v := dead[0]
	v.alive = true; v.hp = v.mhp * 0.5; v.sh = 0; v.dots.clear(); v.stun = 0; v.mana = 0; v.wind = -1; v.cast = -1
	ev.append(["revive", v])
	return [v]

## 한쪽의 전력 (총체력 × 총화력의 제곱근) — 의뢰 고를 때 견주는 값
func strength(side: int) -> float:
	var h := 0.0; var d := 0.0
	for u in us:
		if u.side == side: h += (u.mhp + u.sh) / (1.0 - u.arm / 100); d += u.atk * u.asp * (1 + u.crit / 125) * (1 + 0.5 * u.power)
	return sqrt(h * d) * 0.5
