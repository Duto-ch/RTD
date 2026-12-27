class_name Bot
extends RefCounted
## 밸런스 봇. casual = 눈에 보이는 대로 사고 자동 배치, skilled = 의뢰를 미리 재 보고 자리를 바꿔 본다

static func sim(r: Run, foes: Array, n := 2) -> float:
	var s := 0.0
	for i in n:
		var b := Battle.new(); b.setup(r.board(), foes, r.relics, 1000 + i, r.max_slots()); b.run()
		s += 1.0 if b.win else 0.5 * b.kill_ratio()
	return s / n

static func value(r: Run, id: String) -> float:
	var d: Dictionary = DB.UNITS[id]
	var own := r.units.filter(func(u): return u.id == id and u.star < 3).size()
	var v: float = DB.TIER_MUL[d.t] * 10
	v += own * 7
	var fac := 0
	for u in r.board(): if DB.UNITS[u.id].f == d.f and u.id != id: fac += 1
	v += fac * 2.0
	return v

static func shop(r: Run, skilled: bool) -> void:
	for guard in 40:
		var reserve := maxi(0, r.due() - (3 - r.day) * int(Run.PAY[r.week] * 0.75)) if r.week < 7 else 0
		if r.week == 7 and r.day == 3: reserve = 0
		var spare := r.gold - reserve
		if r.level_cost() > 0 and spare >= r.level_cost() + 1 and r.units.size() >= r.max_slots():
			r.level_up(); continue
		# 약한 대기 용병 팔기
		if r.bench().size() >= 6:
			var w := r.bench(); w.sort_custom(func(a, b): return value(r, a.id) * a.star < value(r, b.id) * b.star); r.sell(w[0].uid); continue
		var best := -1; var bv := 0.0
		for i in r.shop.size():
			if r.can_buy(i) != "" or DB.COST[DB.UNITS[r.shop[i]].t] > spare: continue
			var v := value(r, r.shop[i])
			var need := 9.0 if r.units.size() < r.max_slots() else 16.0
			if v > need and v > bv: bv = v; best = i
		if best >= 0: r.buy(best); swap_in(r); continue
		if spare >= (4 if skilled else 6) and r.rerolls < 6: r.reroll(); continue
		break
	swap_in(r)

## 대기석에 더 센 용병이 있으면 필드와 바꿈
static func swap_in(r: Run) -> void:
	r.auto_place()
	for u in r.bench():
		var weak = null
		for v in r.board(): if weak == null or r.power(v) < r.power(weak): weak = v
		if weak and r.power(u) > r.power(weak) * 1.05 and not r.board().any(func(x): return x.id == u.id):
			r.move(u.uid, weak.c, weak.r)

static func arrange(r: Run, foes: Array, tries: int) -> void:
	var cur := sim(r, foes) * 100 + r.formation_score() * 0.3
	for i in tries:
		var b := r.board(); var u: Dictionary = b[r.rng.randi() % b.size()]
		var oc: int = u.c; var orr: int = u.r
		var c := r.rng.randi() % 3; var q := r.rng.randi() % 4
		if c == oc and q == orr: continue
		r.move(u.uid, c, q)
		var s := sim(r, foes) * 100 + r.formation_score() * 0.3
		if s >= cur: cur = s
		else: r.move(u.uid, oc, orr)

## 밀리면 성과급을 주는 초보 (2초마다 살핀다, 한 전투에 많아야 3번)
static func tip(r: Run, b: Battle) -> void:
	var left := func(s: int) -> float: return b.us.reduce(func(n, u): return n + (u.hp if u.side == s and u.alive else 0.0), 0.0)
	while not b.over:
		b.tick()
		if int(b.t / Battle.DT) % 40 != 0 or r.bonuses >= 3 or left.call(0) > left.call(1): continue
		var a := b.us.filter(func(u): return u.side == 0 and u.alive and u.mana < u.mmax * 0.6 and u.cast < 0)
		a.sort_custom(func(x, y): return DB.UNITS[x.id].t * x.star > DB.UNITS[y.id].t * y.star)
		if a: r.pay_bonus(a[0])

