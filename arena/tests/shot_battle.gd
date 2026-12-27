extends Node
## 전투 화면 찍기: tests/view.sh shot_battle <폴더> <경기장> <씨앗> <시각들,...>
func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1); var rng := RandomNumberGenerator.new(); rng.seed = int(a[2]); var t := []
	for k in 2:
		var c := []
		while c.size() < 5: var x: String = Classes.HIRE[rng.randi() % 18]; if not x in c: c.append(x)
		if a.size() > 4 and k == 1: c = [a[4], "guard"]
		t.append(Bots.team(c, 4, rng.randi())); t[k].units[0].captain = true
		if a.size() > 4 and k == 1: t[k].units[0].hp_mul = 1.6
		var i := 0
		for m in t[k].units: m.name = ["하루", "미나", "도치", "루카", "보리", "세나", "카이", "토토", "니코", "엘"][k * 5 + i]; i += 1
	var v := BattleView.new(); add_child(v); v.begin(BattleSim.new().setup(t[0], t[1], int(a[2])), {"arena": a[1], "clubs": ["teal", "coral"], "names": ["새벽 용병단", "붉은 이빨"], "boss": a.size() > 4, "hint": OS.has_environment("HINT")})
	var n := 0; var last := 0.0
	for s in a[3].split(","): await load("res://tests/run.gd").shoot(self, float(s) - last, "%s/b_%s_%d.png" % [a[0], a[1], n]); last = float(s); n += 1
	print("찍음 ", n, " 시각 ", v.sim.time); get_tree().quit()
