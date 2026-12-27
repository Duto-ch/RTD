class_name BattleSim
extends RefCounted
## 한 경기의 규칙. step() 을 DT 마다 부르면 진행되고, 일어난 일은 events 에 쌓인다(화면·소리가 읽고 비움).
## 좌표는 화면(640x360) 그대로, 발 위치 기준. 세로는 원근 때문에 1.25배 멀게 잰다.
const DT := 1.0 / 30.0
const WORLD := Vector2(1280, 544)      # 경기장 전체. 화면(640x360)보다 넓어 카메라가 따라다닌다
const CENTER := Vector2(640, 300)
const FIELD := Vector2(570, 132)
const START := Vector2(640, 268)       # 두 팀이 마주 서는 곳. 관중석이 보이게 가운데보다 조금 위
const YK := 1.25
const STORM := 55.0           # 이 시간이 지나면 모래폭풍 — 모두 점점 큰 피해
const CHEER_BAR := 100.0
const SHOUTS := ["charge", "brace", "focus"]

var rng := RandomNumberGenerator.new()
var units: Array[BUnit] = []
var projs: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var events: Array[Dictionary] = []
var time := 0.0
var winner := -1
var teams := [{}, {}]         # tactic{stance,aim} · cheer · relics · ai
var input := {"move": Vector2.ZERO, "aim": Vector2.ZERO, "attack": false, "skill": false, "dodge": false}
var _id := 0
var _first_blood := false
var log_lead: Array[float] = []   # 1초마다 우리 쪽 체력 비율 - 상대 비율 (재미 지표용)

func setup(a: Dictionary, b: Dictionary, seed_: int) -> BattleSim:
	rng.seed = seed_
	for i in 2:
		var s: Dictionary = [a, b][i]
		teams[i] = {"stance": s.get("stance", "even"), "aim": s.get("aim", "near"), "cheer": 70.0 if s.get("relics", {}).has("banner") else 0.0, "total": 0.0,
			"relics": s.get("relics", {}), "ai": s.get("ai", true), "shout_cd": 0.0, "name": s.get("name", ""), "used": 0}
		for m in s.units: spawn(m, i, slot_pos(i, m.get("slot", 0)))
	return self

static func slot_pos(team: int, slot: int) -> Vector2:
	## slot = 줄(0 앞 · 1 가운데 · 2 뒤) * 4 + 위아래(0~3)
	var side := -1.0 if team == 0 else 1.0
	@warning_ignore("integer_division")
	var col := slot / 4
	return START + Vector2(side * (172.0 + col * 64.0 + (slot % 2) * 10.0), (slot % 4 - 1.5) * 42.0)

func spawn(m: Dictionary, team: int, p: Vector2) -> BUnit:
	var u := BUnit.new().setup(m, team, _id); _id += 1
	u.pos = p; u.home = p; u.face = 1.0 if team == 0 else -1.0
	u.think = rng.randf() * 0.3; u.cd = rng.randf() * 0.25
	var r: Dictionary = teams[team].relics
	if r.has("drum"): u.energy += 25.0
	if r.has("iron"): u.maxhp *= 1.10; u.hp = u.maxhp
	if r.has("whet"): u.atk *= 1.08
	if r.has("salve"): u.shield += u.maxhp * 0.12
	if r.has("boots"): u.spd *= 1.12
	units.append(u); ev("spawn", {"u": u})
	return u

func ev(kind: String, d: Dictionary) -> void:
	d.k = kind; events.append(d)

static func dist(a: Vector2, b: Vector2) -> float:
	return Vector2(a.x - b.x, (a.y - b.y) * YK).length()

func foes(u: BUnit) -> Array[BUnit]: return units.filter(func(o): return o.team != u.team and o.alive() and o.stealth <= 0.0)
func mates(u: BUnit) -> Array[BUnit]: return units.filter(func(o): return o.team == u.team and o.alive())
func living(team: int) -> Array[BUnit]: return units.filter(func(o): return o.team == team and o.alive())
func near(p: Vector2, r: float, team: int) -> Array[BUnit]:
	return units.filter(func(o): return o.team == team and o.alive() and dist(o.pos, p) <= r + o.radius * 0.6)

