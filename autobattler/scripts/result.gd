class_name Result
extends Node2D
## 파산 또는 완제

var run: Run
func _init(r: Run) -> void: run = r

func _ready() -> void:
	var clear := run.phase == "clear"
	for n in ["title", "", "title_hill"] if clear else ["tavern"]:
		if n == "": _split_moon(); continue
		var bg := Sprite2D.new(); bg.centered = false; bg.texture = load("res://assets/bg/%s.png" % n); bg.modulate = Color.WHITE if clear else Color(0.4, 0.36, 0.5); add_child(bg)
	add_child(Ambient.new("tavern"))
	var row := Node2D.new(); add_child(row)
	var team := run.units
	for i in team.size():
		var v := UnitView.new("char:" + team[i].id); v.position = Vector2(270 + (i - (team.size() - 1) / 2.0) * minf(38, 480.0 / team.size()), 336); row.add_child(v)
		if clear: var tw := v.create_tween().set_loops(); tw.tween_interval(0.1 * i); tw.tween_callback(v.hop.bind(12.0, 0.4)); tw.tween_interval(0.9)
	var g := UnitView.new(DB.FOES.baron.spr); g.face = -1; g.position = Vector2(590, 300); add_child(g)
	var b := UI.panel("bubble", Rect2(478, 208, 116, 20), 4); b.add_child(UI.label("내, 내 장부가...!" if clear else "짐은 두고 나가게.", 9, UI.INK, Vector2(0, 4), 116, 1)); add_child(b); UI.pop(b, 0.6, 0.6)
	Sfx.music(""); Sfx.play("clear" if clear else "lose")
	var p := UI.panel("paper", Rect2(200, 40, 240, 240), 6); add_child(p); UI.pop(p, 0.8, 0.35)
	p.add_child(UI.label("완 제" if clear else "파 산", 28, Color("c8322a") if not clear else Color("a8671a"), Vector2(0, 12), 240, 1))
	p.add_child(UI.label("빚 문서를 불태우고 자유로워진 용병단" if clear else "%d주 만에 문을 닫은 용병단" % run.week, 9, UI.SUB, Vector2(0, 48), 240, 1))
	var y := 72.0
	for l in [["승리 / 패배", "%d / %d" % [run.log_.wins, run.log_.losses]], ["번 돈", "%dG" % run.log_.earned], ["갚은 빚", "%dG" % run.log_.paid], ["처치", "%d" % run.log_.kills], ["이자율", "%d%%" % (run.rate * 2)]]:
		p.add_child(UI.label(l[0], 11, UI.SUB, Vector2(34, y))); p.add_child(UI.label(l[1], 11, UI.INK, Vector2(110, y), 96, 2)); y += 17
	if clear and run.rate < 8: p.add_child(UI.label("이자율 %d%% 열림" % ((run.rate + 1) * 2), 11, Color("6a3fa8"), Vector2(0, y + 2), 240, 1))
	var m := get_tree().root.get_node("Main")
	p.add_child(UI.button("새 용병단", "gold", Rect2(20, 200, 96, 28), func(): Game.start(run.rate); m.go())); p.add_child(UI.button("처음으로", "plain", Rect2(124, 200, 96, 28), func(): Game.run = null; Game.save(); m.go()))
	if clear: for i in 5: get_tree().create_timer(0.4 + i * 0.5).timeout.connect(func(): if is_inside_tree(): Fx.play(row, "firework", Vector2(randf_range(80, 560), randf_range(60, 160)), 0.9))

## 제목 화면의 금화 달이 두 쪽으로 갈라진다
func _split_moon() -> void:
	for i in 2:
		var h := Sprite2D.new(); h.texture = load("res://assets/bg/title_moon.png"); h.region_enabled = true; h.region_rect = Rect2(106 * i, 0, 106, 212); h.offset.x = -53 + 106 * i; h.position = Vector2(520, 104); add_child(h)
		var tw := h.create_tween(); tw.tween_interval(0.7)
		if i: tw.tween_callback(func(): Sfx.play("boom"))
		tw.tween_property(h, "position:x", 520.0 - 9 + 18 * i, 0.12); tw.parallel().tween_property(h, "rotation", -0.07 + 0.14 * i, 0.12)
		tw.tween_property(h, "position", Vector2(520 - 30 + 60 * i, 140), 9.0).set_trans(Tween.TRANS_SINE); tw.parallel().tween_property(h, "rotation", -0.24 + 0.48 * i, 9.0)
