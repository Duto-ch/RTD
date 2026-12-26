class_name Shot
extends Node2D
## 날아가는 화살·마법탄. 맞을 사람을 따라간다

var from: Vector2
var to: Battle.U
var tv: UnitView
var dur := 0.3
var arrow := true
var col := Color.WHITE
var t := 0.0
var trail: Array[Vector2] = []

func _ready() -> void:
	position = from
	if not arrow: material = CanvasItemMaterial.new(); (material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

func _process(dt: float) -> void:
	t += dt; var k := minf(1, t / dur)
	var end := (tv.position if is_instance_valid(tv) else position) + Vector2(0, -11 - (tv.fly if is_instance_valid(tv) else 0.0))
	var p := from.lerp(end, k) + Vector2(0, -sin(k * PI) * from.distance_to(end) * (0.07 if arrow else 0.03))
	if arrow and p.distance_to(position) > 0.1: rotation = (p - position).angle()
	trail.push_front(position)
	if trail.size() > 7: trail.pop_back()
	position = p; queue_redraw()
	if k >= 1: queue_free()

func _draw() -> void:
	if arrow:
		draw_line(Vector2(-16, 0), Vector2(-5, 0), Color(1, 1, 1, 0.28), 1.4)
		draw_line(Vector2(-7, 0), Vector2(3, 0), Color("4a2a1a"), 2.4); draw_line(Vector2(-7, 0), Vector2(3, 0), Color("d8a868"), 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(2, -2.4), Vector2(2, 2.4)]), Color("eef4ff")); draw_rect(Rect2(-8, -1.6, 3, 3.2), col)
	else:
		for i in trail.size(): draw_circle(trail[i] - position, 3.0 - i * 0.38, Color(col, 0.42 - i * 0.055))
		draw_circle(Vector2.ZERO, 5.5, Color(col, 0.28)); draw_circle(Vector2.ZERO, 3.2, Color(col, 0.9)); draw_circle(Vector2.ZERO, 1.7, Color.WHITE)
