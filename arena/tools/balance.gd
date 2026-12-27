extends SceneTree
## 밸런스·재미 지표. 실행: tools/balance.sh [경기수] [인원] [레벨]  (네 프로세스로 나눠 돌린다)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[0]); var size := int(a[1]); var lv := int(a[2]); var part := int(a[3])
	var rng := RandomNumberGenerator.new(); rng.seed = 1000 + part
	var out := {"cls": {}, "len": [], "close": 0, "turn": 0, "storm": 0, "stance": {}, "aim": {}, "n": n, "shout": 0.0}
	for i in n:
		var t := []; var st := []; var am := []
		for k in 2:
			var c := []; var front := []
			while c.size() < size:
				var x: String = Classes.HIRE[rng.randi() % Classes.HIRE.size()]
				if x in c: continue
				c.append(x)
				if Classes.LIST[x].role == "front": front.append(x)
			st.append(["charge", "even", "hold"][rng.randi() % 3]); am.append(["near", "weak", "back", "captain"][rng.randi() % 4])
			t.append(Bots.team(c, lv, rng.randi(), {"stance": st[k], "aim": am[k]})); t[k].units[0].captain = true
		var s := Bots.fight(t[0], t[1], rng.randi())
		out.len.append(s.time)
		if s.time > BattleSim.STORM: out.storm += 1
		var left := s.team_ratio(s.winner)
		if left < 0.25: out.close += 1
		var worst := 0.0
		for v in s.log_lead: worst = minf(worst, v if s.winner == 0 else -v)
		if worst < -0.12: out.turn += 1
		out.shout += s.teams[0].used + s.teams[1].used
		for k in 2:
			var w := 1 if s.winner == k else 0
			for u in s.units:
				if u.team != k or u.life >= 0.0 or u.cls == "skeleton": continue
				var d: Dictionary = out.cls.get_or_add(u.cls, {"n": 0, "w": 0, "dmg": 0.0, "kill": 0})
				d.n += 1; d.w += w; d.dmg += u.dealt + u.healed; d.kill += u.kills
			for q in [["stance", st[k]], ["aim", am[k]]]:
				var d: Array = out[q[0]].get_or_add(q[1], [0, 0]); d[0] += 1; d[1] += w
		s.close()
	print("JSON", JSON.stringify(out)); quit()
