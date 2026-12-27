class_name Ring
extends Node2D
## 바닥에 퍼지는 고리·예고 표시. 줄마다 네모로 채워 도트를 지킨다 (크기를 자유롭게)
var r := 40.0
var col := Color.WHITE
var dur := 0.4
var t := 0.0
var steady := false          # true = 예고 표시 (크기 그대로, 깜빡임)

static func make(p: Vector2, r_: float, col_: Color, dur_ := 0.4, steady_ := false) -> Ring:
	var n := Ring.new(); n.position = p.round(); n.r = r_; n.col = col_; n.dur = dur_; n.steady = steady_; return n

func _process(dt: float) -> void:
	t += dt; queue_redraw()
	if t >= dur: queue_free()

func _draw() -> void:
	var k := clampf(t / dur, 0.0, 1.0); var e := 1.0 - pow(1.0 - floorf(k * 7.0) / 6.0, 2.0); var R := r if steady else r * lerpf(0.35, 1.0, minf(e, 1.0))
	var w := (2.0 if steady else lerpf(11.0, 1.0, k))
	if steady: _band(R, 0.0, Color(col, 0.16 if int(t * 9.0) % 2 == 0 else 0.28)); _band(R * k, maxf(R * k - 2.0, 0.0), Color(col, 0.8))
	else: _band(R, maxf(R - w - 2.0, 0.0), col.darkened(0.25))
	_band(R, maxf(R - w, 0.0), Color.WHITE if not steady and k < 0.35 else col)

func _band(o: float, i: float, c: Color) -> void:
	for y in range(int(-o * 0.8), int(o * 0.8) + 1):
		var v := y / 0.8; var a := roundf(sqrt(maxf(o * o - v * v, 0.0))); var b := roundf(sqrt(maxf(i * i - v * v, 0.0)))
		if b <= 0.0: draw_rect(Rect2(-a, y, a * 2.0, 1), c)
		else: draw_rect(Rect2(-a, y, a - b, 1), c); draw_rect(Rect2(b, y, a - b, 1), c)
