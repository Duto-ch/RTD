class_name UnitView
extends Node2D
## 한 명의 그림: 몸 그림 + 무기(32방향 그림) + 손. 자세는 시뮬레이션 상태를 보고 정한다.
## 일부러 부드럽게 잇지 않는다 — 준비·타격·되돌림이 뚝뚝 끊겨야 도트가 힘 있어 보인다 (월드 플리퍼 방식)
const FR := {"idle0": 0, "idle1": 1, "blink": 2, "walk0": 3, "wind": 11, "strike": 12, "hurt": 13, "cast": 14, "win": 15, "cheer": 16, "fall": 17, "down": 18, "hand": 19}
var u: BUnit
var club := "teal"
var body := Sprite2D.new()
var rig := Node2D.new()              # 몸 + 무기 (공중에 뜨면 통째로 올라간다)
var wpn: Sprite2D; var off: Sprite2D; var fire: Fx      # fire = 불 지팡이에서 타는 불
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
var grip: Array                      # 장면마다 앞손 자리 (발 기준 전장 도트)
var spinf := 1.0
var pull := -1.0                     # 활시위를 당긴 정도

func setup(unit: BUnit, club_: String) -> UnitView:
	u = unit; club = club_; hold = u.def.hold; big = u.def.get("boss", false); phase = randf() * 3.0; last = u.pos
	mat = Art.mat(club); grip = Art.J.chars[u.cls].hand
	body.texture = Art.tex("chars/" + u.cls); body.hframes = Art.J.frames.size(); body.centered = false
	var s: int = Art.J.chars[u.cls].size; @warning_ignore("integer_division") body.offset = Vector2(-s / 2, 4 - s)
	add_child(rig)
	# 뒤쪽 손 무기는 몸 뒤에
	if u.def.has("off") and u.def.off != "shield": off = _weapon(u.def.off); rig.add_child(off); rig.add_child(hand2)
	rig.add_child(body); wpn = _weapon(u.def.weapon); rig.add_child(wpn)
	if u.def.weapon == "firestaff": fire = Fx.make("torch", Vector2.ZERO); wpn.add_child(fire)
	rig.add_child(hand)
	if u.def.get("off", "") == "shield": off = _weapon("shield"); rig.add_child(off); rig.add_child(hand2)      # 남는 손이 방패 가장자리를 쥔다
	for h in [hand, hand2]: h.texture = body.texture; h.hframes = body.hframes; h.frame = FR.hand
	if hold == "punch": for h in [wpn, hand]: h.visible = false      # 너클은 몸 그림에 있다
	for c in [body, wpn, off, hand, hand2, fire]: if c != null: c.material = mat
	return self

func _weapon(n: String) -> Sprite2D:
	var s := Sprite2D.new()
	if n != "": s.texture = Art.tex("chars/w_" + n); s.hframes = 8; s.vframes = 4
	return s

func top() -> float: return Art.J.chars[u.cls].top + z
func pop(v: float) -> void: vz = maxf(vz, v * 1.5)

func _place(s: Sprite2D, a: float, p: Vector2, mirror := false) -> void:
	s.flip_h = mirror; s.frame = posmod(roundi((-a if mirror else a) / TAU * 32.0), 32); s.position = p.round()

