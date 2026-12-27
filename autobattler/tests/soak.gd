extends Node
## 내구 시험: 봇이 진짜 화면을 거쳐 한 판을 끝까지 돈다. 오류는 로그의 SCRIPT ERROR 로 본다
## godot --headless --fixed-fps 60 --path . res://tests/soak.tscn -- <시드> <날마다 얹을 골드> <이자율>

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0]))
	var m: Node = load("res://main.tscn").instantiate(); get_tree().root.add_child.call_deferred(m)
	await _w(0.5)
	Game.run = Run.create(int(a[0]), int(a[2])); var r := Game.run; Game.meta.speed = 3; m.go(); await _w(1.0)
	var seen := {}
	for guard in 400:
		seen[r.phase] = 1
		match r.phase:
			"start": r.pick_start(0); m.screen.show_phase(); await _w(0.3)
			"contract": r.choose(r.rng.randi() % r.contracts.size()); m.screen.done.emit(); await _w(1.0)
			"guest":
				m.screen.ui.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("거래") or b.text == "거절").filter(func(b): return not b.disabled)[0].pressed.emit(); await _w(0.4)
				if r.phase == "guest": m.screen.show_phase(); continue
				m.screen.show_phase(); await _w(0.3)
			"prep":
				var f: Field = m.screen; r.gold += int(a[1])
				if r.can_borrow() and r.rng.randf() < 0.4: f._do_borrow()
				for i in 6: f._do_buy(r.rng.randi() % r.shop.size()); f._do_reroll(); await _w(0.1)
				f._do_level(); Bot.shop(r, false); Bot.arrange(r, r.contract.foes, 3); f.refresh(); await _w(0.3)
				f.start_battle()
				while r.phase == "prep":
					if r.rng.randf() < 0.3 and not f.b.over: f._pay_bonus(f.b.us[0])
					await _w(0.5)
				await _w(3.0); var s: Settle = m.screen.get_child(-1)
				if r.can_encore() and r.rng.randf() < 0.5: s.again.emit()
				else: s.closed.emit()
				await _w(1.0)
			"collect":
				while r.gold < r.due() and r.units.size() > 1: r.sell(r.units[-1].uid)
				if r.gold < r.due(): r.bankrupt(); m.go(); await _w(1.0)
				else: m.screen._pay(); await _w(3.0)
			"relic": r.pick_relic(0); m.screen.show_phase(); await _w(0.4)
			"over", "clear": break
	await _w(3.0)
	print("내구 시험: %d주 %s · 승 %d 패 %d · 거친 단계 %s · 화면 %s" % [r.week, r.phase, r.log_.wins, r.log_.losses, seen.keys(), m.screen.get_script().get_global_name()])
	get_tree().quit()

func _w(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout
