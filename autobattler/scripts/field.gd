class_name Field
extends Node2D
## 전장: 고용·배치 → 자동 전투 → 정산. 배치와 전투가 같은 자리에서 끊김 없이 이어진다

signal done

const X0 := 150.0
const Y0 := 134.0
const BENCH_X := 200.0
const BENCH_Y := 287.0
const Z := 5.0 / 3.0            # 전장 확대: 1080p 에서 도트 하나가 정확히 5px
const PREP_AT := Vector2(320, 143)
const FIGHT_AT := Vector2(320, 214)
const FOCUS := Vector2(320, 179)
static func spot_icon(r: Run, c: Dictionary) -> String: return "spot_" + (r.map_key(c) if r.map_key(c) else "field")
## 의뢰에 정해진 장소가 없으면 주차마다 바뀌는 성 앞 들판
static func bg_key(r: Run, c: Dictionary) -> String: return r.map_key(c) if r.map_key(c) else FIELD_BG[r.week]
const FIELD_BG := ["", "spring", "autumn", "dusk", "snow", "dawn", "night", "blood"]

var run: Run
var root: Node2D     # 카메라가 움직이는 층
var bg: Sprite2D
var air: Node2D  # 떠다니는 입자·날씨
var grid: Node2D
var links: LinkLayer
var bottom: Control
var shop_box: Control
var top_root: Node2D # 아래 판보다 위에 그리는 층(유닛·이펙트). 카메라는 root 와 같음
var world: Node2D
var units: Node2D
var fxs: Node2D
var txt: Node2D     # 숫자·글자는 화면 좌표(확대돼도 또렷하게)
var hud: Control
var left: Control
var right: Control
var tip_box: Control
var views := {}      # uid → UnitView
var foe_views: Array[UnitView] = []
var focus := FOCUS   # 화면 at 에 놓을 전장 점
var at := PREP_AT
var zoom := Z
var shake := 0.0

# 배치
var drag = null      # 끌고 있는 용병
var drag_off := Vector2.ZERO
var hover_uid := 0
var hover_key := ""
var link_count := 0
var link_l: Label
var merge_to := 0
var sell_zone: Panel
var hint: Panel
var moved := false
# 전투
var b: Battle
var view_of := {}    # Battle.U → UnitView
var prev := {}
var acc := 0.0
var speed := 1.0
var hold := 0.0      # 타격 순간 멈춤
var slowmo := 0.0
var fighting := false
var spot_tex: Texture2D
var tug: Control
var clock: Label
var hot_u: Battle.U
var bonus_l: Label
var cut: Control
var cut_seen := {}
var bonus_box: ColorRect
var speed_btn: Button

func _init(r: Run) -> void: run = r

func _ready() -> void:
	root = Node2D.new(); add_child(root)
	bg = Sprite2D.new(); bg.centered = false; bg.position.y = -122; bg.texture = load("res://assets/bg/field_%s.png" % bg_key(run, run.contract)); root.add_child(bg); _lights()
	spot_tex = UI.tex(spot_icon(run, run.contract))
	grid = Node2D.new(); grid.draw.connect(_draw_grid); root.add_child(grid)
	links = LinkLayer.new(); root.add_child(links)
	air = Node2D.new(); add_child(air); air.add_child(Ambient.new(bg_key(run, run.contract))); _sky(run.contract.get("sky", ""))  # 상점 판 아래에
	bottom = Control.new(); add_child(bottom)
	right = Control.new(); add_child(right)  # 의뢰 쪽지는 몬스터를 가리지 않게 뒤에
	top_root = Node2D.new(); add_child(top_root)
	world = Node2D.new(); top_root.add_child(world)
	for n in [grid, links, world]: n.position = Vector2(X0, Y0)
	units = Node2D.new(); units.y_sort_enabled = true; world.add_child(units)
	fxs = Node2D.new(); world.add_child(fxs)
	txt = Node2D.new(); add_child(txt)
	hud = Control.new(); add_child(hud)
	left = Control.new(); hud.add_child(left)
	tip_box = Control.new(); tip_box.z_index = 60; add_child(tip_box)  # 체력 막대·피해 숫자보다 위
	speed = float(Game.meta.speed)
	_camera(0)
	_build_bottom(); _spawn_foes(); refresh(true)
	var name_ := UI.label("연장전" if run.contract.has("encore") else DB.MAPS[run.map_key(run.contract)].n, 28, Color("ff8a6a") if run.contract.has("encore") else UI.PAPER, Vector2(0, 40), 640, 1, 6); txt.add_child(name_); name_.modulate.a = 0  # 장소 이름이 잠깐 떴다 사라짐
	var nt := name_.create_tween(); nt.tween_property(name_, "modulate:a", 1.0, 0.25).set_delay(0.35); nt.parallel().tween_property(name_, "position:y", 46.0, 0.3).set_delay(0.35); nt.tween_interval(0.9); nt.tween_property(name_, "modulate:a", 0.0, 0.4); nt.tween_callback(name_.queue_free)
	Sfx.music("game", 1.12 if run.contract.has("boss") or run.contract.has("encore") else 1.0)

## 전장 좌표 ↔ 화면 좌표
func to_screen(p: Vector2) -> Vector2: return top_root.position + (p + Vector2(X0, Y0)) * top_root.scale.x
func to_field(p: Vector2) -> Vector2: return (p - top_root.position) / top_root.scale.x - Vector2(X0, Y0)

func _camera(dt: float) -> void:
	shake = maxf(0, shake - dt * 14)
	var pos := at - focus * zoom
	pos.x = clampf(pos.x, 640 - 640 * zoom, 0); pos.y = clampf(pos.y, 360 - 338 * zoom, 0)
	pos += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	for n in [root, top_root]: n.position = pos; n.scale = Vector2(zoom, zoom)

func _process(dt: float) -> void:
	_camera(dt)
	if fighting: _battle_process(dt)
	else: _prep_process(dt)

# ══════════ 배치 ══════════
func cell_pos(c: int, r: int) -> Vector2:
	return Battle.ally_pos(c, r) if c >= 0 else (Vector2(BENCH_X + r * 30, BENCH_Y) - (PREP_AT - FOCUS * Z)) / Z - Vector2(X0, Y0)

func _spawn_foes() -> void:
	for f in run.contract.foes:
		var d: Dictionary = DB.FOES[f.k]
		var v := UnitView.new(d.spr, d.get("sc", 1.0)); v.face = -1; v.position = Battle.foe_pos(f.c, f.r); v.fly = 9.0 if d.has("fly") else 0.0
		v.ring = Color(0.95, 0.25, 0.2, 0.55)
		if run.contract.has("encore"): v.modulate = Color(1.25, 0.8, 0.82)  # 독이 오른 적
		units.add_child(v); foe_views.append(v)

## 날씨 연출
func _sky(k: String) -> void:
	match k:
		"fog":
			for i in 14:
				var s := Sprite2D.new(); s.texture = Tavern._glow(); s.modulate = Color(0.93, 0.95, 1, 0.34); s.scale = Vector2(randf_range(2.2, 3.4), randf_range(0.5, 0.9))
				s.position = Vector2(i * 50, randf_range(90, 330)); air.add_child(s)
				var tw := s.create_tween().set_loops(); var d := randf_range(40, 90); var sec := randf_range(6, 11)
				tw.tween_property(s, "position:x", d, sec).as_relative().set_trans(Tween.TRANS_SINE); tw.tween_property(s, "position:x", -d, sec).as_relative().set_trans(Tween.TRANS_SINE)
		"frost": bg.modulate = Color(0.72, 0.88, 1.35); for i in 3: air.add_child(Ambient.new("snow"))
		"moon": bg.modulate = Color(0.42, 0.46, 0.78); air.add_child(Ambient.new("dusk"))
		"fest": air.add_child(Ambient.new("mana"))

