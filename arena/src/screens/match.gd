class_name MatchScreen
extends Control
## 경기 한 판: 마주 서기(내기) → 전투 → 정산. 창을 닫아도 정산 전에는 저장이 바뀌지 않는다
const SPOT := [Vector2(238, 236), Vector2(186, 262), Vector2(150, 226), Vector2(104, 266), Vector2(64, 232)]
const MID := Vector2(-320, 0)          # 넓은 경기장 그림의 가운데 부분
var main: Node
var c: Career
var foe: Dictionary
var odds := 0.5; var tested := 0; var wins := 0
var pay := 1.9
var bet_box := Control.new()
var view: BattleView = null
var sum := {}
var mvp := {}

func open() -> void:
	c = Game.c; foe = c.opponent(); Sfx.music("ready"); UI.image(self, Art.tex("arenas/" + c.arena()), MID, 2.0)
	var crowd := Crowd.new().setup(c.arena(), [c.d.club, _foe_col()], 0.95); crowd.scale = Vector2(2, 2); crowd.position = MID; add_child(crowd); _crowd = crowd
	for k in 2:
		var us: Array = (c.lineup() if k == 0 else foe.units).duplicate(); us.sort_custom(func(a, b): return _lead(a) > _lead(b))
		for i in us.size(): var s: Vector2 = SPOT[i]; var boss: bool = Classes.LIST[us[i].cls].get("boss", false); add_child(Actor.make(us[i], c.d.club if k == 0 else _foe_col(), s if k == 0 else Vector2(640 - s.x, s.y), 3.0, 1.0 if k == 0 else -1.0)) if not boss else add_child(Actor.make(us[i], _foe_col(), Vector2(400, 250), 4.0, -1.0))
	UI.panel(self, Rect2(-4, 60, 300, 40), "dark"); UI.panel(self, Rect2(344, 60, 300, 40), "dark")
	UI.label(self, c.d.name, Rect2(12, 62, 270, 34), "big", Art.club_color(c.d.club, 0), HORIZONTAL_ALIGNMENT_RIGHT, UI.INK); UI.label(self, foe.name, Rect2(358, 62, 270, 34), "big", Art.club_color(_foe_col(), 0), HORIZONTAL_ALIGNMENT_LEFT, UI.INK); UI.label(self, "VS", Rect2(280, 58, 80, 44), "huge", Color("ffd84d"), HORIZONTAL_ALIGNMENT_CENTER, UI.INK)
	var p := UI.panel(self, Rect2(70, 286, 500, 66)); bet_box.position = p.position; bet_box.mouse_filter = MOUSE_FILTER_IGNORE; add_child(bet_box); _bets()
var _crowd: Crowd

func _lead(m: Dictionary) -> float: return 100.0 if m.get("uid", 0) == c.d.captain or m.get("captain", false) else -float(m.slot)
func _foe_col() -> String: return foe.club if foe.club != c.d.club else "slate"

func _process(dt: float) -> void:
	if _crowd != null: _crowd.tick(dt)
	if view == null and sum.is_empty() and tested < 16:      # 도박사들의 예상 = 모의전 16번. 한 번에 한 판씩 나눠 돌린다
		var s := Bots.fight(c.my_team(), foe, 9000 + tested * 77); wins += 1 if s.winner == 0 else 0; s.close(); tested += 1
		if tested == 16: odds = float(wins) / 16.0; pay = Career.payout(odds); _bets()

