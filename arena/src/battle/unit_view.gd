class_name UnitView
extends Node2D
## 한 명의 그림: 몸 그림 + 무기(32방향 그림) + 손. 자세는 시뮬레이션 상태를 보고 정한다.
## 일부러 부드럽게 잇지 않는다 — 준비·타격·되돌림이 뚝뚝 끊겨야 도트가 힘 있어 보인다 (월드 플리퍼 방식)
const FR := {"idle0": 0, "idle1": 1, "blink": 2, "walk0": 3, "wind": 7, "strike": 8, "hurt": 9, "cast": 10, "win": 11, "down": 12}
var u: BUnit
var club := "teal"
var body := Sprite2D.new()
var rig := Node2D.new()              # 몸 + 무기 (공중에 뜨면 통째로 올라간다)
var wpn: Sprite2D; var off: Sprite2D
var hand := Sprite2D.new(); var hand2 := Sprite2D.new()
var mat: ShaderMaterial
var clock := 0.0
var phase := 0.0
var walk := 0.0
var since := 9.0                     # 마지막 타격 뒤 시간
var wind_total := 0.3
var z := 0.0; var vz := 0.0          # 튀어 오른 높이
var flash := 0.0
var hurt := 0.0
var dodged := -9.0                   # 마지막으로 "회피" 글자를 띄운 때
var hold := "swing"
var alt := false
var aim_ang := 0.0
var last := Vector2.ZERO
var won := false
var fade := 1.0
var big := false
var hy := -6.0
var spinf := 1.0
var pull := -1.0                     # 활시위를 당긴 정도

func setup(unit: BUnit, club_: String) -> UnitView:
	u = unit; club = club_; hold = u.def.hold; big = u.def.get("boss", false); phase = randf() * 3.0; last = u.pos
	mat = Art.mat(u.cls, u.info.get("look", {}), club)
	body.texture = Art.tex("chars/" + u.cls); body.hframes = Art.J.frames.size(); body.centered = false
	var s: int = Art.J.chars[u.cls].size; @warning_ignore("integer_division") body.offset = Vector2(-s / 2, 4 - s)
	add_child(rig)
	# 뒤쪽 손 무기는 몸 뒤에
	if u.def.has("off") and u.def.off != "shield": off = _weapon(u.def.off); rig.add_child(off); rig.add_child(hand2)
	rig.add_child(body); wpn = _weapon(u.def.weapon); rig.add_child(wpn)
	if u.def.get("off", "") == "shield": off = _weapon("shield"); rig.add_child(off)
	rig.add_child(hand)
	for h in [hand, hand2]: h.texture = Art.tex("chars/hand"); h.visible = hold != "punch"
	for c in [body, wpn, off, hand, hand2]: if c != null: c.material = mat
	hy = -9.0 if big else -6.0; return self

func _weapon(n: String) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = Art.tex("chars/w_" + n); s.hframes = 8; s.vframes = 4; return s

func top() -> float: return Art.J.chars[u.cls].top + z
func pop(v: float) -> void: vz = maxf(vz, v)

func _place(s: Sprite2D, a: float, p: Vector2, mirror := false) -> void:
	s.flip_h = mirror; s.frame = posmod(roundi((-a if mirror else a) / TAU * 32.0), 32); s.position = p.round()

func tick(dt: float) -> void:
	clock += dt; since += dt; flash = maxf(0.0, flash - dt); hurt = maxf(0.0, hurt - dt)
	z += vz * dt; vz -= 340.0 * dt
	if z <= 0.0:
		if vz < -90.0 and not u.alive(): vz = -vz * 0.42      # 쓰러질 때 한 번 튐
		else: vz = 0.0
		z = 0.0
	var moved := (u.pos - last).length() / maxf(dt, 0.001); last = u.pos
	position = (u.pos * 0.5).round(); rig.position.y = -roundf(z)
	scale.x = u.face * spinf
	mat.set_shader_parameter("flash", Color(1, 1, 1, 1) if flash > 0.0 else (Color(0.3, 0.68, 1.0, 0.34) if u.slow > 0.0 or u.stun > 0.0 and u.slow_amt > 0.4 else (Color(1.0, 0.3, 0.2, 0.26) if u.rage > 0.0 and int(clock * 8.0) % 2 == 0 else Color(1, 1, 1, 0))))
	body.position = Vector2.ZERO; spinf = 1.0; pull = -1.0
	if not u.alive(): _dead(dt); queue_redraw(); return
	modulate.a = 1.0 if u.stealth <= 0.0 else 0.4
	var f := 0
	if won: f = FR.win if fmod(clock * 2.6 + phase, 1.0) < 0.55 else FR.idle0; z = maxf(0.0, sin(fmod(clock * 2.6 + phase, 1.0) * PI)) * 4.0
	elif u.stun > 0.0 or hurt > 0.0: f = FR.hurt
	elif moved > 14.0:
		walk += dt * clampf(moved / 9.0, 5.0, 14.0); f = FR.walk0 + int(walk) % 4
	else:
		var c := fmod(clock + phase, 2.8)
		f = FR.blink if c > 2.68 else (FR.idle1 if fmod(clock * 1.7 + phase, 1.0) > 0.5 else FR.idle0)
	var bob := -1.0 if f == FR.walk0 + 1 or f == FR.walk0 + 3 else (1.0 if f == FR.idle1 else 0.0)
	f = _pose(f, bob); body.frame = f
	queue_redraw()

