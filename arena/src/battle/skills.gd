class_name Skills
## 필살기. wants = 자동일 때 지금 쓸지 · cast = 쓰기 · channel = 여러 순간에 걸친 스킬(u.ch)을 한 칸 진행
const WAIT := 4.0             # 좋은 기회가 없어도 이만큼 기다리면 그냥 쓴다

static func wants(s: BattleSim, u: BUnit) -> bool:
	u.wait += BattleSim.DT
	var fs := s.foes(u)
	if fs.is_empty(): return false
	var late := u.wait > WAIT or fs.size() <= 2
	match u.cls:
		"guard": return s.near(u.pos, 80.0, 1 - u.team).size() >= (1 if late else 2)
		"sword", "hammer", "king": return s.near(u.pos, 44.0 if u.cls != "king" else 70.0, 1 - u.team).size() >= (1 if late else 2)
		"priest": return s.mates(u).any(func(m): return m.life < 0.0 and m.ratio() < (0.75 if late else 0.55))
		"bard": return s.near(u.pos, 140.0, 1 - u.team).size() >= 1
		"necro", "rogue": return true
		"archer", "pyro", "cryo", "bomber", "storm", "queen":
			return _cluster(s, u, 46.0).n >= (1 if late else 2)
		"trapper": return fs.any(func(o): return BattleSim.dist(o.pos, u.pos) > 60.0 and BattleSim.dist(o.pos, u.pos) < 190.0) or late
		"spear", "beast", "crossbow": return u.target != null and BattleSim.dist(u.pos, u.target.pos) < u.reach + 70.0
	return u.target != null and BattleSim.dist(u.pos, u.target.pos) < u.reach + 20.0

## 닿는 곳에서 적이 가장 많이 모인 자리
static func _cluster(s: BattleSim, u: BUnit, r: float) -> Dictionary:
	var best := {"n": 0, "pos": u.target.pos if u.target != null and u.target.team != u.team else u.pos + Vector2(u.face * 60.0, 0)}
	for o in s.foes(u):
		if BattleSim.dist(o.pos, u.pos) > u.reach + 40.0: continue
		var n := s.near(o.pos, r, 1 - u.team).size()
		if n > best.n: best = {"n": n, "pos": o.pos}
	return best

static func _foe(s: BattleSim, u: BUnit) -> BUnit:
	if u.target != null and u.target.alive() and u.target.team != u.team: return u.target
	var best: BUnit = null
	for o in s.foes(u):
		if best == null or BattleSim.dist(o.pos, u.pos) < BattleSim.dist(best.pos, u.pos): best = o
	return best