func refresh(first := false) -> void:
	# 용병 그림 맞추기
	var alive := {}
	for u in run.units:
		alive[u.uid] = true
		if not views.has(u.uid):
			var v := UnitView.new("char:" + u.id); units.add_child(v); views[u.uid] = v
			v.position = cell_pos(u.c, u.r)
			if not first: v.land(); _poof(v.position)
		var vw: UnitView = views[u.uid]
		vw.small = u.c < 0; vw.want = 1 / Z if vw.small and (drag == null or drag.uid != u.uid) else 1.0; vw.ring = Color(DB.GRADE_COL[DB.UNITS[u.id].t], 0.0 if vw.small else 0.9); vw.face = 1
		if drag == null or drag.uid != u.uid:
			var to := cell_pos(u.c, u.r)
			if vw.position.distance_to(to) > 1: vw.create_tween().tween_property(vw, "position", to, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		_stars(vw, u.star)
	for uid in views.keys():
		if alive.has(uid): continue
		var gone: UnitView = views[uid]; views.erase(uid)
		if merge_to and views.has(merge_to):
			gone.z_index = 10; var tw := gone.create_tween()
			tw.tween_property(gone, "position", views[merge_to].position, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); tw.parallel().tween_property(gone, "modulate", Color(3, 2.6, 1.2, 0.7), 0.24); tw.tween_callback(gone.queue_free)
		else: gone.queue_free()
	_refresh_links(); _refresh_shop(); _refresh_top(); _refresh_side(); _hint()

func _stars(v: UnitView, n: int) -> void:
	var old := v.get_node_or_null("stars")
	if old: old.free()
	if n < 2: return
	var h := Node2D.new(); h.name = "stars"; v.add_child(h)
	for i in n:
		var s := Sprite2D.new(); s.texture = UI.tex("star_on"); s.position = Vector2(-n * 4 + 4 + i * 8, 1 if v.small else 5); h.add_child(s)

func _poof(p: Vector2) -> void: Fx.play(fxs, "poof", p + Vector2(0, -8), 0.5, false, 1.6)

## 끌고 있을 때는 놓을 자리를 가정한 진형으로 인연을 미리 보여 준다
func _team_now() -> Array:
	var team := run.board()
	if drag == null: return team
	var cell := _cell_at(get_global_mouse_position())
	var o = run.unit_at(cell.x, cell.y) if cell.x >= 0 else null
	team = team.filter(func(u): return u.uid != drag.uid and (o == null or u.uid != o.uid))
	if cell.x >= 0:
		if drag.c >= 0 or o != null or run.board().size() < run.max_slots(): team.append({uid = drag.uid, id = drag.id, star = drag.star, c = cell.x, r = cell.y})
		if o != null and o.uid != drag.uid and drag.c >= 0: team.append({uid = o.uid, id = o.id, star = o.star, c = drag.c, r = drag.r})
	return team

func _refresh_links() -> void:
	var team := _team_now()
	var out := []
	for l in Battle.links_of(team, 1.3 if run.has("blue_orb") else 1.0):
		out.append([Battle.ally_pos(team[l[0]].c, team[l[0]].r) + Vector2(0, -8), Battle.ally_pos(team[l[1]].c, team[l[1]].r) + Vector2(0, -8), UI.link_color(l[2]), team[l[1]], l[2], l[3]])
	if out.size() > link_count and not links.links.is_empty() or drag:
		Sfx.play("link", 0.8, 0.8 + 0.08 * mini(out.size(), 12))
		for i in range(out.size()):
			var known := links.links.any(func(x): return x[0] == out[i][0] and x[1] == out[i][1])
			if not known: _float(out[i][1] + Vector2(0, -20), DB.LINK[out[i][4]].get_slice(" %s", 0).substr(0, 9) + " +" + DB.num(out[i][5]), out[i][2], 9)
	if link_l and link_count != out.size(): link_l.text = "인연 %d" % out.size(); UI.pop(link_l, 1.4, 0.2)
	link_count = out.size(); links.links = out

func _cell_at(p: Vector2) -> Vector2i:
	var q := to_field(p)
	for c in Run.COLS: for r in Run.ROWS:
		var m := Battle.ally_pos(c, r)
		if absf(q.x - m.x) <= 19 and q.y - m.y > -22 and q.y - m.y <= 9: return Vector2i(c, r)
	for r in Run.BENCH:
		if absf(p.x - BENCH_X - r * 30) < 15 and absf(p.y - BENCH_Y + 8) < 17: return Vector2i(-1, r)
	return Vector2i(-9, -9)

func _unit_under(p: Vector2):
	var best = null; var bd := 400.0
	for u in run.units:
		var v: UnitView = views[u.uid]; var q := to_field(p) - v.position - Vector2(0, -10)
		if absf(q.x) < 14 and absf(q.y) < 17 and q.length_squared() < bd: bd = q.length_squared(); best = u
	return best

func _unhandled_input(e: InputEvent) -> void:
	if fighting and e is InputEventKey and e.pressed and e.keycode >= KEY_1 and e.keycode <= KEY_3: _set_speed(e.keycode - KEY_0)
	if fighting and not b.over and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		var who := _fighter_at(e.position)
		if who: _pay_bonus(who)
	if fighting or run.phase != "prep": return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var u = _unit_under(e.position)
			if u: _pick(u, e.position)
		elif drag: _drop(e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
		var u = _unit_under(e.position)
		if u: _sell(u)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_R, KEY_D: _do_reroll()
			KEY_E, KEY_F: _do_level()
			KEY_Q: _do_borrow()
			KEY_SPACE, KEY_ENTER: start_battle()

func _pick(u: Dictionary, p: Vector2) -> void:
	drag = u; var v: UnitView = views[u.uid]; v.want = 1
	drag_off = v.position - to_field(p); v.z_index = 20; v.create_tween().tween_property(v, "lift", 7.0, 0.08)
	Sfx.play("pick"); _tip(null)
	sell_zone.visible = true; UI.pop(sell_zone, 0.95, 0.15)
	(sell_zone.get_child(0) as Label).text = "여기에 놓으면 해고  +%dG" % run.sell_value(u)

func _drop(p: Vector2) -> void:
	var u: Dictionary = drag; drag = null; sell_zone.visible = false
	var v: UnitView = views[u.uid]; v.z_index = 0; v.create_tween().tween_property(v, "lift", 0.0, 0.08)
	if sell_zone.get_global_rect().has_point(p) and _cell_at(p).x == -9: _sell(u); return
	var c := _cell_at(p)
	if c.x > -9:
		var why := run.move(u.uid, c.x, c.y)
		if why != "": _toast(why); Sfx.play("deny")
		else:
			moved = true; Sfx.play("place"); v.position = cell_pos(u.c, u.r); v.land(); Game.save()
			if run.on_spot(u.c, u.r):
				var m: Dictionary = DB.MAPS[run.map_key(run.contract)]
				_float(v.position + Vector2(0, -30), DB.LINK[m.e] % DB.num(run.spot_value(run.contract)), UI.link_color(m.e), 11, 18.0); v.flash(UI.link_color(m.e) * 2); Sfx.play("link")
	refresh()

func _sell(u: Dictionary) -> void:
	var v: UnitView = views[u.uid]; var p := v.position
	var n := run.sell(u.uid); Sfx.play("sell")
	_poof(p); coins_fly(to_screen(p + Vector2(0, -12)), n); _float(p + Vector2(0, -24), "+%dG" % n, UI.GOLD, 11)
	refresh(); Game.save()

func _prep_process(_dt: float) -> void:
	var m := get_global_mouse_position()
	if drag:
		views[drag.uid].position = to_field(m) + drag_off
		var key := str(_cell_at(m))
		if key != hover_key: hover_key = key; _refresh_links()
	else:
		var u = _unit_under(m)
		var id: int = u.uid if u else 0
		if id != hover_uid:
			hover_uid = id
			if u: _tip(Cards.unit_tip(u.id, u.star, run), to_screen(views[id].position))
			elif tip_box.get_meta("own", "") == "unit": _tip(null)
			tip_box.set_meta("own", "unit" if u else "")
		if u == null: _foe_hover(m)
	grid.queue_redraw()

func _foe_hover(m: Vector2) -> void:
	for i in foe_views.size():
		var q := to_field(m) - foe_views[i].position - Vector2(0, -12)
		if absf(q.x) < 15 and absf(q.y) < 18:
			if tip_box.get_meta("own", "") != "foe%d" % i:
				_tip(Cards.foe_tip(run.contract.foes[i].k, run.contract.foes[i]), to_screen(foe_views[i].position)); tip_box.set_meta("own", "foe%d" % i)
			return
	if str(tip_box.get_meta("own", "")).begins_with("foe"): _tip(null); tip_box.set_meta("own", "")

func _draw_grid() -> void:
	if fighting and grid.modulate.a <= 0.01: return
	var hot := _cell_at(get_global_mouse_position()) if drag else Vector2i(-9, -9)
	var show_u = drag
	if show_u == null and hover_uid:
		for u in run.units: if u.uid == hover_uid: show_u = u
	var marks := {}
	if show_u:
		var base := hot if drag and hot.x >= 0 else Vector2i(show_u.c, show_u.r)
		if base.x >= 0: for d in DB.UNITS[show_u.id].l[0]: marks[base + Vector2i(d[0], d[1])] = UI.link_color(DB.UNITS[show_u.id].l[1])
	for c in Run.COLS: for r in Run.ROWS:
		var p := Battle.ally_pos(c, r); var rc := Rect2(p.x - 17, p.y - 11, 34, 20)
		var col := Color(0.12, 0.05, 0.16, 0.2)
		if marks.has(Vector2i(c, r)): col = Color(marks[Vector2i(c, r)], 0.34 + 0.1 * sin(Time.get_ticks_msec() / 160.0))
		if hot == Vector2i(c, r): col = Color(1, 1, 0.8, 0.5)
		_tile(rc, col)
		if run.on_spot(c, r): _spot(rc)

## 명당 칸: 빛나는 테두리와 그 장소의 그림
func _spot(r: Rect2) -> void:
	var m: Dictionary = DB.MAPS[run.map_key(run.contract)]; var col := UI.link_color(m.e); var k := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 320.0)
	grid.draw_rect(r.grow_individual(-2, -1, -2, -1), Color(col, 0.16 + 0.12 * k))
	for i in 4:
		var p := Vector2(r.position.x if i % 2 == 0 else r.end.x, r.position.y if i < 2 else r.end.y); var d := Vector2(1 if i % 2 == 0 else -1, 1 if i < 2 else -1)
		grid.draw_line(p, p + Vector2(8 * d.x, 0), col, 2); grid.draw_line(p, p + Vector2(0, 6 * d.y), col, 2)
	grid.draw_texture(spot_tex, (r.get_center() - spot_tex.get_size() / 2).round())

## 장소의 불빛: 모닥불·수정·창문이 숨 쉬듯 밝아짐
func _lights() -> void:
	for l in DB.MAPS[run.map_key(run.contract)].l:
		var s := Sprite2D.new(); s.texture = Tavern._glow(); s.position = Vector2(l[0], l[1]) + bg.position; s.scale = Vector2.ONE * l[3]; s.modulate = Color(Color(l[2]), 0.3)
		s.material = CanvasItemMaterial.new(); s.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; root.add_child(s)
		var tw := s.create_tween().set_loops(); var t := randf_range(0.5, 1.1)
		tw.tween_property(s, "modulate:a", 0.5, t).set_trans(Tween.TRANS_SINE); tw.tween_property(s, "modulate:a", 0.26, t * 1.2).set_trans(Tween.TRANS_SINE)

func _tile(r: Rect2, col: Color) -> void:
	grid.draw_rect(Rect2(r.position + Vector2(2, 0), r.size - Vector2(4, 0)), col); grid.draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(2, r.size.y - 4)), col); grid.draw_rect(Rect2(r.position + Vector2(r.size.x - 2, 2), Vector2(2, r.size.y - 4)), col)
	var e := Color(1, 1, 0.92, 0.5)
	grid.draw_rect(Rect2(r.position + Vector2(2, r.size.y - 1), Vector2(r.size.x - 4, 1)), e); grid.draw_rect(Rect2(r.position + Vector2(2, 0), Vector2(r.size.x - 4, 1)), Color(e, 0.28))
	for x in [0, r.size.x - 1]: grid.draw_rect(Rect2(r.position + Vector2(x, 2), Vector2(1, r.size.y - 4)), Color(e, 0.38))

