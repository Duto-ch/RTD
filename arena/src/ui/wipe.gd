class_name Wipe
extends Control
## 화면 바꾸기: 마름모 조각이 대각선으로 차올랐다가 빠진다
var k := 0.0: set = _k
func _k(v: float) -> void: k = v; visible = v > 0.001 and v < 1.999; mouse_filter = MOUSE_FILTER_STOP if visible else MOUSE_FILTER_IGNORE; queue_redraw()
func _draw() -> void:
	for y in range(-1, 20): for x in range(-1, 34):
		var d := (x + y) / 52.0; var g := clampf((k * 1.6 - d) * 3.0, 0.0, 1.0) if k <= 1.0 else clampf(1.0 - ((k - 1.0) * 1.6 - d) * 3.0, 0.0, 1.0)
		if g <= 0.0: continue
		var c := Vector2(x * 20 + 10, y * 20 + 10); var r := roundf(g * 21.0 / 3.0) * 3.0
		for i in range(-int(r), int(r), 3): var w := r - absf(i + 1.5); draw_rect(Rect2(c.x - w, c.y + i, w * 2.0, 3), UI.INK)
func run(mid: Callable) -> void:
	k = 0.01; Sfx.play("wipe", -8.0); var t := create_tween(); t.tween_property(self, "k", 1.0, 0.32); t.tween_callback(mid); t.tween_interval(0.06); t.tween_property(self, "k", 2.0, 0.34)
