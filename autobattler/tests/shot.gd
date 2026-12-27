extends Node
## 화면 찍기: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/shot.tscn -- <장면> <폴더>
## 장면: title start contract prep tip battle settle collect relic clear over — 쉼표로 여러 개

var out := "/tmp"
var m: Node

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[1]; seed(7)
	RenderingServer.render_loop_enabled = false
	Game.meta.music = 0.0; Game.meta.sfx = 0.0; Sfx.apply_volume()
	m = load("res://main.tscn").instantiate(); get_tree().root.add_child.call_deferred(m)
	await get_tree().create_timer(0.6).timeout
	for s in a[0].split(","): await call("_" + s)
	get_tree().quit()

func snap(n: String, wait := 0.8) -> void:
	RenderingServer.render_loop_enabled = false  # 기다리는 동안 안 그림 — shot.sh 의 --fixed-fps 와 짝, GPU 입자를 쓰게 되면 지울 것
	await get_tree().create_timer(wait, true, false, true).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n]); _audit(n)

## 주어진 주까지 봇이 만든 판
func mk(week: int, seed_ := 5) -> Run:
	var r := Run.create(seed_)
	r.pick_start(0)
	while r.week < week and r.phase not in ["over", "clear"]:
		match r.phase:
			"contract": r.choose(1)
			"prep": r.gold += 8; Bot.shop(r, false); Bot.arrange(r, r.contract.foes, 4); var b := r.make_battle(); b.run(); r.settle(b)
			"settle": r.after_settle()
			"collect": r.gold = maxi(r.gold, r.due()); r.pay_debt()
			"relic": r.pick_relic(0)
			"guest": r.guest_refuse()
	while r.phase != "contract": r.pick_relic(0)
	Game.run = r; return r

func _cutin() -> void:
	var r := mk(5); r.choose(1); Bot.swap_in(r); m.go(); await get_tree().create_timer(1.2).timeout
	var f: Field = m.screen; f.start_battle(); var u: Battle.U = f.b.us.filter(func(x): return x.side == 0 and DB.UNITS[x.id].t == 4)[0]
	f._cutin(u); await snap("cutin", 0.4); m.help(); await snap("help", 0.6); m.over.get_node("help").queue_free() if m.over.has_node("help") else m.go()

func _encore() -> void:
	var r := mk(3); r.choose(0); Bot.swap_in(r); r.gold = 12; m.go(); await get_tree().create_timer(1.2).timeout
	var f: Field = m.screen; f.speed = 3; f.start_battle()
	while r.phase != "settle": await get_tree().create_timer(0.3).timeout
	await snap("encore", 5.0); f.done.emit() if not r.encore() else m.go(); await snap("encore_b", 1.6)

## 성과급: 전투 중 용병을 골라 돈을 준 순간
func _bonus() -> void:
	var r := mk(5); r.choose(1); Bot.swap_in(r); r.gold = 12; m.go(); await get_tree().create_timer(1.2).timeout
	var f: Field = m.screen; f.start_battle(); await get_tree().create_timer(3.0).timeout
	var u: Battle.U = f.b.us[1]; u.mana = 0; get_viewport().warp_mouse(f.to_screen(f.view_of[u].position + Vector2(0, -10)) * 2); await snap("bonus", 0.15); f._pay_bonus(u); await snap("bonus_b", 0.12)

func _title() -> void: Game.run = null; m.go(); await snap("title", 2.6); await snap("title_b", 6.3); await snap("title_c", 1.4)
func _start() -> void: Game.run = Run.create(3); m.go(); await snap("start", 1.8)
func _contract() -> void: mk(3); m.go(); await snap("contract", 2.0)
func _prep() -> void:
	var r := mk(4); r.choose(1); r.gold = 23; Bot.swap_in(r); Bot.arrange(r, r.contract.foes, 8); m.go(); await snap("prep", 1.6)
func _maps() -> void:
	var i := 0
	for k in DB.MAPS:
		var r := mk(3 + i % 3); i += 1; var c: Dictionary = r.contracts[0]; c.map = k
		for t in DB.THEMES: if t.get("map", "") == k: c.n = t.n; c.foes = t.foes.map(func(f): return {k = f, c = randi() % 3, r = t.foes.find(f) % 4, hp = 1.6, atk = 1.0})
		r.choose(0); Bot.arrange(r, c.foes, 6); m.go(); await snap("map_%s_n" % (k if k else "field"), 1.1); await snap("map_" + (k if k else "field"), 1.6)
		m.screen.start_battle(); await snap("map_%s_b" % (k if k else "field"), 2.4)
func _early() -> void:
	Game.meta.runs = 0
	var r := mk(1); r.choose(1); m.go(); await snap("early", 1.6)
func _tip() -> void:
	await _prep(); var f: Field = m.screen; var u: Dictionary = f.run.board()[1]
	f.set_process(false); f.hover_uid = u.uid; f.grid.queue_redraw(); f._tip(Cards.unit_tip(u.id, u.star, f.run), f.views[u.uid].position + f.world.position); await snap("tip", 0.5)
func _battle() -> void:
	var r := mk(5); r.choose(1); Bot.swap_in(r); m.go(); await get_tree().create_timer(1.2).timeout
	m.screen.start_battle()
	for i in 7: await snap("battle%d" % i, 1.0)
func _film() -> void:  # 0.1초 간격 연속 장면
	var r := mk(4); r.choose(1); Bot.swap_in(r); m.go(); await get_tree().create_timer(1.2).timeout
	m.screen.start_battle(); await get_tree().create_timer(2.6).timeout
	for i in 16: await snap("film%02d" % i, 0.034)