func tick(dt: float) -> void:
	clock += dt; since += dt; flash = maxf(0.0, flash - dt); hurt = maxf(0.0, hurt - dt)
	z += vz * dt; vz -= 510.0 * dt
	if z <= 0.0:
		if vz < -135.0 and not u.alive(): vz = -vz * 0.42      # 쓰러질 때 한 번 튐
		else: vz = 0.0
		z = 0.0
	var moved := (u.pos - last).length() / maxf(dt, 0.001); last = u.pos
	position = (u.pos * Art.DOT).round(); rig.position.y = -roundf(z)
	scale.x = u.face * spinf
	mat.set_shader_parameter("flash", Color(1, 1, 1, 1) if flash > 0.0 else (Color(0.3, 0.68, 1.0, 0.34) if u.slow > 0.0 or u.stun > 0.0 and u.slow_amt > 0.4 else (Color(1.0, 0.3, 0.2, 0.26) if u.rage > 0.0 and int(clock * 8.0) % 2 == 0 else Color(1, 1, 1, 0))))
	body.position = Vector2.ZERO; spinf = 1.0; pull = -1.0
	if not u.alive(): _dead(dt); queue_redraw(); return
	modulate.a = 1.0 if u.stealth <= 0.0 else 0.4
	var f := 0
	if won: var q := fmod(clock * 2.0 + phase, 1.0); f = FR.win if q < 0.5 else FR.cheer; z = maxf(0.0, sin(q * TAU)) * 7.0
	elif u.stun > 0.0 or hurt > 0.0: f = FR.hurt
	elif moved > 14.0: walk += dt * clampf(moved / 5.0, 9.0, 22.0); f = FR.walk0 + int(walk) % 8
	else:
		var c := fmod(clock + phase, 2.8)
		f = FR.blink if c > 2.68 else (FR.idle1 if fmod(clock * 1.2 + phase, 1.0) > 0.5 else FR.idle0)
	body.frame = _pose(f); queue_redraw()

func _dead(dt: float) -> void:
	body.frame = FR.down if z <= 0.5 and vz == 0.0 else (FR.hurt if vz > 0.0 else FR.fall)
	for s in [wpn, off, hand, hand2]: if s != null: s.visible = false
	if z <= 0.0: fade -= dt * 0.55
	visible = fade > 0.0 and (fade > 0.35 or int(clock * 16.0) % 2 == 0)

## 손·무기 자세. 무기는 그 장면의 앞손에 붙고, 여기서는 각도와 몸이 내딛는 거리만 정한다. 돌려주는 값 = 몸 프레임
func _pose(f: int) -> int:
	var a := 0.0; var push := Vector2.ZERO; var wind := -1.0
	if u.state == BUnit.WIND: wind = clampf(1.0 - u.t / maxf(wind_total, 0.01), 0.0, 1.0)
	if u.target != null and (wind >= 0.0 or since < 0.4): var d := u.target.pos - u.pos; aim_ang = clampf(Vector2(absf(d.x), d.y).angle(), -1.1, 1.1)
	elif not (wind >= 0.0 or since < 0.4): aim_ang *= 0.8
	var hit := since < 0.09; var after := since < 0.24; var second := alt and off != null and u.cls == "rogue"
	if wind >= 0.0: f = FR.wind
	if after: f = FR.strike
	if hit and hold in ["swing", "punch"]: push.x = 2.0
	wpn.visible = hold != "punch"
	match hold:
		"swing":
			a = 0.55 if u.cls != "rogue" else 1.3
			if wind >= 0.0: a = [0.1, -0.4, -0.75, -0.85][mini(3, int(wind * 5.0))]
			elif hit: a = 2.0 + aim_ang * 0.6
			elif after: a = 2.55 + aim_ang * 0.6
			if second and after: a = 1.3
		"thrust":
			a = 0.95
			if wind >= 0.0: a = 1.57 + aim_ang; push.x = -2.0 if wind > 0.4 else -1.0
			elif after: a = 1.57 + aim_ang; push = Vector2.from_angle(aim_ang) * (6.0 if hit else 2.0)
		"bow":
			a = 0.9
			if wind >= 0.0 or after: a = aim_ang; pull = wind
		"aim":
			a = 1.45
			if wind >= 0.0: a = 1.57 + aim_ang
			elif hit: a = 1.3 + aim_ang; push.x = -2.0
		"throw": wpn.visible = wind >= 0.0 or since >= 0.5
		"staff":
			a = 0.15
			if wind >= 0.0: a = -0.35
			elif hit: a = 1.0
			elif after: a = 0.7
		"lute":
			a = 1.0
			if wind >= 0.0: a = 0.8 + (0.2 if int(clock * 14.0) % 2 == 0 else 0.0)
			elif after: a = 1.25
	if not u.ch.is_empty(): f = _channel(f, u.ch); a = _ca; push = _cp
	elif u.riposte > 0.0: a = 0.6; f = FR.wind; push = Vector2.ZERO
	if u.stun > 0.0: a = 2.4; push = Vector2.ZERO
	if won: a = -0.2 if f == FR.win else 0.2
	body.position = push.round()                                       # 내지를 때는 손만 뻗지 않고 몸째 내딛는다: 팔 길이가 늘 같다
	if hold == "punch": return f
	# 치켜들거나 휘두르는 무기는 몸 뒤로: 날도 자루 끝도 얼굴을 가리지 않는다
	if (f in [FR.cast, FR.win, FR.cheer] or (f == FR.wind and hold in ["swing", "throw", "staff"]) or (f == FR.strike and hold == "swing") or (u.stun > 0.0 and u.def.get("off", "") == "shield")) != (wpn.get_index() < body.get_index()): rig.move_child(wpn, body.get_index())
	var g := Vector2(grip[f][0], grip[f][1]) + body.position; _place(wpn, a, g); hand.position = wpn.position; hand.visible = wpn.visible and hold != "throw"
	if fire != null: fire.position = Vector2(0, -15).rotated(wpn.frame * TAU / 32.0).round()      # 지팡이가 기울어도 불은 위로 탄다
	if off != null:
		if u.def.off == "shield": var p: Array = Art.J.chars[u.cls].off[f]; hand2.position = Vector2(p[0], p[1]) + body.position; _place(off, 0.0, hand2.position - Vector2(4, 0))
		else:
			var q := Vector2(-6, -9) + body.position
			if second and wind >= 0.0: _place(off, -1.3, q)
			elif second and after: _place(off, 2.1, g)
			else: _place(off, -2.3, q)
			hand2.position = off.position
	return f

