class_name Fx
extends Node2D
## 이펙트 시트 한 번(또는 반복) 재생. 색 + 빛이 든 프리멀티 시트

static var _premul: CanvasItemMaterial
var _tex: Texture2D
var _d: Dictionary
var _t := 0.0
var _loop := false
var _speed := 1.0
var _f := 0
var life := INF

static func premul() -> CanvasItemMaterial:
	if _premul == null: _premul = CanvasItemMaterial.new(); _premul.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return _premul

static func play(parent: Node, n: String, pos: Vector2, sc := 1.0, flip := false, speed := 1.0, loop := false) -> Fx:
	var f := Fx.new(); f.position = pos; f.scale = Vector2(-sc if flip else sc, sc); f._speed = speed; f._loop = loop
	f._d = DB.pfx[n]; f._tex = load("res://assets/pfx/%s.png" % n); f.material = premul()
	parent.add_child(f)
	return f

func _process(dt: float) -> void:
	_t += dt * _speed; life -= dt
	var f := int(_t * _d.fps)
	if f >= _d.n or life <= 0:
		if _loop and life > 0: _t = 0; f = 0
		else: queue_free(); return
	if f != _f: _f = f; queue_redraw()

func _draw() -> void:
	draw_texture_rect_region(_tex, Rect2(-_d.ax, -_d.ay, _d.w, _d.h), Rect2(_f % int(_d.cols) * _d.w, _f / int(_d.cols) * _d.h, _d.w, _d.h))
