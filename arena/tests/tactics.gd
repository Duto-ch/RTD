extends Node
## 전술이 정말 결과를 바꾸는가: 같은 두 팀으로 태세·목표 12가지와 자리 배치를 바꿔 승률 차이를 잰다. tests/headless.sh tactics <대진 수> <씨앗>
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var rng := RandomNumberGenerator.new(); rng.seed = int(a[2]); var N := 8
	for k in int(a[1]):
		var t := []
		for s in 2:
			var c := []
			while c.size() < 5: c.append(Classes.HIRE[rng.randi() % 18])
			t.append(Bots.team(c, 3, rng.randi(), {"stance": ["charge", "even", "hold"][rng.randi() % 3], "aim": ["near", "weak", "back", "captain"][rng.randi() % 4]} if s == 1 else {})); t[s].units[0].captain = true
		var base := rate(t[0], t[1], N); var best := 0.0; var worst := 1.0; var name_ := ""
		for st in ["charge", "even", "hold"]:
			for am in ["near", "weak", "back", "captain"]:
				t[0].stance = st; t[0].aim = am; var w := rate(t[0], t[1], N); worst = minf(worst, w)
				if w > best: best = w; name_ = st + "/" + am
		t[0].stance = "even"; t[0].aim = "near"; for m in t[0].units: m.slot = (2 - m.slot / 4) * 4 + m.slot % 4
		print("T %.2f %.2f %.2f %.2f %s" % [base, worst, best, rate(t[0], t[1], N), name_])
	get_tree().quit()
func rate(x: Dictionary, y: Dictionary, n: int) -> float: return Career.odds(x, y, n, 500)
