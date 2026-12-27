class_name HubScreen
extends Control
## 막사·시장·편성·리그 네 쪽. 왼쪽 = 쪽마다 다른 판, 오른쪽 = 고른 용병 또는 다음 상대
const TABS := [["camp", "막사", "tent"], ["market", "시장", "market"], ["lineup", "편성", "shield"], ["league", "리그", "trophy"]]
const COACH := {
	"camp": "어서 와, 단장! 여긴 우리 막사야. 아래 [시장]에서 동료를 구하고, [편성]에서 자리를 정한 다음 [경기장으로]를 누르면 돼.",
	"market": "마음에 드는 용병을 누르면 오른쪽에 정보가 나와. 직업 시세는 경기마다 오르내리니, 비쌀 때 팔고 쌀 때 사는 것도 실력이지.",
	"lineup": "끌어서 자리를 바꿔 봐. 앞줄은 맞아 주고 뒷줄은 쏘는 거야. 상대 진형을 보고 태세와 목표를 고르면 약한 팀도 이길 수 있어!",
	"league": "다섯 경기를 치러 3위 안에 들면 우두머리에게 도전할 수 있어. 우두머리를 꺾으면 윗 리그로 승격! 하트 셋을 모두 잃으면 끝이야.",
}
const AREA := Rect2(8, 32, 418, 286)
const SIDE := Rect2(432, 32, 201, 286)
var main: Node
var tab := "camp"
var c: Career
var left := Control.new(); var right := Control.new(); var bars := Control.new(); var stage := Node2D.new()
var sel := {}                          # 고른 용병
var from := "own"                      # own · buy · foe
var offer: Modal = null

func open() -> void:
	c = Game.c; UI.image(self, Art.tex("arenas/camp"), Vector2.ZERO, 2.0)
	for b in [[60, 67], [258, 67]]: var f := Fx.make("brazier", Vector2.ZERO); f.scale = Vector2(2, 2); f.position = Vector2(b[0], b[1]) * 2.0; add_child(f)
	stage.y_sort_enabled = true; add_child(stage)
	for n in [left, right, bars]: n.mouse_filter = MOUSE_FILTER_IGNORE; add_child(n)
	Sfx.music("camp"); refresh(); Game.save()
	if c.d.event != "": _event()

func refresh() -> void:
	for n in [left, right, bars]: UI.clear(n)
	for a in stage.get_children(): a.visible = tab == "camp"
	if tab == "camp": _camp()
	else: call("_" + tab)
	_side(); _bars()
	if not c.d.tut.has(tab) and c.d.event == "": _coach()

# ---------------------------------------------------------------- 위·아래 띠
func _bars() -> void:
	var L: Dictionary = Clubs.LEAGUES[c.d.league]; var p := UI.panel(bars, Rect2(-4, -6, 648, 34), "dark")
	var f := ColorRect.new(); f.color = Art.club_color(c.d.club); f.position = Vector2(12, 11); f.size = Vector2(6, 17); p.add_child(f)
	UI.label(p, c.d.name, Rect2(24, 9, 150, 20), "b", UI.CREAM)
	UI.label(p, "%d번째 시즌 · %s · %s" % [c.d.season, L.name, "우두머리전" if c.d.boss else "%d/5 라운드" % (c.d.round + 1)], Rect2(180, 9, 260, 20), "s", Color("ffe9a8"))
	for i in 3: UI.image(p, Art.icon("s_heart" if i < c.d.hearts else "s_heart_off"), Vector2(448 + i * 12, 14))
	UI.image(p, Art.icon("s_fan"), Vector2(496, 14)); UI.label(p, str(int(c.d.fans)), Rect2(509, 9, 40, 20), "b", UI.CREAM)
	UI.image(p, Art.icon("s_coin"), Vector2(552, 13)); UI.label(p, UI.money(c.d.money), Rect2(566, 9, 74, 20), "b", Color("ffd84d") if c.d.money >= 0 else Color("ff8a7a"))
	UI.panel(bars, Rect2(-4, 324, 648, 46), "dark"); var up: int = c.d.roster.filter(func(m): return c.can_level(m)).size()
	for i in TABS.size():
		var t: Array = TABS[i]; var b := UI.button(bars, t[1], Rect2(8 + i * 84, 328, 80, 28), func(): sel = {}; tab = t[0]; refresh(), "gold" if tab == t[0] else "white")
		if t[0] == "camp" and up > 0: UI.image(b, Art.icon("s_up"), Vector2(64, 3))
	UI.button(bars, "설정", Rect2(346, 328, 44, 28), func(): add_child(Modal.settings(["저장하고 타이틀로", func(): Game.save(); main.title()])), "white", "", "s")
	var ok := c.lineup().size() == c.size()
	var go := UI.button(bars, "경기장으로" if ok else "편성 %d/%d명" % [c.lineup().size(), c.size()], Rect2(470, 326, 162, 32), func(): Game.save(); main.go(func(): return MatchScreen.new()), "orange", "", "h"); go.disabled = not ok

func _coach() -> void:
	c.d.tut[tab] = true; var p := UI.panel(bars, Rect2(60, 262, 366, 58)); p.z_index = 20; UI.face(p, {"cls": "bomber", "look": {}}, "gold", Rect2(8, 8, 40, 40), 2.0)
	UI.para(p, COACH[tab], Rect2(54, 9, 262, 44), "s"); var b := UI.button(p, "좋아", Rect2(320, 28, 40, 24), func(): p.queue_free(), "teal", "", "s"); b.mouse_filter = MOUSE_FILTER_STOP

# ---------------------------------------------------------------- 오른쪽 판
func _side() -> void:
	if sel.is_empty():
		var o := c.opponent(); Card.foe(right, o, SIDE, "승격을 건 우두머리전" if c.d.boss else "%d라운드 상대" % (c.d.round + 1), func(m): sel = m; from = "foe"; refresh()); return
	match from:
		"foe": Card.detail(right, sel, c.opponent().club, SIDE, [["돌아가기", "white", func(): sel = {}; refresh(), true, ""]])
		"buy":
			var p := c.value(sel); var i: int = c.d.market.find(sel); var full: bool = c.d.roster.size() >= Career.MAX_ROSTER
			Card.detail(right, sel, "slate", SIDE, [["막사가 꽉 참" if full else "고용 %d골드" % p, "orange", func(): _buy(i), not full and c.d.money >= p, "" if c.d.money >= p else "골드가 모자람"]])
		_:
			var m := sel; var cost := c.train_cost(m); var many: bool = c.d.roster.size() > c.size(); var b := []
			if c.can_level(m): b.append(["레벨 업!", "orange", func(): _level(m), true, ""])
			else: b.append(["훈련 %d" % cost if m.level < 5 else "최고 레벨", "teal", func(): _train(m), m.level < 5 and not c.d.get("trained", false) and c.d.money >= cost, "경험치 +55, 컨디션 -8. 경기마다 한 번"])
			b.append(["대장으로" if c.d.captain != m.uid else "대장", "gold", func(): c.d.captain = m.uid; Sfx.play("horn", -6.0); refresh(), c.d.captain != m.uid and m.slot >= 0, "대장은 직접 조종할 수 있음"])
			b.append(["판매 %d" % c.sell_price(m), "white", func(): add_child(Modal.message(UI.josa(m.name, "을", "를") + " 보낼까?", "%d골드를 받고 떠나보냄" % c.sell_price(m), func(): c.sell(m.uid); Sfx.play("coin"); sel = {}; Game.save(); refresh(), "보낸다", "아니")), many, "경기에 나갈 %d명은 남겨야 함" % c.size() if not many else "직업 시세에 따라 값이 달라짐"])
			Card.detail(right, m, c.d.club, SIDE, b)

func _pick(m: Dictionary, f := "own") -> void: sel = m; from = f; Sfx.play("pick"); refresh()
func _buy(i: int) -> void:
	var m: Dictionary = c.d.market[i]
	if c.buy(i): Sfx.play("coin"); _toast("%s 합류!" % m.name); _pick(m); Game.save()
func _train(m: Dictionary) -> void:
	if c.train(m.uid): Sfx.play("train"); _toast("%s 경험치 +55" % m.name); refresh(); Game.save()
