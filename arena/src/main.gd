extends Control
## 화면 갈아 끼우기만 한다. 규칙은 Career(운영)·BattleSim(전투)
var cur: Control = null
var wipe := Wipe.new()

func _ready() -> void:
	get_window().size_changed.connect(_fit); _fit(); theme = _theme(); wipe.size = Vector2(640, 360); wipe.z_index = 100; add_child(wipe); wipe.k = 0.0; show_now(TitleScreen.new())

## 창이 2배보다 작으면 정수배로는 너무 작아지므로 그때만 소수 배율을 허용
func _fit() -> void:
	var w := get_window(); var k := minf(w.size.x / 640.0, w.size.y / 360.0)
	w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if k >= 2.0 else Window.CONTENT_SCALE_STRETCH_FRACTIONAL

func _theme() -> Theme:
	var t := Theme.new(); t.default_font = UI.font("s"); t.default_font_size = UI.fsize("s")
	t.set_stylebox("panel", "TooltipPanel", UI.box("tip")); t.set_color("font_color", "TooltipLabel", UI.CREAM); return t

func show_now(s: Control) -> void:
	if cur != null: cur.queue_free()
	cur = s; s.size = Vector2(640, 360); s.set("main", self); add_child(s); move_child(wipe, -1); s.call("open")
func go(make: Callable) -> void: if not wipe.visible: wipe.run(func(): show_now(make.call()))

func hub(tab := "camp") -> void: go(func(): var h := HubScreen.new(); h.tab = tab; return h)
func title() -> void: go(func(): return TitleScreen.new())