func team_ratio(team: int) -> float:
	var h := 0.0; var m := 0.0
	for u in units:
		if u.team == team and u.life < 0.0: h += maxf(u.hp, 0.0); m += u.maxhp
	return h / maxf(m, 1.0)

static func clamp_field(p: Vector2, pad := 0.0) -> Vector2:
	var q := (p - CENTER) / (FIELD - Vector2(pad, pad))
	var n := pow(pow(absf(q.x), 3.0) + pow(absf(q.y), 3.0), 1.0 / 3.0)
	return p if n <= 1.0 else CENTER + (p - CENTER) / n

# ---------------------------------------------------------------- 진행
func step() -> void:
	if winner >= 0: return
	var before := time
	time += DT
	if int(before) != int(time): log_lead.append(team_ratio(0) - team_ratio(1))
	for u in units:
		if u.alive(): _tick(u)
	_projectiles(); _zones(); _separate()
	if time > STORM:
		if before <= STORM: ev("storm", {})
		for u in units:
			if u.alive(): _lose(u, u.maxhp * (0.012 + 0.004 * (time - STORM)) * DT * 3.0, null, "storm")
	for i in 2:
		teams[i].shout_cd = maxf(0.0, teams[i].shout_cd - DT)
		if teams[i].ai: _ai_shout(i)
	var a := living(0).filter(func(u): return u.life < 0.0).size(); var b := living(1).filter(func(u): return u.life < 0.0).size()
	if a == 0 or b == 0:
		winner = 0 if b == 0 and a > 0 else (1 if a == 0 and b > 0 else (0 if team_ratio(0) >= team_ratio(1) else 1))
		ev("end", {"winner": winner})

func _tick(u: BUnit) -> void:
	for k in ["stun", "slow", "haste", "burn", "dr", "invuln", "stealth", "rage", "riposte", "taunt", "mark", "kite", "kite_cd", "dodge_cd", "cd"]:
		u.set(k, maxf(0.0, u.get(k) - DT))
	if u.life > 0.0:
		u.life -= DT
		if u.life <= 0.0: _die(u, null); return
	if u.burn > 0.0: _lose(u, u.burn_dps * DT, u.burn_src, "burn")
	if u.has("regen") and u.alive(): u.hp = minf(u.maxhp, u.hp + u.maxhp * 0.013 * DT)
	if not u.alive(): return
	gain(u, 4.0 * DT)
	u.pos += u.push * DT; u.push *= 0.84
	if u.stun > 0.0:
		if u.state == BUnit.WIND: u.state = BUnit.IDLE
		u.vel *= 0.7; u.pos = clamp_field(u.pos); return
	if not u.ch.is_empty(): Skills.channel(self, u); u.pos = clamp_field(u.pos); return
	if u.state == BUnit.WIND:
		u.t -= DT
		if u.t <= 0.0: _strike(u)
	elif u.state == BUnit.RECOVER:
		u.t -= DT
		if u.t <= 0.0: u.state = BUnit.IDLE
	if u.controlled: _drive(u)
	else: _brain(u)
	u.pos = clamp_field(u.pos + u.vel * DT)

func move_speed(u: BUnit) -> float:
	var s := u.spd
	if u.slow > 0.0: s *= 1.0 - u.slow_amt
	if u.haste > 0.0: s *= 1.0 + u.haste_amt * 0.8
	if u.rage > 0.0: s *= 1.3
	if teams[u.team].stance == "charge": s *= 1.16
	if u.state == BUnit.WIND: s *= 0.18
	return s

func atk_rate(u: BUnit) -> float:
	var s := 1.0
	if u.slow > 0.0: s *= 1.0 - u.slow_amt * 0.5
	if u.haste > 0.0: s *= 1.0 + u.haste_amt
	if u.rage > 0.0: s *= 1.6
	if u.cls == "berserk": s *= 1.0 + (1.0 - u.ratio()) * 0.55
	for m in units:
		if m.cls == "bard" and m.team == u.team and m != u and m.alive() and dist(m.pos, u.pos) < 90.0: s *= 1.12; break
	return s