func _skills() -> void:  # 높은 등급 이펙트 보기: 여섯 명씩 차례로 스킬
	var ids := DB.UNITS.keys().filter(func(k): return DB.UNITS[k].t >= 3)
	for g in range(0, ids.size(), 4):
		var r := mk(5); r.choose(1); r.units.clear(); r.slots = 9
		for i in 4:
			if g + i < ids.size(): r.units.append({uid = 900 + i, id = ids[g + i], star = 2, c = 0 if DB.CLS[DB.UNITS[ids[g + i]].c].rng > 60 else 2, r = i})
		m.go(); await get_tree().create_timer(1.2).timeout
		var f: Field = m.screen; f.start_battle(); for u in f.b.us: if u.side == 0: u.mana = u.mmax; u.mhp *= 3; u.hp = u.mhp / 2; if u.side == 1: u.mhp *= 5; u.hp = u.mhp
		for i in 3: await snap("sk%d_%d" % [g / 4, i], 1.55 if i == 0 else 0.5)
func _final() -> void:
	var r := mk(7); r.day = 3; r.new_day(); m.go(); await snap("final_c", 1.6)
	r.choose(0); Bot.swap_in(r); m.go(); await get_tree().create_timer(1.2).timeout
	m.screen.start_battle(); await snap("final0", 0.9)
	for i in 5: await snap("final%d" % (i + 1), 1.9)
func _guest() -> void:
	var r := mk(3)
	for k in ["trainer", "forger", "pawn", "seer"]:
		r.week = 3; r.gold = 30; r.met = DB.GUESTS.keys().filter(func(x): return x != k); r._invite(); m.go(); await snap("guest_" + k, 1.8)
func _sky() -> void:
	var r := mk(3); r.day = 1; r.new_day()
	for k in DB.SKIES:
		for i in 3: r.contracts[i].sky = k
		if k == "fog": r.phase = "contract"; m.go(); await snap("sky_card", 1.6)
		r.choose(2); m.go(); await snap("sky_" + k, 1.8)
		if k == "moon": m.screen.start_battle(); await snap("sky_night", 2.6)
func _loan() -> void: await _prep(); m.screen._do_borrow(); await snap("loan", 0.9); m.screen.start_battle(); m.help(); await snap("help", 0.6)
func _codex() -> void:
	var i := 0
	for k in DB.UNITS: i += 1; if i % 3: Game.meta.seen[k] = 1 + i % 3
	m.swap(Codex.new()); await snap("codex", 1.4)
func _boss() -> void:
	var r := mk(4); r.day = 3; r.new_day(); r.choose(2); Bot.swap_in(r); m.go(); await get_tree().create_timer(1.2).timeout
	m.screen.start_battle()
	for i in 6: await snap("boss%d" % i, 0.5 if i < 3 else 1.6)
func _settle() -> void:
	var r := mk(3); r.choose(0); Bot.swap_in(r); m.go(); await get_tree().create_timer(1.2).timeout
	var f: Field = m.screen; f.start_battle(); f.speed = 3
	for i in 60:
		await get_tree().create_timer(0.5, true, false, true).timeout
		if f.b.over: break
	await snap("settle", 5.0)
func _collect() -> void: var r := mk(3); r.day = 3; r._next_day(); r.gold = r.due() + 4; m.go(); await snap("collect", 1.8)
func _short() -> void: var r := mk(3); r.day = 3; r._next_day(); r.gold = 9; m.go(); await snap("short", 1.8)
func _relic() -> void: var r := mk(3); r.day = 3; r._next_day(); r.gold = 90; r.pay_debt(); m.go(); await snap("relic", 1.8)
func _clear() -> void: var r := mk(5); r.phase = "clear"; m.go(); await snap("clear", 2.2)
func _over() -> void: var r := mk(3); r.phase = "over"; m.go(); await snap("over", 1.8)

## 단추끼리 겹치거나 글자가 판 밖으로 넘치면 알림 (화면을 찍을 때마다)
func _audit(shot: String) -> void:
	var bs := get_tree().root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
	for i in bs.size(): for j in range(i + 1, bs.size()):
		if bs[i].get_parent() == bs[j].get_parent() and bs[i].get_rect().grow(-1).intersects(bs[j].get_rect().grow(-1)): print("화면 점검 %s: 단추 겹침 '%s' / '%s'" % [shot, bs[i].text, bs[j].text])
	for b in bs:
		var need: float = b.get_theme_font("font").get_string_size(b.text, 0, -1, b.get_theme_font_size("font_size")).x
		if need > b.size.x - 4: print("화면 점검 %s: 단추 글자 넘침 '%s'" % [shot, b.text])
	for l in get_tree().root.find_children("*", "Label", true, false):
		var p: Node = l.get_parent()
		if not l.is_visible_in_tree() or not p is Panel or l.text == "": continue
		var w: float = l.size.x if l.autowrap_mode else l.get_minimum_size().x
		var x: float = l.position.x + ((l.size.x - w) / 2 if l.horizontal_alignment == 1 else l.size.x - w if l.horizontal_alignment == 2 else 0.0)
		if x < -1 or x + w > p.size.x + 1 or l.position.y + l.get_minimum_size().y > p.size.y + 3: print("화면 점검 %s: 글자 넘침 '%s'" % [shot, l.text.left(30)])
