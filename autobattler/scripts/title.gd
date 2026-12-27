class_name Title
extends Node2D
## 첫 화면: 금화 달이 뜬 밤, 모닥불을 쬐던 용병단이 대금업자를 보고 달아난다

const MOON := Vector2(442, 116)  # tools/title_art.py 의 MX, MY
const CAMP := [Vector2(392, 312), Vector2(424, 298), Vector2(462, 293), Vector2(502, 300), Vector2(530, 316), Vector2(410, 334), Vector2(508, 338)]
const SHINE := "shader_type canvas_item;
uniform float every = 5.0; uniform float ofs = 0.0; uniform float k = 1.3;
void fragment() { COLOR = texture(TEXTURE, UV); float b = fract((TIME + ofs) / every) * 3.0 - 0.4; float d = floor((UV.x + UV.y * 0.35) * 150.0) / 150.0 - b; COLOR.rgb = min(COLOR.rgb * (1.0 + k * (step(abs(d), 0.012) + 0.45 * step(abs(d - 0.04), 0.014))), vec3(1.0)); }"
static var seen := false  # 달이 떠오르는 장면은 켤 때 한 번만
var goal := {}  # 유닛 → [갈 x, 빠르기]
var crew: Array[UnitView] = []
var clouds: Array[Sprite2D] = []
var flame: Sprite2D
var t := 0.0
var rate := 0
var rate_l: Label

func _ready() -> void:
	_pic("bg/title", Vector2.ZERO)
	var glow := _glow(MOON, 4.6, Color(1, 0.72, 0.35, 0.34))
	var moon := _pic("bg/title_moon", MOON, 5.0, 0.0, 0.22); clouds.append(_cloud(62)); clouds.append(_cloud(86)); _pic("bg/title_hill", Vector2.ZERO)
	var fire := _glow(Vector2(462, 318), 2.6, Color(1, 0.55, 0.2, 0.5)); fire.scale.y = 1.2
	var ft := fire.create_tween().set_loops(); ft.tween_property(fire, "modulate:a", 0.36, 0.13); ft.tween_property(fire, "modulate:a", 0.52, 0.17); ft.tween_property(fire, "modulate:a", 0.42, 0.11)
	var row := Node2D.new(); row.y_sort_enabled = true; add_child(row)
	flame = Sprite2D.new(); flame.texture = UI.tex("campfire"); flame.hframes = 8; flame.position = Vector2(462, 322); flame.offset.y = -13; row.add_child(flame)
	var ids := DB.UNITS.keys(); ids.shuffle()
	for i in CAMP.size():
		var v := UnitView.new("char:" + ids[i]); v.position = CAMP[i]; v.face = 1 if CAMP[i].x < 462 else -1; row.add_child(v); crew.append(v)
	var g := UnitView.new(DB.FOES.baron.spr); g.position = Vector2(700, 322); row.add_child(g)
	var bub := UI.panel("bubble", Rect2(-48, -84, 96, 20), 4); bub.add_child(UI.label("이보게, 이자는?", 9, UI.INK, Vector2(0, 4), 96, 1)); bub.modulate.a = 0; g.add_child(bub)
	var tw := create_tween().set_loops(); tw.tween_interval(5.0)
	tw.tween_callback(func(): g.position.x = 700; goal[g] = [590.0, 44.0]); tw.tween_interval(2.6); tw.tween_property(bub, "modulate:a", 1.0, 0.1); tw.tween_interval(0.5)
	tw.tween_callback(func(): for v in crew: _startle(v)); tw.tween_interval(0.6)
	tw.tween_callback(func():
		for v in crew: goal[v] = [-60.0 - randf() * 40, randf_range(96, 128)]
		goal[g] = [-140.0, 74.0]); tw.tween_interval(9.5)
	tw.tween_callback(func():  # 한 바퀴 돌아 다시 모닥불로
		bub.modulate.a = 0
		for i in crew.size(): crew[i].position.x = 680 + i * 22; goal[crew[i]] = [CAMP[i].x, 62.0]); tw.tween_interval(5.0)
	add_child(Ambient.new("tavern"))
	var logo := _pic("ui/logo", Vector2(172, 77), 6.0, 2.0); var tag := _pic("ui/tag", Vector2(302, 126)); tag.offset = Vector2(-20, 0)
	var sway := tag.create_tween().set_loops(); sway.tween_property(tag, "rotation", 0.12, 1.1).set_trans(Tween.TRANS_SINE); sway.tween_property(tag, "rotation", -0.12, 1.1).set_trans(Tween.TRANS_SINE)
	if not seen:
		seen = true; moon.position.y = 330; glow.modulate.a = 0; logo.position.y = -80; tag.position.y = -31
		var m := moon.create_tween(); m.tween_property(moon, "position:y", MOON.y, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); m.parallel().tween_property(glow, "modulate:a", 0.34, 1.5)
		for q in [[logo, 77.0], [tag, 126.0]]: q[0].create_tween().tween_property(q[0], "position:y", q[1], 0.7).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	add_child(UI.label("빚으로 차린 용병단, 7주 안에 완제하라", 11, UI.PAPER, Vector2(42, 150), 260, 1, 4))
	var c := Control.new(); add_child(c)
	var y := 174.0
	if Game.run: c.add_child(UI.button("이어하기  %d주 %d일" % [Game.run.week, maxi(1, Game.run.day)], "green", Rect2(92, y, 160, 32), func(): _main().go(), 12)); y += 38
	c.add_child(UI.button("새 용병단", "gold", Rect2(92, y, 160, 32), _new, 12)); y += 38
	rate = int(Game.meta.max_rate)
	if rate > 0:
		c.add_child(UI.button("◀", "plain", Rect2(92, y, 22, 24), func(): _rate(-1)))
		rate_l = UI.label("", 11, UI.PAPER, Vector2(114, y + 5), 116, 1, 4); c.add_child(rate_l)
		c.add_child(UI.button("▶", "plain", Rect2(230, y, 22, 24), func(): _rate(1))); _rate(0); y += 30
	for q in [["용병 명부", 92, 62, func(): _main().swap(Codex.new())], ["도움말", 158, 45, func(): _main().help()], ["설정", 207, 45, func(): _main().menu()]]:
		c.add_child(UI.button(q[0], "plain", Rect2(q[1], y, q[2], 24), q[3], 9))
	var m := Game.meta
	c.add_child(UI.label("최고 %d주 · 완제 %d번" % [m.best_week, m.clears] if m.runs > 0 else "", 9, UI.PAPER, Vector2(8, 344), 0, 0, 4))
	Sfx.music("title")

