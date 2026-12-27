extends Node
## 전투 규칙 검사 + 지표. 실행: tests/headless.sh sim_test
func _ready() -> void:
	var fails := 0
	# 같은 씨앗 = 같은 결과
	var r := []
	for i in 2:
		var s := Bots.fight(Bots.team(["guard", "sword", "archer", "priest"], 3, 7), Bots.team(["hammer", "rogue", "pyro", "bard"], 3, 8), 42)
		r.append([s.winner, s.time, s.units.map(func(u): return snappedf(u.hp, 0.01))])
	if str(r[0]) != str(r[1]): fails += 1; print("FAIL 결정성")
	# 모든 직업·비기·우두머리가 오류 없이 끝까지 싸우고 필살을 쓴다
	for c in Classes.LIST:
		if Classes.LIST[c].skill == "": continue
		var casts := 0
		for k in 4:
			var a := Bots.team([c, "guard", "archer"], 5, 11 + k); a.units[0].perks = ["x_" + c, "ready", "flow", "undying"]
			var s := BattleSim.new().setup(a, Bots.team(["sword", "spear", "cryo"], 4, 31 + k), k)
			while s.winner < 0 and s.time < 120.0:
				s.step()
				for e in s.events: if e.k == "cast" and e.u.cls == c: casts += 1
				s.events.clear()
			if s.winner < 0: fails += 1; print("FAIL 끝나지 않음 ", c)
			for u in s.units: if is_nan(u.pos.x) or BattleSim.clamp_field(u.pos).distance_to(u.pos) > 1.0: fails += 1; print("FAIL 자리 ", c, u.pos)
			s.close()
		if casts == 0: fails += 1; print("FAIL 필살 안 씀 ", c)
	print("전투 검사: ", "통과" if fails == 0 else "%d개 실패" % fails); get_tree().quit(fails)
