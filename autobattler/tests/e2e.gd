extends Node
## 진짜 마우스로 한 주를 도는 시험: 창단 → 의뢰 → 고용·배치 → 전투 → 정산 → 수금 → 담보물
## xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 res://tests/e2e.tscn

var m: Node
var fails := 0

func ok(c: bool, s: String) -> void:
	if not c: fails += 1; print("실패: ", s)

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func mouse(p: Vector2, down = null) -> void:
	p *= Vector2(get_window().size) / Vector2(640, 360)
	var e: InputEventMouse
	if down == null: e = InputEventMouseMotion.new()
	else: e = InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
	e.position = p; e.global_position = p; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame

func click(p: Vector2) -> void: await mouse(p); await mouse(p, true); await mouse(p, false); await wait(0.1)

func find(root: Node, txt: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if txt in b.text and b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion(): return b
	return null

func press(txt: String, t := 1.2) -> void:
	var b := find(m, txt); ok(b != null, "버튼 '%s'" % txt)
	if b: await click(b.get_global_transform_with_canvas() * (b.size / 2)); await wait(t)

func _ready() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps 와 짝
	Engine.max_fps = 0; Game.meta.runs = 0; Game.run = null
	m = load("res://main.tscn").instantiate(); get_tree().root.add_child.call_deferred(m); await wait(0.6)
	await press("새 용병단"); ok(m.screen is Tavern, "술집으로")
	await press("서명", 0.8); ok(Game.run.units.size() == 2, "창단 2명")
	for day in 3:
		await press("수락"); ok(m.screen is Field, "전장으로")
		var f: Field = m.screen; var r := Game.run
		if day == 0:
			var n := r.units.size(); r.gold = 9; f.refresh(); await click(Vector2(140, 330)); ok(r.units.size() == n + 1, "고용")
			var u: Dictionary = r.board()[0]; var from := f.to_screen(f.cell_pos(u.c, u.r) + Vector2(0, -8)); var to := f.to_screen(f.cell_pos(0, 3) + Vector2(0, -4))
			await mouse(from); await mouse(from, true); ok(f.drag != null, "집기"); await mouse(to); await mouse(to, false); ok(u.c == 0 and u.r == 3, "끌어 놓기 (%d,%d)" % [u.c, u.r])
			var g := r.gold; var k: int = r.units.size(); from = f.to_screen(f.cell_pos(0, 3) + Vector2(0, -8)); await mouse(from); await mouse(from, true); await mouse(Vector2(320, 330)); await mouse(Vector2(320, 330), false); ok(r.units.size() == k - 1 and r.gold > g, "해고")
		await press("출전!", 0.5); ok(f.fighting, "전투 시작"); f.speed = 3
		if day == 1:
			await wait(0.4); r.gold = 5; f.b.us[0].mana = 0;  # 늦게 누르면 이미 쓰러져 있을 수 있음
			await click(f.to_screen(f.view_of[f.b.us[0]].position + Vector2(0, -10))); ok(r.gold == 4 and r.bonuses == 1, "성과급 클릭 (%dG)" % r.gold); await mouse(Vector2(320, 60))
		for i in 140:  # 전투 한도 60초(배속 1) + 멈춤 연출보다 길게
			if r.phase == "settle": break
			await wait(0.5)
		ok(r.phase == "settle", "정산"); await wait(3.5)
		r.gold += 20
		await press("술집으로" if find(m, "술집으로") else "담보물")
	ok(Game.run.phase == "collect", "수금일 " + Game.run.phase)
	await press("빚 갚기", 2.6); ok(Game.run.phase == "relic", "담보물 " + Game.run.phase)
	await press("받기", 0.8); ok(Game.run.week == 2 and Game.run.relics.size() == 1, "2주차")
	var c := Run.from_dict(JSON.parse_string(JSON.stringify(Game.run.to_dict()))); ok(c.week == 2, "저장")
	print("조작 시험 통과" if fails == 0 else "조작 시험 실패 %d" % fails); get_tree().quit(1 if fails else 0)
