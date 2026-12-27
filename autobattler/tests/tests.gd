class_name Tests
extends RefCounted

var fails := 0

func ok(c: bool, what: String) -> void:
	if not c: fails += 1; printerr("실패: ", what)

func run() -> int:
	data(); links(); merge(); economy(); loan(); guests(); skies(); spots(); bonus(); encore(); card_text(); battles(); save(); full_run()
	print("테스트 ", "통과" if fails == 0 else "실패 %d" % fails)
	return 1 if fails else 0

func data() -> void:
	var per := {}
	for id in DB.UNITS:
		var u: Dictionary = DB.UNITS[id]
		per[u.f] = per.get(u.f, 0) + 1
		ok(DB.chars.has(id), "그림 " + id)
		ok(DB.LINK.has(u.l[1]), "인연 효과 " + id)
		ok(DB.skill_text(u.sk, 10) != "", "스킬 문구 " + id)
		for i in range(0, u.sk.fx.size(), 2): ok(DB.pfx.has(u.sk.fx[i]), "이펙트 %s %s" % [id, u.sk.fx[i]])
	for f in DB.FAC: ok(per[f] == 8, "파벌 인원 " + f)
	for k in DB.FOES:
		var s: String = DB.FOES[k].spr.get_slice(":", 1)
		ok(DB.pfx.has(s) or DB.chars.has(s) or ResourceLoader.exists("res://assets/chars/%s.png" % s), "적 그림 " + k)
	for r in DB.RELICS: ok(ResourceLoader.exists("res://assets/relics/%s.png" % r), "유물 그림 " + r)

func links() -> void:
	# 비비안(앞 칸 공격력)이 뒤, 아서가 앞
	var l := Battle.links_of([{id = "vivian", star = 1, c = 1, r = 1}, {id = "arthur", star = 1, c = 2, r = 1}])
	ok(l.size() == 2, "비비안→아서, 아서→비비안")
	ok(l[0][0] == 0 and l[0][2] == "atk" and l[0][3] == 34.0, "비비안 인연 값")
	var b := Battle.new(); b.setup([{id = "vivian", star = 1, c = 1, r = 1}, {id = "arthur", star = 1, c = 2, r = 1}], [{k = "thug", c = 2, r = 0, hp = 1.0, atk = 1.0}], [], 1)
	ok(is_equal_approx(b.us[1].atk, 11 * 2.05 * 1.34), "공격력 +34%")
	ok(b.us[0].sh > 0, "아서가 비비안에게 보호막")

func merge() -> void:
	var r := Run.create(1); r.offers = []
	for i in 9: r.add_unit("nix")
	ok(r.units.size() == 1 and r.units[0].star == 3, "9장 = 3성")
	r.add_unit("nix")
	ok(r.units.size() == 2, "3성 뒤엔 안 합쳐짐")

func economy() -> void:
	var r := Run.create(2); r.pick_start(0)
	ok(r.phase == "contract" and r.contracts.size() == 3 and r.board().size() == 2, "첫날")
	r.gold = 1; r.shop = ["arthur"]
	ok(r.buy(0).is_empty(), "돈 없으면 못 삼")
	r.gold = 100; ok(not r.buy(0).is_empty() and r.gold == 92, "사기")
	ok(r.move(r.bench()[0].uid, 2, 3) == "" and r.board().size() == 3, "놓기")
	r.add_unit("nix")
	for c in 3: for q in 4: if r.unit_at(c, q) == null: ok(r.move(r.bench()[0].uid, c, q) != "", "인원 초과 막힘")
	r.day = 3; r._next_day(); ok(r.phase == "collect", "3일 뒤 수금")
	r.gold = r.due() - 1; ok(not r.pay_debt(), "모자라면 못 갚음"); r.gold = r.due() + 2
	ok(r.pay_debt() and r.gold == 2 and r.phase == "relic" and r.week == 2, "갚고 유물")
	r.pick_relic(0); ok(r.relics.size() == 1 and r.day == 1 and r.phase == "contract", "다음 주")

func loan() -> void:
	var r := Run.create(3); r.pick_start(0); r.choose(0)
	var g := r.gold; var d := r.due(); var next := r.due(2)
	ok(r.borrow() and r.gold == g + r.loan() and r.due() == d, "외상 받기"); ok(r.loan_owed() > r.loan() and r.due(2) == next + r.loan_owed(), "외상은 다음 주 빚에 이자까지")
	ok(not r.borrow(), "외상은 한 주 한 번")
	ok(Run.from_dict(JSON.parse_string(JSON.stringify(r.to_dict()))).due(2) == r.due(2), "외상 저장")
	var owe := r.due(2); r.gold = r.due(); r.pay_debt(); ok(r.due() == owe and r.due(3) == Run.DEBT[3], "다음 주에 갚을 외상")
	r.week = Run.WEEKS - 1; r.phase = "prep"; ok(not r.borrow(), "6주차부터 외상 금지")