func _bets() -> void:
	UI.clear(bet_box); var b := bet_box; var ready := tested >= 16
	UI.label(b, "도박사들의 예상", Rect2(14, 6, 110, 12), "s", UI.SUB); UI.bar(b, Rect2(14, 21, 150, 10), odds if ready else 0.5, Art.club_color(c.d.club), Art.club_color(_foe_col())); UI.label(b, "이길 확률 %d%%" % roundi(odds * 100) if ready else "계산 중…", Rect2(14, 34, 150, 14), "b")
	UI.label(b, "우리에게 걸기" + (" · 이기면 %.2f배" % pay if ready else ""), Rect2(178, 6, 180, 12), "s", UI.SUB); var i := 0
	for v in [0, 50, 100, 200]: var q := UI.button(b, "안 함" if v == 0 else str(v), Rect2(176 + i * 46, 22, 44, 26), func(): c.d.bet = v; _bets(), "gold" if c.d.bet == v else "white", "", "s"); q.disabled = not ready or c.d.money < v; i += 1
	UI.button(b, "경기 시작!", Rect2(374, 8, 116, 30), _fight, "orange", "", "h"); UI.button(b, "막사로", Rect2(374, 40, 116, 20), func(): c.d.bet = 0; main.hub("lineup"), "white", "", "s")

func _fight() -> void:
	if view != null or main.wipe.visible: return
	main.wipe.run(func():
		UI.clear(self); _crowd = null; view = BattleView.new(); view.speed = Game.speed; add_child(view); var hint: bool = not c.d.tut.has("battle"); c.d.tut.battle = true
		view.begin(c.make_battle(), {"arena": c.arena(), "clubs": [c.d.club, _foe_col()], "names": [c.d.name, foe.name], "boss": c.d.boss, "fill": clampf(0.35 + c.d.fans / 160.0, 0.4, 1.0), "hint": hint}); view.done.connect(func(_w): _result()))

# ---------------------------------------------------------------- 정산
func _result() -> void:
	Game.speed = view.speed; Game.save_config(); var s := view.sim; var league: int = c.d.league
	sum = c.settle(s, pay); sum.league = league
	if c.d.over == "": Game.save()
	else: Game.clear_file()
	main.wipe.run(func(): view.queue_free(); s.close(); _table())