static func cast(s: BattleSim, u: BUnit) -> void:
	var tg := _foe(s, u); var team := 1 - u.team
	u.energy = 0.0; u.wait = 0.0; u.state = BUnit.RECOVER; u.t = 0.35; u.vel = Vector2.ZERO
	if tg != null and absf(tg.pos.x - u.pos.x) > 2.0: u.face = signf(tg.pos.x - u.pos.x)
	s.ev("cast", {"u": u})
	match u.cls:
		"guard":
			var r := 127.0 if u.has("x_guard") else 85.0
			for o in s.near(u.pos, r, team): o.taunt = 2.5; o.taunter = u; o.think = 0.0
			u.shield += u.maxhp * 0.22; s.ev("shield", {"u": u}); s.ev("ring", {"u": u, "pos": u.pos, "r": r, "kind": "taunt"})
			if u.has("x_guard"): u.dr = 2.5; u.dr_amt = 0.5
		"sword": _hold(u, {"k": "whirl", "t": 2.0 if u.has("x_sword") else 1.4, "next": 0.0, "every": 0.2, "r": 40.0, "mul": 0.55, "speed": 0.95})
		"puppet": _hold(u, {"k": "whirl", "t": 2.2, "next": 0.0, "every": 0.2, "r": 44.0, "mul": 0.5, "speed": 2.1})
		"berserk": u.rage = 5.0; s.ev("rage", {"u": u})
		"spear": _dash(s, u, tg, 130.0, 1.8, 13.0, 1 if u.has("x_spear") else 0)
		"beast": _dash(s, u, tg, 300.0, 1.6, 20.0, 0)
		"hammer": _hold(u, {"k": "slam", "t": 0.42})
		"monk":
			_hold(u, {"k": "flurry", "n": 8, "next": 0.1, "tg": tg})
			if u.has("x_monk"): u.invuln = 1.1
		"rogue": _leap(s, u, 3)
		"duelist": u.riposte = 2.2; s.ev("stance", {"u": u})
		"archer":
			var k := 1.5 if u.has("x_archer") else 1.0
			s.zone(u, "rain", _cluster(s, u, 42.0).pos, 42.0 * k, 1.8 * k, 0.3, func(z):
				for o in s.near(z.pos, z.r, team): s.hurt(o, u, u.power() * 0.6, "blast"))
		"crossbow":
			if tg != null: s.shoot(u, tg.pos, {"mul": 2.4, "pierce": 99, "len": 260.0, "kb": 160.0, "big": true, "shot": "bigbolt", "speed": 460.0})
		"bomber": _hold(u, {"k": "bombs", "n": 9 if u.has("x_bomber") else 5, "next": 0.1})
		"trapper":
			var fs := s.foes(u).filter(func(o): return BattleSim.dist(o.pos, u.pos) < 190.0)
			fs.sort_custom(func(a, b): return BattleSim.dist(a.pos, u.pos) > BattleSim.dist(b.pos, u.pos))
			for o in fs.slice(0, 2 if u.has("x_trapper") else 1):
				var to := u.pos + Vector2(signf(o.pos.x - u.pos.x) * 26.0, 0.0)
				s.ev("hook", {"u": u, "target": o, "from": o.pos})
				if s.hurt(o, u, u.power() * 1.4, "proj"): o.push = (to - o.pos) * 4.6 * (0.4 if o.def.get("boss", false) else 1.0); s.stagger(o, 1.0)
		"pyro":
			var at: Vector2 = _cluster(s, u, 50.0).pos
			s.zone(u, "meteor", at, 50.0, 0.84, 9.0, func(z):
				s.ev("blast", {"pos": z.pos, "r": z.r, "shot": "meteor", "u": u})
				for o in s.near(z.pos, z.r, team):
					if s.hurt(o, u, u.power() * 2.6, "blast"): s.ignite(o, u, u.power() * 0.28, 3.0)
				if u.has("x_pyro"):
					s.zone(u, "lava", z.pos, z.r, 4.0, 0.5, func(l):
						for o in s.near(l.pos, l.r, team): s.hurt(o, u, u.power() * 0.4, "blast")), {"delay": 0.8})
		"cryo":
			var ex := {}
			if u.has("x_cryo"): ex.last = func(z):
				for o in s.near(z.pos, z.r, team): s.stagger(o, 0.8)
			var p: Vector2 = _cluster(s, u, 60.0).pos
			for o in s.near(p, 60.0, team):
				if s.hurt(o, u, u.power() * 1.2, "blast"): s.stagger(o, 0.8)
			s.zone(u, "blizzard", p, 60.0, 3.0, 0.5, func(z):
				for o in s.near(z.pos, z.r, team): s.chill(o, 0.8, 0.5); s.hurt(o, u, u.power() * 0.25, "blast"), ex)
		"storm": _hold(u, {"k": "bolts", "n": 9 if u.has("x_storm") else 5, "next": 0.12})
		"priest":
			if u.has("x_priest"):
				for m in s.units:
					if m.team == u.team and not m.alive() and m.life < 0.0:
						u.perks.erase("x_priest"); m.state = BUnit.IDLE; m.hp = m.maxhp * 0.4; m.invuln = 1.0; m.stun = 0.0; m.burn = 0.0; s.ev("revive", {"u": m}); break
			for m in s.mates(u):
				if BattleSim.dist(m.pos, u.pos) < 150.0: s.heal(m, u, u.power() * 2.6); m.dr = 2.5; m.dr_amt = maxf(0.15, m.dr_amt if m.dr > 0.0 else 0.0)
			s.ev("ring", {"u": u, "pos": u.pos, "r": 150.0, "kind": "holy"})
		"bard":
			for m in s.mates(u):
				if m != u and m.life < 0.0: s.gain(m, 30.0)
				m.haste = 4.0; m.haste_amt = maxf(0.25, m.haste_amt)
			s.ev("ring", {"u": u, "pos": u.pos, "r": 120.0, "kind": "song"})
			if u.has("x_bard"): s.cheer(u.team, 60.0, null)
		"necro":
			for i in 3 if u.has("x_necro") else 2:
				var sk := s.spawn({"cls": "skeleton", "level": u.level, "look": u.info.get("look", {}), "hp_mul": 1.5 if u.has("x_necro") else 1.0}, u.team,
					BattleSim.clamp_field(u.pos + Vector2(u.face * 26.0, (i - 0.5) * 30.0)))
				sk.life = 15.0; s.ev("summon", {"u": sk})
		"queen":
			var dir := (tg.pos - u.pos).normalized() if tg != null else Vector2(u.face, 0)
			for i in 8:
				s.zone(u, "spike", BattleSim.clamp_field(u.pos + dir * (34.0 + i * 30.0)), 22.0, 0.45 + i * 0.08, 9.0, func(z):
					s.ev("blast", {"pos": z.pos, "r": z.r, "shot": "spike", "u": u})
					for o in s.near(z.pos, z.r, team):
						if s.hurt(o, u, u.power() * 1.0, "blast"): s.chill(o, 2.0, 0.4); s.stagger(o, 0.3), {"delay": 0.4 + i * 0.08})
		"king":
			s.ev("ring", {"u": u, "pos": u.pos, "r": 90.0, "kind": "roar"})
			for o in s.near(u.pos, 90.0, team):
				if s.hurt(o, u, u.power() * 1.3, "blast"): s.knock(o, u.pos, 330.0); s.stagger(o, 0.6)
			for m in s.mates(u): m.haste = 5.0; m.haste_amt = maxf(0.3, m.haste_amt)

static func _hold(u: BUnit, ch: Dictionary) -> void: u.ch = ch; u.state = BUnit.CAST
static func _done(u: BUnit) -> void: u.ch = {}; u.state = BUnit.RECOVER; u.t = 0.2; u.vel = Vector2.ZERO

static func _dash(s: BattleSim, u: BUnit, tg: BUnit, dist: float, mul: float, r: float, again: int) -> void:
	var dir := (tg.pos - u.pos).normalized() if tg != null else Vector2(u.face, 0)
	if absf(dir.x) > 0.05: u.face = signf(dir.x)
	u.ch = {"k": "dash", "dir": dir, "left": dist, "hit": [], "mul": mul, "r": r, "again": again}; u.state = BUnit.DASH; s.ev("dash", {"u": u, "dir": dir})

static func _leap(s: BattleSim, u: BUnit, chain: int) -> void:
	var o: BUnit = null
	for f in s.foes(u):
		if f.life < 0.0 and (o == null or f.hp < o.hp): o = f
	if o == null: o = _foe(s, u)
	if o == null: return
	var from := u.pos
	u.pos = BattleSim.clamp_field(o.pos - Vector2(o.face * 20.0, 0)); u.face = signf(o.pos.x - u.pos.x) if o.pos.x != u.pos.x else u.face
	u.target = o; u.push = Vector2.ZERO; s.ev("blink", {"u": u, "from": from, "target": o})
	s.hurt(o, u, u.power() * 2.6, "melee")
	if not o.alive() and u.has("x_rogue") and chain > 0: _leap(s, u, chain - 1)

static func counter(s: BattleSim, o: BUnit, src: BUnit) -> void:
	o.face = signf(src.pos.x - o.pos.x) if src.pos.x != o.pos.x else o.face
	s.ev("counter", {"u": o, "target": src}); s.hurt(src, o, o.power() * (2.6 if o.has("x_duelist") else 1.3), "blast")

