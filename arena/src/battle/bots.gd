class_name Bots
## 화면 없이 붙여 보는 도구 (테스트·밸런스·재미 지표). 게임의 상대 구단도 formation() 으로 자리를 잡는다
static func formation(units: Array) -> Array:
	## 역할에 맞는 줄에 고르게 세운다
	var used := {}
	for m in units:
		var role: String = Classes.LIST[m.cls].role; var col: int = {"front": 0, "dive": 1, "support": 2, "back": 2}[role]
		for k in 12:
			var row: int = [1, 2, 0, 3][k % 4]; @warning_ignore("integer_division") var slot := ((col + k / 4) % 3) * 4 + row
			if not used.has(slot): used[slot] = true; m.slot = slot; break
	return units

static func team(cls: Array, level: int, seed_: int, extra := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_; var us := []
	for c in cls:
		var p := []
		for l in range(2, level + 1): p.append(Perks.draw(rng, c, p, l)[rng.randi() % 3 if l < 5 else 0])
		us.append({"cls": c, "level": level, "perks": p})
	var t := {"units": formation(us), "stance": "even", "aim": "near"}; t.merge(extra, true); return t

static func fight(a: Dictionary, b: Dictionary, seed_: int) -> BattleSim:
	var s := BattleSim.new().setup(a, b, seed_)
	while s.winner < 0 and s.time < 150.0: s.step(); s.events.clear()
	return s