# ---------------------------------------------------------------- 자동 판단
func _brain(u: BUnit) -> void:
	u.think -= DT
	if u.think <= 0.0 or u.target == null or not u.target.alive() or u.target.stealth > 0.0:
		u.think = 0.35 + rng.randf() * 0.15; u.target = _pick(u)
	if u.energy >= 100.0 and u.ready() and Skills.wants(self, u): Skills.cast(self, u); return
	if u.target == null: u.vel *= 0.8; return
	var d := dist(u.pos, u.target.pos); var want := Vector2.ZERO
	var gap := u.reach + u.target.radius * 0.5
	if u.kite > 0.0: want = _away(u)
	elif d > gap:
		want = (u.target.pos - u.pos).normalized()
		# 수비: 초반에는 자리를 지키며 상대가 오기를 기다린다
		if teams[u.team].stance == "hold" and time < 8.0 and u.taunt <= 0.0 and u.cls != "rogue" and d > gap + 34.0:
			want = (u.home - u.pos) / 18.0; want = want.limit_length(1.0)
	elif u.ranged() and u.kite_cd <= 0.0 and u.state != BUnit.WIND:
		for o in foes(u):
			if not o.ranged() and dist(o.pos, u.pos) < 40.0: u.kite = 0.55; u.kite_cd = 2.4; break
	if u.kite <= 0.0: want = (want + _spread(u)).limit_length(1.0)
	u.vel = u.vel.lerp(want * move_speed(u), 0.22)
	if absf(u.target.pos.x - u.pos.x) > 3.0 and u.kite <= 0.0: u.face = signf(u.target.pos.x - u.pos.x)
	if d <= gap and u.ready() and u.cd <= 0.0 and u.kite <= 0.0: swing(u)

## 같은 편끼리 겹치지 않게 비켜 선다 — 한 적을 여럿이 때릴 때 둘러싸는 모양이 된다
func _spread(u: BUnit) -> Vector2:
	var v := Vector2.ZERO
	for m in mates(u):
		if m == u: continue
		var d := dist(m.pos, u.pos)
		if d < 38.0 and d > 0.01: v += (u.pos - m.pos) / d * (1.0 - d / 38.0) * 1.5
	return v + (START - u.pos) * Vector2(0.0004, 0.004)      # 벽에 붙은 싸움을 가운데로 살살 끈다

func _away(u: BUnit) -> Vector2:
	var v := Vector2.ZERO
	for o in foes(u):
		var d := dist(o.pos, u.pos)
		if d < 90.0: v += (u.pos - o.pos).normalized() * (90.0 - d)
	v += (CENTER - u.pos) * 0.12       # 벽에 붙어 갇히지 않게
	return v.normalized()

func _pick(u: BUnit) -> BUnit:
	if u.taunt > 0.0 and u.taunter != null and u.taunter.alive(): return u.taunter
	var fs := foes(u)
	if fs.is_empty(): return null
	if u.def.kind == "heal":
		var low: BUnit = null
		for m in mates(u):
			if m.life < 0.0 and m.ratio() < 0.9 and (low == null or m.ratio() < low.ratio()): low = m
		if low != null: return low
	var aim: String = teams[u.team].aim
	if u.def.role == "dive" and aim == "near": aim = "back"
	var best: BUnit = null; var bs := INF
	for o in fs:
		var s := dist(o.pos, u.pos)
		if o == u.target: s -= 22.0
		if o.life > 0.0: s += 26.0
		if o.mark > 0.0: s -= 260.0
		match aim:
			"weak": s += o.ratio() * 80.0 + o.hp * 0.02
			"back": s += (-75.0 if u.ranged() else -30.0) if o.reach > 80.0 else 0.0
			"captain": s += (-60.0 if u.ranged() else -24.0) if o.captain or o.def.get("boss", false) else 0.0
		if s < bs: bs = s; best = o
	return best

