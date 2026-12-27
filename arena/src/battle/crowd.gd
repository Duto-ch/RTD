class_name Crowd
extends Node2D
## 관중석. 캐릭터 그림의 머리 쪽만 잘라 앉힌다. 환호가 크면 뛰고 색종이를 던진다
## 전장 도트 좌표. rows = 앉는 바닥 y, stands = 칸마다 [시작 x, 끝 x], fire = 화로 불꽃 자리
const SEATS := {
	"sand": {"rows": [34, 41, 49], "stands": [[72, 127], [153, 220], [246, 308], [332, 403], [427, 497], [522, 585]],
		"fire": [[12, 77], [63, 65], [143, 63], [235, 62], [320, 62], [415, 62], [509, 63], [627, 77]]},
	"harbor": {"rows": [57, 64, 71], "stands": [[55, 121], [146, 210], [237, 306], [333, 402], [429, 493], [519, 584]],
		"fire": [[11, 87], [47, 80], [136, 80], [225, 79], [320, 79], [415, 79], [505, 80], [592, 80], [628, 88]]},
	"crown": {"rows": [54, 63, 73], "stands": [[68, 124], [154, 226], [252, 312], [328, 388], [414, 486], [518, 572]],
		"fire": [[57, 87], [144, 87], [237, 87], [404, 87], [497, 87], [583, 87]]},
	"village": {"rows": [49, 59], "stands": [[101, 135], [165, 218], [253, 300], [334, 388], [418, 468], [498, 542]],
		"fire": [[74, 72], [171, 69], [235, 69], [320, 69], [404, 68], [483, 68], [566, 72]]},
}
var fans: Array[Dictionary] = []
var hype := 0.12
var clock := 0.0
var bits: Array[Dictionary] = []

func setup(arena: String, clubs: Array, fill: float) -> Crowd:
	var rng := RandomNumberGenerator.new(); rng.seed = hash(arena)
	var hair: Array = Art.J.hair.keys(); var skin: Array = Art.J.skin.keys(); var eye: Array = Art.J.eye.keys()
	for y in SEATS[arena].rows:
		for st in SEATS[arena].stands:
			var x: float = st[0] + rng.randf_range(5.0, 8.0)
			while x < st[1] - 4:
				if rng.randf() < fill:
					var cls: String = Classes.HIRE[rng.randi() % Classes.HIRE.size()]; var top: int = mini(Art.J.chars[cls].top, 20); var side := 0 if x < 320 else 1
					var s := Sprite2D.new(); s.texture = Art.tex("chars/" + cls); s.region_enabled = true; s.centered = false; s.flip_h = x > 320
					s.material = Art.mat(cls, {"hair": hair[rng.randi() % hair.size()], "skin": skin[rng.randi() % skin.size()], "eye": eye[rng.randi() % eye.size()]}, clubs[side] if rng.randf() < 0.75 else ["gold", "leaf", "rose", "slate"][rng.randi() % 4])
					s.modulate = Color(0.86, 0.8, 0.88); add_child(s)
					fans.append({"s": s, "x": roundf(x), "y": float(y), "top": top, "p": rng.randf() * 6.0, "sp": rng.randf_range(0.8, 1.25), "side": side})
				x += rng.randf_range(10.5, 13.5)
	return self

func cheer(n: float) -> void: hype = minf(1.0, hype + n)

func confetti(at: Vector2, n: int) -> void:
	for i in n: bits.append({"p": at + Vector2(randf_range(-60, 60), randf_range(-6, 6)), "v": Vector2(randf_range(-22, 22), randf_range(-70, -20)), "c": Color(["ff6a5c", "ffd84d", "36bdb4", "7fc0ff", "ff9cc8", "fffaf0"][randi() % 6]), "t": randf_range(1.2, 2.6), "w": randf() * 6.0})

func tick(dt: float) -> void:
	clock += dt; hype = maxf(0.1, hype - dt * 0.32)
	for f in fans:
		var ph := fmod(clock * (1.2 + hype * 2.2) * f.sp + f.p, 1.0); var up := roundf(sin(ph * PI) * hype * 7.0) if hype > 0.2 else (1.0 if ph > 0.85 else 0.0)
		var fr := 11 if hype > 0.45 and ph < 0.6 else (1 if ph > 0.5 else 0); var lift := 3 if fr == 11 else 0
		f.s.region_rect = Rect2(fr * 32, 28 - f.top - lift, 32, f.top - 4 + up); f.s.position = Vector2(f.x - 16, f.y - (f.top - 4) - up)
	for b in bits: b.t -= dt; b.v.y = minf(b.v.y + 90.0 * dt, 26.0); b.v.x *= 0.985; b.p += b.v * dt + Vector2(sin(clock * 5.0 + b.w) * 0.25, 0)
	bits = bits.filter(func(b): return b.t > 0.0)

class Bits extends Node2D:
	var c: Crowd
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		for b in c.bits: draw_rect(Rect2(b.p.round(), Vector2(2, 1) if int(b.t * 9.0) % 2 == 0 else Vector2(1, 2)), b.c)