static func channel(s: BattleSim, u: BUnit) -> void:
	var c := u.ch; var team := 1 - u.team
	u.vel *= 0.8
	match c.k:
		"whirl":
			c.t -= BattleSim.DT; c.next -= BattleSim.DT
			var tg := _foe(s, u)
			var want: Vector2 = s.input.move if u.controlled else ((tg.pos - u.pos).limit_length(14.0) / 14.0 if tg != null else Vector2.ZERO)
			u.pos += want * s.move_speed(u) * c.speed * BattleSim.DT
			if c.next <= 0.0:
				c.next += c.every; var n := 0; s.ev("whirl", {"u": u, "r": c.r})
				for o in s.near(u.pos, c.r, team):
					if s.hurt(o, u, u.power() * c.mul, "melee"): n += 1
					if u.has("x_sword"): o.push += (u.pos - o.pos) * 1.6
				if n >= 3: s.cheer(u.team, 4.0, u)
			if c.t <= 0.0: _done(u)
		"dash":
			var st := 440.0 * BattleSim.DT; c.left -= st
			var p: Vector2 = u.pos + c.dir * st; var q := BattleSim.clamp_field(p); u.pos = q
			for o in s.near(u.pos, c.r + 4.0, team):
				if o in c.hit: continue
				c.hit.append(o)
				if s.hurt(o, u, u.power() * c.mul, "melee"):
					s.knock(o, u.pos - c.dir * 24.0, 190.0)
					if u.cls == "beast": s.stagger(o, 0.5)
			if c.hit.size() == 3: s.cheer(u.team, 6.0, u); c.hit.append(null)
			if c.left <= 0.0 or p.distance_to(q) > 6.0:
				var tg := _foe(s, u)
				if c.again > 0 and tg != null: _dash(s, u, tg, 130.0, c.mul, c.r, c.again - 1)
				else: _done(u)
		"slam":
			c.t -= BattleSim.DT
			if c.t > 0.0: return
			_quake(s, u, u.pos, 2.0, 1.1)
			if u.has("x_hammer"): var at := u.pos; s.zone(u, "quake", at, 58.0, 0.65, 9.0, func(_z): _quake(s, u, at, 1.2, 0.6), {"delay": 0.6})
			_done(u)
		"flurry":
			var o: BUnit = c.tg
			if o == null or not o.alive(): o = _foe(s, u); c.tg = o
			if o == null or c.n <= 0: _done(u); return
			var d := o.pos - u.pos
			if d.length() > 26.0: u.pos += d.normalized() * minf(d.length() - 24.0, 260.0 * BattleSim.DT)
			if absf(d.x) > 2.0: u.face = signf(d.x)
			c.next -= BattleSim.DT
			if c.next > 0.0: return
			c.next = 0.1
			if d.length() > 46.0: return
			c.n -= 1; s.ev("punch", {"u": u, "target": o}); s.hurt(o, u, u.power() * (0.45 if c.n > 0 else 1.6), "melee")
			if c.n == 0: s.knock(o, u.pos, 330.0); s.stagger(o, 0.6)
		"bombs", "bolts":
			c.next -= BattleSim.DT
			if c.next > 0.0: return
			c.next = 0.13 if c.k == "bombs" else 0.17; c.n -= 1
			var fs := s.foes(u).filter(func(o): return BattleSim.dist(o.pos, u.pos) < u.reach + 60.0)
			if not fs.is_empty():
				var o: BUnit = fs[s.rng.randi() % fs.size()]
				if c.k == "bombs": s.shoot(u, o.pos + Vector2(s.rng.randf_range(-16, 16), s.rng.randf_range(-12, 12)), {"mul": 1.1, "splash": 30.0, "speed": 170.0})
				else:
					s.ev("bolt", {"pos": o.pos, "u": u})
					if s.hurt(o, u, u.power() * 1.3, "bolt"): s.stagger(o, 0.35)
			if c.n <= 0: _done(u)

static func _quake(s: BattleSim, u: BUnit, at: Vector2, mul: float, stun: float) -> void:
	s.ev("blast", {"pos": at, "r": 58.0, "shot": "quake", "u": u}); var n := 0
	for o in s.near(at, 58.0, 1 - u.team):
		if s.hurt(o, u, u.power() * mul, "blast"): s.stagger(o, stun); n += 1
	if n >= 3: s.cheer(u.team, 12.0, u)