## 직접 조종 (이동·조준·구르기·필살). 버튼을 누르고 있거나 자동 공격 거리면 공격
func _drive(u: BUnit) -> void:
	if input.dodge and u.dodge_cd <= 0.0 and u.state != BUnit.CAST:
		u.dodge_cd = 2.2; u.invuln = maxf(u.invuln, 0.34); u.state = BUnit.IDLE
		var d: Vector2 = input.move if input.move.length() > 0.1 else Vector2(u.face, 0)
		u.push = d.normalized() * 330.0; ev("dodge", {"u": u, "dir": d.normalized()})
	input.dodge = false
	var best: BUnit = null; var bs := INF
	for o in foes(u):
		var s := dist(o.pos, u.pos) + dist(o.pos, input.aim) * 0.9
		if s < bs: bs = s; best = o
	if u.def.kind == "heal":
		var low := _pick(u)
		if low != null and low.team == u.team: best = low
	u.target = best
	if input.skill and u.energy >= 100.0 and u.ready() and best != null: Skills.cast(self, u); input.skill = false; return
	u.vel = u.vel.lerp(input.move.limit_length(1.0) * move_speed(u) * 1.18, 0.35)
	if best == null: return
	var gap := u.reach + best.radius * 0.5
	if input.move.length() < 0.1 or input.attack: u.face = signf(best.pos.x - u.pos.x) if absf(best.pos.x - u.pos.x) > 2.0 else u.face
	elif absf(input.move.x) > 0.1: u.face = signf(input.move.x)
	if u.ready() and u.cd <= 0.0 and dist(u.pos, best.pos) <= gap: swing(u)

# ---------------------------------------------------------------- 기본 공격
func swing(u: BUnit) -> void:
	var r := atk_rate(u)
	u.state = BUnit.WIND; u.t = u.def.wind / r; u.cd = u.interval / r; u.combo += 1
	ev("swing", {"u": u, "wind": u.t, "total": u.cd, "target": u.target})

func _strike(u: BUnit) -> void:
	u.state = BUnit.RECOVER; u.t = minf(0.18, u.cd * 0.5)
	var o := u.target
	if o == null or not o.alive(): return
	u.strikes += 1; gain(u, 11.0)
	ev("strike", {"u": u, "target": o})
	var mul := 3.0 if u.strikes == 1 and u.has("opener") else 1.0
	match u.def.kind:
		"melee":
			if dist(u.pos, o.pos) > u.reach + o.radius + 14.0: ev("whiff", {"u": u}); return
			var dir := (o.pos - u.pos).normalized(); var n := 0
			var hits: Array[BUnit] = [o]
			if u.def.arc > 0.0:
				for f in foes(u):
					if f != o and dist(f.pos, u.pos) <= u.reach + f.radius + 4.0 and absf(dir.angle_to(f.pos - u.pos)) < u.def.arc: hits.append(f)
			for f in hits:
				if hurt(f, u, u.power() * mul * (1.0 if f == o else 0.7), "melee"): n += 1
				if u.cls == "hammer": knock(f, u.pos, 150.0)
				if u.cls == "monk" and u.strikes % 4 == 0: knock(f, u.pos, 190.0)
				if u.cls == "trapper": chill(f, 1.4, 0.3)
			if n >= 3: cheer(u.team, 8.0, u)
		"proj": shoot(u, o.pos, {"mul": mul, "target": o})
		"chain":
			var seen: Array[BUnit] = []; var from := u.pos; var cur := o; var pts := [u.pos]
			for i in int(u.def.chain):
				seen.append(cur); pts.append(cur.pos); hurt(cur, u, u.power() * mul * pow(0.72, i), "bolt"); from = cur.pos
				var nx: BUnit = null; var nd := 78.0
				for f in foes(u):
					if not f in seen and dist(f.pos, from) < nd: nd = dist(f.pos, from); nx = f
				if nx == null: break
				cur = nx
			ev("chain", {"u": u, "pts": pts})
		"heal":
			if o.team == u.team: heal(o, u, u.power() * 1.45)
			else: shoot(u, o.pos, {"mul": 0.8, "target": o, "shot": "holy", "speed": 210.0})

func shoot(u: BUnit, at: Vector2, o := {}) -> void:
	var from := u.pos + Vector2(u.face * 10.0, 0)
	var d := {"id": _id, "u": u, "team": u.team, "from": from, "pos": from, "shot": o.get("shot", u.def.get("shot", "arrow")),
		"dir": (at - from).normalized(), "speed": o.get("speed", u.def.get("speed", 200.0)), "dmg": u.power() * o.get("mul", 1.0),
		"pierce": o.get("pierce", u.def.get("pierce", 0)), "splash": o.get("splash", u.def.get("splash", 0.0)), "hit": [],
		"left": o.get("len", 300.0), "lob": o.get("lob", u.def.get("lob", false)), "to": at, "target": o.get("target"), "kb": o.get("kb", 0.0), "big": o.get("big", false), "p": 0.0}
	_id += 1
	if d.lob: d.dur = maxf(0.35, from.distance_to(at) / d.speed)
	projs.append(d); ev("shoot", {"u": u, "p": d})