func guests() -> void:
	for k in DB.GUESTS:
		var r := Run.create(5); r.pick_start(0); r.gold = 50; r.week = 3; r.day = 2; r.met = DB.GUESTS.keys().filter(func(x): return x != k); r._invite()
		ok(r.phase == "guest" and r.guest.k == k and not "%s" in r.guest_text() and not "%d" in r.guest_text(), "손님 " + k)
		var back := Run.from_dict(JSON.parse_string(JSON.stringify(r.to_dict()))); ok(back.guest_text() == r.guest_text() and back.guest_take() != "", "손님 저장 " + k)
		var n := r.units.size(); var d := r.due()
		ok(r.guest_take() != "" and r.phase == "contract", "거래 " + k)
		match k:
			"scout": ok(r.units.size() == n + 1, "소개꾼 합류")
			"trainer": ok(r.units.any(func(u): return u.star == 2), "교관 승급")
			"seer": ok(r.shop.all(func(i): return DB.UNITS[i].t >= 3), "점쟁이 상점")
			"pawn": ok(r.has(r.guest.id) and r.relics.is_empty(), "빌린 유물"); r.gold = 99; r.pay_debt(); ok(not r.has(r.guest.id), "주가 끝나면 반납")
			"drunk": for i in 5: ok(r.reroll_cost() == 0, "무료 리롤"); r.reroll()
			"forger": ok(absi(r.due() - d) == r.guest.n, "장부 위조")
			"noble": ok(r.bet > 0, "내기")
		if k == "drunk": ok(r.reroll_cost() == 1, "다섯 번 뒤 유료")
	var p := Run.create(5); p.pick_start(0); p.week = 3; p.met = DB.GUESTS.keys().filter(func(x): return x != "gambler"); p._invite(); p.gold = 0
	ok(p.guest_take() == "" and p.phase == "guest", "돈 없으면 거래 안 됨")

## 상점 카드(안쪽 폭 78)에 이름·인연 문구가 다 들어가는지
func card_text() -> void:
	var w := func(t: String, k: int) -> float: return UI.font(k).get_string_size(t, 0, -1, UI.FONTS[k][1]).x
	for id in DB.UNITS:
		ok(w.call(DB.link_text(id, 1), 9) <= 78, "카드 문구 넘침: " + DB.link_text(id, 1)); ok(w.call(DB.UNITS[id].n, 9 if DB.UNITS[id].n.length() > 4 else 11) <= 54, "카드 이름 넘침: " + DB.UNITS[id].n)

## 명당: 그 칸에 선 용병만 세지고, 의뢰마다 장소 그림·서로 다른 두 칸이 있음
func spots() -> void:
	for t in DB.THEMES + [{map = "vault"}]: ok(DB.MAPS.has(t.get("map", "")), "장소 " + str(t.get("map", "")))
	for k in DB.MAPS: ok(DB.LINK.has(DB.MAPS[k].e) and (k == "" or ResourceLoader.exists("res://assets/bg/field_%s.png" % k)), "장소 그림 " + k)
	var r := Run.create(5); r.pick_start(0)
	for c in r.contracts: ok(c.spots.size() == 2 and c.spots[0] != c.spots[1] and c.spots.all(func(s): return s[0] < Run.COLS and s[1] < Run.ROWS), "명당 두 칸")
	var seen := {}
	for i in 60: for s in r._spots(): seen[s] = 1
	ok(seen.size() == Run.COLS * Run.ROWS, "명당은 어느 칸에나")
	r.contract = r.contracts[0]; r.contract.map = "canyon"
	var u: Dictionary = r.board()[0]; r.contract.spots = []; var a: float = r.make_battle(1).us[0].atk
	r.contract.spots = [[u.c, u.r], [9, 9]]; var b := r.make_battle(1)
	ok(is_equal_approx(b.us[0].atk, a * 1.2), "명당 공격력"); ok(b.us.size() < 2 or not u.has("spot"), "명당이 저장에 섞이지 않음")

## 성과급: 바로 스킬, 줄 때마다 비싸짐, 못 줄 때는 돈이 안 나감
func bonus() -> void:
	var r := Run.create(5); r.pick_start(0); r.choose(0); r.gold = 3; var b := r.make_battle(1); var u := b.us[0]
	b.tick(); b.ev.clear(); ok(r.pay_bonus(u) == "" and r.gold == 2 and r.bonus_cost() == 2, "성과급 1G")
	ok(r.pay_bonus(u) != "" and r.gold == 2, "이미 준비된 용병에는 안 나감"); ok(r.pay_bonus(b.us[-1]) != "" and r.gold == 2, "적에게는 안 나감")
	var cast := false
	for i in 40: b.tick(); cast = cast or b.ev.any(func(e): return e[0] == "cast" and e[1] == u)
	ok(cast, "성과급 뒤 스킬"); r.gold = 0; ok(r.pay_bonus(b.us[0]) != "" and r.gold == 0, "돈 없으면 못 줌")
	r.make_battle(1); ok(r.bonus_cost() == 1, "다음 전투는 다시 1G")

