class_name BattleView
extends Control
## 경기 화면. 규칙은 BattleSim 이 돌리고, 여기는 events 를 읽어 그림·소리·글자로 바꾼다
signal done(winner: int)
const SW := {"greatsword": "slash", "axe": "slash_red", "warhammer": "slash", "shortsword": "slash_small", "dagger": "slash_small", "hook": "slash"}
const SPD := [1.0, 2.0, 3.0]
var sim: BattleSim
var info := {}                        # arena · clubs[2](색) · names[2] · boss
var world: SubViewport; var cam := Node2D.new(); var ground := Node2D.new(); var mid := Node2D.new(); var air := Node2D.new()
var over := Over.new(); var hud := Control.new(); var crowd: Crowd
var views := {}; var shots := {}; var zone_fx := {}; var cards := []
var acc := 0.0; var speed := 0; var freeze := 0.0; var slow := 1.0; var shake := 0.0; var clock := 0.0
var phase := "intro"; var intro := 0.0; var out_t := 0.0; var paused := false
var auto := true                      # false = 대장을 직접 조종
var texts: Array[Dictionary] = []
var nums := {}                        # 사람마다 지금 떠 있는 피해 숫자
var timer_l: Label; var bars := []; var cheer_bar: UI.Bar; var shouts := []; var speed_b: Button; var auto_b: Button; var foe_cheer: UI.Bar; var cheer_l: Label
var storm := 0.0
const VIEW := Vector2(640, 360)
var eye := BattleSim.START            # 카메라가 보는 곳 (시뮬 좌표)
var pan := 0.0                         # 손으로 화면을 옮긴 뒤 자동으로 돌아가기까지 남은 시간
var off := Vector2.ZERO                # 화면 왼쪽 위의 시뮬 좌표
var map: Map

func begin(s: BattleSim, i: Dictionary) -> void:
	sim = s; info = i; size = Vector2(640, 360); mouse_filter = MOUSE_FILTER_PASS
	world = SubViewport.new(); world.size = Vector2i(VIEW * Art.DOT); world.handle_input_locally = false; world.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(world); world.add_child(cam)
	var box := TextureRect.new(); box.texture = world.get_texture(); box.stretch_mode = TextureRect.STRETCH_SCALE; box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; box.size = VIEW; box.mouse_filter = MOUSE_FILTER_IGNORE; Art.sharp(box); add_child(box)
	var bg := Sprite2D.new(); bg.texture = Art.tex("arenas/" + info.arena); bg.centered = false; bg.region_enabled = true; bg.region_rect = Rect2(Vector2(-8, -8), BattleSim.WORLD * Art.DOT + Vector2(16, 16)); bg.position = Vector2(-8, -8); bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR; cam.add_child(bg)
	crowd = Crowd.new().setup(info.arena, info.clubs, info.get("fill", 0.95)); cam.add_child(crowd)
	for b in Crowd.SEATS[info.arena].fire:
		cam.add_child(Fx.make("brazier", Vector2(b[0], b[1])))
	mid.y_sort_enabled = true
	for n in [ground, mid, air]: cam.add_child(n)
	var bits := Crowd.Bits.new(); bits.c = crowd; cam.add_child(bits)
	over.v = self; add_child(over); hud.size = size; hud.mouse_filter = MOUSE_FILTER_IGNORE; add_child(hud)
	for u in sim.units: _add(u)
	sim.events.clear(); _hud(); Sfx.music("boss" if info.get("boss", false) else "battle"); Sfx.play("crowd", -6.0)

func _add(u: BUnit) -> void: var v := UnitView.new().setup(u, info.clubs[u.team]); views[u.id] = v; mid.add_child(v); v.tick(0.0)
func fx(n: String, p: Vector2, o := {}, layer: Node2D = null) -> Fx:
	var f := Fx.make(n, p * Art.DOT, o); (air if layer == null else layer).add_child(f); return f
func chest(u: BUnit) -> Vector2: return u.pos - Vector2(0, 16.0 + views[u.id].z / Art.DOT if not u.def.get("boss", false) else 26.0)
func text(p: Vector2, s: String, col: Color, k := "b", life := 0.75) -> void:
	# 떠 있는 글자와 겹치면 그 위 칸으로 올린다
	var w := maxf(26.0, UI.font(k).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fsize(k)).x); p.x += randf_range(-5, 5)
	for i in 5:
		var hit := texts.filter(func(o): return absf(o.p.x - p.x) < (o.w + w) * 0.5 and absf(o.p.y - p.y) < 13.0)
		if hit.is_empty(): break
		p.y = hit[0].p.y - 13.0
	texts.append({"p": p, "w": w, "s": s, "c": col, "k": k, "t": 0.0, "life": life, "vx": randf_range(-6, 6)})

