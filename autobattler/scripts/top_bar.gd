class_name TopBar
extends Object
## 위 줄: 주·날 · 빚 · 골드 · 유물. 화면마다 같은 자리

static func build(parent: Control, run: Run, tip: Callable) -> void:
	var old := parent.get_node_or_null("top")
	var was: int = old.get_meta("gold", run.gold) if old else run.gold
	if old: parent.remove_child(old); old.queue_free()
	var t := Control.new(); t.name = "top"; t.set_meta("gold", run.gold); parent.add_child(t); parent.move_child(t, 0)
	t.add_child(UI.panel("dark", Rect2(-3, -4, 646, 26), 4))
	# 주·날
	t.add_child(UI.label("%d주" % run.week, 12, UI.PAPER, Vector2(8, 4)))
	for i in 3:
		var on := i < run.day - 1 or run.phase == "collect"; var now := i == run.day - 1 and run.phase != "collect"
		var c := ColorRect.new(); c.position = Vector2(34 + i * 10, 7); c.size = Vector2(8, 8); c.color = Color("f5bd35") if on else (Color.WHITE if now else Color("5a4452")); t.add_child(c)
		if now: var tw := c.create_tween().set_loops(); tw.tween_property(c, "color", Color("ffb04a"), 0.5); tw.tween_property(c, "color", Color.WHITE, 0.5)
	# 빚
	var last := run.week == Run.WEEKS
	var due := run.due(); var left := 4 - run.day
	var danger := run.gold < due and not last
	t.add_child(UI.label("마지막 주 · 대공을 이기면 완제" if last else "수금 %s" % ("오늘" if run.phase == "collect" or left <= 0 else "%d일 뒤" % mini(3, left)), 9, Color("ff9a7a") if left <= 1 or last else Color("c9b49a"), Vector2(70, 6)))
	if not last:
		t.add_child(UI.coins(due, 12, Color("ff8a6a"), Vector2(130, 4)))
		var w := 70.0; var bx := 166.0
		var g := ColorRect.new(); g.position = Vector2(bx, 8); g.size = Vector2(w, 6); g.color = Color("3a2430"); t.add_child(g)
		var f := ColorRect.new(); f.position = Vector2(bx, 8); f.size = Vector2(w * clampf(float(run.gold) / maxi(1, due), 0, 1), 6); f.color = Color("d9503f") if danger else Color("7fbf45"); t.add_child(f)
		var hl := ColorRect.new(); hl.position = f.position; hl.size = Vector2(f.size.x, 2); hl.color = Color(1, 1, 1, 0.3); t.add_child(hl)
		var z := Control.new(); z.position = Vector2(66, 0); z.size = Vector2(164, 22); t.add_child(z)
		z.mouse_entered.connect(func(): tip.call(Cards.text_tip("이번 주 빚", "사흘째 정산 뒤 %dG를 갚아야 함. 모자라면 용병을 팔아 메우고, 그래도 모자라면 파산.%s" % [due, " 다음 주에는 외상 %dG가 더해짐." % run.owed_next if run.owed_next else ""], 170), Vector2(100, 24), true)); z.mouse_exited.connect(func(): tip.call(null))
	# 유물
	var x := 300.0
	for r in run.active_relics():
		var h := Control.new(); h.position = Vector2(x, 2); h.size = Vector2(16, 18); t.add_child(h)
		h.add_child(Cards.relic_icon(r, Vector2(2, 3)))
		h.mouse_entered.connect(func(): tip.call(Cards.text_tip(DB.RELICS[r].n, DB.RELICS[r].d, 140), Vector2(h.position.x - 60, 24), true)); h.mouse_exited.connect(func(): tip.call(null))
		x += 17
	# 골드
	var gold := UI.coins(run.gold, 12, UI.GOLD, Vector2(566, 4), 3); t.add_child(gold)
	if was != run.gold:
		UI.pop(gold, 1.35, 0.25); var d := UI.label("%+d" % (run.gold - was), 9, Color("9cf58a") if run.gold > was else Color("ff9a7a"), Vector2(604, 22), 0, 0, 3); t.add_child(d)
		var tw := d.create_tween(); tw.tween_property(d, "position:y", 30.0, 0.5); tw.tween_property(d, "modulate:a", 0.0, 0.3)
	var gear := UI.button("", "plain", Rect2(616, 2, 20, 18), func(): parent.get_tree().root.get_node("Main").menu(), 9, "ui/i_gear"); t.add_child(gear)