# ── 아래 판 ──
func _build_bottom() -> void:
	bottom.position = Vector2(0, 262)
	bottom.add_child(UI.panel("wood", Rect2(-4, 0, 648, 104), 6))
	for i in Run.BENCH: bottom.add_child(UI.panel("slot", Rect2(BENCH_X - 14 + i * 30, 3, 28, 25), 4))
	bottom.add_child(UI.label("대기석", 9, Color("c9a27a"), Vector2(BENCH_X - 48, 11)))
	shop_box = Control.new(); shop_box.position = Vector2(100, 31); bottom.add_child(shop_box)
	sell_zone = UI.panel("dark", Rect2(98, 30, 444, 68), 4); sell_zone.visible = false
	sell_zone.add_child(UI.label("", 11, UI.GOLD, Vector2(0, 26), 444, 1)); bottom.add_child(sell_zone)

func _refresh_shop() -> void:
	UI.clear(shop_box)
	for n in bottom.get_children(): if n.has_meta("dyn"): n.queue_free()
	var n := run.shop.size(); var gap := minf(88.0, 440.0 / n)
	for i in n:
		var id: String = run.shop[i]
		if id == "":
			var e := UI.panel("slot", Rect2(i * gap, 0, 86, 66), 4); shop_box.add_child(e); continue
		var own := run.units.filter(func(u): return u.id == id and u.star == 1).size()
		var c := Cards.shop(id, own); c.position = Vector2(i * gap, 0); shop_box.add_child(c)
		c.mouse_filter = Control.MOUSE_FILTER_STOP; c.pivot_offset = Vector2(43, 60)
		var why := run.can_buy(i)
		if why != "": c.modulate = Color(0.62, 0.58, 0.62)
		elif own == 2:  # 사면 별이 오름
			var g := UI.panel("btn_gold_h", Rect2(-2, -2, 90, 70), 5); g.show_behind_parent = true; g.modulate = Color(1, 0.95, 0.5); c.add_child(g)
			var tw := g.create_tween().set_loops(); tw.tween_property(g, "modulate:a", 0.25, 0.4); tw.tween_property(g, "modulate:a", 1.0, 0.4)
		c.mouse_entered.connect(func():
			c.z_index = 3; c.create_tween().tween_property(c, "position:y", -5.0, 0.08); Sfx.play("hover")
			_tip(Cards.unit_tip(id, 1, run), Vector2(100 + i * gap + 43, 292)); tip_box.set_meta("own", "shop"))
		c.mouse_exited.connect(func():
			c.z_index = 0; c.create_tween().tween_property(c, "position:y", 0.0, 0.1)
			if tip_box.get_meta("own", "") == "shop": _tip(null))
		c.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _do_buy(i))
	# 왼쪽: 인원 늘리기 · 리롤 · 외상 · 잠금
	var cost := run.level_cost()
	_left_btn(5, "인원 +1" if cost else "인원 최대", "blue", cost, _do_level, run.gold >= cost and cost > 0)
	_left_btn(28, "리롤", "gold", run.reroll_cost(), _do_reroll, run.gold >= run.reroll_cost())
	var ow := _left_btn(51, "외상 중" if run.owed_next else "외상", "red", 0 if run.owed_next else run.loan(), _do_borrow, run.can_borrow())
	ow.mouse_entered.connect(func(): _tip(Cards.text_tip("외상", ("지금 +%dG · 다음 주 빚 +%dG. 한 주에 한 번." % [run.loan(), run.loan_owed()]) if run.can_borrow() else ("다음 주 빚에 %dG 더해짐" % run.owed_next if run.owed_next else "6주차부터는 안 빌려줌"), 150), Vector2(100, 268), true)); ow.mouse_exited.connect(func(): _tip(null))
	_dyn(UI.button("잠금 중" if run.locked else "상점 잠금", "plain", Rect2(5, 74, 90, 22), func(): run.locked = not run.locked; _refresh_shop(), 9, "ui/i_lock2" if run.locked else "ui/i_unlock2"), true)
	# 오른쪽: 출전
	var go := UI.button("출전!", "red", Rect2(546, 36, 90, 55), start_battle, 12); _dyn(go, not run.board().is_empty())
	var full := run.board().size() >= run.max_slots()
	_dyn_raw(UI.icon("people", UI.GOLD if full else Color("ff9a7a"), Vector2(552, 6))); _dyn_raw(UI.label("출전 %d / %d" % [run.board().size(), run.max_slots()], 11, UI.PAPER if full else Color("ffb09a"), Vector2(563, 3)))
	_dyn_raw(UI.icon("link", Color("ffc06a"), Vector2(552, 22))); link_l = UI.label("인연 %d" % link_count, 11, Color("ffd9a0"), Vector2(563, 18)); _dyn_raw(link_l)

func _left_btn(y: float, txt: String, kind: String, cost: int, cb: Callable, on: bool) -> Button:
	var btn := UI.button(txt, kind, Rect2(5, y, 90, 22), cb, 11); btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for st in ["normal", "hover", "pressed", "disabled"]: btn.get_theme_stylebox(st).content_margin_left = 8
	_dyn(btn, on)
	if cost: _dyn_raw(UI.coins(cost, 11, UI.INK if kind == "gold" else UI.PAPER, Vector2(62, y + 2), 0 if kind == "gold" else 3))
	return btn

func _dyn(btn: Button, on: bool) -> void:
	btn.disabled = not on; _dyn_raw(btn)
func _dyn_raw(n: Control) -> void:
	n.set_meta("dyn", 1); bottom.add_child(n); bottom.move_child(sell_zone, -1)

func _do_buy(i: int) -> void:
	var why := run.can_buy(i)
	if why != "": _toast(why); Sfx.play("deny"); return
	var res := run.buy(i); Sfx.play("buy")
	if run.board().size() < run.max_slots():  # 자리가 있으면 바로 필드로
		for u in run.units: if u.uid == res.uid and u.c < 0 and not run.board().any(func(x): return x.id == u.id): run.auto_place(); break
	merge_to = res.uid if res.merged else 0
	_tip(null); refresh(); merge_to = 0; Game.save()
	if res.merged: get_tree().create_timer(0.22).timeout.connect(_merge_fx.bind(res.uid, res.merged))

func _merge_fx(uid: int, star: int) -> void:
	if not views.has(uid): return
	var v: UnitView = views[uid]; Sfx.play("merge"); v.hop(18, 0.5); shake = 2
	Fx.play(fxs, "rune", v.position, 0.7, false, 1.3); Fx.play(fxs, "mburst", v.position + Vector2(0, -12), 0.6, false, 1.4); Fx.play(fxs, "collect", v.position + Vector2(0, -12), 0.9)
	_float(v.position + Vector2(0, -34), "★%d 승급!" % star, UI.GOLD, 12)

func _do_reroll() -> void:
	if not run.reroll(): _toast("골드 부족"); Sfx.play("deny"); return
	Sfx.play("reroll"); refresh(); Game.save()
	for i in shop_box.get_child_count(): var c := shop_box.get_child(i) as Control; if not c.is_queued_for_deletion(): UI.pop(c, 0.8, 0.2, 0.03 * (i % 6))

## 외상: 고블린이 불쑥 나와 돈을 던져 준다
func _do_borrow() -> void:
	var n := run.loan()
	if not run.borrow(): Sfx.play("deny"); return
	Sfx.play("debt"); _tip(null); refresh(); Game.save()
	var g := UnitView.new(DB.FOES.baron.spr, 2.0); g.face = -1; g.position = Vector2(700, 258); add_child(g); move_child(g, bottom.get_index())
	var words := ["좋은 선택이야.", "이자는 알지?", "언제든 환영이네."]; var bub: Panel = UI.panel("bubble", Rect2(430, 196, 100, 20), 4); bub.add_child(UI.label(words[randi() % 3], 9, UI.INK, Vector2(0, 4), 100, 1)); bub.hide(); add_child(bub)
	var tw := g.create_tween(); tw.tween_property(g, "position:x", 570.0, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func(): g.hop(10, 0.35); bub.show(); UI.pop(bub); coins_fly(Vector2(552, 236), n)); tw.tween_interval(1.5)
	tw.tween_callback(bub.queue_free); tw.tween_property(g, "position:x", 700.0, 0.25).set_ease(Tween.EASE_IN); tw.tween_callback(g.queue_free)

func _do_level() -> void:
	if not run.level_up(): _toast("골드 부족" if run.level_cost() else "더 늘릴 수 없음"); Sfx.play("deny"); return
	Sfx.play("levelup"); run.auto_place(); refresh(); Game.save(); _toast("출전 인원 %d명" % run.max_slots(), UI.GOLD)

# ── 위·옆 ──
func _refresh_top() -> void: TopBar.build(hud, run, _tip)

func _refresh_side() -> void:
	UI.clear(left); UI.clear(right)
	var n := Battle.factions_of(run.board()); var y := 27.0
	var keys := n.keys(); keys.sort_custom(func(a, z): return n[a] > n[z])
	for f in keys:
		var tier := Battle.fac_tier(n[f]); var on := tier >= 0
		var p := UI.panel("glass", Rect2(4, y, 74, 17), 4); p.mouse_filter = Control.MOUSE_FILTER_STOP; left.add_child(p)
		p.add_child(Cards.badge(Cards.FAC_ICON[f], DB.FAC[f].col if on else Color("55505a"), Vector2(3, 3)))
		var next: int = DB.FAC_AT[mini(2, tier + 1)]
		p.add_child(UI.label("%s" % DB.FAC[f].s, 9, UI.PAPER if on else Color("a89aa4"), Vector2(17, 3)))
		p.add_child(UI.label("%d/%d" % [n[f], next], 9, UI.GOLD if on else Color("a89aa4"), Vector2(44, 3), 27, 2))
		p.mouse_entered.connect(func(): _tip(Cards.fac_tip(f, n[f]), Vector2(82, y + 4), true)); p.mouse_exited.connect(func(): _tip(null))
		y += 19
	var c := run.contract
	var sky: String = c.get("sky", "")
	var m: Dictionary = DB.MAPS[run.map_key(c)]; var rows := [["     " + DB.LINK[m.e] % DB.num(run.spot_value(c)), UI.link_color(m.e)]]
	if c.clause: rows.append(["%s +%dG" % [run.clause_text(c), DB.CLAUSES[c.clause].g + run.week / 2], Color("a8e0ff")])
	if sky: rows.append([DB.SKIES[sky].d, Color("ffe39a")])
	var q := UI.panel("glass", Rect2(532, 27, 104, 21 + 13 * rows.size()), 4); right.add_child(q)
	q.add_child(UI.label(c.n.replace("현상수배: ", ""), 9, UI.PAPER, Vector2(6, 3)))
	q.add_child(UI.coins(c.pay, 11, UI.GOLD, Vector2(75, 2)))
	q.add_child(UI.icon(spot_icon(run, c), Color.WHITE, Vector2(6, 18), "ui/"))
	for i in rows.size(): q.add_child(UI.label(rows[i][0], 9, rows[i][1], Vector2(6, 17 + 13 * i)))

