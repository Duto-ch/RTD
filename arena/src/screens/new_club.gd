class_name NewClub
extends Control
## 이름·단복 색·첫 대장을 고른다
const FIRST := ["새벽", "달빛", "들꽃", "무지개", "돌멩이", "여우불", "파도", "솜사탕", "망치", "해돋이"]
const LAST := ["용병단", "기사단", "유랑단", "친구들", "원정대", "주먹단"]
var main: Node
var club := "teal"; var cls := "sword"; var name_e: LineEdit
var left := Control.new(); var right := Control.new()

func open() -> void:
	UI.image(self, Art.tex("arenas/camp"), Vector2.ZERO, 2.0); var d := ColorRect.new(); d.color = Color(0.2, 0.1, 0.25, 0.35); d.size = size; add_child(d)
	for c in [left, right]: add_child(c); c.mouse_filter = MOUSE_FILTER_IGNORE
	var p := UI.panel(left, Rect2(14, 14, 400, 332)); UI.label(p, "새 용병단", Rect2(14, 8, 200, 20), "h")
	UI.label(p, "이름", Rect2(14, 34, 40, 22), "b", UI.SUB)
	name_e = LineEdit.new(); name_e.text = FIRST.pick_random() + " " + LAST.pick_random(); name_e.max_length = 12; name_e.position = Vector2(66, 48); name_e.size = Vector2(210, 24)
	name_e.add_theme_font_override("font", UI.font("b")); name_e.add_theme_font_size_override("font_size", 12); name_e.add_theme_color_override("font_color", UI.INK); name_e.add_theme_color_override("caret_color", UI.ORANGE)
	for st in ["normal", "focus"]: name_e.add_theme_stylebox_override(st, UI.box("panel_in"))
	left.add_child(name_e)
	UI.button(left, "다른 이름", Rect2(284, 47, 80, 26), func(): name_e.text = FIRST.pick_random() + " " + LAST.pick_random(), "white", "", "s")
	UI.button(left, "돌아가기", Rect2(24, 312, 84, 28), func(): main.title(), "white"); UI.button(left, "이 용병단으로 시작", Rect2(230, 308, 174, 34), _start, "orange")
	_draw_grid()

var grid := Control.new()
func _draw_grid() -> void:
	if grid.get_parent() == null: left.add_child(grid)
	UI.clear(grid); UI.clear(right); var g := grid
	UI.label(g, "단복", Rect2(28, 78, 40, 22), "b", UI.SUB); var i := 0
	for k in Clubs.COLORS:
		var b := UI.button(g, "", Rect2(66 + i * 36, 77, 33, 24), func(): club = k; _draw_grid(), "white"); b.tooltip_text = Clubs.COLORS[k]
		var r := ColorRect.new(); r.color = Art.club_color(k); r.position = Vector2(6, 5); r.size = Vector2(21, 11); r.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(r)
		if k == club: UI.panel(g, Rect2(64 + i * 36, 75, 37, 28), "slot_on"); g.move_child(b, -1)
		i += 1
	UI.label(g, "첫 대장", Rect2(28, 104, 80, 16), "b", UI.SUB); i = 0
	for c in Classes.HIRE:
		@warning_ignore("integer_division") var p := Vector2(24 + (i % 6) * 64, 121 + (i / 6) * 61); var b := Button.new(); b.flat = true; b.position = p; b.size = Vector2(60, 58); b.focus_mode = FOCUS_NONE
		UI.panel(g, Rect2(p, b.size), "slot_on" if c == cls else "slot"); g.add_child(Actor.make({"cls": c}, club, p + Vector2(28, 45), 2.0)); UI.label(g, Classes.LIST[c].name, Rect2(p + Vector2(0, 46), Vector2(60, 10)), "xs", UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		b.pressed.connect(func(): cls = c; Sfx.play("pick"); _draw_grid()); g.add_child(b); i += 1
	Card.detail(right, {"cls": cls, "name": "", "level": 1, "xp": 0, "perks": [], "talent": 1.0, "cond": 100}, club, Rect2(424, 14, 202, 332), [])

func _start() -> void:
	var n := name_e.text.strip_edges(); Game.c = Career.new().start(n if n != "" else "이름 없는 용병단", club, cls, randi()); Game.save(); Sfx.play("horn"); main.hub()