func _level(m: Dictionary) -> void:
	if not m.has("offer"): m.offer = c.draw_perks(m); Game.save()          # 창을 닫았다 열어도 같은 후보
	var items: Array = m.offer.map(func(k): var P: Dictionary = Perks.LIST[k]; return {"id": k, "name": P.name, "desc": P.desc, "icon": P.icon, "own": P.has("cls")})
	Sfx.play("levelup"); add_child(Modal.choose("%d레벨!" % (m.level + 1), UI.josa(m.name, "이", "가") + " 익힐 특성 하나", items, m, c.d.club, func(k): m.erase("offer"); c.level_up(m, k); Game.save(); refresh()))
func _toast(s: String) -> void:
	var p := UI.panel(self, Rect2(240, 40, 160, 28), "dark"); UI.label(p, s, Rect2(0, 0, 160, 25), "b", Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER); var t := p.create_tween(); t.tween_property(p, "position:y", 34.0, 0.15); t.tween_interval(1.1); t.tween_property(p, "modulate:a", 0.0, 0.25); t.tween_callback(p.queue_free)

# ---------------------------------------------------------------- 막사: 용병들이 어슬렁거린다
func _camp() -> void:
	var have := {}
	for a: Actor in stage.get_children():
		if a.u.info in c.d.roster: have[a.u.info.uid] = a
		else: a.queue_free()
	for m in c.d.roster:
		if not have.has(m.uid): var a := Actor.make(m, c.d.club, Vector2(randf_range(40, 400), randf_range(180, 300)), 3.0, [-1.0, 1.0].pick_random()).roam(Rect2(36, 178, 370, 128)); stage.add_child(a); have[m.uid] = a
	var hit := CampHit.new(); hit.size = Vector2(426, 180); hit.position = Vector2(0, 140); hit.hub = self; hit.mouse_filter = MOUSE_FILTER_PASS; left.add_child(hit)