# ---------------------------------------------------------------- 화면 틀
func _hud() -> void:
	var c0: String = info.clubs[0]; var c1: String = info.clubs[1]
	for i in 2:
		var x := 72.0 if i == 0 else 346.0; var p := UI.panel(hud, Rect2(x, 4, 222, 27), "dark")
		UI.label(p, info.names[i], Rect2(10, 4, 202, 12), "b", UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
		var b := UI.bar(p, Rect2(8, 17, 206, 6), 1.0, Art.club_color([c0, c1][i])); bars.append(b)
		if i == 1: b.scale.x = -1.0; b.position.x += b.size.x
	var t := UI.panel(hud, Rect2(298, 2, 44, 31)); timer_l = UI.label(t, "0", Rect2(0, 0, 44, 28), "h", UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	foe_cheer = UI.bar(hud, Rect2(476, 31, 84, 5), 0.0, Color("ffb03a"))
	map = Map.new(); map.v = self; map.position = Vector2(572, 3); map.size = Vector2(65, 29); map.tooltip_text = "누르면 그곳을 봄 · 방향키나 끌기로도 화면 이동"; hud.add_child(map)
	# 우리 편 카드
	var mine := sim.units.filter(func(u): return u.team == 0); var x0 := 6.0
	for u in mine:
		var c := UI.panel(hud, Rect2(x0, 319, 64, 38), "panel"); var f := UI.face(c, u.info, c0, Rect2(3, 3, 30, 29))
		if u.captain: UI.image(c, Art.icon("s_crown"), Vector2(1, -5))
		UI.label(c, u.name, Rect2(34, 3, 30, 12), "s", UI.INK).clip_text = true
		cards.append({"u": u, "p": c, "hp": UI.bar(c, Rect2(34, 17, 26, 6), 1.0, Color("6fd06a")), "en": UI.bar(c, Rect2(34, 25, 26, 5), 0.0, Color("ffc23a")), "face": f}); x0 += 67.0
	# 호령
	var q := UI.panel(hud, Rect2(364, 311, 184, 46), "dark"); UI.image(q, Art.icon("s_horn"), Vector2(6, 3)); cheer_l = UI.label(q, "환호", Rect2(20, 2, 60, 12), "s", Color("ffe9a8")); cheer_bar = UI.bar(q, Rect2(62, 5, 115, 7), 0.0, Color("ffb03a"))
	for k in 3:
		var d: Array = [["돌격", "orange"], ["버텨", "teal"], ["집중", "coral"]][k]; var kind: String = BattleSim.SHOUTS[k]
		var b := UI.button(q, "%d %s" % [k + 1, d[0]], Rect2(5 + k * 59, 16, 56, 25), func(): _shout(kind), d[1]); b.tooltip_text = ["모두 빨라짐", "피해를 42% 덜 받고 조금 회복", "가장 약한 적에게 표식 — 받는 피해 +25%"][k]; shouts.append(b)
	speed_b = UI.button(hud, "%d배속" % int(SPD[speed]), Rect2(552, 333, 40, 24), func(): speed = (speed + 1) % SPD.size(); speed_b.text = "%d배속" % int(SPD[speed]), "white", "", "s")
	UI.button(hud, "멈춤", Rect2(595, 333, 40, 24), func(): paused = not paused, "white", "", "s")
	auto_b = UI.button(hud, "", Rect2(552, 308, 83, 24), _toggle, "gold", "", "s"); _auto_label(); hud.modulate.a = 0.0
	if info.get("hint", false): _hint()

## 첫 경기 안내 — 읽는 동안 멈춰 두고, 누르면 이어서 싸운다
func _hint() -> void:
	paused = true; hud.modulate.a = 1.0; var p := UI.panel(self, Rect2(150, 96, 340, 158)); UI.label(p, "싸움은 저절로 돼!", Rect2(0, 8, 340, 20), "h", UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 32.0
	for t in [["s_horn", "환호가 차면 [1] 돌격 · [2] 버텨 · [3] 집중 중 하나를 외칠 수 있어"], ["s_crown", "[C]를 누르면 대장을 직접 조종해. 이동 WASD, 공격 왼쪽 클릭, 필살 오른쪽 클릭, 구르기 Space"], ["s_star", "경기장이 넓어! 방향키나 끌기, 오른쪽 위 지도로 다른 곳을 볼 수 있어"]]:
		UI.image(p, Art.icon(t[0]), Vector2(14, y + 1)); UI.para(p, t[1], Rect2(34, y, 292, 28), "s", UI.INK); y += 30.0
	UI.button(p, "좋아", Rect2(130, 126, 80, 24), func(): paused = false; p.queue_free(), "orange")

func _cap() -> BUnit:
	for u in sim.units: if u.team == 0 and u.captain: return u
	return null
func _toggle() -> void:
	auto = not auto; var c := _cap()
	if c != null: c.controlled = not auto
	_auto_label()
	if not auto and c != null: text(c.pos - Vector2(0, 60), "직접 조종!", Color("ffe066"), "b", 1.2)
func _auto_label() -> void: auto_b.text = "C 대장: 자동" if auto else "C 대장: 조종"
func _shout(kind: String) -> void:
	if phase == "fight" and not sim.shout(0, kind): Sfx.play("deny")

func _unhandled_input(e: InputEvent) -> void:
	if phase == "out": return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1, KEY_2, KEY_3: _shout(BattleSim.SHOUTS[e.physical_keycode - KEY_1])
			KEY_C: _toggle()
			KEY_P, KEY_ESCAPE: paused = not paused
			KEY_TAB: speed_b.pressed.emit()
			KEY_SPACE: sim.input.dodge = not auto
			KEY_E, KEY_Q: sim.input.skill = not auto
	elif e is InputEventMouseMotion and auto and e.button_mask & MOUSE_BUTTON_MASK_LEFT: look(eye - e.relative)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: sim.input.skill = not auto

func _keys() -> Vector2:
	var m := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	for k in [[KEY_A, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_W, Vector2.UP], [KEY_S, Vector2.DOWN]]: if Input.is_physical_key_pressed(k[0]): m += k[1]
	return m.limit_length(1.0)

func _drive() -> void:
	sim.input.move = _keys(); sim.input.aim = get_global_mouse_position() + off; sim.input.attack = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

# ---------------------------------------------------------------- 매 순간
func _process(dt: float) -> void:
	if sim == null: return
	clock += dt; var g = 0.0 if paused else dt * slow * (SPD[speed] if phase == "fight" else 1.0)
	if phase == "intro" and not paused: _intro(dt)
	freeze = maxf(0.0, freeze - dt)
	if freeze > 0.0: g = 0.0
	if phase == "fight":
		_drive(); acc = minf(acc + g, 0.2)
		while acc >= BattleSim.DT and phase == "fight" and freeze <= 0.0: acc -= BattleSim.DT; sim.step(); _events()
	for id in views.keys():
		var v: UnitView = views[id]; v.tick(g if phase != "intro" else dt); _status(v)
		if v.fade <= 0.0 and v.u.life >= 0.0: v.queue_free(); views.erase(id)
	for s in shots.values(): _shot_tick(s, g)
	crowd.tick(g if g > 0.0 else dt * 0.2); shake = maxf(0.0, shake - dt * 14.0); _camera(dt)
	cam.position = -off * Art.DOT + (Vector2(randf_range(-shake, shake), randf_range(-shake, shake)).round() if shake > 0.4 else Vector2.ZERO)
	for t in texts: t.t += dt
	texts = texts.filter(func(t): return t.t < t.life)
	over.queue_redraw(); _hud_tick(dt)
	if phase == "out":
		out_t += dt
		if out_t > 0.5: slow = minf(1.0, slow + dt)
		if randf() < dt * 5.0: crowd.confetti(Vector2(off.x * Art.DOT + randf_range(60, 420), 39), 8); crowd.cheer(0.2)
		if out_t > 3.4: phase = "over"; done.emit(sim.winner)

## 불붙음 · 얼어붙음은 걸려 있는 동안 몸에 붙어 있는다 (0.35 이상 느려지는 것은 얼음 기술뿐)
func _status(v: UnitView) -> void:
	var on := {"burn": v.u.burn > 0.0, "frozen": v.u.slow > 0.0 and v.u.slow_amt >= 0.35}
	for k in on:
		if v.has_meta(k) == (on[k] and v.u.alive()): continue
		if v.has_meta(k): v.get_meta(k).queue_free(); v.remove_meta(k)
		else: v.set_meta(k, fx(k, v.u.pos, {"follow": v, "rise": 1.0 if k == "burn" else -1.0}, mid))  # 불은 몸 뒤, 얼음은 발 앞

## 싸움이 벌어지는 곳을 따라간다. 직접 조종이면 대장, 방향키·끌기·작은 지도로 옮기면 잠시 그 자리
func _camera(dt: float) -> void:
	pan -= dt; var k := _keys() if auto else Vector2.ZERO
	if k != Vector2.ZERO and phase == "fight": look(eye + k * 620.0 * dt)
	if pan <= 0.0:
		var to := _focus(); eye = eye.lerp(to, 1.0 - exp(-dt * (6.0 if phase == "intro" or not auto else 3.2)))
	# 싸우는 사람이 화면 아래쪽 2/3 에 오게 — 위로 관중석이 보인다
	off = ((eye - Vector2(320, 250)).clamp(Vector2.ZERO, BattleSim.WORLD - VIEW) * Art.DOT).round() / Art.DOT

func look(p: Vector2) -> void:
	eye = p.clamp(Vector2(320, 250), BattleSim.WORLD - Vector2(320, 110)); pan = 2.5

func _focus() -> Vector2:
	if phase == "intro": return BattleSim.START + Vector2(300.0 if intro < 1.0 else (-300.0 if intro < 1.95 else 0.0), 0)
	var c := _cap()
	if not auto and c != null and c.alive(): return c.pos + (get_global_mouse_position() - VIEW * 0.5) * Vector2(0.35, 0.2)
	var s := Vector2.ZERO; var n := 0.0
	for u in sim.units:
		if not u.alive() or (phase == "out" and u.team != sim.winner): continue
		var w := 1.0 if u.life < 0.0 else 0.4
		if u.captain and u.team == 0: w += 1.0
		if u.state != BUnit.IDLE: w += 0.6
		s += u.pos * w; n += w
	return s / n if n > 0.0 else eye

func _intro(dt: float) -> void:
	var was := intro; intro += dt
	for v: UnitView in views.values():
		var side := -1.0 if v.u.team == 0 else 1.0; var k := clampf((intro - (0.0 if v.u.team == 1 else 0.85) - v.u.id % 5 * 0.08) / 0.9, 0.0, 1.0)
		v.u.pos = v.u.home + Vector2(side * 260.0 * (1.0 - k), 0)
	hud.modulate.a = clampf((intro - 1.7) * 3.0, 0.0, 1.0)
	if was < 2.1 and intro >= 2.1: banner("준비…", Color("f7ebcb"), 0.7); Sfx.play("ready")
	if was < 2.9 and intro >= 2.9: banner("시작!", Color("ffd84d"), 0.7); Sfx.play("gong"); crowd.cheer(0.9); phase = "fight"; shake = 3.0

func _hud_tick(_dt: float) -> void:
	timer_l.text = str(int(sim.time)); timer_l.add_theme_color_override("font_color", UI.BAD if sim.time > BattleSim.STORM - 10.0 else UI.INK)
	for i in 2: bars[i].value = sim.team_ratio(i)
	var T: Dictionary = sim.teams[0]; var full := int(T.cheer / 100.0); cheer_bar.value = fmod(T.cheer, 100.0) / 100.0 if full < 3 else 1.0; cheer_l.text = "환호 %d" % full
	foe_cheer.value = fmod(sim.teams[1].cheer, 100.0) / 100.0
	for b in shouts: b.disabled = full < 1
	for c in cards:
		var u: BUnit = c.u; c.hp.value = u.ratio() if u.alive() else 0.0; c.en.value = u.energy / 100.0; c.p.position.y = 319.0 - (2.0 if u.energy >= 100.0 and int(clock * 5.0) % 2 == 0 and u.alive() else 0.0); c.p.modulate = Color.WHITE if u.alive() else Color(0.55, 0.5, 0.6)

func banner(s: String, col: Color, life := 1.1, sub := "") -> void: over.ban = {"s": s, "c": col, "t": 0.0, "life": life, "sub": sub}

# ---------------------------------------------------------------- 일어난 일 → 연출
func _events() -> void:
	var list := sim.events.duplicate(); sim.events.clear()
	for e in list: _on(e)

func _on(e: Dictionary) -> void:
	var u: BUnit = e.get("u"); var v: UnitView = views.get(u.id) if u != null else null
	if u != null and v == null and e.k != "spawn": return
	match e.k:
		"spawn": _add(u)
		"swing": v.wind_total = e.wind; v.alt = not v.alt
		"strike": _strike(u, v, e.target)
		"hit": _hit(e, u, v)
		"miss": if clock - v.dodged > 0.7: v.dodged = clock; text(chest(u) - Vector2(0, 8), "회피", Color("c4f4ff"), "s"); Sfx.play("whoosh", -8.0)
		"block": fx("block", chest(u) + Vector2(u.face * 14, 0), {"flip": u.face < 0.0}); Sfx.play("block", -8.0)
		"parry": fx("parry", chest(u) + Vector2(u.face * 14, 0)); Sfx.play("parry", -4.0)
		"counter": v.since = 0.0; fx("thrust", chest(u), {"dir": e.target.pos - u.pos}); freeze = maxf(freeze, 0.04)
		"shoot": _shot(e.p)
		"gone": if shots.has(e.p.id): shots[e.p.id].s.queue_free(); shots.erase(e.p.id)
		"blast": _blast(e)
		"zone": _zone(e.z)
		"zone_end": if zone_fx.has(e.z.id): zone_fx[e.z.id].life = 0.0; zone_fx.erase(e.z.id)
		"chain": var c := Zap.new(); c.pts = e.pts.map(func(p): return (p * Art.DOT - Vector2(0, 12)).round()); air.add_child(c); Sfx.play("zap", -6.0)
		"bolt": fx("bolt", e.pos, {}, mid); shake = maxf(shake, 2.5); Sfx.play("thunder", -4.0)
		"heal":
			if not e.quiet: fx("heal", u.pos, {"follow": v}); text(chest(u) - Vector2(0, 14), "+%d" % int(e.n), Color("9fe04c"), "s"); Sfx.play("heal", -9.0)
		"stun": fx("stun", u.pos, {"follow": v, "rise": v.top() + 4.0, "life": e.dur}); if e.dur > 0.5: Sfx.play("stun", -8.0)
		"shield": fx("shield", u.pos, {"follow": v, "life": 1.2}); Sfx.play("shield", -5.0)
		"rage": fx("aura", u.pos, {"follow": v, "rise": 1.0, "life": 5.0}, mid); Sfx.play("roar", -4.0); shake = 2.0
		"stance": fx("parry", chest(u)); Sfx.play("parry", -6.0)
		"cast": _cast(u, v)
		"dash": fx("dust_big", u.pos, {}, ground); Sfx.play("dash", -4.0)
		"dodge": fx("dust", u.pos, {}, ground); Sfx.play("whoosh", -6.0)
		"blink": fx("blink", e.from); fx("poof", u.pos - Vector2(0, 14)); fx("slash_small", chest(u), {"dir": e.target.pos - u.pos}); Sfx.play("blink", -4.0)
		"hook": var c := Zap.new(); c.chain = [v, views.get(e.target.id)]; c.life = 0.42; air.add_child(c); Sfx.play("hook", -4.0)
		"whirl": if not v.has_meta("w") or not is_instance_valid(v.get_meta("w")): v.set_meta("w", fx("whirl", u.pos, {"follow": v, "rise": 8.0, "life": u.ch.get("t", 1.0), "z": 1})); Sfx.play("whirl", -5.0)
		"punch": v.alt = not v.alt; Sfx.play("punch", -7.0)
		"ring":
			var col := Color({"taunt": "ff7a58", "holy": "ffd84d", "song": "ff9cc8", "roar": "ffb03a"}[e.kind]); ground.add_child(Ring.make(u.pos * Art.DOT, e.r * Art.DOT, col, 0.45))
			if e.kind == "song": for i in 5: fx("note", u.pos + Vector2(randf_range(-60, 60), randf_range(-40, 10)), {"life": 0.8, "delay": i * 0.09})
			if e.kind in ["taunt", "roar"]: shake = 4.0; Sfx.play("roar", -2.0)
			if e.kind == "holy": fx("bless", u.pos, {"life": 1.5}, ground); Sfx.play("holy", -3.0)
		"summon": fx("grave", u.pos, {}, ground); v.pop(70.0); Sfx.play("summon", -5.0)
		"revive": v.fade = 1.0; for s in [v.wpn, v.off, v.hand, v.hand2]: if s != null: s.visible = true
		"undying": text(chest(u) - Vector2(0, 20), "불굴!", Color("ffe066"), "b", 1.0); fx("parry", chest(u)); fx("shield", u.pos, {"follow": v, "life": 1.2}); Sfx.play("shield"); freeze = 0.1
		"death": _death(e, u, v)
		"captain_down": banner("%s 대장 쓰러짐!" % ("우리" if u.team == 0 else "상대"), UI.BAD if u.team == 0 else Color("ffd84d"), 1.3, "사기가 꺾여 6초 동안 느려짐"); shake = 6.0; Sfx.play("gong", -4.0)
		"shout": _shout_fx(e)
		"cheer": crowd.cheer(clampf(e.n / 40.0, 0.12, 0.8)); if e.n >= 25.0: Sfx.play("cheer", -6.0); crowd.confetti(Vector2(off.x * Art.DOT + (135 if e.team == 0 else 345), 45), 10)
		"first": text(chest(u) - Vector2(0, 26), "첫 처치!", Color("ffd84d"), "b", 1.3)
		"ready": if u.team == 0: fx("spark", chest(u) - Vector2(0, 16)); Sfx.play("ready_skill", -12.0)
		"storm": banner("모래폭풍!", Color("ffb03a"), 1.4, "모두 계속 피해를 입음"); storm = 1.0; Sfx.play("wind")
		"end": _finish(e.winner)

func _strike(u: BUnit, v: UnitView, o: BUnit) -> void:
	v.since = 0.0; var d := o.pos - u.pos; var boss: bool = u.def.get("boss", false)
	match u.def.kind:
		"melee":
			var at := chest(u) + d.normalized() * 6.0
			if u.def.hold == "thrust": fx("thrust", at, {"dir": d}); Sfx.play("thrust", -9.0)
			elif u.def.hold == "punch": Sfx.play("punch", -10.0)
			else: fx(("slash_dark" if u.cls == "beast" else "slash_big") if boss else SW.get(u.def.weapon, "slash"), at, {"dir": d}); Sfx.play("swing_big" if boss or u.def.weapon in ["warhammer", "axe", "greatsword"] else "swing", -9.0)
		"heal": fx("spark", chest(u) + Vector2(u.face * 22, -14))

func _hit(e: Dictionary, u: BUnit, v: UnitView) -> void:
	if e.kind in ["burn", "storm"]: return
	v.flash = 0.07; v.hurt = 0.12 if e.kind != "proj" else 0.08; var at := chest(u) + Vector2(randf_range(-5, 5), randf_range(-6, 6))
	var heavy: bool = e.dmg > u.maxhp * 0.12 or e.crit
	if e.kind != "blast": fx("crit" if e.crit else {"ice": "hit_ice", "soul": "hit_soul", "holy": "hit_holy", "note": "hit_song"}.get(e.src.def.get("shot", "") if e.src != null else "", "hit"), at, {"flip": e.src != null and e.src.pos.x > u.pos.x})
	# 같은 사람이 연달아 맞으면 숫자 하나에 더한다 — 겹치면 아무것도 못 읽는다
	var n: Dictionary = nums.get(u.id, {})
	if not n.is_empty() and n.t < 0.3 and clock - n.born < 0.8: n.sum += e.dmg; n.crit = n.crit or e.crit; n.t = 0.0
	else: text(chest(u) - Vector2(0, 18), "", Color.WHITE); n = texts[-1]; n.sum = e.dmg; n.crit = e.crit; n.born = clock; nums[u.id] = n
	n.s = str(int(n.sum)); n.k = "big" if n.crit and n.sum > u.maxhp * 0.2 else ("h" if n.crit or n.sum > u.maxhp * 0.16 else "b"); n.c = Color("ffd84d") if n.crit else (Color("ffffff") if u.team == 1 else Color("ffb0a0"))
	if heavy: v.pop(55.0); shake = maxf(shake, 2.0); freeze = maxf(freeze, 0.045 if e.crit else 0.02)
	Sfx.play("crit" if e.crit else ("hit" if e.kind == "melee" else "hit_soft"), -5.0 if e.crit else -9.0)

func _cast(u: BUnit, v: UnitView) -> void:
	v.since = 0.0; fx("spark", chest(u) - Vector2(0, 10)); text(chest(u) - Vector2(0, 30), u.def.skill, Color("fff08a") if u.team == 0 else Color("ffc0b0"), "b", 1.1); Sfx.play("cast", -6.0)
	if (u.captain and u.team == 0) or u.def.get("boss", false): over.cut = {"u": u, "t": 0.0, "mat": Art.mat(info.clubs[u.team])}; freeze = maxf(freeze, 0.55); Sfx.play("cutin", -3.0)
	else: freeze = maxf(freeze, 0.03)

func _death(e: Dictionary, u: BUnit, v: UnitView) -> void:
	v.pop(105.0); fx("dust", u.pos, {}, ground)
	if u.life >= 0.0: fx("poof_dark", u.pos); return
	fx("crit", chest(u)); fx("poof", u.pos - Vector2(0, 12), {"delay": 0.12}); shake = maxf(shake, 4.5); freeze = maxf(freeze, 0.11); Sfx.play("ko", -2.0)
	if e.src != null: text(chest(u) - Vector2(0, 34), "쓰러짐!", Color("ff7a58"), "b", 1.0)

func _shout_fx(e: Dictionary) -> void:
	var n: Array = {"charge": ["돌격!", "ff9640"], "brace": ["버텨!", "7fe6d8"], "focus": ["집중!", "ff7a6a"]}[e.kind]
	banner(n[0], Color(n[1]) if e.team == 0 else Color("ffc0b0"), 0.8, "" if e.team == 0 else info.names[1]); Sfx.play("horn", -3.0); crowd.cheer(0.5)
	if e.kind == "focus":
		if e.u != null: air.add_child(Ring.make(e.u.pos * Art.DOT, 24.0, Color("ff5a4a"), 0.5)); fx("crit", chest(e.u))
		return
	for u in sim.living(e.team): if views.has(u.id): fx("up" if e.kind == "charge" else "shield", u.pos, {"follow": views[u.id], "life": 1.2})

func _blast(e: Dictionary) -> void:
	match e.shot:
		"bomb": fx("boom", e.pos); shake = maxf(shake, 2.5); Sfx.play("boom", -7.0)
		"fire": fx("boom_fire", e.pos - Vector2(0, 14)); Sfx.play("fire", -10.0)
		"meteor": fx("boom_big", e.pos); fx("quake", e.pos, {}, ground); shake = 8.0; freeze = 0.09; Sfx.play("boom_big")
		"spike": fx("spike", e.pos, {}, mid); shake = maxf(shake, 2.0); Sfx.play("ice", -6.0)
		"ice": fx("boom_ice", e.pos - Vector2(0, 14)); Sfx.play("ice", -8.0)
		"quake": fx("quake", e.pos, {}, ground); shake = 7.0; freeze = 0.08; Sfx.play("quake")

func _zone(z: Dictionary) -> void:
	var enemy: bool = z.team == 1; var col := Color("ff5a4a") if enemy else Color("ffd84d")
	match z.kind:
		"rain":
			ground.add_child(Ring.make(z.pos * Art.DOT, z.r * Art.DOT, col, z.dur, true)); Sfx.play("rain", -4.0)
			for i in int(z.dur * 16.0): var a := Fall.new(); a.to = z.pos * Art.DOT + Vector2.from_angle(randf() * TAU) * Vector2(1, 0.8) * sqrt(randf()) * z.r * Art.DOT; a.t = -i / 16.0; mid.add_child(a)
		"meteor":
			ground.add_child(Ring.make(z.pos * Art.DOT, z.r * Art.DOT, col, 0.8, true)); var m := fx("meteor", z.pos, {"life": 0.8}); m.position += Vector2(-90, -195)
			m.create_tween().tween_property(m, "position", (z.pos * Art.DOT).round(), 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); Sfx.play("fall", -4.0)
		"lava": zone_fx[z.id] = fx("lava", z.pos, {"life": 99.0}, ground)
		"blizzard": zone_fx[z.id] = fx("snow", z.pos, {"life": 99.0}, ground); fx("nova_ice", z.pos, {}, mid); shake = 3.0; Sfx.play("ice")
		"spike": ground.add_child(Ring.make(z.pos * Art.DOT, z.r * Art.DOT, col, z.next, true))

func _shot(p: Dictionary) -> void:
	var u: BUnit = p.u; var s: Sprite2D; var k: String = {"arrow": "w_arrow", "bolt": "w_bolt", "bigbolt": "w_bolt", "bomb": "w_bomb"}.get(p.shot, "")
	if k != "":
		s = Sprite2D.new(); s.texture = Art.tex("chars/" + k); s.hframes = 8; s.vframes = 4; s.material = Art.mat(info.clubs[u.team]); air.add_child(s)
		Sfx.play({"arrow": "bow", "bolt": "xbow", "bigbolt": "xbow", "bomb": "throw"}[p.shot], -8.0)
	else:
		s = fx({"fire": "orb_fire", "ice": "orb_ice", "soul": "orb_soul", "holy": "orb_holy", "note": "note"}[p.shot], p.pos, {"life": 99.0}); Sfx.play("magic", -12.0)
	shots[p.id] = {"p": p, "s": s, "k": k, "t": 0.0}; _shot_tick(shots[p.id], 0.0)

func _shot_tick(s: Dictionary, dt: float) -> void:
	var p: Dictionary = s.p; s.t += dt; var h := 13.0
	if p.lob: h = 13.0 * (1.0 - p.p) + sin(p.p * PI) * 50.0
	s.s.position = (p.pos * Art.DOT - Vector2(0, h)).round()
	if s.k == "w_bomb": s.s.frame = int(s.t * 26.0) % 32
	elif s.k != "": s.s.frame = posmod(roundi((p.dir.angle() + PI * 0.5) / TAU * 32.0), 32)
	elif int(s.s.m.dirs) > 1: s.s.flip_h = false; s.s.offset.x = -s.s.m.ox; s.s.row = posmod(roundi(p.dir.angle() / TAU * 16.0), 16)
	if p.big and dt > 0.0: var g := Ghost.make(s.s, 0.16, Color("fff08a")); air.add_child(g)

func _finish(w: int) -> void:
	phase = "out"; slow = 0.25; freeze = 0.25; shake = 6.0; crowd.cheer(1.0)
	for v: UnitView in views.values(): if v.u.alive() and v.u.team == w: v.won = true; v.u.vel = Vector2.ZERO; v.u.stun = 0.0; v.u.ch = {}; v.u.state = BUnit.IDLE
	banner("승리!" if w == 0 else "패배…", Color("ffd84d") if w == 0 else Color("c4c0dc"), 3.0); Sfx.music(""); Sfx.play("win" if w == 0 else "lose"); Sfx.play("cheer")
	for i in 6: crowd.confetti(Vector2(off.x * Art.DOT + 90 + i * 60, 45), 14)

# ---------------------------------------------------------------- 작은 그리기 도구
class Zap extends Node2D:            # 번개 줄기 · 갈고리 사슬
	var pts := []; var chain := []; var life := 0.2; var t := 0.0
	func _process(dt: float) -> void:
		t += dt; queue_redraw()
		if t > life: queue_free()
	func _draw() -> void:
		if not chain.is_empty():
			if not is_instance_valid(chain[0]) or not is_instance_valid(chain[1]): return
			var a: Vector2 = chain[0].position + Vector2(12 * chain[0].scale.x, -10); var b: Vector2 = chain[1].position + Vector2(0, -12); var n := int(a.distance_to(b) / 3.0)
			for i in n + 1: draw_rect(Rect2(a.lerp(b, float(i) / maxi(n, 1)).round() - Vector2.ONE, Vector2(3, 3)), UI.INK)
			for i in n + 1: draw_rect(Rect2(a.lerp(b, float(i) / maxi(n, 1)).round(), Vector2(1 + i % 2, 2 - i % 2)), Color("d8e0f4"))
			return
		var rng := RandomNumberGenerator.new(); rng.seed = int(t * 16.0) + get_index()
		for pass_ in 3:
			rng.seed = int(t * 16.0) + 7
			for k in pts.size() - 1:
				var a: Vector2 = pts[k]; var b: Vector2 = pts[k + 1]; var n := maxi(2, int(a.distance_to(b) / 7.0)); var p := a
				for i in range(1, n + 1):
					var q := a.lerp(b, float(i) / n) + (Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)) if i < n else Vector2.ZERO); _seg(p, q, [3, 2, 1][pass_], Color(["6a3fc0", "ffd84d", "ffffff"][pass_])); p = q
	func _seg(a: Vector2, b: Vector2, w: int, c: Color) -> void:
		var n := int(maxf(absf(a.x - b.x), absf(a.y - b.y))) + 1
		for i in n + 1: draw_rect(Rect2((a.lerp(b, float(i) / n)).round() - Vector2(w / 2, w / 2), Vector2(w, w)), c)

class Fall extends Sprite2D:         # 화살비 한 발
	var to := Vector2.ZERO; var t := 0.0
	func _ready() -> void: texture = Art.tex("chars/w_arrow"); hframes = 8; vframes = 4; frame = 14; material = Art.mat("coral"); visible = false
	func _process(dt: float) -> void:
		t += dt; visible = t > 0.0; var k := clampf(t / 0.2, 0.0, 1.0); position = (to + Vector2(-39, -114) * (1.0 - k) - Vector2(0, 3)).round()
		if t > 0.2 and t - dt <= 0.2: get_parent().add_child(Fx.make("dust", to))
		if t > 0.65: queue_free()

class Ghost extends Sprite2D:        # 잔상
	var life := 0.2
	static func make(s: Sprite2D, l: float, c: Color) -> Ghost:
		var g := Ghost.new(); g.texture = s.texture; g.hframes = s.hframes; g.vframes = s.vframes; g.frame = s.frame; g.centered = s.centered; g.offset = s.offset; g.flip_h = s.flip_h; g.life = l; g.position = s.position
		var m := ShaderMaterial.new(); m.shader = Art._shader; m.set_shader_parameter("flash", Color(c, 1.0)); g.material = m; g.modulate.a = 0.55; g.z_index = -1; g.scale = s.global_scale; return g
	func _process(dt: float) -> void: life -= dt; if life <= 0.0: queue_free()

class Map extends Control:           # 오른쪽 위 작은 지도
	var v: BattleView
	func _process(_d: float) -> void: queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT) and v.auto: v.look((e.position - Vector2(2, 2)) / (size - Vector2(4, 4)) * BattleSim.WORLD); accept_event()
	func _draw() -> void:
		var k := (size - Vector2(4, 4)) / BattleSim.WORLD
		draw_rect(Rect2(Vector2.ZERO, size), UI.INK); draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("c9ab74"))
		draw_rect(Rect2(1, 1, size.x - 2, 7), Color("6b4a2c"))
		for u in v.sim.units:
			if u.alive(): var p := (u.pos * k + Vector2(1, 1)).round(); draw_rect(Rect2(p - Vector2.ONE, Vector2(5, 5) if u.captain else Vector2(4, 4)), UI.INK); draw_rect(Rect2(p, Vector2(3, 3) if u.captain else Vector2(2, 2)), Color("22b8a8") if u.team == 0 else Color("f04a3c"))
		draw_rect(Rect2((v.off * k + Vector2(2, 2)).round() + Vector2(0.5, 0.5), (VIEW * k).round() - Vector2.ONE), Color.WHITE, false, 1.0)