func _projectiles() -> void:
	for p in projs:
		if p.lob:
			p.p = minf(1.0, p.p + DT / p.dur); p.pos = p.from.lerp(p.to, p.p)
			if p.p >= 1.0: _blast(p, p.to); p.left = 0.0
			continue
		# 관통하지 않는 투사체는 살짝 따라간다 (빗나가는 답답함을 줄임)
		var tg: BUnit = p.target
		if tg != null and tg.alive() and p.pierce == 0 and tg.stealth <= 0.0: p.dir = p.dir.lerp((tg.pos - p.pos).normalized(), 0.2).normalized()
		var s: float = p.speed * DT; p.pos += p.dir * s; p.left -= s
		for o in units:
			if o.team == p.team or not o.alive() or o in p.hit or o.stealth > 0.0: continue
			if dist(o.pos, p.pos) > o.radius + (12.0 if p.big else 4.0): continue
			p.hit.append(o)
			if p.splash > 0.0: _blast(p, p.pos); p.left = 0.0; break
			if hurt(o, p.u, p.dmg, "proj"):
				_on_shot(p, o)
				if p.kb > 0.0: knock(o, p.pos - p.dir * 20.0, p.kb)
			if p.pierce <= 0: p.left = 0.0; break
			p.pierce -= 1
	for p in projs:
		if p.left <= 0.0: ev("gone", {"p": p})
	projs = projs.filter(func(p): return p.left > 0.0)

func _on_shot(p: Dictionary, o: BUnit) -> void:
	match p.shot:
		"fire": ignite(o, p.u, p.u.power() * 0.22, 2.4)
		"ice": chill(o, 1.8, 0.35)
		"soul": heal(p.u, p.u, p.dmg * 0.3, true)
		"bigbolt":
			if p.u.has("x_crossbow"): stagger(o, 1.0)

func _blast(p: Dictionary, at: Vector2) -> void:
	ev("blast", {"pos": at, "r": p.splash, "shot": p.shot, "u": p.u}); var n := 0
	for o in near(at, p.splash, 1 - p.team):
		if hurt(o, p.u, p.dmg * (1.0 if dist(o.pos, at) < p.splash * 0.6 else 0.7), "blast"): _on_shot(p, o); n += 1
		if p.shot == "bomb": knock(o, at, 80.0)
	if n >= 3: cheer(p.team, 8.0, p.u)

func _zones() -> void:
	for z in zones:
		z.t -= DT; z.next -= DT
		if z.next <= 0.0: z.next += z.every; z.fn.call(z)
		if z.t <= 0.0:
			if z.has("last"): z.last.call(z)
			ev("zone_end", {"z": z})
	zones = zones.filter(func(z): return z.t > 0.0)

func zone(u: BUnit, kind: String, at: Vector2, r: float, dur: float, every: float, fn: Callable, extra := {}) -> void:
	var z := {"id": _id, "u": u, "team": u.team, "kind": kind, "pos": at, "r": r, "t": dur, "dur": dur, "every": every, "next": extra.get("delay", every), "fn": fn}
	z.merge(extra); _id += 1; zones.append(z); ev("zone", {"z": z})

func _separate() -> void:
	for i in units.size():
		var a := units[i]
		if not a.alive(): continue
		for j in range(i + 1, units.size()):
			var b := units[j]
			if not b.alive(): continue
			var d := b.pos - a.pos; d.y *= YK; var m := a.radius + b.radius + (2.0 if a.team == b.team else 0.0); var l := d.length()
			if l >= m: continue
			if l < 0.01: d = Vector2(rng.randf() - 0.5, rng.randf() - 0.5); l = maxf(d.length(), 0.01)
			var v := d / l * (m - l) * 0.28; v.y /= YK
			a.pos = clamp_field(a.pos - v); b.pos = clamp_field(b.pos + v)

