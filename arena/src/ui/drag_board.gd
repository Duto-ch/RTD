class_name DragBoard
extends Control
## 편성판: 칸과 대기 줄에서 용병을 집어 옮긴다. spots = [칸 영역, 자리 번호(-1 = 대기)]
signal moved(uid: int, slot: int)
signal picked(uid: int)
var spots := []                       # {"r": Rect2, "slot": int, "uid": int}
var actors := {}                      # uid -> Actor
var held := 0
var from := Vector2.ZERO
var home := Vector2.ZERO

func _at(p: Vector2) -> Dictionary:
	for s in spots: if s.r.has_point(p): return s
	return {}
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var s := _at(e.position)
			if s.get("uid", 0) != 0: held = s.uid; from = e.position; home = actors[held].position; actors[held].z_index = 5; Sfx.play("pick", -6.0)
		elif held != 0:
			var id := held; held = 0; actors[id].z_index = 0; var s := _at(e.position)
			if e.position.distance_to(from) < 5.0 or s.is_empty(): actors[id].position = home; picked.emit(id)
			else: Sfx.play("drop", -4.0); moved.emit(id, s.slot)
	elif e is InputEventMouseMotion and held != 0: actors[held].position = (home + e.position - from - Vector2(0, 5)).round(); queue_redraw()
func _draw() -> void:
	if held == 0: return
	var s := _at(get_local_mouse_position())
	if not s.is_empty(): draw_rect(s.r, Color("ffd84d", 0.45)); draw_rect(s.r, Color("a2331f"), false, 2.0)
