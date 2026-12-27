class_name Settle
extends Control
## 정산서: 한 줄씩 적히고 도장이 찍힌다. 옆에는 용병별 활약

signal closed
signal again  # 연장전

var run: Run
var b: Battle
var res: Dictionary

func _init(r: Run, bt: Battle, rs: Dictionary) -> void: run = r; b = bt; res = rs

func _ready() -> void:
	size = Vector2(640, 360)
	var dim := ColorRect.new(); dim.color = Color(0.05, 0.02, 0.08, 0.5); dim.size = size; add_child(dim); dim.modulate.a = 0; dim.create_tween().tween_property(dim, "modulate:a", 1.0, 0.2)
	var p := UI.panel("paper", Rect2(92, 52, 210, 250), 6); add_child(p); UI.pop(p, 0.85); Sfx.play("paper")
	p.add_child(UI.label("의뢰 정산서", 12, UI.INK, Vector2(0, 10), 210, 1))
	p.add_child(UI.label(run.contract.n, 9, UI.SUB, Vector2(0, 29), 210, 1))
	_rule(p, 43)
	var tw := create_tween(); tw.tween_interval(0.35)
	var y := 50.0
	for l in res.lines:
		var a := UI.label(l[0], 11, UI.INK, Vector2(18, y)); var v := UI.label("%+dG" % l[1], 11, Color("3f8a2f") if l[1] >= 0 else UI.RED, Vector2(110, y), 82, 2)
		a.modulate.a = 0; v.modulate.a = 0; p.add_child(a); p.add_child(v)
		tw.tween_callback(func(): Sfx.play("coin" if l[1] > 0 else "tick", 0.7)); tw.tween_property(a, "modulate:a", 1.0, 0.08); tw.parallel().tween_property(v, "modulate:a", 1.0, 0.08); tw.tween_interval(0.16)
		y += 17
	y = maxf(y + 4, 156); _rule(p, y)
	var tot := UI.label("받은 돈", 12, UI.INK, Vector2(18, y + 9)); p.add_child(tot)
	var num := UI.coins(0, 12, Color("a8671a"), Vector2(140, y + 8)); p.add_child(num); var nl := num.get_child(1) as Label
	tw.tween_method(func(x: float): nl.text = str(int(x)); if int(x) > 0: Sfx.play("tick", 0.5, 1, 0.05), 0.0, float(res.sum), 0.35)
	var after := UI.label("", 9, UI.SUB, Vector2(18, y + 26), 174); p.add_child(after)
	if run.week < Run.WEEKS:
		var need := run.due() - run.gold
		after.text = "이번 주 빚까지 %dG 남음" % need if need > 0 else "이번 주 빚을 갚을 만큼 모음"
		if need <= 0: after.add_theme_color_override("font_color", Color("3f8a2f"))
		for q in [[Rect2(18, y + 42, 174, 8), UI.INK], [Rect2(19, y + 43, 172, 6), Color("c9b08c")]]: var c := ColorRect.new(); c.position = q[0].position; c.size = q[0].size; c.color = q[1]; p.add_child(c)
		var fill := ColorRect.new(); fill.position = Vector2(19, y + 43); fill.size = Vector2(0, 6); fill.color = Color("4f9a3a") if need <= 0 else Color("d9902a"); p.add_child(fill)
		tw.parallel().tween_property(fill, "size:x", roundf(172 * clampf(run.gold / float(run.due()), 0, 1)), 0.4).set_ease(Tween.EASE_OUT)
	if res.extra != "":
		var name_: String = "담보물 1개" if res.extra == "relic" else "%s 합류" % DB.UNITS[res.extra].n
		p.add_child(UI.label("덤: " + name_, 9, Color("6a3fa8"), Vector2(18, y + 56)))
	# 도장
	var st := UI.label("완 수" if res.win else "실 패", 28, Color("c8322a") if res.win else Color("5a5a70"), Vector2(98, y - 36), 0, 0); st.rotation = -0.22; st.pivot_offset = Vector2(34, 18); st.scale = Vector2(2.6, 2.6); st.modulate.a = 0; p.add_child(st)
	var ring := StyleBoxFlat.new(); ring.draw_center = false; ring.set_border_width_all(2); ring.border_color = Color("c8322a") if res.win else Color("5a5a70"); ring.set_corner_radius_all(4); ring.anti_aliasing = false; ring.set_expand_margin_all(3); st.add_theme_stylebox_override("normal", ring)
	tw.tween_interval(0.15)
	tw.tween_property(st, "scale", Vector2.ONE, 0.13).set_ease(Tween.EASE_IN); tw.parallel().tween_property(st, "modulate:a", 0.88, 0.1)
	tw.tween_callback(func(): Sfx.play("stamp"); var q := create_tween(); q.tween_property(self, "position", Vector2(0, 3), 0.04); q.tween_property(self, "position", Vector2.ZERO, 0.08))
	_recap()
	var btns := [UI.button("술집으로" if res.extra != "relic" else "담보물 고르기", "green", Rect2(250, 312, 140, 30), func(): closed.emit(), 12)]
	if run.can_encore():  # 한 주에 한 번, 받은 돈을 걸고 한 번 더
		btns[0].position.x = 172; btns.append(UI.button("연장전  %dG → %dG" % [res.sum, run.encore_pay()], "red", Rect2(328, 312, 140, 30), func(): again.emit(), 11))
		btns.append(UI.label("적 40% 강해짐 · 지면 0G · 한 주에 한 번", 9, UI.PAPER, Vector2(298, 345), 200, 1, 4))
	for q in btns: add_child(q); q.modulate.a = 0; tw.parallel().tween_property(q, "modulate:a", 1.0, 0.15)

