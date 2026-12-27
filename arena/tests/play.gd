extends Node
## 단추를 눌러 처음부터 몇 경기를 끝까지 해 본다: tests/headless.sh play <경기 수>
var main: Control
var log_ := []
func buttons(n: Node) -> Array:
	var o := []
	for c in n.get_children():
		if c.is_queued_for_deletion(): continue
		if c is Button and c.is_visible_in_tree() and not c.disabled: o.append(c)
		o.append_array(buttons(c))
	return o
func press(t: String) -> bool:
	for b in buttons(main):
		if b.text.begins_with(t): b.pressed.emit(); await wait(0.9); return true
	return false
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _ready() -> void:
	var n := int(OS.get_cmdline_user_args()[1]); Engine.time_scale = 6.0; seed(3); Game.clear()
	main = load("res://src/main.tscn").instantiate(); add_child(main); await wait(0.3)
	assert(await press("새 용병단")); assert(await press("이 용병단으로")); assert(Game.c != null and Game.has_save()); var games := 0
	while games < n and Game.c != null and Game.c.d.over == "":
		var c := Game.c; var modal: Modal = null
		for m in main.cur.get_children(): if m is Modal and not m.is_queued_for_deletion(): modal = m
		if modal != null:
			var bs := buttons(modal); bs[0].pressed.emit(); await wait(0.9); continue
		if await press("좋아"): continue
		for m in c.d.roster: if c.can_level(m): main.cur._pick(m); break
		if await press("레벨 업"): continue
		await press("시장"); for i in c.d.market.size(): if c.value(c.d.market[i]) < c.d.money - 60: main.cur._pick(c.d.market[i], "buy"); await press("고용"); break
		await press("편성"); await press("좋아"); await press("추천 배치")
		var before := [c.d.season, c.d.round, c.d.boss]; assert(await press("경기장으로")); await wait(3.0); assert(await press("경기 시작")); await press("좋아"); var t := 0.0
		while main.cur is MatchScreen and main.cur.sum.is_empty() and t < 200.0: await wait(0.5); t += 0.5
		assert(t < 200.0, "경기가 끝나지 않음"); await wait(2.0); assert(await press("계속")); games += 1; log_.append("%s→%s" % [before, [c.d.season, c.d.round, c.d.boss]])
	print("끝까지 해 봄: %d경기, " % games, " ".join(log_), " 돈 ", Game.c.d.money if Game.c != null else "-"); var d := var_to_str(Game.c.d); assert(Game.load_save() and Game.c.d.roster.size() > 0); print("저장 다시 읽기: ", "같음" if var_to_str(Game.c.d) == d else "다름"); Game.clear(); get_tree().quit()
