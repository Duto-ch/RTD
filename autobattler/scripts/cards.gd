class_name Cards
extends Object
## 용병 카드·말풍선·유물 카드처럼 여러 화면이 같이 쓰는 조각

const FAC_ICON := {north = "trait_north", knight = "trait_knight", tower = "trait_tower", grove = "trait_grove", lake = "trait_lake", guild = "trait_guild"}
const CLS_ICON := {w = "trait_warrior", a = "trait_assassin", r = "trait_ranger", g = "trait_gunner", h = "trait_hexer", s = "trait_support"}

## 인연 칸 그림: 가운데 = 나, 색칠 = 효과를 받는 칸. 오른쪽이 앞
class Dia extends Control:
	var cells: Array; var col: Color; var u := 4
	func _init(id: String, unit := 4) -> void:
		cells = DB.UNITS[id].l[0]; col = UI.link_color(DB.UNITS[id].l[1]); u = unit
		custom_minimum_size = Vector2(5 * u - 1, 5 * u - 1); size = custom_minimum_size; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for c in range(-2, 3): for r in range(-2, 3):
			var p := Rect2((c + 2) * u, (r + 2) * u, u - 1, u - 1)
			if c == 0 and r == 0: draw_rect(p, UI.INK)
			elif cells.any(func(x): return x[0] == c and x[1] == r): draw_rect(p, col.darkened(0.12))
			else: draw_rect(p, Color(0.35, 0.22, 0.2, 0.2))

## 캐릭터 얼굴 (정지 프레임을 잘라 보여 줌)
class Face extends Control:
	var v: UnitView
	func _init(id: String, box: Vector2, sc := 1.0, face := 1) -> void:
		size = box; custom_minimum_size = box; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE
		var spr: String = "char:" + id if DB.UNITS.has(id) else DB.FOES[id].spr
		v = UnitView.new(spr, sc); v.face = face; v.position = Vector2(box.x / 2, box.y - 5)
		if spr.begins_with("pfx"): v.position.y = box.y - 6
		add_child(v)

static func badge(ic: String, col: Color, pos: Vector2) -> Panel:
	var p := Panel.new(); p.position = pos; p.size = Vector2(11, 11); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new(); s.bg_color = col.darkened(0.25); s.set_corner_radius_all(3); s.border_color = UI.INK; s.set_border_width_all(1); s.anti_aliasing = false
	p.add_theme_stylebox_override("panel", s); p.add_child(UI.icon(ic, Color.WHITE, Vector2(2, 2)))
	return p

static func badges(id: String, pos: Vector2) -> Control:
	var h := Control.new(); h.position = pos; h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(badge(CLS_ICON[DB.UNITS[id].c], Color("7a6a78"), Vector2.ZERO)); h.add_child(badge(FAC_ICON[DB.UNITS[id].f], DB.FAC[DB.UNITS[id].f].col, Vector2(13, 0)))
	return h

## 상점 카드 86x66
static func shop(id: String, owned: int) -> Panel:
	var d: Dictionary = DB.UNITS[id]; var g: Color = DB.GRADE_COL[d.t]
	var p := UI.panel("card%d" % d.t, Rect2(0, 0, 86, 66), 6)
	p.add_child(_fill(Rect2(3, 3, 80, 13), g.lightened(0.25))); p.add_child(_fill(Rect2(3, 15, 80, 1), g.darkened(0.35)))
	p.add_child(UI.label(d.n, 9 if d.n.length() > 4 else 11, UI.INK, Vector2(5, 2)))
	p.add_child(_fill(Rect2(60, 3, 23, 11), Color(UI.INK, 0.85))); p.add_child(UI.coins(DB.COST[d.t], 9, UI.GOLD, Vector2(62, 2)))
	p.add_child(_fill(Rect2(4, 16, 41, 33), g.lerp(Color("fff3d6"), 0.45))); p.add_child(_fill(Rect2(4, 41, 41, 8), g.lerp(Color("fff3d6"), 0.15)))
	var f := Face.new(id, Vector2(41, 33), 1.334); f.position = Vector2(4, 16); p.add_child(f)
	var dia := Dia.new(id, 5); dia.position = Vector2(47, 18); p.add_child(dia)
	p.add_child(badge(CLS_ICON[d.c], Color("7a6a78"), Vector2(72, 18))); p.add_child(badge(FAC_ICON[d.f], DB.FAC[d.f].col, Vector2(72, 31)))
	p.add_child(UI.label(DB.link_text(id, 1), 9, UI.link_color(d.l[1]).darkened(0.55), Vector2(5, 50)))
	for i in mini(owned, 2): p.add_child(UI.icon("star_on", Color.WHITE, Vector2(5 + i * 8, 17), "ui/"))
	return p

static func _fill(r: Rect2, col: Color) -> ColorRect:
	var c := ColorRect.new(); c.color = col; c.position = r.position; c.size = r.size; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## 용병 자세히 (말풍선)
static func unit_tip(id: String, star: int, run: Run = null) -> Panel:
	var d: Dictionary = DB.UNITS[id]; var c: Dictionary = DB.CLS[d.c]
	var mul: float = DB.TIER_MUL[d.t] * DB.STAR_MUL[star]
	var p := UI.panel("paper", Rect2(0, 0, 188, 10), 6)
	p.add_child(UI.label(d.n, 12, UI.INK, Vector2(8, 5)))
	for i in star: p.add_child(UI.icon("star_on", Color.WHITE, Vector2(12 + d.n.length() * 12 + i * 8, 8), "ui/"))
	p.add_child(UI.label(DB.GRADE[d.t], 9, DB.GRADE_COL[d.t].darkened(0.45), Vector2(110, 6), 70, 2))
	p.add_child(badges(id, Vector2(8, 21))); p.add_child(UI.label("%s · %s" % [c.n, DB.FAC[d.f].n], 9, UI.SUB, Vector2(35, 20)))
	p.add_child(UI.label("체력 %d  공격력 %d  공속 %.2f" % [c.hp * mul, c.atk * mul, c.asp], 9, UI.INK, Vector2(8, 34)))
	var y := 48.0
	var ln := ColorRect.new(); ln.color = Color("d8bf90"); ln.position = Vector2(8, y); ln.size = Vector2(172, 1); p.add_child(ln)
	var dia := Dia.new(id, 5); dia.position = Vector2(9, y + 5); p.add_child(dia)
	p.add_child(UI.label("인연 — 색칠된 칸의 동료에게", 9, UI.SUB, Vector2(38, y + 3)))
	p.add_child(UI.label(DB.link_text(id, star, 1.3 if run and run.has("blue_orb") else 1.0), 12, UI.link_color(d.l[1]).darkened(0.5), Vector2(38, y + 15)))
	y += 33
	if DB.LINK_HELP.has(d.l[1]): p.add_child(UI.label(DB.LINK_HELP[d.l[1]], 9, UI.SUB, Vector2(38, y - 3))); y += 11
	var l2 := ln.duplicate(); l2.position.y = y; p.add_child(l2)
	p.add_child(UI.label("스킬 「%s」" % d.sk.n, 11, Color("6a3fa8"), Vector2(8, y + 4)))
	var t := UI.label(DB.skill_text(d.sk, c.atk * mul), 9, UI.INK, Vector2(8, y + 18), 172); p.add_child(t)
	var lines := ceili(t.text.length() * 8.2 / 172.0)
	y += 20 + lines * 12
	if star < 3: p.add_child(UI.label("★%d: 체력·공격력 ×%.2f, 인연 ×%.1f" % [star + 1, DB.STAR_MUL[star + 1] / DB.STAR_MUL[star], DB.LINK_MUL[star + 1] / DB.LINK_MUL[star]], 9, UI.SUB, Vector2(8, y + 1))); y += 13
	p.size.y = y + 7
	return p

static func foe_tip(k: String, f: Dictionary) -> Panel:
	var d: Dictionary = DB.FOES[k]; var c: Dictionary = DB.CLS[d.c]
	var p := UI.panel("paper", Rect2(0, 0, 150, 10), 6)
	p.add_child(UI.label(d.n, 12, Color("a02c2c"), Vector2(8, 5)))
	p.add_child(UI.label("체력 %d · 공격력 %d" % [c.hp * d.m.get("hp", 1.0) * f.hp, c.atk * d.m.get("atk", 1.0) * f.atk], 9, UI.INK, Vector2(8, 20)))
	var y := 33.0
	if d.has("d"): p.add_child(UI.label(d.d, 9, Color("8a3a2a"), Vector2(8, y), 134)); y += 12 * ceili(d.d.length() * 8.2 / 134.0) + 1
	if d.has("sk"):
		var t := UI.label("「%s」 %s" % [d.sk.n, DB.skill_text(d.sk, c.atk * d.m.get("atk", 1.0) * f.atk)], 9, UI.SUB, Vector2(8, y), 134); p.add_child(t); y += 12 * ceili(t.text.length() * 8.2 / 134.0) + 1
	p.size.y = y + 6
	return p

static func fac_tip(f: String, n: int) -> Panel:
	var p := UI.panel("paper", Rect2(0, 0, 196, 62), 6)
	p.add_child(UI.label("%s  %d명" % [DB.FAC[f].n, n], 12, DB.FAC[f].col.darkened(0.45), Vector2(8, 5)))
	for i in 3:
		var on := Battle.fac_tier(n) == i
		p.add_child(UI.label("%d명  %s" % [DB.FAC_AT[i], DB.faction_text(f, i)], 9, UI.INK if on else Color("b09a7a"), Vector2(8, 21 + i * 12)))
	return p

static func text_tip(head: String, body: String, w := 150) -> Panel:
	var p := UI.panel("paper", Rect2(0, 0, w, 10), 6)
	p.add_child(UI.label(head, 12, UI.INK, Vector2(8, 5))); p.add_child(UI.label(body, 9, UI.SUB, Vector2(8, 20), w - 16))
	p.size.y = 26 + 12 * ceili(body.length() * 8.2 / (w - 16.0))
	return p

static func relic_icon(id: String, pos := Vector2.ZERO, sc := 1) -> TextureRect:
	var t := UI.icon(id, Color.WHITE, pos, "relics/"); t.scale = Vector2.ONE * sc
	return t
