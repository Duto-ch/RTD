class_name UI
## 화면 부품 공장. 좌표는 640x360, 글꼴은 도트가 1:1 로 맞는 크기로만 쓴다
const INK := Color("2b1c12")
const SUB := Color("7c6343")
const ORANGE := Color("a2331f")
const CREAM := Color("f7ebcb")
const GOOD := Color("3f7a3a")
const BAD := Color("a3262b")
const FONTS := {"xs": ["Galmuri7", 8], "s": ["Galmuri9", 10], "t": ["Galmuri11", 12], "b": ["Galmuri11-Bold", 12], "h": ["Galmuri14", 15], "big": ["Galmuri11-Bold", 24], "huge": ["Galmuri11-Bold", 36]}

static var _bold: FontVariation
static func font(k: String) -> Font:
	if k == "h":                       # 갈무리14 는 굵은 판이 없어 직접 두껍게
		if _bold == null: _bold = FontVariation.new(); _bold.base_font = load("res://assets/fonts/Galmuri14.woff"); _bold.variation_embolden = 0.8
		return _bold
	return load("res://assets/fonts/%s.woff" % FONTS[k][0])
static func fsize(k: String) -> int: return FONTS[k][1]

static func label(par: Node, text: String, r: Rect2, k := "t", col := INK, al := HORIZONTAL_ALIGNMENT_LEFT, outline := Color.TRANSPARENT, wrap := false) -> Label:
	var l := Label.new(); l.text = text; l.horizontal_alignment = al
	l.add_theme_font_override("font", font(k)); l.add_theme_font_size_override("font_size", fsize(k)); l.add_theme_color_override("font_color", col); l.add_theme_constant_override("line_spacing", 1)
	if outline.a > 0.0: l.add_theme_color_override("font_outline_color", outline); l.add_theme_constant_override("outline_size", 4 if fsize(k) < 20 else 8)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; par.add_child(l); l.position = r.position; l.size = r.size
	# 글꼴 줄 높이가 칸보다 크면 아래로 밀리므로 칸 가운데에 다시 맞춘다
	if not wrap: var h := ceilf(font(k).get_height(fsize(k))); l.size = Vector2(r.size.x, h); l.position.y = roundf(r.position.y + (r.size.y - h) * 0.5)
	return l

static func para(par: Node, text: String, r: Rect2, k := "s", col := INK) -> Label: return label(par, text, r, k, col, HORIZONTAL_ALIGNMENT_LEFT, Color.TRANSPARENT, true)

## 받침에 맞는 조사: josa("하루", "이", "가") -> "하루가"
static func josa(w: String, a: String, b: String) -> String:
	var c := w.unicode_at(w.length() - 1); return w + (a if c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0 else b)

static func box(n: String, m := 8) -> StyleBoxTexture:
	var s := StyleBoxTexture.new(); s.texture = Art.tex("ui/" + n); s.set_texture_margin_all(m); return s

static func panel(par: Node, r: Rect2, n := "panel") -> NinePatchRect:
	var p := NinePatchRect.new(); p.texture = Art.tex("ui/" + n); p.position = r.position; p.size = r.size
	for s in ["left", "top", "right", "bottom"]: p.set("patch_margin_" + s, 8)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE; par.add_child(p); return p

static func button(par: Node, text: String, r: Rect2, cb: Callable, kind := "white", ic := "", k := "b") -> Button:
	var b := Button.new(); b.text = text; b.focus_mode = Control.FOCUS_NONE; skin(b, kind)
	b.add_theme_font_override("font", font(k)); b.add_theme_font_size_override("font_size", fsize(k))
	if ic != "": b.icon = Art.icon(ic); b.add_theme_constant_override("h_separation", 4)
	b.pressed.connect(func(): Sfx.play("click")); b.pressed.connect(cb); b.mouse_entered.connect(func(): if not b.disabled: Sfx.play("hover", -10.0))
	par.add_child(b); b.position = r.position; b.size = r.size; return b

static func skin(b: Button, kind: String) -> void:
	var base := "b_" + kind; var light := kind in ["white", "gold"]
	for s in [["normal", base], ["hover", base + "_h"], ["pressed", base + "_p"], ["disabled", "b_off"]]:
		var st := box(s[1]); st.content_margin_top = 2 if s[0] != "pressed" else 4; st.content_margin_bottom = 4 if s[0] != "pressed" else 2; st.content_margin_left = 6; st.content_margin_right = 6; b.add_theme_stylebox_override(s[0], st)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(c, INK if light else CREAM)
	b.add_theme_color_override("font_disabled_color", Color("5f503d"))

static func image(par: Node, t: Texture2D, p: Vector2, sc := 1.0) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = t; s.centered = false; s.position = p.round(); s.scale = Vector2(sc, sc); par.add_child(s); return s

## 캐릭터 한 명 (발 위치 기준)
static func hero(par: Node, m: Dictionary, club: String, feet: Vector2, sc := 1.0, frame := "idle0") -> Sprite2D:
	var s := Art.still(m.cls, club, frame); s.centered = false; var z: int = Art.J.chars[m.cls].size
	@warning_ignore("integer_division") s.offset = Vector2(-z / 2, 4 - z); s.position = feet; s.scale = Vector2(sc, sc); par.add_child(s); return s

## 얼굴 창: 머리만 보이게 자른 칸
static func face(par: Node, m: Dictionary, club: String, r: Rect2) -> Control:
	var c := Control.new(); c.position = r.position; c.size = r.size; c.clip_contents = true; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; par.add_child(c)
	var sc := 1.0 if Classes.LIST[m.cls].get("boss", false) else 4.0 / 3.0; hero(c, m, club, Vector2(r.size.x * 0.5, 2.0 + Art.J.chars[m.cls].top * sc).round(), sc); return c

## 장면 배경 (전장 도트 그림을 화면에 꽉 차게)
static func scene(par: Node, n: String, x := 0.0) -> void: Art.sharp(image(par, Art.tex("arenas/" + n), Vector2(x, 0), 4.0 / 3.0))

static func bar(par: Node, r: Rect2, v: float, col: Color, back := Color("3a2a1f")) -> Control:
	var b := Bar.new(); b.position = r.position; b.size = r.size; b.value = clampf(v, 0.0, 1.0); b.ghost = b.value; b.col = col; b.back = back; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; par.add_child(b); return b

class Bar extends Control:
	var value := 1.0: set = _set_v
	var ghost := 1.0
	var col := Color.WHITE
	var back := Color.BLACK
	func _set_v(v: float) -> void:
		if absf(v - value) > 0.0005: value = v; queue_redraw()
	func _process(dt: float) -> void:
		if ghost > value: ghost = maxf(value, ghost - dt * 0.35); queue_redraw()
		elif ghost < value: ghost = value
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UI.INK); var w := size.x - 2.0; var h := size.y - 2.0
		draw_rect(Rect2(1, 1, w, h), back); draw_rect(Rect2(1, 1, roundf(w * ghost), h), Color("fff3d8"))
		var x := roundf(w * value); draw_rect(Rect2(1, 1, x, h), col)
		if h >= 3.0: draw_rect(Rect2(1, 1, x, 1), col.lightened(0.4))
		if h >= 5.0: draw_rect(Rect2(1, h, x, 1), col.darkened(0.22))

static func clear(n: Node) -> void:
	for c in n.get_children(): c.queue_free()

static func money(v: int) -> String:
	var s := str(absi(v)); var o := ""
	while s.length() > 3: o = "," + s.right(3) + o; s = s.left(-3)
	return ("-" if v < 0 else "") + s + o
