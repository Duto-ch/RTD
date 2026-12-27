class_name Fx
extends Sprite2D
## 이펙트 한 개 — 끝까지 재생하고 사라진다. loop 이면 life 초 동안
var m: Dictionary
var t := 0.0
var life := -1.0
var row := 0
var rise := 0.0
var follow: Node2D = null

static func make(name_: String, p: Vector2, o := {}) -> Fx:
	var f := Fx.new(); f.m = Art.F[name_]; f.texture = Art.tex("fx/" + name_); f.hframes = int(f.m.n); f.vframes = int(f.m.dirs); f.centered = false
	f.offset = Vector2(-f.m.ox, -f.m.oy); f.position = p.round(); f.life = o.get("life", -1.0); f.rise = o.get("rise", 0.0); f.follow = o.get("follow")
	f.modulate = o.get("color", Color.WHITE)
	if o.has("dir"): f.aim(o.dir)
	elif o.get("flip", false): f.flip()
	f.t = -float(o.get("delay", 0.0)); f.visible = f.t >= 0.0
	if o.has("z"): f.z_index = o.z
	return f

func flip() -> void: flip_h = true; offset.x = -(m.w - m.ox)
## 방향이 있는 이펙트: 왼쪽을 볼 때는 뒤집어서 칼이 위에서 아래로 내려오는 모양을 지킨다
func aim(d: Vector2) -> void:
	var n := int(m.dirs)
	if d.x < 0.0: flip(); d.x = -d.x
	row = posmod(roundi(d.angle() / TAU * n), n); frame = row * hframes

func _process(dt: float) -> void:
	t += dt
	if t < 0.0: return
	visible = true
	var i := int(t * m.fps)
	if follow != null and is_instance_valid(follow): position = follow.position + Vector2(0, -rise)
	if m.loop:
		if life >= 0.0 and t > life: queue_free(); return
		i = i % int(m.n)
	elif i >= int(m.n): queue_free(); return
	frame = row * hframes + i