static func play(seed_: int, level: String, rate: int) -> Run:
	var r := Run.create(seed_, rate); var sk := level == "skilled"
	r.pick_start(0)
	var guard := 0; var sure := false  # gambler: 넉넉히 이긴 날 연장전을 거는 초보
	while r.phase not in ["over", "clear"] and guard < 200:
		guard += 1
		match r.phase:
			"contract":
				var bi := 0; var be := -1.0
				for i in r.contracts.size():
					var c: Dictionary = r.contracts[i]
					var p: float
					if sk: p = sim(r, c.foes)
					else: p = [0.95, 0.75, 0.5][c.risk]  # 초보는 대충 보통을 고른다
					var e: float = p * c.pay + (5.0 if c.extra != "" and p > 0.7 else 0.0)
					if e > be: be = e; bi = i
				r.choose(bi)
			"guest":
				if r.gold < r.guest.cost + 4 or r.guest_take() == "": r.guest_refuse()
			"prep":
				if level == "debtor" and r.day == 1: r.borrow()  # 외상을 늘 쓰는 초보
				shop(r, sk)
				if sk: arrange(r, r.contract.foes, 10)
				var b := r.make_battle()
				if level == "tipper": tip(r, b)
				b.run(); r.settle(b); sure = b.us.filter(func(u): return u.side == 0 and u.alive).size() >= r.board().size() * 0.7
			"settle":
				if r.can_encore() and (sure if level == "gambler" else sk and sim(r, r.encore_foes(), 4) > 0.95): r.encore()
				else: r.after_settle()
			"collect":
				while r.gold < r.due() and r.units.size() > 1:
					var w := r.units.duplicate(); w.sort_custom(func(a, b): return r.power(a) - (0.0 if a.c >= 0 else 9.0) < r.power(b) - (0.0 if b.c >= 0 else 9.0)); r.sell(w[0].uid)
				if not r.pay_debt(): r.bankrupt()
			"relic": r.pick_relic(r.rng.randi() % r.offers.size())
	return r

static func report(n: int, level: String, rate: int, seed0: int) -> void:
	var weeks := {}; var wins := 0; var clears := 0; var gold := []; var win_by := {}; var t0 := Time.get_ticks_msec()
	for i in n:
		var r := play(seed0 * 1000 + i, level, rate)
		if r.phase == "clear": clears += 1
		weeks[r.week if r.phase == "over" else 8] = weeks.get(r.week if r.phase == "over" else 8, 0) + 1
		wins += r.log_.wins; gold.append(r.log_.earned)
	print("%s 이자율%d %d판: 완제 %d%% · 끝난 주(8=완제) %s · 평균 승 %.1f · 평균 번 돈 %d · %.1f초" % [level, rate, n, clears * 100 / n, str(weeks), float(wins) / n, gold.reduce(func(a, b): return a + b) / n, (Time.get_ticks_msec() - t0) / 1000.0])

## 용병마다: 기준 팀에 넣었을 때 점수 (같은 등급끼리 비교)
static func unit_table() -> void:
	var foesets := []
	for s in 6:
		var r := Run.create(50 + s); r.offers = []; r.week = 4; r.day = 1; r._make_contracts(); foesets.append_array([r.contracts[0].foes, r.contracts[1].foes])
	for t in [1, 2, 3, 4]:
		var rows := []
		for id in DB.ids_by_tier(t):
			var tot := 0.0; var n := 0
			for f in foesets:
				var r := Run.create(9); r.offers = []; r.units = []; r.slots = 5
				for m in ["gareth", "oscar", "emma", "einar"]: r.add_unit(m)
				for u in r.units: u.star = 2
				var x := r.add_unit(id); for u in r.units: if u.uid == x.uid: u.star = 2
				r.auto_place()
				for k in 2:
					var b := Battle.new(); b.setup(r.board(), f, [], 77 + k); b.run()
					var hp := 0.0
					for u in b.us: if u.side == 0: hp += u.hp / u.mhp
					tot += (1.0 + hp / 5 if b.win else b.kill_ratio()); n += 1
			rows.append([tot / n, id])
		rows.sort_custom(func(a, b): return a[0] > b[0])
		print("T%d: " % t, "  ".join(rows.map(func(x): return "%s %.2f" % [DB.UNITS[x[1]].n, x[0]])))
