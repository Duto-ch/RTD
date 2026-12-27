class_name UnitView
extends Node2D
## 유닛 그림. 원점 = 발. 사람은 몸 시트 + 화면 해상도로 돌리는 무기 + 손, 생물은 반복 시트. 걷기·때리기 몸짓은 코드로 준다

const FOOT := 10.0

var d: Dictionary
var human := true
var tex: Texture2D
var wpn: Texture2D
var hand: Texture2D
var sc := 1.0
var face := 1
var anim := "idle"
var at := 0.0      # 애니메이션 시각(ms)
var a_wind := 0.3  # 때리기까지 걸리는 초
var a_rest := 0.3
var walking := false
var walk_t := 0.0
var lunge := Vector2.ZERO
var squash := Vector2.ONE
var lean := 0.0
var lift := 0.0
var fly := 0.0
var down := false
var want := 1.0
var small := false  # 대기석: 그림자·테두리를 칸 안에
var ring := Color.TRANSPARENT
var body: Node2D
var height := 21.0
var _hit_ms := 0.0
var _all_ms := 0.0
var _tw: Tween
var breathe := 0.0  # 그림 한 장짜리는 숨쉬듯 늘었다 줄었다
var face0 := 1
var _phase := randf() * TAU

func _init(spr: String, scale_ := 1.0) -> void:
	sc = scale_
	var kind := spr.get_slice(":", 0); var n := spr.get_slice(":", 1)
	human = kind == "char"
	body = Node2D.new(); add_child(body); body.draw.connect(_draw_body)
	if human:
		d = DB.chars[n]; tex = load("res://assets/chars/%s.png" % n); wpn = load("res://assets/chars/" + d.wpn); hand = load("res://assets/chars/" + d.hand)
		for i in d.atk.ms.size():
			if i < d.atk.hit: _hit_ms += d.atk.ms[i]
			_all_ms += d.atk.ms[i]
		at = randf() * 1000
	elif kind == "img":
		tex = load("res://assets/chars/%s.png" % n); d = {w = tex.get_width(), h = tex.get_height(), n = 1, cols = 1, fps = 1.0, ax = tex.get_width() / 2, ay = tex.get_height()}
		breathe = 0.03; height = tex.get_image().get_used_rect().size.y; face0 = -1
	else:
		d = DB.pfx[n]; tex = load("res://assets/pfx/%s.png" % n); body.material = Fx.premul(); at = randf() * 1000
		height = minf(44, d.ay * 0.8)
	height *= sc

func _process(dt: float) -> void:
	if down: queue_redraw(); return
	if scale.x != want: scale = Vector2.ONE * move_toward(scale.x, want, dt * 5)
	if anim == "atk":
		# 때리는 순간이 전투의 타격 시각과 맞도록 앞뒤 속도를 따로
		at += dt * 1000 * ((_hit_ms / 1000 / a_wind) if at < _hit_ms else ((_all_ms - _hit_ms) / 1000 / a_rest))
		if at >= _all_ms: anim = "idle"; at = 0
	else: at += dt * 1000
	if walking: walk_t += dt * 11
	else: walk_t = 0.0 if walk_t < 0.2 else lerpf(walk_t, roundf(walk_t / PI) * PI, minf(1, dt * 14))
	body.queue_redraw(); queue_redraw()
	var hop := absf(sin(walk_t)) * 3.0 if walking or walk_t > 0.2 else 0.0
	var hover := sin(Time.get_ticks_msec() / 420.0 + _phase) * 2.0 if fly > 0 else 0.0
	body.position = lunge + Vector2(0, -hop - lift - fly + hover)
	body.rotation = lean + (sin(walk_t) * 0.09 if walking else 0.0)
	var br := sin(Time.get_ticks_msec() / 330.0 + _phase) * breathe
	body.scale = Vector2(sc, sc) * squash * Vector2(1 - br * 0.6, 1 + br)

func _draw() -> void:
	var w := (11.0 if human or breathe else 14.0) * sc * (0.75 if small else 1.0)
	if ring.a > 0:
		draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.42)); draw_circle(Vector2.ZERO, w + 3, Color(ring, ring.a * 0.35)); draw_arc(Vector2.ZERO, w + 3, 0, TAU, 28, ring, 1.6)
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.36)); draw_circle(Vector2.ZERO, w * (1.0 - minf(0.4, lift / 60.0)), Color(0.05, 0.02, 0.1, 0.34))