func _dead(dt: float) -> void:
	body.frame = FR.down if z <= 0.5 and vz == 0.0 else FR.hurt
	for s in [wpn, off, hand, hand2]: if s != null: s.visible = false
	if z <= 0.0: fade -= dt * 0.55
	visible = fade > 0.0 and (fade > 0.35 or int(clock * 16.0) % 2 == 0)

## 손·무기 자세. 돌려주는 값 = 몸 프레임
func _pose(f: int, bob: float) -> int:
	var k := 1.5 if big else 1.0; var a := 0.0; var p := Vector2.ZERO; var wind := -1.0
	if u.state == BUnit.WIND: wind = clampf(1.0 - u.t / maxf(wind_total, 0.01), 0.0, 1.0)
	if u.target != null and (wind >= 0.0 or since < 0.4): var d := u.target.pos - u.pos; aim_ang = clampf(Vector2(absf(d.x), d.y).angle(), -1.1, 1.1)
	elif not (wind >= 0.0 or since < 0.4): aim_ang *= 0.8
	var hit := since < 0.09; var after := since < 0.24
	if wind >= 0.0: f = FR.wind
	if after: f = FR.strike
	wpn.visible = true; var pb := Vector2(0, bob)
	match hold:
		"swing":
			a = 0.55; p = Vector2(6, hy)
			if wind >= 0.0: a = [0.1, -0.7, -1.35, -1.5][mini(3, int(wind * 5.0))]; p = Vector2(-1, hy - 5) if wind > 0.35 else Vector2(3, hy - 3)
			elif hit: a = 2.0 + aim_ang * 0.6; p = Vector2(9, hy)
			elif after: a = 2.55 + aim_ang * 0.6; p = Vector2(8, hy + 2)
			if alt and off != null and u.cls == "rogue" and after: a = 0.55; p = Vector2(6, hy)
		"thrust":
			a = 0.95; p = Vector2(4, hy + 1)
			if wind >= 0.0: a = 1.57 + aim_ang; p = Vector2(-3 if wind > 0.4 else 1, hy)
			elif hit: a = 1.57 + aim_ang; p = Vector2(13, hy) + Vector2(0, sin(aim_ang) * 8.0)
			elif after: a = 1.57 + aim_ang; p = Vector2(9, hy)
		"punch":
			a = 1.57; p = Vector2(7, hy - 1); var q := Vector2(2, hy)
			if wind >= 0.0: p = Vector2(1, hy) if not alt else p; q = Vector2(-4, hy) if alt else q
			elif after:
				if alt: q = Vector2(14, hy + sin(aim_ang) * 6.0)
				else: p = Vector2(15, hy + sin(aim_ang) * 6.0)
			_place(off, 1.57, q + pb)
		"bow":
			a = aim_ang * 0.5; p = Vector2(8, hy)
			if wind >= 0.0: a = aim_ang; p = Vector2(9, hy - 1); pull = wind
			elif after: a = aim_ang; p = Vector2(10, hy - 1)
		"aim":
			a = 1.45; p = Vector2(6, hy + 1)
			if wind >= 0.0: a = 1.57 + aim_ang; p = Vector2(7, hy)
			elif hit: a = 1.3 + aim_ang; p = Vector2(2, hy - 1)
		"throw":
			p = Vector2(7, hy - 2)
			if wind >= 0.0: p = Vector2(-3, hy - 9) if wind > 0.3 else Vector2(4, hy - 6)
			elif since < 0.5: wpn.visible = false; p = Vector2(9, hy)
		"staff":
			a = 0.15; p = Vector2(7, hy)
			if wind >= 0.0: a = -0.35; p = Vector2(5, hy - 4)
			elif hit: a = 1.0; p = Vector2(10, hy - 1)
			elif after: a = 0.7; p = Vector2(9, hy)
		"lute":
			a = 1.0; p = Vector2(4, hy + 1)
			if wind >= 0.0: a = 0.8 + (0.2 if int(clock * 14.0) % 2 == 0 else 0.0)
			elif after: a = 1.25
	if not u.ch.is_empty(): f = _channel(f, u.ch); a = _ca; p = _cp; pb = Vector2.ZERO
	elif u.riposte > 0.0: a = 0.0; p = Vector2(8, hy - 3); f = FR.wind
	if u.stun > 0.0: a = 2.4; p = Vector2(5, hy + 2)
	if won: a = -0.2 if f == FR.win else 0.2; p = Vector2(7, hy - 7)
	p *= Vector2(k, 1.0); p += pb
	_place(wpn, a, p, hold == "bow"); hand.position = p.round()
	if off != null:
		if u.def.off == "shield": _place(off, 0.0, Vector2(4, hy + 1) + pb if u.state != BUnit.WIND else Vector2(1, hy + 1)); off.position.x += 2.0 if u.taunt > 0.0 or u.dr > 0.0 else 0.0
		elif u.cls == "rogue":
			var q := Vector2(-5, hy + 1)
			if alt and wind >= 0.0: _place(off, -1.3, q + Vector2(-2, -4))
			elif alt and after: q = Vector2(8, hy); _place(off, 2.1, q)
			else: _place(off, -0.5 if wind < 0.0 else 0.2, q + pb)
			hand2.position = off.position
	return f