class CampHit extends Control:         # 머리 위 이름표와 고르기
	var hub: HubScreen; var over: Actor = null
	func _find(p: Vector2) -> Actor:
		var best: Actor = null
		for a: Actor in hub.stage.get_children(): if Rect2(a.position + Vector2(-24, -62), Vector2(48, 64)).has_point(p + position) and (best == null or a.position.y > best.position.y): best = a
		return best
	func _process(_d: float) -> void: over = _find(get_local_mouse_position()); queue_redraw()
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: var a := _find(e.position); if a != null: hub._pick(a.u.info)
	func _draw() -> void:
		var f := UI.font("s")
		for a: Actor in hub.stage.get_children():
			if a.is_queued_for_deletion(): continue
			var m: Dictionary = a.u.info; var p := a.position - position + Vector2(0, -float(Art.J.chars[m.cls].top) * 3.0 - 8.0); var on: bool = a == over or hub.sel == m; var w := f.get_string_size(m.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			if on: draw_rect(Rect2((p - Vector2(w * 0.5 + 4, 11)).round(), Vector2(w + 8, 14)), Color("a2331f"))
			draw_string_outline(f, (p - Vector2(w * 0.5, 0)).round(), m.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, UI.INK); draw_string(f, (p - Vector2(w * 0.5, 0)).round(), m.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.CREAM)
			if hub.c.can_level(m): draw_texture(Art.icon("s_up"), (p + Vector2(-5, -25 + sin(Time.get_ticks_msec() * 0.006) * 2.0)).round())
			elif m.uid == hub.c.d.captain: draw_texture(Art.icon("s_crown"), (p + Vector2(-6, -21)).round())

# ---------------------------------------------------------------- 시장
func _market() -> void:
	var p := UI.panel(left, AREA); UI.label(p, "용병 시장", Rect2(12, 8, 120, 18), "h"); UI.label(p, "화살표 = 직업 시세", Rect2(100, 10, 160, 14), "s", UI.SUB)
	UI.button(left, "새 얼굴 보기 30", Rect2(300, 38, 118, 24), func(): if c.restock(30): Sfx.play("coin"); sel = {}; Game.save(); refresh(), "teal", "", "s").disabled = c.d.money < 30
	for i in c.d.market.size():
		var m: Dictionary = c.d.market[i]; @warning_ignore("integer_division") var q := Vector2(16 + (i % 4) * 101, 66 + (i / 4) * 102); var r := Rect2(q, Vector2(99, 100)); var D: Dictionary = Classes.LIST[m.cls]
		var b := UI.button(left, "", r, func(): _pick(m, "buy"), "gold" if sel == m else "white"); b.add_child(Actor.make(m, "slate", Vector2(66, 60), 2.0))
		UI.label(b, m.name, Rect2(8, 8, 46, 14), "b"); UI.label(b, D.name, Rect2(8, 22, 46, 12), "s", UI.SUB); Card.stars(b, m.level, Vector2(6, 35)); var t := Card.talent(m.talent); UI.label(b, "재능 " + t[0], Rect2(8, 47, 46, 12), "s", t[1])
		UI.label(b, "%s · %s" % [Card.ROLE[D.role], D.skill], Rect2(4, 64, 91, 11), "xs", UI.SUB, HORIZONTAL_ALIGNMENT_CENTER); var pr := c.value(m); UI.image(b, Art.icon("s_coin"), Vector2(24, 78)); UI.label(b, str(pr), Rect2(37, 77, 34, 14), "b", UI.INK if pr <= c.d.money else UI.BAD)
		var dm: float = c.d.demand[m.cls]
		if absf(dm - 1.0) > 0.07: UI.image(b, Art.icon("s_down" if dm > 1.0 else "s_up"), Vector2(66, 79)).flip_v = true
	_strip(p, Vector2(10, 243), "우리 용병")

func _strip(p: Control, at: Vector2, title: String) -> void:
	UI.label(p, title, Rect2(at.x, at.y + 4, 46, 12), "xs", UI.SUB); UI.label(p, "%d/%d" % [c.d.roster.size(), Career.MAX_ROSTER], Rect2(at.x, at.y + 16, 40, 14), "b", UI.SUB)
	for i in c.d.roster.size():
		var m: Dictionary = c.d.roster[i]; var b := UI.button(p, "", Rect2(at.x + 50 + i * 39, at.y, 38, 36), func(): _pick(m), "gold" if sel == m else "white"); UI.face(b, m, c.d.club, Rect2(3, 3, 32, 28), 2.0); b.tooltip_text = "%s %s %d레벨" % [m.name, Classes.LIST[m.cls].name, m.level]
		if c.can_level(m): UI.image(b, Art.icon("s_up"), Vector2(28, -3))

# ---------------------------------------------------------------- 편성
func _lineup() -> void:
	var p := UI.panel(left, AREA); var o := c.opponent(); UI.label(p, "편성", Rect2(12, 7, 60, 18), "h"); UI.label(p, "%d명 출전 · 끌어서 옮기기" % c.size(), Rect2(50, 9, 200, 14), "s", UI.SUB); UI.label(p, o.name, Rect2(238, 7, 168, 18), "b", Art.club_color(o.club, 2), HORIZONTAL_ALIGNMENT_RIGHT)
	var B := DragBoard.new(); B.position = AREA.position; B.size = AREA.size
	var cw := 58.0; var chh := 38.0
	for side in 2:
		for col in 3:
			var x := 12.0 + (2 - col) * cw if side == 0 else 232.0 + col * cw; UI.label(p, ["앞줄", "가운데", "뒷줄"][col], Rect2(x, 25, cw - 2, 11), "xs", UI.SUB, HORIZONTAL_ALIGNMENT_CENTER)
			for row in 4:
				var r := Rect2(x, 37 + row * chh, cw - 2, chh - 2); var slot := col * 4 + row; UI.panel(p, r, "slot")
				if side == 0: B.spots.append({"r": r, "slot": slot, "uid": _who(slot)})
	UI.label(p, "VS", Rect2(186, 9, 46, 24), "big", UI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	for m in o.units:
		@warning_ignore("integer_division") var f := Vector2(232 + (m.slot / 4) * cw + cw * 0.5 - 1, 37 + (m.slot % 4) * chh + 31); p.add_child(Actor.make(m, o.club, f, 1.0 if Classes.LIST[m.cls].get("boss", false) else 2.0, -1.0))
	# 대기 줄
	var i := 0
	for m in c.d.roster.filter(func(q): return q.slot < 0): B.spots.append({"r": Rect2(66 + i * 38, 246, 37, 34), "slot": -1, "uid": m.uid}); i += 1
	UI.panel(p, Rect2(8, 244, 402, 37), "panel_in"); UI.label(p, "대기", Rect2(16, 244, 40, 35), "b", UI.SUB); B.spots.append({"r": Rect2(8, 244, 402, 37), "slot": -1, "uid": 0})
	for s in B.spots:
		if s.uid == 0: continue
		var m := c.by_id(s.uid); var a := Actor.make(m, c.d.club, Vector2(s.r.get_center().x, s.r.end.y - 5), 2.0); B.actors[s.uid] = a; B.add_child(a)
		if m.uid == c.d.captain: UI.image(B, Art.icon("s_crown"), s.r.position + Vector2(1, 1))
		elif m.cond < 45 and s.slot >= 0: UI.image(B, Art.icon("s_bad"), s.r.position + Vector2(1, 1))
		if sel == m: var q := UI.panel(p, s.r.grow(1), "slot_on"); q.z_index = 0
	left.add_child(B); B.picked.connect(func(uid): _pick(c.by_id(uid))); B.moved.connect(_move)
	# 태세·목표
	UI.label(p, "태세", Rect2(12, 192, 30, 22), "b", UI.SUB); UI.label(p, "목표", Rect2(12, 217, 30, 22), "b", UI.SUB); i = 0
	for k in Card.STANCE: var b := UI.button(left, Card.STANCE[k][0], Rect2(54 + i * 62, 224, 60, 23), func(): c.d.stance = k; refresh(), "orange" if c.d.stance == k else "white", "", "s"); b.tooltip_text = Card.STANCE[k][1]; i += 1
	UI.label(p, Card.STANCE[c.d.stance][1], Rect2(236, 192, 176, 22), "xs", UI.SUB); i = 0
	for k in Card.AIM: var b := UI.button(left, Card.AIM[k][0], Rect2(54 + i * 62, 249, 60, 23), func(): c.d.aim = k; refresh(), "orange" if c.d.aim == k else "white", "", "s"); b.tooltip_text = Card.AIM[k][1]; i += 1
	UI.button(left, "추천 배치", Rect2(338, 249, 80, 23), func(): c.auto_slots(); refresh(), "teal", "", "s")

func _who(slot: int) -> int:
	for m in c.lineup(): if m.slot == slot: return m.uid
	return 0
func _move(uid: int, slot: int) -> void:
	var m := c.by_id(uid); var was: int = m.slot; var other := c.by_id(_who(slot)) if slot >= 0 else {}
	if slot >= 0 and other.is_empty() and was < 0 and c.lineup().size() >= c.size(): _toast("%d명까지 출전" % c.size()); refresh(); return
	if not other.is_empty(): other.slot = was
	m.slot = slot; sel = m; from = "own"
	if c.by_id(c.d.captain).get("slot", -1) < 0 and not c.lineup().is_empty(): c.d.captain = c.lineup()[0].uid
	Game.save(); refresh()

# ---------------------------------------------------------------- 리그
func _league() -> void:
	var L: Dictionary = Clubs.LEAGUES[c.d.league]; var p := UI.panel(left, AREA); UI.label(p, L.name, Rect2(12, 8, 120, 18), "h"); UI.label(p, L.line, Rect2(94, 10, 200, 14), "s", UI.SUB)
	var t := c.ranks()
	for i in t.size():
		var r: Dictionary = t[i]; var y := 30.0 + i * 22.0; UI.panel(p, Rect2(10, y, 230, 21), "slot_on" if r.me else "slot"); UI.label(p, str(i + 1), Rect2(16, y, 14, 20), "b", UI.ORANGE if i < 3 else UI.SUB)
		var f := ColorRect.new(); f.color = Art.club_color(r.club); f.position = Vector2(32, y + 5); f.size = Vector2(5, 11); p.add_child(f); UI.label(p, r.name, Rect2(42, y, 110, 20), "b"); UI.label(p, "%d승 %d패" % [r.w, r.l], Rect2(150, y, 50, 20), "s"); UI.label(p, "%+d" % r.diff, Rect2(200, y, 32, 20), "s", UI.GOOD if r.diff >= 0 else UI.BAD, HORIZONTAL_ALIGNMENT_RIGHT)
	UI.label(p, "3위까지 우두머리에게 도전", Rect2(12, 163, 220, 12), "s", UI.SUB)
	UI.label(p, "대진", Rect2(252, 30, 60, 12), "b", UI.SUB)
	for i in 6:
		var y := 44.0 + i * 20.0; var now: bool = (i == c.d.round and not c.d.boss) or (i == 5 and c.d.boss); var done: bool = i < c.d.round; var nm: String = c.d.rivals[i].name if i < 5 else "우두머리 " + L.boss_name
		UI.panel(p, Rect2(250, y, 160, 19), "slot_on" if now else "slot"); UI.label(p, nm, Rect2(258, y, 122, 18), "s", UI.SUB if done else (UI.ORANGE if i == 5 else UI.INK)); if done: UI.label(p, "끝", Rect2(384, y, 20, 18), "s", UI.SUB)
	UI.label(p, "유물", Rect2(12, 180, 60, 12), "b", UI.SUB); var k: Array = c.d.relics.keys()
	if k.is_empty(): UI.label(p, "승격하면 하나씩 고름", Rect2(12, 196, 200, 12), "s", UI.SUB)
	for i in k.size(): var R: Dictionary = Clubs.RELICS[k[i]]; var s := UI.panel(p, Rect2(10 + i * 66, 194, 64, 48), "panel_in"); UI.image(s, Art.icon(R.icon), Vector2(20, 3)); UI.label(s, R.name, Rect2(0, 32, 64, 11), "xs", UI.INK, HORIZONTAL_ALIGNMENT_CENTER); s.mouse_filter = MOUSE_FILTER_PASS; s.tooltip_text = R.desc
	for i in 4:
		var x := 14.0 + i * 100.0; var won: bool = i < c.d.league; UI.label(p, Clubs.LEAGUES[i].name, Rect2(x, 252, 92, 20), "b", UI.ORANGE if i == c.d.league else (UI.GOOD if won else Color("a18a66")), HORIZONTAL_ALIGNMENT_CENTER)
		if i < 3: UI.label(p, "▶", Rect2(x + 88, 252, 14, 20), "s", UI.SUB)

# ---------------------------------------------------------------- 사건
func _event() -> void:
	var e := c.event(); if e.is_empty(): return
	var who := c.by_id(c.d.get("event_who", 0)); if who.is_empty(): who = c.d.roster[0]; c.d.event_who = who.uid
	var m := Modal.make(); add_child(m); var p := m.panel(Vector2(360, 196)); var st := UI.panel(p, Rect2(12, 12, 96, 92), "panel_in"); st.add_child(Actor.make(who, c.d.club, Vector2(38, 74), 3.0)); UI.label(p, e.title, Rect2(114, 12, 230, 22), "h", UI.ORANGE); Sfx.play("event")
	UI.para(p, _story(e.text, who.name), Rect2(114, 38, 232, 70), "t"); var y := 116.0
	for k in ["a", "b"]:
		var o: Array = e[k]; var b := UI.button(p, o[0], Rect2(12, y, 336, 32), func(): _event_done(m, p, c.apply(o[1])), "orange" if k == "a" else "white"); b.disabled = o[1].get("money", 0) < 0 and c.d.money + o[1].get("money", 0) < 0; y += 36.0
	m._ready()
func _event_done(m: Modal, p: Control, out: Array) -> void:
	Game.save(); UI.clear(p); UI.label(p, "그 결과", Rect2(0, 24, 360, 20), "h", UI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER); var y := 58.0; Sfx.play("coin")
	for s in out if not out.is_empty() else ["별일 없이 지나갔다"]: UI.label(p, s, Rect2(0, y, 360, 16), "b", UI.INK, HORIZONTAL_ALIGNMENT_CENTER); y += 20.0
	UI.button(p, "확인", Rect2(130, 156, 100, 30), func(): m.queue_free(); for a in stage.get_children(): a.free(); refresh(), "orange")
func _story(t: String, n: String) -> String:
	for j in [["이(가)", "이", "가"], ["을(를)", "을", "를"], ["은(는)", "은", "는"]]: t = t.replace("%s " + j[0], UI.josa(n, j[1], j[2]))
	return t.replace("%s 의", n + "의").replace("%s 에게", n + "에게")