# ---------------------------------------------------------------- 피해·회복·상태
func gain(u: BUnit, n: float) -> void:
	if u.def.skill == "" or not u.ch.is_empty(): return
	var was := u.energy
	u.energy = minf(100.0, u.energy + n * (1.3 if u.has("flow") else 1.0))
	if was < 100.0 and u.energy >= 100.0: ev("ready", {"u": u})

## 피해를 준다. 피하거나 막혀 0이면 false
func hurt(o: BUnit, src: BUnit, dmg: float, kind: String) -> bool:
	if not o.alive() or o.invuln > 0.0: return false
	var melee := kind == "melee"
	if o.riposte > 0.0 and kind != "blast":
		ev("parry", {"u": o, "src": src})
		if src != null and dist(src.pos, o.pos) < 64.0: Skills.counter(self, o, src)
		return false
	if o.cls == "duelist" and rng.randf() < 0.20:
		ev("miss", {"u": o}); cheer(o.team, 2.0, o); return false
	var c := rng.randf() < src.crit
	var d := dmg * rng.randf_range(0.92, 1.08) * (1.6 if c else 1.0)
	if src.has("execute") and o.ratio() < 0.35: d *= 1.45
	if src.has("giant") and o.maxhp > src.maxhp: d *= 1.24
	if o.mark > 0.0: d *= 1.25
	d *= 1.0 - o.armor
	if o.dr > 0.0: d *= 1.0 - o.dr_amt
	if teams[o.team].stance == "charge": d *= 1.06
	elif teams[o.team].stance == "hold": d *= 0.97
	if src != null and time < 8.0 and teams[src.team].stance == "charge": d *= 1.12
	if o.cls == "guard" and kind == "proj": d *= 0.5; ev("block", {"u": o})
	for m in units:
		if m != o and m.team == o.team and m.alive() and m.has("guardian") and dist(m.pos, o.pos) < 60.0: d *= 0.86; break
	if melee and o.has("thorns") and src.alive(): _lose(src, d * 0.25, o, "thorns")
	ev("hit", {"u": o, "src": src, "dmg": d, "crit": c, "kind": kind})
	gain(o, d / o.maxhp * 55.0)
	if c: cheer(src.team, 1.5, src)
	if src.alive():
		var steal := (0.14 if src.has("leech") else 0.0) + (0.35 if src.rage > 0.0 else 0.0)
		if steal > 0.0: heal(src, src, d * steal, true)
		if src.has("chill"): chill(o, 1.2, 0.25)
	if o.cls == "puppet" and o.combo < 9000 and o.ratio() < 0.5: o.combo = 9000; o.shield += o.maxhp * 0.18; ev("shield", {"u": o})
	_lose(o, d, src, kind)
	return true

func _lose(o: BUnit, d: float, src: BUnit, kind: String) -> void:
	if not o.alive() or (o.invuln > 0.0 and kind != "storm"): return
	if o.shield > 0.0: var s := minf(o.shield, d); o.shield -= s; d -= s
	o.hp -= d; o.taken += d
	if src != null: src.dealt += d
	if o.hp > 0.0: return
	if o.has("undying"): o.perks.erase("undying"); o.hp = o.maxhp * 0.08; o.invuln = 1.5; ev("undying", {"u": o}); cheer(o.team, 20.0, o); return
	if o.rage > 0.0 and o.has("x_berserk"): o.hp = 1.0; return
	_die(o, src)

