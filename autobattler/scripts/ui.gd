class_name UI
extends Object
## 화면 공통 부품: 글자·판·버튼·아이콘. 글꼴 크기는 갈무리의 제 크기만 쓴다 (안 그러면 도트가 뭉갬)

const INK := Color("2a1820")
const PAPER := Color("fff3d6")
const SUB := Color("8a6a52")
const GOLD := Color("ffd24a")
const RED := Color("d9503f")
const GREEN := Color("6fbf3f")
const FONTS := {7: ["Galmuri7", 8], 9: ["Galmuri9", 10], 11: ["Galmuri11", 12], 12: ["Galmuri11-Bold", 12], 28: ["Galmuri11-Bold", 24]}

static func tex(n: String) -> Texture2D: return load("res://assets/ui/%s.png" % n)
static func font(k: int) -> Font: return load("res://assets/fonts/%s.ttf" % FONTS[k][0])

static func style_font(c: Control, k: int, col: Color, outline := 0, ocol := INK) -> void:
	c.add_theme_font_override("font", font(k)); c.add_theme_font_size_override("font_size", FONTS[k][1])
	c.add_theme_color_override("font_color", col)
	if outline: c.add_theme_constant_override("outline_size", outline); c.add_theme_color_override("font_outline_color", ocol)

## 글자. w 를 주면 그 폭에서 줄바꿈
static func label(s: String, k := 11, col := INK, pos := Vector2.ZERO, w := 0.0, align := 0, outline := 0, ocol := INK) -> Label:
	var l := Label.new(); l.position = pos; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style_font(l, k, col, outline, ocol)
	l.add_theme_constant_override("line_spacing", 2 if k != 7 else 1)
	if w > 0: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; l.size.x = w; l.horizontal_alignment = align as HorizontalAlignment
	l.text = fold(s, k, w) if w > 0 else s  # 줄바꿈을 켠 뒤에 넣어야 폭이 안 늘어남
	return l

## 한글은 엔진이 글자 사이 아무 데서나 줄을 바꾸므로, 띄어쓰기에서만 바뀌게 미리 나눔
static func fold(s: String, k: int, w: float) -> String:
	var out := []
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" "):
			var next := word if line == "" else line + " " + word
			if line != "" and width(next, k) > w: out.append(line); line = word
			else: line = next
		out.append(line)
	return "\n".join(out)

static func width(s: String, k: int) -> float: return font(k).get_string_size(s, 0, -1, FONTS[k][1]).x
static func lines(s: String, k: int, w: float) -> int: return fold(s, k, w).count("\n") + 1

static func box(n: String, m := 5, content := 0.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new(); s.texture = tex(n); s.set_texture_margin_all(m); s.set_content_margin_all(content)
	return s

static func panel(n: String, r: Rect2, m := 5) -> Panel:
	var p := Panel.new(); p.position = r.position; p.size = r.size; p.add_theme_stylebox_override("panel", box(n, m)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func icon(n: String, col := Color.WHITE, pos := Vector2.ZERO, path := "ui/i_") -> TextureRect:
	var t := TextureRect.new(); t.texture = load("res://assets/%s%s.png" % [path, n]); t.modulate = col; t.position = pos; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func button(s: String, kind: String, r: Rect2, cb: Callable, k := 11, ic := "") -> Button:
	var b := Button.new(); b.text = s; b.position = r.position; b.focus_mode = Control.FOCUS_NONE
	for st in [["normal", "btn_" + kind], ["hover", "btn_%s_h" % kind], ["pressed", "btn_%s_p" % kind], ["disabled", "btn_off"]]:
		var bx := box(st[1], 5); bx.content_margin_top = 3.0 if st[0] == "pressed" else 1.0; bx.content_margin_bottom = 2.0 if st[0] == "pressed" else 4.0
		bx.content_margin_left = 4; bx.content_margin_right = 4; b.add_theme_stylebox_override(st[0], bx)
	var light := kind in ["red", "blue"]
	style_font(b, k, PAPER if light else INK)
	for c in ["font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, PAPER if light else INK)
	b.add_theme_color_override("font_disabled_color", Color("c0b0b0"))
	if ic != "":
		b.icon = load("res://assets/%s.png" % ic); b.add_theme_constant_override("h_separation", 3)
		var ink := "coin" not in ic
		for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]: b.add_theme_color_override(c, (PAPER if light else INK) if ink else Color.WHITE)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if s == "" else HORIZONTAL_ALIGNMENT_LEFT
	b.pivot_offset = r.size / 2
	b.size = r.size; b.minimum_size_changed.connect(func(): b.size = r.size)  # 트리에 들어가기 전에는 기본 글꼴 높이로 늘어나 있음
	b.mouse_entered.connect(func(): if not b.disabled: Sfx.play("hover"); b.create_tween().tween_property(b, "scale", Vector2.ONE * 1.04, 0.08))
	b.mouse_exited.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	b.pressed.connect(func(): Sfx.play("click"); if cb.is_valid(): cb.call())
	return b

static func coins(n: int, k := 11, col := INK, pos := Vector2.ZERO, outline := 0) -> HBoxContainer:
	var h := HBoxContainer.new(); h.position = pos; h.add_theme_constant_override("separation", 2); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := TextureRect.new(); t.texture = tex("coin"); t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(t); h.add_child(label(str(n), k, col, Vector2.ZERO, 0, 0, outline))
	return h

## 통 하고 나타나기
static func pop(c: CanvasItem, from := 0.7, t := 0.28, delay := 0.0) -> void:
	c.scale = Vector2.ONE * from; c.modulate.a = 0
	if c is Control: c.pivot_offset = c.size / 2
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2.ONE, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	tw.tween_property(c, "modulate:a", 1.0, t * 0.4).set_delay(delay)

static func link_color(e: String) -> Color:
	if e in ["hp", "shield", "arm", "guard", "thorns"]: return Color("6cc0ff")
	if e in ["regen", "ls", "revive"]: return Color("8bf07a")
	if e in ["mana", "mgain", "skill", "echo", "double", "frost"]: return Color("d09aff")
	if e == "bounty": return Color("ffe45c")
	return Color("ff9a4a")

## 화면 제목: 나무 간판
static func sign_(s: String, y: float, sub := "") -> Control:
	var w := maxf(150, s.length() * 13 + 60); var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in [320 - w / 2 + 16, 320 + w / 2 - 18]: var r := ColorRect.new(); r.color = Color("2a1820"); r.position = Vector2(x, 20); r.size = Vector2(2, y - 18); c.add_child(r)
	c.add_child(panel("wood", Rect2(320 - w / 2, y, w, 24), 6)); c.add_child(label(s, 12, GOLD, Vector2(320 - w / 2, y + 4), w, 1, 4))
	if sub: c.add_child(label(sub, 9, PAPER, Vector2(120, y + 26), 400, 1, 4))
	return c

static func clear(n: Node) -> void:
	for c in n.get_children(): c.queue_free()