var _ca := 0.0
var _cp := Vector2.ZERO
func _channel(f: int, c: Dictionary) -> int:
	_cp = Vector2.ZERO
	match c.k:
		"whirl": spinf = 1.0 if int(clock * 16.0) % 2 == 0 else -1.0; _ca = 1.57; return FR.strike
		"slam":
			if c.t > 0.12: _ca = -0.35; z = sin(clampf((0.42 - c.t) / 0.42, 0.0, 1.0) * PI * 0.9) * 21.0; return FR.cast
			_ca = 2.3; return FR.strike
		"dash": _ca = 1.57; _cp.x = 3.0; return FR.strike
		"flurry":
			var on := int(clock * 20.0) % 2 == 0; _ca = 1.57; _cp.x = 4.0 if on else -1.0
			return FR.strike if on else FR.wind
		"bombs": wpn.visible = int(clock * 14.0) % 2 == 0; _ca = 0.0; return FR.cast
		"bolts": _ca = -0.1; return FR.cast
	return f

func _draw() -> void:
	var w := (17.0 if big else 10.0) - minf(z * 0.12, 4.0)      # 그림자
	for r in [[0, 1.0], [1, 0.95], [-1, 0.95], [2, 0.75], [-2, 0.75], [3, 0.4]]: draw_rect(Rect2(-roundf(w * r[1]), r[0], roundf(w * r[1]) * 2.0, 1), Color(0.3, 0.12, 0.2, 0.3))
	if pull >= 0.0:                    # 활시위와 메긴 화살
		var c := wpn.position; var back := c + Vector2.from_angle(aim_ang) * (-3.0 - pull * 2.0); var n := Vector2.from_angle(aim_ang + PI * 0.5)      # 더 당기면 시위가 몸 뒤로 숨는다
		for s in [-11.0, 11.0]: _dots(c + n * s - Vector2.from_angle(aim_ang) * 3.0, back, Color("fffaf0"))
		_dots(back, c + Vector2.from_angle(aim_ang) * 9.0, Color("7a4630"))

func _dots(a: Vector2, b: Vector2, col: Color) -> void:
	var n := int(maxf(absf(a.x - b.x), absf(a.y - b.y)))
	for i in n + 1: draw_rect(Rect2((a.lerp(b, float(i) / maxf(n, 1)) + rig.position).round(), Vector2.ONE), col)