func _die(o: BUnit, src: BUnit) -> void:
	o.hp = 0.0; o.state = BUnit.DEAD; o.ch = {}; o.vel = Vector2.ZERO
	ev("death", {"u": o, "src": src})
	if o.life >= 0.0: return
	for m in units:
		if m.alive() and m.team == o.team:
			if m.has("avenger"): m.bonus_atk += 0.22
			if m.cls == "king": m.bonus_atk += 0.15
	if o.has("burst"):
		ev("blast", {"pos": o.pos, "r": 46.0, "shot": "bomb", "u": o})
		for f in near(o.pos, 46.0, 1 - o.team): hurt(f, o, o.atk * 2.4, "blast")
	# 대장이 쓰러지면 그 편은 사기가 꺾인다
	if o.captain:
		for m in living(o.team): chill(m, 6.0, 0.22)
		ev("captain_down", {"u": o})
		cheer(1 - o.team, 25.0, null)
	if src == null or src.team == o.team: return
	src.kills += 1
	cheer(src.team, 30.0 + (15.0 if not _first_blood else 0.0) + (15.0 if src.alive() and src.ratio() < 0.2 else 0.0), src)
	if not _first_blood: _first_blood = true; ev("first", {"u": src})
	if src.has("hunter"): gain(src, 50.0)
	if src.cls == "beast": heal(src, src, src.maxhp * 0.10, true)

func heal(o: BUnit, src: BUnit, n: float, quiet := false) -> void:
	if not o.alive(): return
	var g := minf(n, o.maxhp - o.hp); o.hp += g; src.healed += g
	if g > 1.0: ev("heal", {"u": o, "src": src, "n": g, "quiet": quiet})

func knock(o: BUnit, from: Vector2, v: float) -> void:
	if o.def.get("boss", false): v *= 0.3
	o.push += (o.pos - from).normalized() * v
func chill(o: BUnit, dur: float, amt: float) -> void:
	if o.invuln > 0.0: return
	o.slow_amt = maxf(amt, o.slow_amt if o.slow > 0.0 else 0.0); o.slow = maxf(o.slow, dur)
func ignite(o: BUnit, src: BUnit, dps: float, dur: float) -> void: o.burn = dur; o.burn_dps = maxf(dps, o.burn_dps if o.burn > 0.0 else 0.0); o.burn_src = src
func stagger(o: BUnit, dur: float) -> void:
	if o.invuln > 0.0 or not o.alive(): return
	if o.def.get("boss", false): dur *= 0.4
	o.stun = maxf(o.stun, dur); o.ch = {}; ev("stun", {"u": o, "dur": dur})
	if o.state == BUnit.CAST: o.state = BUnit.IDLE

# ---------------------------------------------------------------- 환호·호령
func cheer(team: int, n: float, u: BUnit) -> void:
	if u != null and u.has("star"): n *= 2.0
	if teams[team].relics.has("herald"): n *= 1.25
	teams[team].total += n
	var was: float = teams[team].cheer
	teams[team].cheer = minf(CHEER_BAR * 3.0, was + n)
	if n >= 8.0: ev("cheer", {"team": team, "n": n})

func shout(team: int, kind: String, tg: BUnit = null) -> bool:
	var T: Dictionary = teams[team]
	if T.cheer < CHEER_BAR or T.shout_cd > 0.0 or winner >= 0: return false
	T.cheer -= CHEER_BAR; T.shout_cd = 1.2; T.used += 1
	match kind:
		"charge":
			for u in living(team): u.haste = 4.5; u.haste_amt = maxf(0.35, u.haste_amt if u.haste > 0.0 else 0.0)
		"brace":
			for u in living(team): u.dr = 3.5; u.dr_amt = 0.42; heal(u, u, u.maxhp * 0.05, true)
		"focus":
			if tg == null or not tg.alive(): tg = _weakest(1 - team)
			if tg != null:
				tg.mark = 5.0
				for u in living(team): u.target = tg; u.think = 0.5
	ev("shout", {"team": team, "kind": kind, "u": tg}); return true

## 끝난 경기 정리 (서로 가리키는 참조를 끊어 메모리를 돌려준다)
func close() -> void:
	for u in units: u.target = null; u.taunter = null; u.burn_src = null; u.ch = {}
	projs.clear(); zones.clear(); events.clear()

func _weakest(team: int) -> BUnit:
	var b: BUnit = null
	for u in living(team):
		if u.life < 0.0 and (b == null or u.hp < b.hp): b = u
	return b

func _ai_shout(team: int) -> void:
	if teams[team].cheer < CHEER_BAR or teams[team].shout_cd > 0.0: return
	if rng.randf() > 0.02: return
	var w := _weakest(1 - team)
	if w != null and w.ratio() < 0.5: shout(team, "focus", w)
	elif team_ratio(team) < 0.45: shout(team, "brace")
	else: shout(team, "charge")
