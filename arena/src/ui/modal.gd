class_name Modal
extends ColorRect
## 화면 위에 뜨는 창
static func make() -> Modal:
	var m := Modal.new(); m.color = Color(0.16, 0.08, 0.2, 0.55); m.size = Vector2(640, 360); m.mouse_filter = Control.MOUSE_FILTER_STOP; m.z_index = 50; return m
func panel(sz: Vector2) -> NinePatchRect:
	var p := UI.panel(self, Rect2(((size - sz) * 0.5).round(), sz)); p.pivot_offset = sz * 0.5; p.scale = Vector2(0.9, 0.9); return p
func _ready() -> void: for c in get_children(): if c is NinePatchRect: c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func message(title: String, text: String, cb := Callable(), yes := "확인", no := "") -> Modal:
	var m := make(); var p := m.panel(Vector2(300, 130)); UI.label(p, title, Rect2(14, 12, 272, 20), "h"); UI.para(p, text, Rect2(14, 38, 272, 48), "s")
	UI.button(p, yes, Rect2(186 if no != "" else 100, 92, 100, 28), func(): m.queue_free(); if cb.is_valid(): cb.call(), "orange")
	if no != "": UI.button(p, no, Rect2(14, 92, 100, 28), m.queue_free, "white")
	return m

static func settings(extra := []) -> Modal:
	var m := make(); var p := m.panel(Vector2(280, 176 + (32 if extra.size() > 0 else 0))); UI.label(p, "설정", Rect2(14, 10, 200, 20), "h")
	for k in [["효과음", Sfx.vol_sfx, func(v): Sfx.vol_sfx = v; Sfx.play("click")], ["배경음", Sfx.vol_bgm, func(v): Sfx.set_bgm(v)]]:
		var y := 40.0 if k[0] == "효과음" else 68.0; UI.label(p, k[0], Rect2(16, y, 60, 20), "b"); var s := HSlider.new(); s.max_value = 1.0; s.step = 0.05; s.value = k[1]; s.position = Vector2(80, y + 2); s.size = Vector2(180, 16); s.focus_mode = Control.FOCUS_NONE; s.value_changed.connect(k[2]); p.add_child(s)
		var g := UI.box("bar_bg", 5); s.add_theme_stylebox_override("slider", g)
	var fb: Button = null
	fb = UI.button(p, "전체 화면: " + ("켬" if Game.full else "끔"), Rect2(16, 98, 248, 28), func(): Game.full = not Game.full; Game.apply_full(); fb.text = "전체 화면: " + ("켬" if Game.full else "끔"), "white")
	if extra.size() > 0: UI.button(p, extra[0], Rect2(16, 130, 248, 28), func(): m.queue_free(); extra[1].call(), "coral")
	UI.button(p, "닫기", Rect2(90, 138 + (30 if extra.size() > 0 else 0), 100, 28), func(): Game.save_config(); m.queue_free(), "orange"); return m

## 셋 중 하나 고르기 (특성·유물). items = [{name, desc, icon, own}]
static func choose(title: String, sub: String, items: Array, who: Dictionary, club: String, cb: Callable) -> Modal:
	var m := make(); var top := 24.0
	if not who.is_empty():
		var a := Actor.make(who, club, Vector2(320, 118), 4.0); a.v.won = true; m.add_child(a); var f := Fx.make("parry", Vector2(320, 90)); f.scale = Vector2(4, 4); m.add_child(f); top = 134.0
	else: top = 70.0
	UI.label(m, title, Rect2(0, top, 640, 26), "big", Color("ffd84d"), HORIZONTAL_ALIGNMENT_CENTER, UI.INK); UI.label(m, sub, Rect2(0, top + 27, 640, 14), "t", UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, UI.INK)
	for i in items.size():
		var it: Dictionary = items[i]; var w := 176.0; var r := Rect2(320 - (items.size() * (w + 10) - 10) * 0.5 + i * (w + 10), top + 50, w, 130); var b := UI.button(m, "", r, func(): m.queue_free(); Sfx.play("level"); cb.call(it.id), "gold" if it.get("own", false) else "white")
		UI.image(b, Art.icon(it.icon), Vector2(w * 0.5 - 25, 10), 2.0); UI.label(b, it.name, Rect2(6, 64, w - 12, 18), "h", UI.INK, HORIZONTAL_ALIGNMENT_CENTER); var d := UI.para(b, it.desc, Rect2(12, 86, w - 24, 36), "s", Color("6a5266")); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.position.y += 24.0; b.modulate.a = 0.0; var t := b.create_tween().set_parallel(); t.tween_property(b, "position:y", r.position.y, 0.22).set_delay(i * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(b, "modulate:a", 1.0, 0.12).set_delay(i * 0.07)
	return m