func _draw_body() -> void:
	if not human:
		var f := int(at / 1000.0 * d.fps) % int(d.n)
		body.draw_set_transform(Vector2.ZERO, 0, Vector2(face * face0, 1))
		body.draw_texture_rect_region(tex, Rect2(-d.ax, -d.ay, d.w, d.h), Rect2(f % int(d.cols) * d.w, f / int(d.cols) * d.h, d.w, d.h))
		return
	var a: Dictionary = d.idle if anim == "idle" else d.atk
	var i := 0; var ms := fposmod(at, 100000.0)
	if anim == "idle": ms = fposmod(ms, a.ms.reduce(func(x, y): return x + y))
	while i < a.ms.size() - 1 and ms >= a.ms[i]: ms -= a.ms[i]; i += 1
	var fr: int = a.f[i]
	var r: Array = d.rig[fr]
	# 무기는 다음 프레임과 이어 붙여 부드럽게
	var x: float = r[0]; var y: float = r[1]; var deg: float = r[2]; var hands: Array = r[4]
	var ni: int = (i + 1) % a.f.size() if anim == "idle" else mini(i + 1, a.f.size() - 1)
	var n: Array = d.rig[int(a.f[ni])]
	if n[3] == r[3]:
		var k := clampf(ms / a.ms[i], 0, 1); var dd: float = wrapf(n[2] - deg, -180, 180)
		if absf(dd) < 120: x = lerpf(x, n[0], k); y = lerpf(y, n[1], k); deg += dd * k
	# 원본은 왼쪽을 본다
	var root := Transform2D(0, Vector2(-face, 1), 0, Vector2(0, -FOOT))
	if r[3]: _draw_wpn(root, x, y, deg)
	body.draw_set_transform_matrix(root)
	body.draw_texture_rect_region(tex, Rect2(-d.px, -d.py, d.fw, d.fh), Rect2(fr * d.fw, 0, d.fw, d.fh))
	if not r[3]: _draw_wpn(root, x, y, deg)
	body.draw_set_transform_matrix(root)
	for h in hands: body.draw_texture(hand, Vector2(h[0] - d.px, h[1] - d.py))

func _draw_wpn(root: Transform2D, x: float, y: float, deg: float) -> void:
	body.draw_set_transform_matrix(root * Transform2D(deg_to_rad(deg), Vector2(x - d.px, y - d.py)))
	body.draw_texture(wpn, Vector2(-d.wp[0], -d.wp[1]))

# ── 몸짓 ──
func _new_tw() -> Tween:
	if _tw: _tw.kill()
	_tw = create_tween(); return _tw

func attack(wind: float, gap: float, to: Vector2, melee: bool) -> void:
	a_wind = maxf(0.06, wind); a_rest = clampf(gap - wind - 0.03, 0.08, 0.5)
	if human: anim = "atk"; at = 0
	var dir := to.normalized()
	var tw := _new_tw()
	var back := -dir * (3.0 if human else 6.0)
	tw.tween_property(self, "lunge", back, a_wind * 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if not human: tw.parallel().tween_property(self, "squash", Vector2(1.12, 0.86), a_wind * 0.75)
	tw.tween_property(self, "lunge", dir * ((8.0 if human else 14.0) if melee else -2.0), a_wind * 0.25).set_ease(Tween.EASE_IN)
	if not human: tw.parallel().tween_property(self, "squash", Vector2(0.88, 1.14), a_wind * 0.25)
	tw.tween_property(self, "lunge", Vector2.ZERO, a_rest * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(self, "squash", Vector2.ONE, a_rest * 0.6)

func cast_pose(sec: float) -> void:
	var tw := _new_tw()
	tw.tween_property(self, "squash", Vector2(1.15, 0.8), sec * 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "squash", Vector2(0.86, 1.22), sec * 0.35); tw.parallel().tween_property(self, "lift", 7.0, sec * 0.35)
	tw.tween_property(self, "squash", Vector2.ONE, 0.2); tw.parallel().tween_property(self, "lift", 0.0, 0.16).set_ease(Tween.EASE_IN)

func flash(col := Color(8, 8, 8)) -> void:
	body.modulate = col
	create_tween().tween_property(body, "modulate", Color.WHITE, 0.13).set_delay(0.04)

func bump(dir: float) -> void:
	if anim == "atk": return
	var tw := _new_tw(); lunge = Vector2(dir * 4, 0); squash = Vector2(0.9, 1.06)
	tw.tween_property(self, "lunge", Vector2.ZERO, 0.16); tw.parallel().tween_property(self, "squash", Vector2.ONE, 0.16)

func hop(h := 10.0, t := 0.3) -> void:
	var tw := _new_tw()
	tw.tween_property(self, "lift", h, t * 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "lift", 0.0, t * 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "squash", Vector2(1.18, 0.82), 0.05); tw.tween_property(self, "squash", Vector2.ONE, 0.12)

func land() -> void:
	var tw := _new_tw(); lift = 14
	tw.tween_property(self, "lift", 0.0, 0.13).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "squash", Vector2(1.28, 0.7), 0.05); tw.tween_property(self, "squash", Vector2(0.92, 1.1), 0.09); tw.tween_property(self, "squash", Vector2.ONE, 0.09)

## 쓰러짐: 용병은 바닥에 눕고(치료비), 적은 튕겨 사라진다
func fall(ally: bool, dir: float) -> void:
	down = true; walking = false; var tw := _new_tw()
	flash()
	if ally:
		tw.tween_property(body, "rotation", -dir * PI / 2.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(body, "position", Vector2(dir * 6, -4), 0.28)
		tw.tween_property(self, "modulate", Color(0.62, 0.6, 0.72, 0.9), 0.3)
	else:
		tw.tween_property(body, "position", Vector2(dir * 22, -18), 0.18).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(body, "rotation", dir * 1.4, 0.3)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.14).set_delay(0.14)
		tw.tween_callback(hide)

func rise() -> void:
	down = false; show(); modulate = Color.WHITE; body.rotation = 0; body.position = Vector2.ZERO; hop(16, 0.4)
