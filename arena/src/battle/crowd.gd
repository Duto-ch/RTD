class_name Crowd
extends Node2D
## 관중석. 캐릭터 그림의 머리 쪽만 잘라 앉힌다. 환호가 크면 뛰고 색종이를 던진다
## 전장 도트 좌표. rows = 앉는 바닥 y, stands = 칸마다 [시작 x, 끝 x], fire = 화로 불꽃 자리
const SEATS := {
	"sand": {"rows": [51, 62, 74], "stands": [[108, 190], [230, 330], [369, 462], [498, 604], [640, 746], [783, 878]],
		"fire": [[18, 116], [94, 98], [214, 94], [352, 93], [480, 93], [622, 93], [764, 94], [940, 116]]},
	"harbor": {"rows": [86, 96, 106], "stands": [[82, 182], [219, 315], [356, 459], [500, 603], [644, 740], [778, 876]],
		"fire": [[16, 130], [70, 120], [204, 120], [338, 118], [480, 118], [622, 118], [758, 120], [888, 120], [942, 132]]},
	"crown": {"rows": [81, 94, 110], "stands": [[102, 186], [231, 339], [378, 468], [492, 582], [621, 729], [777, 858]],
		"fire": [[86, 130], [216, 130], [356, 130], [606, 130], [746, 130], [874, 130]]},
	"village": {"rows": [74, 88], "stands": [[152, 202], [248, 327], [380, 450], [501, 582], [627, 702], [747, 813]],
		"fire": [[111, 108], [256, 104], [352, 104], [480, 104], [606, 102], [724, 102], [849, 108]]},
}
var fans: Array[Dictionary] = []
var hype := 0.12
var clock := 0.0
var bits: Array[Dictionary] = []

func setup(arena: String, clubs: Array, fill: float) -> Crowd:
	var rng := RandomNumberGenerator.new(); rng.seed = hash(arena)
	for y in SEATS[arena].rows:
		for st in SEATS[arena].stands:
			var x: float = st[0] + rng.randf_range(8.0, 12.0)
			while x < st[1] - 7:
				if rng.randf() < fill:
					var cls: String = Classes.HIRE[rng.randi() % Classes.HIRE.size()]; var top: int = Art.J.chars[cls].top; var side := 0 if x < 480 else 1
					var s := Sprite2D.new(); s.texture = Art.tex("chars/" + cls); s.region_enabled = true; s.centered = false; s.flip_h = x > 480
					s.material = Art.mat(clubs[side] if rng.randf() < 0.75 else ["gold", "leaf", "rose", "slate"][rng.randi() % 4])
					s.modulate = Color(0.86, 0.8, 0.88); add_child(s)
					fans.append({"s": s, "x": roundf(x), "y": float(y), "top": top, "p": rng.randf() * 6.0, "sp": rng.randf_range(0.8, 1.25), "side": side})
				x += rng.randf_range(16.0, 21.0)
	return self

func cheer(n: float) -> void: hype = minf(1.0, hype + n)

func confetti(at: Vector2, n: int) -> void:
	for i in n: bits.append({"p": at + Vector2(randf_range(-90, 90), randf_range(-9, 9)), "v": Vector2(randf_range(-33, 33), randf_range(-105, -30)), "c": Color(["ff6a5c", "ffd84d", "36bdb4", "7fc0ff", "ff9cc8", "fffaf0"][randi() % 6]), "t": randf_range(1.2, 2.6), "w": randf() * 6.0})

func tick(dt: float) -> void:
	clock += dt; hype = maxf(0.1, hype - dt * 0.32)
	for f in fans:
		var ph := fmod(clock * (1.2 + hype * 2.2) * f.sp + f.p, 1.0); var up := roundf(sin(ph * PI) * hype * 10.0) if hype > 0.2 else (1.0 if ph > 0.85 else 0.0)
		var fr: int = UnitView.FR.cheer if hype > 0.45 and ph < 0.6 else (1 if ph > 0.5 else 0); var h: float = f.top - 1.0      # 머리 위 6칸까지, 발 7칸은 앞줄에 가린다
		f.s.region_rect = Rect2(fr * 48, 37.0 - h, 48, h + up); f.s.position = Vector2(f.x - 24, f.y - h - up)
	for b in bits: b.t -= dt; b.v.y = minf(b.v.y + 135.0 * dt, 39.0); b.v.x *= 0.985; b.p += b.v * dt + Vector2(sin(clock * 5.0 + b.w) * 0.25, 0)
	bits = bits.filter(func(b): return b.t > 0.0)

class Bits extends Node2D:
	var c: Crowd
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		for b in c.bits: draw_rect(Rect2(b.p.round(), Vector2(2, 1) if int(b.t * 9.0) % 2 == 0 else Vector2(1, 2)), b.c)
