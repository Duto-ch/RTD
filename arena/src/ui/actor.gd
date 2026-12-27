class_name Actor
extends Node2D
## 운영 화면에 서 있는 용병 — 전투와 같은 그림·무기를 그대로 쓴다. area 를 주면 그 안을 어슬렁거린다
var v: UnitView
var u := BUnit.new()
var area := Rect2()
var goal := Vector2.ZERO
var rest := 0.0

static func make(m: Dictionary, club: String, feet: Vector2, sc := 4.0 / 3.0, face := 1.0) -> Actor:
	var a := Actor.new(); a.u.cls = m.cls; a.u.def = Classes.LIST[m.cls]; a.u.info = m; a.u.face = face; a.u.hp = 1.0
	a.v = UnitView.new().setup(a.u, club); a.add_child(a.v); a.position = feet.round(); a.scale = Vector2(sc, sc); a.v.tick(0.0); return a

func roam(r: Rect2) -> Actor: area = r; goal = position; rest = randf_range(0.2, 3.0); return self
func _process(dt: float) -> void:
	if area.size.x > 0.0:
		rest -= dt
		if rest <= 0.0:
			var d := goal - position
			if d.length() < 2.0: rest = randf_range(1.2, 5.0); goal = area.position + Vector2(randf(), randf()) * area.size
			else: position += d.normalized() * minf(26.0 * dt, d.length()); u.face = signf(d.x) if absf(d.x) > 4.0 else u.face; u.pos = Vector2(fmod(u.pos.x + 26.0 * dt, 1000.0), 0)
	v.tick(dt); v.position = Vector2.ZERO