## 그림 한 장. every 를 주면 그 초마다 빛줄기가 스친다 (가운데가 원점)
func _pic(n: String, p: Vector2, every := 0.0, ofs := 0.0, k := 1.3) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = load("res://assets/%s.png" % n); s.position = p; s.centered = every > 0; add_child(s)
	if every > 0: var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = SHINE; m.set_shader_parameter("every", every); m.set_shader_parameter("ofs", ofs); m.set_shader_parameter("k", k); s.material = m
	return s

func _cloud(y: float) -> Sprite2D:
	var s := _pic("bg/title_cloud", Vector2(0, y)); s.region_enabled = true; s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED; return s

func _glow(p: Vector2, k: float, col: Color) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = Tavern._glow(); s.position = p; s.scale = Vector2.ONE * k; s.modulate = col
	s.material = CanvasItemMaterial.new(); s.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; add_child(s); return s

func _startle(v: UnitView) -> void:
	v.face = 1; var l := UI.label("!", 12, UI.GOLD, Vector2(-10, -46), 20, 1, 4); v.add_child(l)
	var a := v.create_tween(); a.tween_property(v, "lift", 7.0, 0.09); a.tween_property(v, "lift", 0.0, 0.1); a.tween_interval(0.5); a.tween_callback(l.queue_free)

func _main() -> Node: return get_tree().root.get_node("Main")

func _rate(d: int) -> void:
	rate = clampi(rate + d, 0, int(Game.meta.max_rate)); rate_l.text = "이자율 %d%%" % (rate * 2) if rate else "이자율 기본"

func _new() -> void: Game.start(rate); _main().go()

func _process(dt: float) -> void:
	t += dt; flame.frame = int(t * 10) % 8
	for i in 2: clouds[i].region_rect = Rect2(roundf(t * (5 + i * 4)) + i * 210, 0, 640, 60)
	for v: UnitView in goal:
		var dx: float = goal[v][0] - v.position.x; v.walking = absf(dx) > 0.5
		if v.walking: v.face = 1 if dx > 0 else -1; v.position.x = move_toward(v.position.x, goal[v][0], goal[v][1] * dt)
		elif crew.has(v): v.face = 1 if v.position.x < 462 else -1
