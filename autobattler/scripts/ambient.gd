class_name Ambient
extends Node2D
## 계절 입자: 꽃잎·낙엽·눈·반딧불·불티

const K := {mana = [Color("b08aff"), 34, Vector2(5, -20), 2], spring = [Color("ffd6ea"), 16, Vector2(-10, 9), 1], autumn = [Color("ffb14a"), 18, Vector2(-16, 13), 1], dusk = [Color("ffe0a0"), 14, Vector2(-4, -3), 0], snow = [Color("ffffff"), 46, Vector2(-8, 24), 0], dawn = [Color("ffe6f4"), 14, Vector2(-8, 5), 1], night = [Color("d8ff7a"), 16, Vector2(3, -2), 2], blood = [Color("ff7a3a"), 26, Vector2(6, -18), 2], cave = [Color("9af4ff"), 24, Vector2(2, -6), 2], swamp = [Color("ccff8a"), 24, Vector2(6, -3), 2], canyon = [Color("ffe2b0"), 24, Vector2(-34, 4), 1], grave = [Color("c0a4ff"), 22, Vector2(4, -9), 2], witch = [Color("9affd8"), 28, Vector2(3, -10), 2], beach = [Color("fff6e0"), 14, Vector2(-14, -4), 0], vault = [Color("ffe27a"), 28, Vector2(0, -7), 2],
	tavern = [Color("ffd890"), 18, Vector2(2, -4), 2]}
var k: Array
var ps: Array = []
var t := 0.0

func _init(kind: String) -> void:
	k = K[kind]
	for i in k[1]: ps.append([Vector2(randf() * 640, randf() * 360), randf_range(0.6, 1.4), randf() * TAU])

func _process(dt: float) -> void:
	t += dt
	for p in ps:
		p[0] += (k[2] * p[1] + Vector2(sin(t * 1.3 + p[2]) * 9, cos(t + p[2]) * 3)) * dt
		p[0] = Vector2(fposmod(p[0].x, 650), fposmod(p[0].y, 370))
	queue_redraw()

func _draw() -> void:
	for p in ps:
		var a: float = 0.75 if k[3] < 2 else maxf(0, sin(t * 1.6 + p[2] * 3)) * 0.95
		if k[3] == 2: draw_circle(p[0], 2.6, Color(k[0], a * 0.22))
		if k[3] == 1:
			var w := absf(sin(t * 2 + p[2])) * 2 + 1; draw_rect(Rect2(p[0], Vector2(w, 2)), Color(k[0], a))
		else: draw_rect(Rect2(p[0], Vector2.ONE * (2 if p[1] > 1.1 else 1)), Color(k[0], a))
