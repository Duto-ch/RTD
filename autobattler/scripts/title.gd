class_name Title
extends Node2D
## 첫 화면: 성이 보이는 들판을 용병들이 행진

var parade: Array[UnitView] = []
var rate := 0
var rate_l: Label

func _ready() -> void:
	var bg := Sprite2D.new(); bg.centered = false; bg.texture = load("res://assets/bg/title.png"); add_child(bg)
	add_child(Ambient.new("spring"))
	var row := Node2D.new(); row.y_sort_enabled = true; add_child(row)
	var ids := DB.UNITS.keys(); ids.shuffle()
	for i in 11:
		var v := UnitView.new("char:" + ids[i]); v.position = Vector2(30 + i * 58 + randf_range(-10, 10), 296 + (i * 37) % 50); v.walking = true; v.face = 1; row.add_child(v); parade.append(v)
	var g := UnitView.new(DB.FOES.baron.spr); g.position = Vector2(-40, 330); g.walking = true; g.face = 1; row.add_child(g); parade.append(g)  # 빚 받으러 뒤쫓는 대금업자
	var bub := UI.panel("bubble", Rect2(-112, -62, 96, 20), 4); bub.add_child(UI.label("이보게, 이자는?", 9, UI.INK, Vector2(0, 4), 96, 1)); g.add_child(bub)
	var bt := bub.create_tween().set_loops(); bt.tween_property(bub, "modulate:a", 1.0, 0.1); bt.tween_interval(2.6); bt.tween_property(bub, "modulate:a", 0.0, 0.2); bt.tween_interval(3.0)
	var logo := Sprite2D.new(); logo.texture = UI.tex("logo"); logo.position = Vector2(196, 70); add_child(logo)
	var tw := logo.create_tween().set_loops(); tw.tween_property(logo, "position:y", 67.0, 1.4).set_trans(Tween.TRANS_SINE); tw.tween_property(logo, "position:y", 73.0, 1.4).set_trans(Tween.TRANS_SINE)
	add_child(UI.label("빚으로 차린 용병단, 7주 안에 완제하라", 11, UI.PAPER, Vector2(66, 116), 260, 1, 4))
	var c := Control.new(); add_child(c)
	var y := 146.0
	if Game.run: c.add_child(UI.button("이어하기  %d주 %d일" % [Game.run.week, maxi(1, Game.run.day)], "green", Rect2(116, y, 160, 32), func(): _main().go(), 12)); y += 38
	c.add_child(UI.button("새 용병단", "gold", Rect2(116, y, 160, 32), _new, 12)); y += 38
	rate = int(Game.meta.max_rate)
	if rate > 0:
		c.add_child(UI.button("◀", "plain", Rect2(116, y, 22, 24), func(): _rate(-1)))
		rate_l = UI.label("", 11, UI.PAPER, Vector2(138, y + 5), 116, 1, 4); c.add_child(rate_l)
		c.add_child(UI.button("▶", "plain", Rect2(254, y, 22, 24), func(): _rate(1))); _rate(0); y += 30
	for q in [["용병 명부", 116, 62, func(): _main().swap(Codex.new())], ["도움말", 182, 45, func(): _main().help()], ["설정", 231, 45, func(): _main().menu()]]:
		c.add_child(UI.button(q[0], "plain", Rect2(q[1], y, q[2], 24), q[3], 9))
	var m := Game.meta
	c.add_child(UI.label("최고 %d주 · 완제 %d번" % [m.best_week, m.clears] if m.runs > 0 else "", 9, UI.PAPER, Vector2(8, 344), 0, 0, 4))
	Sfx.music("title")

func _main() -> Node: return get_tree().root.get_node("Main")

func _rate(d: int) -> void:
	rate = clampi(rate + d, 0, int(Game.meta.max_rate)); rate_l.text = "이자율 %d%%" % (rate * 2) if rate else "이자율 기본"

func _new() -> void: Game.start(rate); _main().go()

func _process(dt: float) -> void:
	for v in parade:
		v.position.x += 34 * dt
		if v.position.x > 690: v.position.x = -40