func _tip(card, at := Vector2.ZERO, right_of := false) -> void:
	UI.clear(tip_box)
	if card == null: tip_box.set_meta("own", ""); return
	var p: Control = card; tip_box.add_child(p)
	var pos := at + (Vector2(0, 0) if right_of else Vector2(18, -p.size.y * 0.55))
	if not right_of and at.y > 280: pos = Vector2(at.x - p.size.x / 2, 284 - p.size.y)
	if pos.x + p.size.x > 636: pos.x = at.x - p.size.x - 18
	p.position = Vector2(clampf(pos.x, 4, 636 - p.size.x), clampf(pos.y, 24, 356 - p.size.y)).round()
	p.modulate.a = 0; p.create_tween().tween_property(p, "modulate:a", 1.0, 0.08)

## 동전이 튀어올라 위쪽 골드로 날아감
func coins_fly(from: Vector2, n: int) -> void:
	for i in mini(n, 12):
		var c := Sprite2D.new(); c.texture = UI.tex("coin"); c.position = from; add_child(c)
		var mid := from + Vector2(randf_range(-26, 26), randf_range(-30, -12)); var tw := c.create_tween()
		tw.tween_property(c, "position", mid, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_interval(0.05 + i * 0.03)
		tw.tween_property(c, "position", Vector2(572, 11), 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(func(): Sfx.play("coin", 0.5, 1 + i * 0.04); c.queue_free())

## 첫 판에만 뜨는 한 줄 안내
func _hint() -> void:
	if hint: hint.queue_free(); hint = null
	if Game.meta.runs > 0 or run.week > 1 or fighting: return
	var s := ""
	if run.day == 1:
		if run.units.size() < 3 and run.gold >= 2 and not moved: s = "아래 카드를 눌러 용병 고용"
		elif not moved: s = "용병을 끌어 다른 칸으로 — 색칠된 칸의 동료가 강해짐"
		else: s = "준비되면 출전!"
	elif run.day == 2: s = "빛나는 명당 칸 — 거기 선 용병만 강해짐" if not moved else "같은 용병 셋이 모이면 별 승급"
	else: s = "이번 전투가 끝나면 수금 — 빚 %dG 준비" % run.due()
	if run.day == 2 and run.gold < 3: s = "돈이 모자라면 외상 — 갚는 건 다음 주"
	hint = UI.panel("bubble", Rect2(320 - s.length() * 4.6 - 10, 240, s.length() * 9.2 + 20, 19), 4); hud.add_child(hint); hint.add_child(UI.label(s, 9, UI.INK, Vector2(0, 4), hint.size.x, 1))
	var tw := hint.create_tween().set_loops(); tw.tween_property(hint, "position:y", 237.0, 0.5).set_trans(Tween.TRANS_SINE); tw.tween_property(hint, "position:y", 240.0, 0.5).set_trans(Tween.TRANS_SINE)

func _toast(s: String, col := Color("ffb09a")) -> void:
	var l := UI.label(s, 11, col, Vector2(220, 246), 200, 1, 4); hud.add_child(l); l.set_meta("keep", 1)
	var tw := l.create_tween(); tw.tween_property(l, "position:y", 236.0, 0.15).set_ease(Tween.EASE_OUT); tw.tween_interval(0.8); tw.tween_property(l, "modulate:a", 0.0, 0.25); tw.tween_callback(l.queue_free)

func _float(p: Vector2, s: String, col: Color, k := 9, up := 14.0) -> void:
	p = to_screen(p); var l := UI.label(s, k, col, p, 0, 0, 4, Color(0.12, 0.05, 0.12, 0.95)); txt.add_child(l)
	l.position.x -= l.get_minimum_size().x / 2; l.position = l.position.round()
	var tw := l.create_tween(); tw.tween_property(l, "position:y", p.y - up, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.2).set_delay(0.45); tw.tween_callback(l.queue_free)

# ══════════ 전투 ══════════
func start_battle() -> void:
	if fighting or run.board().is_empty() or run.phase != "prep": return
	if drag: _drop(Vector2(-99, -99))
	b = run.make_battle(); fighting = true; _hint(); _tip(null); Sfx.play("horn")
	var board := run.board()
	for i in board.size(): view_of[b.us[i]] = views[board[i].uid]
	for i in foe_views.size(): view_of[b.us[board.size() + i]] = foe_views[i]
	for u in run.bench(): views[u.uid].create_tween().tween_property(views[u.uid], "modulate:a", 0.0, 0.15)
	for u in b.us:
		var v: UnitView = view_of[u]; prev[u] = Vector2(u.x, u.y); v.ring = Color(0.3, 0.8, 1, 0.4) if u.side == 0 else Color(1, 0.3, 0.2, 0.4)
		var st := v.get_node_or_null("stars")
		if st: st.queue_free()
		_add_bar(u, v)
	for u in b.us:  # 명당에 선 용병이 먼저 빛남
		if u.side == 0 and run.on_spot(u.col, u.row):
			var m: Dictionary = DB.MAPS[run.map_key(run.contract)]; view_of[u].flash(UI.link_color(m.e) * 2); _poof(Vector2(u.x, u.y)); _float(Vector2(u.x, u.y - 30), m.s, UI.link_color(m.e), 11)
	# 인연이 켜지며 힘이 실린다
	for l in b.links:
		var v: UnitView = view_of[b.us[l[1]]]
		var tw := create_tween(); tw.tween_interval(0.05 * b.links.find(l)); tw.tween_callback(func(): v.flash(Color(2.2, 2.0, 1.4)); Sfx.play("link", 0.5, 0.9 + 0.06 * b.links.find(l)))
	var tw := create_tween().set_parallel()
	tw.tween_property(bottom, "position:y", 372.0, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.tween_property(self, "at", FIGHT_AT, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC).set_delay(0.15)
	tw.tween_property(grid, "modulate:a", 0.0, 0.4).set_delay(0.5); tw.tween_property(links, "fade", 0.0, 0.5).set_delay(0.7)
	acc = -0.75 - 0.05 * b.links.size()
	if run.contract.has("boss"): acc -= 1.2; _boss_intro()
	tug = Control.new(); hud.add_child(tug); tug.draw.connect(_draw_tug)
	clock = UI.label("", 11, UI.PAPER, Vector2(300, 36), 40, 1, 4); hud.add_child(clock)
	bonus_l = UI.label("", 9, UI.GOLD, Vector2(0, 4), 236, 1); bonus_box = ColorRect.new(); bonus_box.color = Color(0.09, 0.05, 0.1, 0.72); bonus_box.position = Vector2(202, 336); bonus_box.size = Vector2(236, 20); bonus_box.mouse_filter = Control.MOUSE_FILTER_IGNORE; bonus_box.add_child(bonus_l); hud.add_child(bonus_box); _bonus_text()
	speed_btn = UI.button("×%d" % int(speed), "plain", Rect2(594, 332, 40, 24), func(): _set_speed(1 if speed >= 3 else int(speed) + 1), 11, "ui/i_speed"); hud.add_child(speed_btn)

## 보스 등장: 위아래 띠 + 이름, 카메라가 잠깐 보스를 비춤
func _boss_intro() -> void:
	var u: Battle.U = b.us.filter(func(x): return x.boss)[0]
	var c := Control.new(); hud.add_child(c); Sfx.play("debt")
	var tw := c.create_tween()
	for y in [-40, 360]:
		var bar := ColorRect.new(); bar.color = Color("12090f"); bar.position = Vector2(0, y); bar.size = Vector2(640, 40); c.add_child(bar)
		tw.parallel().tween_property(bar, "position:y", 0.0 if y < 0 else 320.0, 0.25).set_ease(Tween.EASE_OUT)
	var l := UI.label(DB.FOES[u.id].n, 28, Color("ffb04a"), Vector2(-300, 236), 640, 1, 6, Color("3a0f14")); c.add_child(l)
	var s := UI.label(DB.FOES[u.id].d, 9, UI.PAPER, Vector2(300, 268), 640, 1, 4); c.add_child(s)
	tw.parallel().tween_property(l, "position:x", 0.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK); tw.parallel().tween_property(s, "position:x", 0.0, 0.35).set_ease(Tween.EASE_OUT)
	var z := create_tween(); z.tween_property(self, "zoom", 2.4, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); z.parallel().tween_property(self, "focus", Vector2(X0 + u.x - 20, Y0 + u.y - 6), 0.4)
	z.tween_callback(func(): view_of[u].hop(12, 0.4); shake = 5; Sfx.play("boom")); z.tween_interval(0.8)
	z.tween_property(self, "zoom", Z, 0.4).set_trans(Tween.TRANS_CUBIC); z.parallel().tween_property(self, "focus", FOCUS, 0.4)
	tw.tween_interval(1.0); tw.tween_property(c, "modulate:a", 0.0, 0.25); tw.tween_callback(c.queue_free)

func _add_bar(u: Battle.U, v: UnitView) -> void:
	var br := Bar.new(); br.name = "bar"; br.u = u; br.cam = top_root; br.w = 22.0 if not u.boss else 54.0; br.position = Vector2(0, -v.height - v.fly - 3); br.z_index = 5; v.add_child(br)

func _draw_tug() -> void:
	var h := [0.0, 0.0]; var m := [0.0, 0.0]
	for u in b.us:
		if u.alive: h[u.side] += u.hp
		if u.pt > 0 or u.side == 0: m[u.side] += u.mhp
	tug.draw_rect(Rect2(178, 26, 284, 8), Color(0.09, 0.05, 0.1, 0.8))
	var a: float = clampf(h[0] / maxf(1, m[0]), 0, 1) * 139; var z: float = clampf(h[1] / maxf(1, m[1]), 0, 1) * 139
	tug.draw_rect(Rect2(319 - a, 28, a, 4), Color("7be04a")); tug.draw_rect(Rect2(319 - a, 28, a, 1), Color("c8ff9a"))
	tug.draw_rect(Rect2(321, 28, z, 4), Color("f0563c")); tug.draw_rect(Rect2(321, 28, z, 1), Color("ffb09a"))

func _battle_process(dt: float) -> void:
	if not b.over: _battle_hover()
	if hold > 0: hold -= dt; return
	var k := minf(speed, 1.0) if hot_u and hot_u.side == 0 else speed  # 성과급 줄 용병을 고르는 동안은 천천히
	if slowmo > 0: slowmo -= dt; k = 0.25
	Engine.time_scale = k if not b.over or slowmo > 0 else 1.0
	acc += dt
	while acc >= Battle.DT and not b.over:
		acc -= Battle.DT
		for u in b.us: prev[u] = Vector2(u.x, u.y)
		b.tick()
		for e in b.ev: _event(e)
		b.ev.clear()
		if hold > 0: break
	var f := clampf(acc / Battle.DT, 0, 1)
	for u in b.us:
		var v: UnitView = view_of[u]
		if not u.alive: continue
		v.position = prev.get(u, Vector2(u.x, u.y)).lerp(Vector2(u.x, u.y), f)
		v.walking = u.moving and u.stun <= 0; v.face = u.face
		if u.stun > 0: v.body.position.x += sin(Time.get_ticks_msec() / 25.0) * 0.6
		v.body.self_modulate = Color(0.75, 0.95, 1.35) if u.slow_t > 0 else Color.WHITE
	# 카메라: 살아 있는 모두가 들어오는 만큼 당겨 찍는다
	var lo := Vector2(999, 999); var hi := -lo
	for u in b.us: if u.alive: lo = lo.min(Vector2(u.x, u.y)); hi = hi.max(Vector2(u.x, u.y))
	if hi.x > lo.x and slowmo <= 0 and acc > -0.4:
		var z := clampf(minf(640.0 / (hi.x - lo.x + 110), 290.0 / (hi.y - lo.y + 70)), Z, 2.0); var k2 := 1 - exp(-dt * 1.6 / Engine.time_scale)
		zoom = lerpf(zoom, z, k2); focus = focus.lerp(Vector2(X0 + (lo.x + hi.x) / 2, Y0 + (lo.y + hi.y) / 2 - 14), k2); at = at.lerp(Vector2(320, 210), k2)
	tug.queue_redraw()
	clock.text = "%d" % ceili(b.t) if b.t < Battle.RAGE_AT else "격노!"
	if b.t >= Battle.RAGE_AT: clock.add_theme_color_override("font_color", Color("ff7a5a"))
	elif run.contract.clause == "fast": clock.add_theme_color_override("font_color", Color("a8e0ff") if b.t <= DB.CLAUSES.fast.v else Color("a89aa4"))

func _fighter_at(p: Vector2) -> Battle.U:
	var m := to_field(p); var who: Battle.U = null
	for u in b.us:
		var q: Vector2 = m - view_of[u].position - Vector2(0, -10)
		if u.alive and absf(q.x) < 13 and absf(q.y) < 15 and (who == null or u.side == 0): who = u  # 겹치면 우리 용병 먼저
	return who

## 유니크가 이 전투에서 처음 스킬을 쓰면 얼굴과 스킬 이름이 크게 지나간다
func _cutin(u: Battle.U) -> void:
	if cut_seen.has(u.id) or is_instance_valid(cut): return
	cut_seen[u.id] = 1; var d: Dictionary = DB.UNITS[u.id]; var col: Color = DB.FAC[d.f].col
	cut = Control.new(); cut.position = Vector2(-330, 268); cut.size = Vector2(320, 56); cut.clip_contents = true; cut.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(cut)
	for q in [[320, col.lightened(0.35)], [314, Color("1c0f22")], [308, col.darkened(0.45)]]: var s := Polygon2D.new(); s.color = q[1]; s.polygon = PackedVector2Array([Vector2(0, 0), Vector2(q[0], 0), Vector2(q[0] - 26, 56), Vector2(0, 56)]); cut.add_child(s)
	for i in 7: var r := ColorRect.new(); r.color = Color(col.lightened(0.3), 0.35); r.position = Vector2(randf_range(0, 200), 4 + i * 8); r.size = Vector2(randf_range(30, 90), 1); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; cut.add_child(r); r.create_tween().tween_property(r, "position:x", r.position.x + 120, 0.8)
	var v := UnitView.new("char:" + u.id, 4.0); v.position = Vector2(52, 74); cut.add_child(v)
	cut.add_child(UI.label(d.n, 11, col.lightened(0.5), Vector2(104, 2), 0, 0, 3)); cut.add_child(UI.label(u.sk.n, 28 if UI.width(u.sk.n, 28) < 176 else 12, UI.PAPER, Vector2(104, 20), 0, 0, 5))
	var tw := cut.create_tween().set_ignore_time_scale(true); tw.tween_property(cut, "position:x", 0.0, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_interval(0.75); tw.tween_property(cut, "position:x", -330.0, 0.14).set_ease(Tween.EASE_IN); tw.tween_callback(cut.queue_free)
	hold = maxf(hold, 0.28); Sfx.play("levelup", 0.6, 0.8)

## 성과급: 동전이 용병에게 날아가고, 닿는 순간 스킬
func _pay_bonus(u: Battle.U) -> void:
	var v: UnitView = view_of[u]; var n := run.bonus_cost(); var why := run.pay_bonus(u)
	if why != "": _float(v.position + Vector2(0, -36), why, Color("ffb09a"), 9); Sfx.play("deny"); return
	var c := Sprite2D.new(); c.texture = UI.tex("coin"); c.position = Vector2(572, 11); add_child(c); var to := to_screen(v.position + Vector2(0, -12))
	c.create_tween().tween_property(c, "position", to, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).finished.connect(c.queue_free)
	Fx.play(fxs, "collect", v.position + Vector2(0, -10), 0.5, false, 1.4); v.flash(Color(2.6, 2.2, 1.0)); v.hop(8, 0.25); _float(v.position + Vector2(0, -44), "성과급 -%dG" % n, UI.GOLD, 11, 18.0)
	Sfx.play("coin"); Sfx.play("levelup", 0.6, 1.2); _refresh_top(); _bonus_text()

func _bonus_text() -> void:
	var n := run.bonus_cost(); bonus_l.text = "용병 클릭 — 성과급 %dG · 스킬 즉시 발동" % n; bonus_l.modulate = Color.WHITE if run.gold >= n else Color(0.7, 0.62, 0.68)

## 전투 중 올려 보면 정보 (싸움을 안 가리게 왼쪽 아래에)
func _battle_hover() -> void:
	var who := _fighter_at(get_global_mouse_position())
	if who == hot_u: return
	if hot_u and hot_u.alive: view_of[hot_u].ring = Color(0.3, 0.8, 1, 0.4) if hot_u.side == 0 else Color(1, 0.3, 0.2, 0.4)
	hot_u = who
	if who and who.side == 0: view_of[who].ring = Color(1, 0.85, 0.25, 0.95)
	if who == null: _tip(null); return
	_tip(Cards.unit_tip(who.id, who.star, run) if who.side == 0 else Cards.foe_tip(who.id, {hp = who.mhp / (DB.CLS[who.cls].hp * DB.FOES[who.id].m.get("hp", 1.0)), atk = who.atk / (DB.CLS[who.cls].atk * DB.FOES[who.id].m.get("atk", 1.0))}), Vector2(-20, 400), true)

const SND := {spikes = "ice", nova = "ice", freeze = "ice", snowburst = "ice", lance = "ice", meteor = "boom", boom = "boom", pillar = "fire", firering = "fire", fireball = "fire", slam = "hitbig", hammer = "hitbig", cleave = "hitbig", zap = "zap", claw = "slash", slash = "slash", slash2 = "slash", slash_red = "slash", slash_gold = "slash", spin = "slash", thrust = "slash", bless = "heal", heal = "heal", bloom = "heal", resurrect = "revive", block = "shield", hpillar = "shield", darkboom = "boom", sigil = "magic", root = "place", tendril = "magic", starfall = "magic", mcircle = "magic", crit = "gun", blunt = "hit", portal = "cast", collect = "levelup"}

func _event(e: Array) -> void:
	match e[0]:
		"atk":
			var u: Battle.U = e[1]; var v: UnitView = view_of[u]
			if u.tgt: v.face = u.face; v.attack(clampf(e[2] * 0.42, 0.1, 0.6), e[2], Vector2(u.tgt.x - u.x, u.tgt.y - u.y), u.rng < 60)
		"cast":
			var v: UnitView = view_of[e[1]]; v.cast_pose(0.35); Sfx.play("cast", 0.5)
			if e[1].side == 0 and DB.UNITS[e[1].id].t == 4: _cutin(e[1])
			if not e[1].sk.is_empty(): _float(v.position + Vector2(0, -v.height - 14), e[1].sk.n, Color("e6d2ff") if e[1].side == 0 else Color("ffb8a8"), 9, 10)
			Fx.play(fxs, "mburst", v.position + Vector2(0, -10), 0.28, false, 2.2)
		"skill": _skill_fx(e[1], e[2], e[3], e[4], e[5])
		"proj":
			var u: Battle.U = e[1]; var s := Shot.new(); s.to = e[2]; s.tv = view_of[e[2]]; s.dur = e[3]
			s.from = view_of[u].position + Vector2(u.face * 8, -11 - view_of[u].fly); s.arrow = u.cls == "r" and view_of[u].human
			s.col = DB.FAC[u.fac].col.lightened(0.25) if u.fac else Color("ff9a8a"); fxs.add_child(s)
			Sfx.play("shoot" if s.arrow else "magic", 0.45)
		"hurt": _hurt_fx(e[1], e[2], e[3], e[4], e[5])
		"heal":
			var v: UnitView = view_of[e[1]]
			if e[2] >= e[1].mhp * 0.04: _float(v.position + Vector2(randf_range(-6, 6), -v.height - 2), "+%d" % e[2], Color("9cf58a"), 9)
		"shield": Fx.play(fxs, "bubble", view_of[e[1]].position + Vector2(0, -11), 0.5).life = 0.5; Sfx.play("shield", 0.6, 1, 0.15)
		"shieldbreak": Fx.play(fxs, "spark", view_of[e[1]].position + Vector2(0, -12), 0.6).modulate = Color("8ad0ff"); Sfx.play("shield", 0.4, 1.5, 0.15)
		"stun": Sfx.play("stun", 0.5, 1, 0.2); _float(view_of[e[1]].position + Vector2(0, -view_of[e[1]].height - 6), "기절", Color("ffe07a"), 9)
		"miss": _float(view_of[e[1]].position + Vector2(0, -view_of[e[1]].height), "빗나감", Color("c8c0d8"), 9)
		"leap":
			var u: Battle.U = e[1]; var v: UnitView = view_of[u]; prev[u] = Vector2(u.x, u.y)
			Fx.play(fxs, "smoke", e[2] + Vector2(0, -6), 0.3, false, 2.2); Fx.play(fxs, "poof", Vector2(u.x, u.y - 8), 0.4, false, 2.0); v.land(); Sfx.play("leap")
		"assist":
			var a: Vector2 = view_of[e[1]].position + Vector2(0, -12); var z: Vector2 = view_of[e[2]].position + Vector2(0, -12); _streak(a, z, Color("ffc06a")); view_of[e[1]].bump(e[1].face)
		"echo": _streak(view_of[e[1]].position + Vector2(0, -12), view_of[e[2]].position + Vector2(0, -12), Color("c89aff"))
		"double": _float(view_of[e[1]].position + Vector2(0, -34), "한 번 더!", Color("e6b8ff"), 12); Sfx.play("levelup", 0.5, 1.3)
		"thorns": Fx.play(fxs, "spark", view_of[e[2]].position + Vector2(0, -10), 0.4)
		"cleave": Fx.play(fxs, "slash", view_of[e[1]].position + Vector2(0, -8), 0.45, false, 1.5)
		"chain":
			var p: Vector2 = view_of[e[1]].position + Vector2(e[1].face * 8, -12)
			for v in e[2]: var q: Vector2 = view_of[v].position + Vector2(0, -12); _bolt(p, q); p = q
		"buff": Fx.play(fxs, "collect", view_of[e[1]].position + Vector2(0, -10), 0.35, false, 1.6)
		"fx": Fx.play(fxs, e[1], Vector2(e[2], e[3]), e[4]); Sfx.play("boom", 0.7); shake = 3
		"gold": _float(view_of[e[1]].position + Vector2(0, -30), "+%dG" % e[2], UI.GOLD, 12); coins_fly(to_screen(view_of[e[1]].position + Vector2(0, -8)), e[2] + 2); Sfx.play("coin")
		"spawn":
			var u: Battle.U = e[1]; var d: Dictionary = DB.FOES[u.id]; var v := UnitView.new(d.spr, d.get("sc", 1.0)); v.face = u.face; v.position = Vector2(u.x, u.y); v.fly = 9.0 if d.has("fly") else 0.0
			v.ring = Color(1, 0.3, 0.2, 0.4); units.add_child(v); view_of[u] = v; prev[u] = v.position; _add_bar(u, v); v.hop(14, 0.35); Sfx.play("pop", 0.7)
		"revive":
			var v: UnitView = view_of[e[1]]; v.rise(); Fx.play(fxs, "resurrect", v.position, 0.6, false, 1.3); Sfx.play("revive"); _float(v.position + Vector2(0, -34), "부활!", Color("fff0a0"), 12)
		"die": _die_fx(e[1], e[2])
		"end": _finish()

func _hurt_fx(v: Battle.U, dmg: float, crit: bool, kind: String, src: Battle.U) -> void:
	var w: UnitView = view_of[v]; var dir := signf(v.x - src.x) if src else 1.0
	w.flash(); w.bump(dir)
	var p := w.position + Vector2(randf_range(-5, 5), -w.height * 0.5 - w.fly)
	if kind == "hit":
		if src and src.rng < 60:
			Fx.play(fxs, "slash" if src.cls != "w" else "blunt", p - Vector2(dir * 6, 0), 0.36 if src.cls != "w" else 0.3, dir < 0, 1.6); Sfx.play("slash" if src.cls == "a" else "hit", 0.6)
		else: Fx.play(fxs, "spark", p, 0.42, dir < 0, 1.5); Sfx.play("hit", 0.35)
	if crit and kind != "exec":
		Fx.play(fxs, "crit", p, 0.42, dir < 0, 1.4); Sfx.play("crit", 0.7); shake = maxf(shake, 1.6)
	if dmg >= 1:
		var big := crit or dmg > v.mhp * 0.25
		# 숫자가 겹치지 않게 맞을 때마다 자리를 돌린다
		var n: int = w.get_meta("n", 0); w.set_meta("n", n + 1)
		_float(p + Vector2([-7, 8, 0, 13, -13][n % 5], -7 - (n % 3) * 4), str(roundi(dmg)), Color("ffe04a") if crit else (Color.WHITE if v.side == 1 else Color("ff9a8a")), 12 if big else (9 if dmg >= 6 else 7), 18 if big else 12)
	if kind == "exec": _float(p + Vector2(0, -18), "처형", Color("ff5a4a"), 12); Fx.play(fxs, "slash_red", p, 0.6)

func _die_fx(v: Battle.U, _src) -> void:
	var w: UnitView = view_of[v]; var dir := -1.0 if v.side == 0 else 1.0
	w.fall(v.side == 0, dir)
	if v.side == 0: Sfx.play("down"); shake = maxf(shake, 2.5); _float(w.position + Vector2(0, -26), "쓰러짐", Color("ff9a8a"), 11)
	else:
		Sfx.play("pop"); Fx.play(fxs, "poof", w.position + Vector2(dir * 14, -14 - w.fly), 0.62 * w.sc, false, 1.5)
		if v.boss: shake = 8; hold = 0.12; Fx.play(fxs, "firework", w.position + Vector2(0, -30), 0.8); Sfx.play("boom")

func _skill_fx(u: Battle.U, c: Vector2, hit: Array, allies: Array, r: float) -> void:
	var f: Array = u.sk.fx; var tint := Color(u.sk.get("tint", "ffffff"))
	Sfx.play(SND.get(f[0], "magic"), 0.75, 1, 0.06)
	for i in range(0, f.size(), 2): _layer(f[i], f[i + 1], u, c, hit, allies, r, tint)
	if r > 44 and not hit.is_empty(): shake = maxf(shake, 2.6)
	if hit.size() >= 3 and speed < 2: hold = 0.045

const GROUND := ["spikes", "espike", "root", "freeze", "darkboom", "slam", "pillar", "hpillar", "firering", "nova", "bloom", "beam", "meteor", "smite", "strike", "mcircle", "rune", "leafstorm", "resurrect", "bless", "heal", "portal"]

## 이펙트 한 겹. where: t 맞은 적 · c 중심 · s 자신 · e 아군마다 · l 한 줄
func _layer(n: String, where: String, u: Battle.U, c: Vector2, hit: Array, allies: Array, r: float, tint: Color) -> void:
	var flip := u.face < 0; var base: float = maxf(DB.pfx[n].w, 60); var y := 0 if n in GROUND else -10
	var sc := clampf(r * 2.5 / base, 0.35, 1.25) if u.sk.has("r") and where in ["c", "s"] else clampf(56.0 / base, 0.35, 1.0)
	if n in ["meteor", "pillar", "hpillar", "starfall"]: sc = maxf(sc, 0.62)
	if n in ["bless", "heal", "bloom", "resurrect", "beam"]: sc = 0.6
	match where:
		"t": for v in hit.slice(0, 8): Fx.play(fxs, n, view_of[v].position + Vector2(0, y), sc, flip, 1.2).modulate = tint
		"c": Fx.play(fxs, n, c + Vector2(0, y), sc, false, 1.15).modulate = tint
		"s": Fx.play(fxs, n, view_of[u].position + Vector2(0, y), sc, flip, 1.15).modulate = tint
		"e": for v in allies: Fx.play(fxs, n, view_of[v].position + Vector2(0, y), sc, false, 1.2).modulate = tint
		"l":
			var g := Fx.play(fxs, n, Vector2(u.x + u.face * 14, c.y - 12), 0.8, flip, 1.0, true); g.life = 0.55
			g.create_tween().tween_property(g, "position:x", g.position.x + u.face * 420, 0.55)
			for i in 6: var tw := create_tween(); tw.tween_interval(0.07 * i); tw.tween_callback(func(): Fx.play(fxs, "boom" if n == "fireball" else "snowburst", Vector2(u.x + u.face * (50 + i * 62), c.y - 6), 0.4, false, 1.8))

func _streak(a: Vector2, z: Vector2, col: Color) -> void:
	var l := Line2D.new(); l.width = 2.2; l.default_color = col; l.points = [a, a.lerp(z, 0.5) + Vector2(0, -6), z]; l.material = CanvasItemMaterial.new(); (l.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fxs.add_child(l); var tw := l.create_tween(); tw.tween_property(l, "modulate:a", 0.0, 0.22); tw.tween_callback(l.queue_free)

func _bolt(a: Vector2, z: Vector2) -> void:
	for w in [[4.0, Color("5a8aff", 0.5)], [1.6, Color("e8f4ff")]]:
		var l := Line2D.new(); l.width = w[0]; l.default_color = w[1]; var n := maxi(3, int(a.distance_to(z) / 9)); var side := (z - a).normalized().orthogonal()
		for i in n + 1: l.add_point(a.lerp(z, float(i) / n) + (side * randf_range(-5, 5) if i > 0 and i < n else Vector2.ZERO))
		fxs.add_child(l); var tw := l.create_tween(); tw.tween_interval(0.06); tw.tween_property(l, "modulate:a", 0.0, 0.2); tw.tween_callback(l.queue_free)

func _set_speed(n: int) -> void:
	speed = n; Game.meta.speed = n; speed_btn.text = "×%d" % n

func _finish() -> void:
	_tip(null)
	slowmo = 0.55; shake = 4
	var tz := create_tween().set_ignore_time_scale(true); tz.tween_property(self, "zoom", minf(2.2, zoom * 1.15), 0.12).set_ease(Tween.EASE_OUT); tz.tween_interval(0.4); tz.tween_property(self, "zoom", Z, 0.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	var tw := create_tween(); tw.set_ignore_time_scale(true); tw.tween_interval(0.75); tw.tween_callback(_after)

func _after() -> void:
	Engine.time_scale = 1.0
	var res := run.settle(b); Game.save()
	Sfx.music(""); Sfx.play("win" if b.win else "lose")
	for u in b.us:
		if u.alive: view_of[u].walking = false
		if u.alive and (u.side == 0) == b.win:
			var tw := create_tween().set_loops(5); tw.tween_interval(randf_range(0.02, 0.2)); tw.tween_callback(func(): if is_instance_valid(view_of[u]): view_of[u].hop(9, 0.32)); tw.tween_interval(0.36)
	if b.win: Fx.play(fxs, "confetti", Vector2(110, 40), 1.0); Fx.play(fxs, "confetti", Vector2(260, 30), 1.0)
	clock.hide(); speed_btn.hide(); tug.hide(); bonus_box.hide()
	for u in b.us: view_of[u].get_node("bar").queue_free()
	left.hide(); right.hide()
	var s := Settle.new(run, b, res); s.closed.connect(func(): run.after_settle(); Game.save(); done.emit()); s.again.connect(func(): run.encore(); Game.save(); done.emit())
	var t2 := create_tween(); t2.tween_interval(0.5); t2.tween_callback(func(): add_child(s))

func _exit_tree() -> void: Engine.time_scale = 1.0