class Over extends Node2D:           # 체력 막대·피해 숫자·배너·필살 컷인 (UI 도트)
	var v: BattleView; var ban := {}; var cut := {}
	func _process(dt: float) -> void:
		for d in [ban, cut]: if not d.is_empty(): d.t += dt
	func _txt(p: Vector2, s: String, k: String, c: Color, ol := 4) -> void:
		var f := UI.font(k); var z := UI.fsize(k); var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; p = Vector2(p.x - w * 0.5, p.y).round()
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, ol, UI.INK); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
	func _draw() -> void:
		if v.storm > 0.0:
			draw_rect(Rect2(0, 0, 640, 360), Color(0.85, 0.55, 0.25, 0.16))
			for i in 34: var x := fmod(i * 97.0 + v.clock * (420.0 + i * 13.0), 760.0) - 80.0; draw_rect(Rect2(roundf(x), (i * 53) % 320 + 20, 26 + i % 3 * 14, 2), Color(1.0, 0.86, 0.6, 0.5))
		draw_set_transform(-v.off)
		for w: UnitView in v.views.values(): _unit(w)
		draw_set_transform(Vector2.ZERO)
		for t in v.texts:
			var k: float = t.t / t.life; var up := 20.0 * (1.0 - pow(1.0 - minf(k * 2.2, 1.0), 2.0)) + (5.0 if k < 0.1 else 0.0)
			var q: Vector2 = t.p - v.off + Vector2(t.vx * k, -up); q.y = maxf(q.y, 48.0); _txt(q, t.s, t.k, t.c, 8 if t.k == "big" else 4)
		if not cut.is_empty(): _cutin()
		if not ban.is_empty() and ban.t < ban.life: _banner()
	func _unit(w: UnitView) -> void:
		var u := w.u
		if not u.alive() or w.won or v.phase == "intro": return
		var boss: bool = u.def.get("boss", false); var W := 44.0 if boss else 26.0; var p := (u.pos - Vector2(W * 0.5, w.top() / Art.DOT + 10.0)).round()
		var col := Color("7bdc5a") if u.team == 0 else Color("ff6f5c")
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(W + 4, 9 if u.def.skill != "" else 7)), UI.INK); draw_rect(Rect2(p - Vector2.ONE, Vector2(W + 2, 7 if u.def.skill != "" else 5)), Color("fffaf0")); draw_rect(Rect2(p, Vector2(W, 3)), Color("4a382a")); draw_rect(Rect2(p, Vector2(ceilf(W * u.ratio()), 3)), col)
		if u.shield > 0.0: draw_rect(Rect2(p, Vector2(minf(W, roundf(W * u.shield / u.maxhp)), 1)), Color("c4f4ff"))
		if u.def.skill != "": draw_rect(Rect2(p + Vector2(0, 4), Vector2(W, 1)), Color("cfc4d0")); draw_rect(Rect2(p + Vector2(0, 4), Vector2(roundf(W * u.energy / 100.0), 1)), Color("f0a92e") if u.energy < 100.0 else (Color("ff7a1f") if int(v.clock * 8.0) % 2 == 0 else Color("ffd84d")))
		if u.captain: draw_texture(Art.icon("s_crown"), p + Vector2(roundf(W * 0.5) - 6, -13))
		if u.controlled:
			var y := p.y - 20.0 + (2.0 if int(v.clock * 4.0) % 2 == 0 else 0.0)
			for i in 5: draw_rect(Rect2(roundf(u.pos.x) - 5 + i, y - 4 + i, 10 - i * 2, 1), Color("ffd84d"))
		if u.mark > 0.0: _txt(p + Vector2(W * 0.5, -4), "◎", "t", Color("ff5a4a"))
	func _banner() -> void:
		var k: float = ban.t; var a := clampf(k / 0.12, 0.0, 1.0); var z := clampf((ban.life - k) / 0.15, 0.0, 1.0); var h := roundf(46.0 * a * z)
		draw_rect(Rect2(0, 118 - h * 0.5, 640, h), Color(0.16, 0.1, 0.2, 0.72)); draw_rect(Rect2(0, 118 - h * 0.5, 640, 2), ban.c); draw_rect(Rect2(0, 116 + h * 0.5, 640, 2), ban.c)
		if h > 30.0: _txt(Vector2(320.0 + (1.0 - a) * 200.0, 130.0 - (6.0 if ban.sub != "" else 0.0)), ban.s, "huge", ban.c, 10); if ban.sub != "": _txt(Vector2(320, 139), ban.sub, "s", Color("fffaf0"))
	func _cutin() -> void:
		var t: float = cut.t
		if t > 0.62: cut = {}; return
		var u: BUnit = cut.u; var left := u.team == 0; var h := roundf(96.0 * clampf(t / 0.08, 0.0, 1.0) * clampf((0.62 - t) / 0.08, 0.0, 1.0)); var c := Art.club_color(v.info.clubs[u.team])
		draw_rect(Rect2(0, 0, 640, 360), Color(0.1, 0.05, 0.15, 0.45)); draw_rect(Rect2(0, 186 - h * 0.5, 640, h), c.darkened(0.45))
		for i in 26:
			var x := fmod(i * 131.0 + t * (900.0 + i * 40.0), 800.0) - 80.0
			if left: x = 640.0 - x
			draw_rect(Rect2(roundf(x), roundf(186 - h * 0.5 + (i * 37) % 96 * h / 96.0), 50 + i % 4 * 20, 2), Color(c.lightened(0.5), 0.7))
		draw_rect(Rect2(0, 186 - h * 0.5, 640, 3), Color("fffaf0")); draw_rect(Rect2(0, 183 + h * 0.5, 640, 3), Color("fffaf0"))
		if h > 60.0:
			var s := 1.0 - pow(1.0 - clampf(t / 0.22, 0.0, 1.0), 3.0); _txt(Vector2((430.0 if left else 210.0) + (1.0 - s) * (160.0 if left else -160.0), 192), u.def.skill, "huge", Color("fff08a"), 10); _txt(Vector2((430.0 if left else 210.0), 212), u.name, "b", Color("fffaf0"))
		var n: Sprite2D = get_node_or_null("cut")
		if n == null: n = Sprite2D.new(); n.name = "cut"; add_child(n); n.visible = false
		n.texture = Art.tex("chars/" + u.cls); n.hframes = Art.J.frames.size(); n.frame = UnitView.FR.cast; n.material = cut.mat; n.flip_h = not left; n.scale = Vector2.ONE * (3.0 if u.def.get("boss", false) else 5.0)
		n.position = Vector2((150.0 if left else 490.0) - (1.0 - clampf(t / 0.14, 0.0, 1.0)) * (300.0 if left else -300.0), 176).round(); n.visible = t < 0.55