## 연장전: 받은 돈을 걸고, 이기면 1.5배, 지면 0G, 한 주에 한 번
func encore() -> void:
	for win in [true, false]:
		var r := Run.create(5); r.pick_start(0); r.choose(0); r.gold = 10; r.contract.clause = ""; r.contract.extra = ""; var b := r.make_battle(1); b.run(); b.win = true; r.settle(b)
		var got: int = r.last.sum; var hp: float = r.contract.foes[0].hp; ok(got > 0 and r.gold == 10 + got and r.encore(), "연장전 걸기")
		ok(r.gold == 10 and r.phase == "prep" and is_equal_approx(r.contract.foes[0].hp, hp * 1.4), "건 돈·센 적")
		b = r.make_battle(1); b.run(); b.win = win; b.gold = 0; r.settle(b)
		ok(r.last.lines[0][1] == (ceili(got * 1.5) if win else 0) and not r.encore(), "연장전 결과"); r.after_settle(); ok(r.day == 2, "다음 날")

func skies() -> void:
	var team := [{id = "vivian", star = 1, c = 0, r = 1}]; var foes := [{k = "archer", c = 0, r = 0, hp = 1.0, atk = 1.0}]
	var stat := func(sky: String) -> Array: var b := Battle.new(); b.setup(team, foes, [sky], 1); return b.us.map(func(u): return [u.rng, u.asp, u.crit, u.mgain])
	var base: Array = stat.call("")
	for i in 2:
		ok(stat.call("fog")[i][0] < base[i][0], "안개 사거리"); ok(stat.call("frost")[i][1] < base[i][1], "혹한 공속")
		ok(stat.call("moon")[i][2] == base[i][2] + 25, "보름달 치명타"); ok(stat.call("fest")[i][3] > base[i][3], "마나 바람")

func battles() -> void:
	var team := [{id = "stein", star = 1, c = 2, r = 1}, {id = "sigrid", star = 1, c = 0, r = 1}, {id = "emma", star = 1, c = 0, r = 2}]
	var foes := [{k = "slime", c = 2, r = 1, hp = 1.0, atk = 1.0}, {k = "bat", c = 1, r = 2, hp = 1.0, atk = 1.0}]
	var a := Battle.new(); a.setup(team, foes, [], 5); a.run()
	var b := Battle.new(); b.setup(team, foes, [], 5); b.run()
	ok(a.over and a.t < Battle.LIMIT, "전투가 끝남"); ok(a.win == b.win and is_equal_approx(a.t, b.t), "같은 시드 = 같은 결과")
	# 모든 용병·적의 스킬이 오류 없이 돌아감
	for id in DB.UNITS:
		var x := Battle.new()
		x.setup([{id = id, star = 2, c = 1, r = 1}, {id = "gareth", star = 2, c = 2, r = 1}, {id = "emma", star = 1, c = 0, r = 1}], [{k = "deserter", c = 2, r = 0, hp = 2.0, atk = 0.7}, {k = "lancer", c = 2, r = 2, hp = 2.0, atk = 0.7}, {k = "eye", c = 0, r = 1, hp = 1.5, atk = 0.7}], DB.RELICS.keys(), 3)
		x.run(); ok(x.over, "전투 " + id)
	for k in DB.FOES:
		var y := Battle.new(); y.setup([{id = "arthur", star = 2, c = 2, r = 1}, {id = "emma", star = 2, c = 0, r = 1}, {id = "bjorn", star = 2, c = 0, r = 2}], [{k = k, c = 1, r = 1, hp = 1.2, atk = 1.0}, {k = "thug", c = 2, r = 1, hp = 1.0, atk = 1.0}], [], 3)
		y.run(); ok(y.over, "적 " + k)

func save() -> void:
	var r := Run.create(3); r.pick_start(1); r.choose(0)
	var c := Run.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	ok(JSON.stringify(Run._ints(c.to_dict())) == JSON.stringify(Run._ints(r.to_dict())), "저장 → 불러오기 같음")
	ok(c.rng.randi() == r.rng.randi(), "난수 상태도 이어짐")

func full_run() -> void:
	for s in 3:
		var res := Bot.play(100 + s, "casual", 0)
		ok(res.phase in ["over", "clear"], "봇이 판을 끝까지")