func _table() -> void:
	Sfx.music("camp"); UI.image(self, Art.tex("arenas/" + Clubs.LEAGUES[sum.league].arena), MID, 2.0); var d := ColorRect.new(); d.color = Color(0.16, 0.08, 0.2, 0.5); d.size = size; add_child(d)
	UI.label(self, "승리!" if sum.win else "패배…", Rect2(0, 6, 640, 44), "huge", Color("ffd84d") if sum.win else Color("c4c0dc"), HORIZONTAL_ALIGNMENT_CENTER, UI.INK)
	var p := UI.panel(self, Rect2(14, 54, 400, 258)); UI.label(p, "활약", Rect2(12, 7, 60, 16), "h"); UI.label(p, "준 피해", Rect2(158, 10, 60, 12), "s", UI.SUB); UI.label(p, "맞은 피해·회복", Rect2(232, 10, 90, 12), "s", UI.SUB); UI.label(p, "경험치", Rect2(318, 10, 60, 12), "s", UI.SUB)
	var top := 1.0; for u in sum.units: top = maxf(top, maxf(u.dealt, u.taken + u.healed))
	var y := 26.0; var i := 0
	for u in sum.units:
		var m := c.by_id(u.uid); if m.is_empty(): continue
		var r := UI.panel(p, Rect2(8, y, 384, 44), "slot_on" if u.mvp else "panel_in"); r.add_child(Actor.make(m, c.d.club, Vector2(22, 37), 2.0)); UI.label(r, m.name, Rect2(60, 5, 60, 14), "b"); UI.label(r, "%d처치" % u.kills + ("" if u.alive else " · 쓰러짐"), Rect2(60, 21, 80, 12), "s", UI.SUB if u.alive else UI.BAD)
		if u.mvp: UI.label(r, "최고 활약", Rect2(98, 6, 60, 12), "s", UI.ORANGE)
		var a := UI.bar(r, Rect2(150, 9, 66, 9), 0.0, Color("ff8a5c")); UI.label(r, str(u.dealt), Rect2(150, 21, 66, 12), "s"); var b := UI.bar(r, Rect2(224, 9, 72, 9), 0.0, Color("6fb4f0")); UI.label(r, str(u.taken) + (" · +%d" % u.healed if u.healed > 0 else ""), Rect2(224, 21, 84, 12), "s")
		var lv: int = u.was[1]; var need := float(Career.XP[mini(5, lv + 1)] - Career.XP[lv]); var x := UI.bar(r, Rect2(310, 9, 62, 9), clampf((u.was[0] - Career.XP[lv]) / maxf(need, 1.0), 0.0, 1.0), Color("ffd84d")); UI.label(r, "레벨 업 가능!" if c.can_level(m) else "+%d" % (m.xp - u.was[0]), Rect2(306, 21, 70, 12), "s", UI.ORANGE if c.can_level(m) else UI.SUB)
		var t := r.create_tween().set_parallel(); t.tween_property(a, "value", u.dealt / top, 0.5).set_delay(0.3 + i * 0.1); t.tween_property(b, "value", (u.taken + u.healed) / top, 0.5).set_delay(0.4 + i * 0.1); t.tween_property(x, "value", clampf((m.xp - Career.XP[lv]) / maxf(need, 1.0), 0.0, 1.0) if lv < 5 else 1.0, 0.5).set_delay(0.6 + i * 0.1); y += 46.0; i += 1
	var q := UI.panel(self, Rect2(422, 54, 204, 258)); UI.label(q, "수입", Rect2(12, 7, 60, 16), "h"); y = 30.0; var total := 0
	for e in sum.money:
		var l := UI.label(q, e[0], Rect2(14, y, 110, 14), "t"); var n := UI.label(q, "%+d" % e[1], Rect2(120, y, 70, 14), "b", UI.GOOD if e[1] >= 0 else UI.BAD, HORIZONTAL_ALIGNMENT_RIGHT); total += e[1]
		for z in [l, n]: z.modulate.a = 0.0; z.create_tween().tween_property(z, "modulate:a", 1.0, 0.15).set_delay(0.4 + y * 0.012)
		y += 18.0
	var ln := ColorRect.new(); ln.color = Color("c0a673"); ln.position = Vector2(12, y + 1); ln.size = Vector2(180, 1); q.add_child(ln); UI.label(q, "합계", Rect2(14, y + 6, 80, 16), "b"); UI.label(q, "%+d" % total, Rect2(100, y + 5, 90, 18), "h", UI.GOOD if total >= 0 else UI.BAD, HORIZONTAL_ALIGNMENT_RIGHT); y += 30.0
	UI.image(q, Art.icon("s_fan"), Vector2(14, y)); UI.label(q, "팬 %+d" % sum.fans, Rect2(28, y - 2, 100, 14), "b"); y += 20.0
	if not sum.season_end: UI.label(q, "지금 %d위" % c.my_rank(), Rect2(14, y, 170, 16), "b", UI.ORANGE)
	UI.button(self, "계속", Rect2(250, 318, 140, 34), _next, "orange", "", "h")

func _next() -> void:
	if c.d.over != "": main.go(func(): var e := EndScreen.new(); e.c = c; return e); return
	if sum.promoted:
		var items: Array = sum.relics.map(func(k): var R: Dictionary = Clubs.RELICS[k]; return {"id": k, "name": R.name, "desc": R.desc, "icon": R.icon, "own": true}); Sfx.play("win")
		add_child(Modal.choose("%s 승격!" % Clubs.LEAGUES[c.d.league].name, "유물 하나를 골라 가져감 · 이제 %d명이 출전" % c.size(), items, {}, c.d.club, func(k): c.d.relics[k] = true; Game.save(); main.hub("league"))); return
	if sum.get("failed", false): add_child(Modal.message("시즌 끝", "승격하지 못했다. 하트를 하나 잃고 %s 에서 다시 도전한다.\n남은 하트 %d" % [Clubs.LEAGUES[c.d.league].name, c.d.hearts], func(): main.hub("league"))); return
	main.hub()
