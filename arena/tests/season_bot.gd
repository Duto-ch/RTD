extends Node
## 시즌 봇 — 구단 운영을 끝까지 해 보고 난이도 곡선을 잰다: tests/headless.sh season_bot <판 수> <솜씨 0~2> [씨앗]
## 솜씨 0 = 아무렇게나, 1 = 돈 생기면 좋은 용병을 사고 훈련, 2 = 상대를 보고 태세까지 모의전으로 고름
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var n := int(a[1]); var skill := int(a[2]); var base := int(a[3]) if a.size() > 3 else 1
	for i in n:
		var c := play(base * 1000 + i, skill)
		print("판 %d %s 시즌 %d 리그 %d 돈 %d 승 %d 패 %d | %s" % [i, c.d.over, c.d.season, c.d.league + 1, c.d.money, c.d.stats.win, c.d.stats.loss, " ".join(c.d.log)])
	get_tree().quit()

func play(seed_: int, skill: int) -> Career:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	var c := Career.new().start("봇", "teal", Classes.HIRE[rng.randi() % 18], seed_); var games := 0
	while c.d.over == "" and games < 90:
		games += 1
		if c.d.event != "": var e := c.event(); c.apply(e.a[1] if rng.randf() < 0.5 else e.b[1])
		manage(c, skill, rng)
		if c.lineup().size() != c.size() or c.by_id(c.d.captain).get("slot", -1) < 0: print("편성 오류 ", c.lineup().size(), "/", c.size())
		var L: int = c.d.league; var boss: bool = c.d.boss; var s := c.make_battle()
		var shouted := 0.0
		while s.winner < 0 and s.time < 150.0:
			s.step(); s.events.clear()
			if skill > 0 and s.time - shouted > 1.0 and s.teams[0].cheer >= 100.0: shouted = s.time; s.shout(0, "focus" if s.time < 12.0 else ("brace" if s.team_ratio(0) < s.team_ratio(1) else "charge"))
		var r := c.settle(s); s.close(); c.d.log.append("%d%s%s" % [L + 1, "B" if boss else "", "o" if r.win else "x"])
		if r.has("relics") and not r.relics.is_empty(): c.d.relics[r.relics[0]] = true
	return c

func manage(c: Career, skill: int, rng: RandomNumberGenerator) -> void:
	for m in c.d.roster:
		while c.can_level(m): c.level_up(m, c.draw_perks(m)[rng.randi() % 3 if m.level + 1 < 5 else 0])
	if skill > 0:
		for k in 3:
			var best := -1; var gain := 0.0; var l = c.d.roster.duplicate(); l.sort_custom(func(x, y): return c.power(x) < c.power(y)); var worst: Dictionary = l[0]
			for i in c.d.market.size():
				var m: Dictionary = c.d.market[i]; var g := c.power(m) - (c.power(worst) if c.d.roster.size() > c.size() + 1 else 0.6)
				if c.value(m) <= c.d.money - c.wages() * 0.5 and g > gain + 0.02: best = i; gain = g
			if best < 0: break
			if c.d.roster.size() > c.size() + 1: c.sell(worst.uid)
			c.buy(best)
		var t := c.lineup().filter(func(m): return m.level < 5)
		if not t.is_empty() and c.d.money > 180 + 60 * c.d.league: c.train(t[rng.randi() % t.size()].uid)
	c.auto_slots()
	if skill > 1:
		var bestv := -1.0; var pick := ["even", "near"]
		for st in ["charge", "even", "hold"]:
			for aim in ["near", "weak", "back"]:
				c.d.stance = st; c.d.aim = aim; var o := Career.odds(c.my_team(), c.opponent(), 5, 99)
				if o > bestv: bestv = o; pick = [st, aim]
		c.d.stance = pick[0]; c.d.aim = pick[1]
