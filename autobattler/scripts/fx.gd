class_name Fx
extends Node2D
## 이펙트 시트 한 번(또는 반복) 재생. pfx = 색+빛 프리멀티 시트, fx = RTD 전용 이펙트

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

static func dur(n: String) -> float:
	if DB.pfx.has(n): return DB.pfx[n].n / float(DB.pfx[n].fps)
	return DB.fx[n].ms.reduce(func(a, b): return a + b) / 1000.0

static func play(parent: Node, n: String, pos: Vector2, sc := 1.0, flip := false, speed := 1.0, loop := false) -> Fx:
	var f := Fx.new(); f.position = pos; f.scale = Vector2(-sc if flip else sc, sc); f._speed = speed; f._loop = loop
	if DB.pfx.has(n): f._d = DB.pfx[n]; f._tex = load("res://assets/pfx/%s.png" % n); f.material = premul()
	else:
		f._d = DB.fx[n]; f._tex = load("res://assets/fx/%s.png" % n)
		if f._d.has("back"):
			var b := Fx.new(); b._d = f._d; b._tex = load("res://assets/fx/%s_back.png" % n); b._speed = speed; b.show_behind_parent = true; f.add_child(b)
	parent.add_child(f)
	return f

func _process(dt: float) -> void:
	_t += dt * _speed; life -= dt
	var f := 0
	if _d.has("fps"): f = int(_t * _d.fps)
	else:
		var ms := _t * 1000.0
		while f < _d.n and ms > _d.ms[f]: ms -= _d.ms[f]; f += 1
	if f >= _d.n or life <= 0:
		if _loop and life > 0: _t = 0; f = 0
		else: queue_free(); return
	if f != _f: _f = f; queue_redraw()

func _draw() -> void:
	draw_texture_rect_region(_tex, Rect2(-_d.ax, -_d.ay, _d.w, _d.h), Rect2(_f % int(_d.cols) * _d.w, _f / int(_d.cols) * _d.h, _d.w, _d.h))