func _rule(p: Control, y: float) -> void:
	for i in 22: var c := ColorRect.new(); c.color = Color("c9a874"); c.position = Vector2(17 + i * 8, y); c.size = Vector2(5, 1); p.add_child(c)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode in [KEY_SPACE, KEY_ENTER]: closed.emit()

## 활약: 준 피해·받은 피해·회복과 인연이 한 일
func _recap() -> void:
	var p := UI.panel("dark", Rect2(316, 52, 232, 250), 4); add_child(p); UI.pop(p, 0.85, 0.28, 0.08)
	p.add_child(UI.label("활약", 12, UI.PAPER, Vector2(10, 7)))
	var x := 92.0
	for k in [["피해", Color("ff9a4a")], ["버팀", Color("6cc0ff")], ["회복", Color("8bf07a")]]:
		var c := ColorRect.new(); c.color = k[1]; c.position = Vector2(x, 13); c.size = Vector2(6, 6); p.add_child(c); p.add_child(UI.label(k[0], 9, Color("c9b49a"), Vector2(x + 9, 9))); x += 42
	var us := b.us.filter(func(u): return u.side == 0)
	us.sort_custom(func(a, z): return a.s_dmg + a.s_taken * 0.5 + a.s_heal > z.s_dmg + z.s_taken * 0.5 + z.s_heal)
	var top := 1.0
	for u in us: top = maxf(top, maxf(u.s_dmg, maxf(u.s_taken, u.s_heal)))
	var h := minf(26.0, 214.0 / us.size()); var y := 28.0
	for i in us.size():
		var u: Battle.U = us[i]
		var f := Cards.Face.new(u.id, Vector2(26, 25)); f.position = Vector2(6, y - 2); p.add_child(f)
		if not u.alive: f.modulate = Color(0.55, 0.5, 0.6)
		p.add_child(UI.label(DB.UNITS[u.id].n + "★".repeat(u.star - 1), 9, UI.GOLD if i == 0 else UI.PAPER, Vector2(34, y + 3)))
		var j := 0
		for s in [[u.s_dmg, Color("ff9a4a")], [u.s_taken, Color("6cc0ff")], [u.s_heal, Color("8bf07a")]]:
			var c := ColorRect.new(); c.color = s[1]; c.position = Vector2(94, y + 1 + j * 6); c.size = Vector2(1, 5); p.add_child(c)
			c.create_tween().tween_property(c, "size:x", maxf(1, 100 * s[0] / top), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).set_delay(0.3 + i * 0.04)
			if s[0] >= top * 0.12: p.add_child(UI.label(str(int(s[0])), 7, Color(s[1]).lightened(0.4), Vector2(98 + 100 * s[0] / top, y - 1 + j * 6)))
			j += 1
		y += h
