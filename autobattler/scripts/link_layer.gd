class_name LinkLayer
extends Node2D
## 진형 인연 선: 주는 용병 → 받는 용병으로 빛이 흐른다

var links: Array = []  # [시작, 끝, 색]
var t := 0.0
var fade := 1.0

func _process(dt: float) -> void:
	t += dt; queue_redraw()

func _draw() -> void:
	for l in links:
		var a: Vector2 = l[0]; var b: Vector2 = l[1]; var col: Color = l[2]
		var dir := (b - a).normalized(); a += dir * 9; b -= dir * 10
		var mid := (a + b) / 2 + Vector2(-dir.y, dir.x) * 5
		var pts := PackedVector2Array()
		for i in 13: var k := i / 12.0; pts.append(a.lerp(mid, k).lerp(mid.lerp(b, k), k))
		draw_polyline(pts, Color(0.1, 0.05, 0.1, 0.5 * fade), 3.4)
		draw_polyline(pts, Color(col, 0.75 * fade), 1.7)
		var tip: Vector2 = pts[12]; var d2 := (pts[12] - pts[10]).normalized(); var side := Vector2(-d2.y, d2.x)
		draw_colored_polygon(PackedVector2Array([tip + d2 * 3, tip - d2 * 3 + side * 3.4, tip - d2 * 3 - side * 3.4]), Color(col, fade))
		for j in 2:
			var k := fposmod(t * 0.9 + j * 0.5, 1.0); var p := pts[int(k * 12)]
			draw_circle(p, 1.7, Color(1, 1, 1, 0.9 * fade * sin(k * PI)))