var _ca := 0.0
var _cp := Vector2.ZERO
func _channel(f: int, c: Dictionary) -> int:
	match c.k:
		"whirl": spinf = 1.0 if int(clock * 16.0) % 2 == 0 else -1.0; _ca = 1.57; _cp = Vector2(9, hy); return FR.strike
		"slam":
			if c.t > 0.12: _ca = -0.35; _cp = Vector2(3, hy - 11); z = sin(clampf((0.42 - c.t) / 0.42, 0.0, 1.0) * PI * 0.9) * 14.0; return FR.cast
			_ca = 2.3; _cp = Vector2(9, hy + 1); return FR.strike
		"dash": _ca = 1.57; _cp = Vector2(11, hy); return FR.strike
		"flurry":
			var on := int(clock * 20.0) % 2 == 0; _ca = 1.57; _cp = Vector2(15 if on else 4, hy)
			if off != null: _place(off, 1.57, Vector2(4 if on else 14, hy - 1))
			return FR.strike if on else FR.wind
		"bombs": wpn.visible = int(clock * 14.0) % 2 == 0; _ca = 0.0; _cp = Vector2(5 if wpn.visible else 9, hy - 7); return FR.cast
		"bolts": _ca = -0.1; _cp = Vector2(6, hy - 9); return FR.cast
	return f

func _draw() -> void:
	var w := (11.0 if big else 7.0) - minf(z * 0.12, 3.0)      # 그림자
	for r in [[0, 1.0], [1, 0.9], [-1, 0.9], [2, 0.55]]: draw_rect(Rect2(-roundf(w * r[1]), r[0], roundf(w * r[1]) * 2.0, 1), Color(0.3, 0.12, 0.2, 0.3))
	if pull >= 0.0:                    # 활시위와 메긴 화살
		var c := wpn.position; var back := c + Vector2.from_angle(aim_ang) * (-2.0 - pull * 6.0); var n := Vector2.from_angle(aim_ang + PI * 0.5)
		for s in [-7.0, 7.0]: _dots(c + n * s - Vector2.from_angle(aim_ang) * 2.0, back, Color("fffaf0"))
		_dots(back, c + Vector2.from_angle(aim_ang) * 6.0, Color("7a4630"))

func _dots(a: Vector2, b: Vector2, col: Color) -> void:
	var n := int(maxf(absf(a.x - b.x), absf(a.y - b.y)))
	for i in n + 1: draw_rect(Rect2((a.lerp(b, float(i) / maxf(n, 1)) + rig.position).round(), Vector2.ONE), col)
