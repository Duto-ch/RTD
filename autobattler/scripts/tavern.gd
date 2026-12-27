class_name Tavern
extends Node2D
## 술집: 창단 → 의뢰 게시판 → 수금 → 담보물. 우리 용병들이 바닥에서 쉬고 있다

signal done

const SAY := {
	"start": ["외상으로 용병단을 차려 주지. 7주 안에 갚게.", "서명은 여기, 피로 해도 되고."],
	"contract": ["오늘도 부지런히 벌어야지?", "위험할수록 돈이 되는 법이야.", "쉬운 일만 하다간 이자도 못 내.", "용병 줄 세우는 게 반이라네.", "다치면 치료비는 자네 몫."],
	"near": ["내일이 수금일이야. 잊지 않았지?", "돈 냄새가 나는군, 내일이지?"],
	"collect": ["자, 약속한 날이군.", "한 푼도 못 깎아 주네."],
	"short": ["모자란데? 용병을 넘겨도 좋아.", "사람도 돈이 되지. 골라 보게."],
	"guest": ["손님이 왔군. 난 못 들은 걸로 하지.", "이상한 녀석이랑 거래하진 말게."],
	"relic": ["잘 갚았으니 담보물 하나 돌려주지.", "하나만이야. 욕심부리지 말고."],
	"baron": ["마지막 빚은 내가 직접 받겠네."],
}

var run: Run
var ui: Control
var tip_box: Control
var floor_: Node2D
var baron: UnitView
var bubble: Control
var idlers := {}

func _init(r: Run) -> void: run = r

func _ready() -> void:
	var bg := Sprite2D.new(); bg.centered = false; bg.texture = load("res://assets/bg/tavern.png"); add_child(bg)
	for p in [Vector2(80, 122), Vector2(170, 104), Vector2(364, 118), Vector2(502, 146), Vector2(595, 163), Vector2(618, 302), Vector2(410, 52)]:
		var g := Sprite2D.new(); g.texture = _glow(); g.position = p; g.modulate = Color(1, 0.7, 0.35, 0.34); g.material = CanvasItemMaterial.new(); (g.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; add_child(g)
		var tw := g.create_tween().set_loops(); tw.tween_property(g, "modulate:a", randf_range(0.2, 0.28), randf_range(0.2, 0.5)); tw.tween_property(g, "modulate:a", randf_range(0.34, 0.42), randf_range(0.2, 0.6))
	add_child(Ambient.new("tavern"))
	floor_ = Node2D.new(); floor_.y_sort_enabled = true; add_child(floor_)
	baron = UnitView.new(DB.FOES.baron.spr); baron.position = Vector2(594, 340); baron.face = -1; floor_.add_child(baron)
	ui = Control.new(); add_child(ui)
	tip_box = Control.new(); add_child(tip_box)
	Sfx.music("lobby")
	show_phase()

static var _g: GradientTexture2D
static func _glow() -> Texture2D:
	if _g == null:
		_g = GradientTexture2D.new(); _g.width = 128; _g.height = 128; _g.fill = GradientTexture2D.FILL_RADIAL; _g.fill_from = Vector2(0.5, 0.5); _g.fill_to = Vector2(1, 0.5)
		var gr := Gradient.new(); gr.set_color(0, Color.WHITE); gr.set_color(1, Color(1, 1, 1, 0)); _g.gradient = gr
	return _g

func show_phase() -> void:
	UI.clear(ui); _tip(null); _crowd()
	if run.phase != "start": var h := Control.new(); ui.add_child(h); TopBar.build(h, run, _tip)
	match run.phase:
		"start": _start()
		"contract": _contracts()
		"guest": _guest()
		"collect": _collect()
		"relic": _relics()

func _tip(card, at := Vector2.ZERO, _r := false) -> void:
	UI.clear(tip_box)
	if card == null: return
	var p: Control = card; tip_box.add_child(p); p.position = Vector2(clampf(at.x, 4, 636 - p.size.x), clampf(at.y, 24, 356 - p.size.y)).round()

func _say(k: String) -> void:
	if bubble: bubble.queue_free()
	var s: String = SAY[k][randi() % SAY[k].size()]
	var w := 14 + s.length() * 8.4
	bubble = Control.new(); add_child(bubble); bubble.position = Vector2(556 - w, 292)
	bubble.add_child(UI.panel("bubble", Rect2(0, 0, w, 20), 4)); var l := UI.label("", 9, UI.INK, Vector2(8, 4)); bubble.add_child(l)
	var tw := bubble.create_tween(); tw.tween_interval(0.35); tw.tween_method(func(n: float): l.text = s.substr(0, int(n)), 0.0, float(s.length()), s.length() * 0.028); tw.tween_interval(4.0); tw.tween_property(bubble, "modulate:a", 0.0, 0.4)
	baron.hop(5, 0.3)

## 바닥에서 쉬는 용병들
func _crowd() -> void:
	var alive := {}
	for i in run.units.size():
		var u: Dictionary = run.units[i]; alive[u.uid] = 1
		if idlers.has(u.uid): continue
		var v := UnitView.new("char:" + u.id); v.position = Vector2(150 + (i * 53) % 230 + randf_range(-8, 8), 290 + (i * 11) % 26); v.face = 1 if randf() < 0.5 else -1; floor_.add_child(v); idlers[u.uid] = v; _wander(v)
	for k in idlers.keys(): if not alive.has(k): idlers[k].queue_free(); idlers.erase(k)

func _wander(v: UnitView) -> void:
	var tw := v.create_tween(); tw.tween_interval(randf_range(1.0, 5.0))
	tw.tween_callback(func():
		if randf() < 0.25: v.hop(8, 0.35); _wander(v); return
		var to := Vector2(clampf(v.position.x + randf_range(-60, 60), 140, 390), clampf(v.position.y + randf_range(-10, 10), 288, 316))
		v.face = 1 if to.x > v.position.x else -1; v.walking = true
		var t := v.create_tween(); t.tween_property(v, "position", to, v.position.distance_to(to) / 28.0); t.tween_callback(func(): v.walking = false; _wander(v)))

func _head(s: String, sub := "") -> void:
	ui.add_child(UI.sign_(s, 27, sub))

# ── 창단 ──
func _start() -> void:
	_head("창단 멤버 고르기", "빚 문서에 서명하는 순간, 이들은 당신의 용병"); _say("start")
	for i in run.offers.size():
		var p := UI.panel("paper", Rect2(74 + i * 170, 68, 152, 212), 6); ui.add_child(p); p.mouse_filter = Control.MOUSE_FILTER_STOP
		var y := 10.0
		for id in run.offers[i]:
			var bg := UI.panel("slot", Rect2(10, y, 52, 50), 4); p.add_child(bg)
			var tint := ColorRect.new(); tint.color = Color(DB.GRADE_COL[DB.UNITS[id].t], 0.55); tint.position = Vector2(13, y + 3); tint.size = Vector2(46, 44); p.add_child(tint)
			var f := Cards.Face.new(id, Vector2(46, 44), 1.334); f.position = Vector2(13, y + 3); p.add_child(f)
			p.add_child(UI.label(DB.UNITS[id].n, 12, UI.INK, Vector2(68, y))); p.add_child(Cards.badges(id, Vector2(68, y + 16)))
			var dia := Cards.Dia.new(id, 5); dia.position = Vector2(118, y + 2); p.add_child(dia)
			p.add_child(UI.label(DB.link_text(id, 1), 9, UI.link_color(DB.UNITS[id].l[1]).darkened(0.5), Vector2(68, y + 33)))
			p.add_child(UI.label("스킬 「%s」" % DB.UNITS[id].sk.n, 9, Color("6a3fa8"), Vector2(12, y + 54)))
			var z := Control.new(); z.position = Vector2(6, y); z.size = Vector2(140, 64); p.add_child(z)
			z.mouse_entered.connect(func(): _tip(Cards.unit_tip(id, 1), Vector2(p.position.x + (156 if i < 2 else -192), p.position.y + 10))); z.mouse_exited.connect(func(): _tip(null))
			y += 80
		p.add_child(UI.button("서명", "gold", Rect2(26, 176, 100, 28), func(): Sfx.play("stamp"); run.pick_start(i); Game.save(); show_phase(), 12))
		UI.pop(p, 0.8, 0.3, 0.08 * i)

# ── 의뢰 ──
## 둘째 날 손님: 거래 하나를 받거나 거절
func _guest() -> void:
	var g: Dictionary = DB.GUESTS[run.guest.k]; _head("술집 손님"); _say("guest")
	var p := UI.panel("paper", Rect2(160, 78, 320, 158), 6); ui.add_child(p); UI.pop(p, 0.8, 0.3)
	var win := UI.panel("slot", Rect2(12, 14, 84, 92), 5); win.clip_contents = true; p.add_child(win)
	var v := UnitView.new(g.spr, 3.0); v.position = Vector2(42, 80); win.add_child(v); v.hop(8, 0.4)
	p.add_child(UI.label(g.n, 12, UI.INK, Vector2(108, 14)))
	p.add_child(UI.label("“%s”" % g.say, 9, UI.SUB, Vector2(108, 34), 200))
	var deal := UI.label(run.guest_text(), 11, Color("7a3f9a"), Vector2(108, 60), 202); p.add_child(deal)
	var cost: int = run.guest.cost
	var yes := UI.button("거래  %dG" % cost if cost else "거래", "gold", Rect2(66, 118, 92, 28), Callable(), 12); yes.disabled = run.gold < cost; p.add_child(yes)
	var no := UI.button("거절", "plain", Rect2(166, 118, 92, 28), func(): run.guest_refuse(); Game.save(); show_phase(), 12); p.add_child(no)
	yes.pressed.connect(func():
		var res := run.guest_take()
		if res == "": return
		Game.save(); Sfx.play("coin" if cost else "levelup"); yes.hide(); no.hide(); v.hop(14, 0.4)
		deal.text = res; UI.pop(deal, 1.5, 0.3)
		p.add_child(UI.button("계속", "green", Rect2(116, 118, 92, 28), show_phase, 12)))

func _contracts() -> void:
	var n := run.contracts.size()
	_head("의뢰 게시판"); _say("baron" if n == 1 else "near" if run.day == 3 else "contract")
	var mine := _strength(run.board(), [])
	for i in n:
		var c: Dictionary = run.contracts[i]; var home := Vector2(320 - n * 98 + i * 196 + 6, 56)
		var p := UI.panel("paper", Rect2(home, Vector2(184, 234)), 6); ui.add_child(p); p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.add_child(UI.icon("pin", Color.WHITE, Vector2(88, -2), "ui/"))
		p.add_child(UI.label(c.n, 12, Color("a02c2c") if c.has("boss") else UI.INK, Vector2(0, 8), 184, 1))
		var hs := HBoxContainer.new(); hs.position = Vector2(92 - (c.risk + 1) * 4.5, 23); hs.add_theme_constant_override("separation", 2); p.add_child(hs)
		for k in c.risk + 1: hs.add_child(UI.icon("skull", [Color("6f9a5a"), Color("c98a2a"), Color("c8322a")][c.risk]))
		# 싸울 곳과 적 진형 그림 (카드를 기울이면 자르는 네모가 안 따라가므로 똑바로 둠)
		var map: Dictionary = DB.MAPS[run.map_key(c)]
		var fr := ColorRect.new(); fr.position = Vector2(8, 33); fr.size = Vector2(168, 94); fr.color = UI.INK; fr.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(fr)
		var win := Control.new(); win.position = Vector2(1, 1); win.size = Vector2(166, 92); win.clip_contents = true; win.mouse_filter = Control.MOUSE_FILTER_IGNORE; fr.add_child(win)
		var bg := Sprite2D.new(); bg.centered = false; bg.texture = load("res://assets/bg/field_%s.png" % Field.bg_key(run, c)); bg.position = Vector2(-map.x, -212); win.add_child(bg)
		var yard := Node2D.new(); yard.y_sort_enabled = true; win.add_child(yard)
		for f in c.foes:
			var d: Dictionary = DB.FOES[f.k]; var v := UnitView.new(d.spr, 0.8 if d.spr.begins_with("img:") else 0.85 * minf(1.35, d.get("sc", 1.0))); v.face = -1; v.fly = 6.0 if d.has("fly") else 0.0
			v.position = Vector2(134 - f.c * 45 + (f.r % 2) * 8, maxf(54 if d.has("boss") else 0, 44 + f.r * 10)); yard.add_child(v)
		var strip := ColorRect.new(); strip.position = Vector2(0, 78); strip.size = Vector2(166, 14); strip.color = Color(0.08, 0.04, 0.09, 0.72); strip.mouse_filter = Control.MOUSE_FILTER_IGNORE; win.add_child(strip)
		strip.add_child(UI.label(map.n, 9, UI.PAPER, Vector2(4, 1)))
		var fx := UI.label(DB.LINK[map.e] % DB.num(run.spot_value(c)), 9, UI.link_color(map.e), Vector2(62, 1), 100, 2); strip.add_child(fx)
		strip.add_child(UI.icon(Field.spot_icon(run, c), Color.WHITE, Vector2(147 - UI.width(fx.text, 9), 2), "ui/"))
		# 구성과 전력 견주기
		var cnt := {}
		for f in c.foes: cnt[f.k] = cnt.get(f.k, 0) + 1
		p.add_child(UI.label(" · ".join(cnt.keys().map(func(k): return ("%s %d" % [DB.FOES[k].n, cnt[k]]).replace(" ", "\u00a0"))), 9, UI.SUB, Vector2(10, 128), 166))
		var foe := _strength([], c.foes); var share := mine / maxf(1, mine + foe); var good := Color("4f9a3a") if share > 0.5 else (Color("c98a2a") if share > 0.42 else UI.RED)
		p.add_child(UI.label("우리 %d" % mine, 9, good, Vector2(10, 155))); p.add_child(UI.label("적 %d" % foe, 9, UI.SUB, Vector2(94, 155), 80, 2))
		for q in [[Rect2(10, 168, 164, 6), UI.INK], [Rect2(11, 169, 162, 4), Color("b9a58c")], [Rect2(11, 169, roundf(162 * share), 4), good]]:
			var bar := ColorRect.new(); bar.position = q[0].position; bar.size = q[0].size; bar.color = q[1]; bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(bar)
		var rows := []
		if c.clause: rows.append(["조건  %s +%dG" % [run.clause_text(c), DB.CLAUSES[c.clause].g + run.week / 2], Color("2a6aa8")])
		if c.get("sky", ""): rows.append(["%s  %s" % [DB.SKIES[c.sky].n, DB.SKIES[c.sky].d], Color("8a4fb0")])
		if c.extra: rows.append(["덤  " + ("담보물 1개" if c.extra == "relic" else "%s(%s) 합류" % [DB.UNITS[c.extra].n, DB.GRADE[DB.UNITS[c.extra].t]]), Color("6a3fa8")])
		for k in rows.size(): p.add_child(UI.label(rows[k][0], 9, rows[k][1], Vector2(10, 177 + 12 * k)))
		p.add_child(UI.label("보수", 9, UI.SUB, Vector2(12, 211))); p.add_child(UI.coins(c.pay, 12, Color("a8671a"), Vector2(36, 208)))
		p.add_child(UI.button("수락", ["green", "gold", "red"][c.risk], Rect2(94, 203, 80, 26), func(): Sfx.play("stamp"); run.choose(i); Game.save(); done.emit(), 12))
		p.mouse_entered.connect(func(): Sfx.play("paper", 0.4); _tip(null); p.create_tween().tween_property(p, "position:y", home.y - 3, 0.1))
		p.mouse_exited.connect(func(): p.create_tween().tween_property(p, "position:y", home.y, 0.12))
		var z := Control.new(); z.position = fr.position; z.size = Vector2(168, 122); p.add_child(z)
		z.mouse_entered.connect(func(): _tip(_foes_tip(cnt, c), Vector2(home.x + (188 if i < 2 and n > 1 else -164), 60))); z.mouse_exited.connect(func(): _tip(null))
		UI.pop(p, 0.85, 0.3, 0.07 * i)

static func _strength(team: Array, foes: Array) -> float:
	var t: Array = team if not team.is_empty() else [{id = "stein", star = 1, c = 2, r = 0}]
	var b := Battle.new(); b.setup(t, foes, Game.run.active_relics() if not team.is_empty() else [], 1, Game.run.max_slots())
	return b.strength(0 if not team.is_empty() else 1)

func _foes_tip(cnt: Dictionary, c: Dictionary) -> Panel:
	var foes: Array = c.foes
	var p := UI.panel("paper", Rect2(0, 0, 160, 10), 6); var y := 7.0
	for k in cnt:
		var one: Dictionary = foes.filter(func(f): return f.k == k)[0]; var t := Cards.foe_tip(k, one)
		p.add_child(UI.label("%s ×%d" % [DB.FOES[k].n, cnt[k]], 11, Color("a02c2c"), Vector2(8, y))); y += 14
		var s: String = DB.FOES[k].get("d", "특기 없음"); p.add_child(UI.label(s, 9, UI.SUB, Vector2(8, y), 146)); y += 16; t.free()
	var m: Dictionary = DB.MAPS[run.map_key(c)]; var s2 := "%s 칸 둘 — 그 칸에 선 용병 %s" % [m.s, DB.LINK[m.e] % DB.num(run.spot_value(c))]
	p.add_child(UI.label("명당", 11, Color("7a3f9a"), Vector2(8, y))); p.add_child(UI.label(s2, 9, UI.SUB, Vector2(8, y + 14), 146)); y += 16 + 12 * UI.lines(s2, 9, 146)
	p.size.y = y + 4
	return p

# ── 수금 ──
func _collect() -> void:
	var due := run.due(); var short_ := run.gold < due
	_head("수금일"); _say("short" if short_ else "collect"); Sfx.play("debt")
	var p := UI.panel("paper", Rect2(150, 62, 340, 214), 6); ui.add_child(p); UI.pop(p, 0.85)
	p.add_child(UI.label("%d주차 빚%s" % [run.week, " (외상 %d 포함)" % run.owed if run.owed else ""], 11, UI.SUB, Vector2(24, 12))); var a := UI.coins(due, 28, Color("c8322a"), Vector2(24, 26)); p.add_child(a)
	p.add_child(UI.label("가진 돈", 11, UI.SUB, Vector2(190, 12))); p.add_child(UI.coins(run.gold, 28, Color("3f8a2f") if not short_ else UI.INK, Vector2(190, 26)))
	if not short_:
		_ledger(p, 68)
		p.add_child(UI.label("갚고 나면 %dG 남음" % (run.gold - due), 11, UI.INK, Vector2(0, 130), 340, 1))
		p.add_child(UI.button("빚 갚기", "gold", Rect2(100, 156, 140, 38), _pay, 12)); return
	p.add_child(UI.label("%dG 모자람 — 넘길 용병을 고르기" % (due - run.gold), 11, UI.RED, Vector2(0, 66), 340, 1))
	var us := run.units.duplicate(); us.sort_custom(func(x, z): return run.power(x) < run.power(z))
	for i in us.size():
		var u: Dictionary = us[i]; var q := UI.panel("card%d" % DB.UNITS[u.id].t, Rect2(12 + (i % 7) * 45.5, 84 + (i / 7) * 48, 43, 46), 6); q.mouse_filter = Control.MOUSE_FILTER_STOP; p.add_child(q)
		var f := Cards.Face.new(u.id, Vector2(39, 32)); f.position = Vector2(2, 3); q.add_child(f)
		q.add_child(UI.label("+%d" % run.sell_value(u), 11, UI.GOLD, Vector2(0, 31), 43, 1, 4))
		q.mouse_entered.connect(func(): _tip(Cards.unit_tip(u.id, u.star, run), Vector2(494, 70))); q.mouse_exited.connect(func(): _tip(null))
		q.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: run.sell(u.uid); Sfx.play("sell"); Game.save(); show_phase())
	if run.worth() < due or us.is_empty(): p.add_child(UI.button("파산", "red", Rect2(120, 180, 100, 26), func(): run.bankrupt(); done.emit(), 12))

## 7주 빚 문서: 갚은 주에는 도장
func _ledger(p: Control, y: float) -> void:
	for w in range(1, Run.WEEKS + 1):
		var now := w == run.week; var c := UI.panel("btn_gold" if now else "btn_plain", Rect2(15 + (w - 1) * 45, y, 41, 48), 5); p.add_child(c)
		c.add_child(UI.label("%d주" % w, 9, UI.INK if now else UI.SUB, Vector2(0, 5), 41, 1))
		c.add_child(UI.label("대공" if w == Run.WEEKS else str(run.due(w)), 12, UI.INK if now else (Color("a02c2c") if w > run.week else Color("b8a080")), Vector2(0, 20), 41, 1))
		if w < run.week: var s := UI.label("영수", 12, Color("d8322a"), Vector2(7, 24)); s.rotation = -0.25; c.add_child(s)

func _pay() -> void:
	var due := run.due()
	for i in mini(16, due):
		var c := Sprite2D.new(); c.texture = UI.tex("coin"); c.position = Vector2(390 + randf_range(-10, 10), 104); add_child(c)
		var tw := c.create_tween(); tw.tween_interval(i * 0.035); tw.tween_property(c, "position", Vector2(570 + randf_range(-8, 8), 304), 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); tw.tween_callback(func(): Sfx.play("coin", 0.6); c.queue_free())
	run.pay_debt(); Game.save()
	var s := UI.label("영 수", 28, Color("c8322a"), Vector2(292, 140), 0, 0); s.rotation = -0.2; s.scale = Vector2(3, 3); s.modulate.a = 0; ui.add_child(s)
	var t := create_tween(); t.tween_interval(0.75); t.tween_property(s, "scale", Vector2.ONE * 1.5, 0.12); t.parallel().tween_property(s, "modulate:a", 1.0, 0.08); t.tween_callback(func(): Sfx.play("stamp")); t.tween_interval(0.8)
	t.tween_callback(func():
		if run.phase == "relic": show_phase()
		else: done.emit())

# ── 담보물 ──
func _relics() -> void:
	_head("담보물 돌려받기", "하나만 — 이번 판 내내 효과"); _say("relic")
	for i in run.offers.size():
		var id: String = run.offers[i]; var p := UI.panel("paper", Rect2(98 + i * 154, 84, 136, 160), 6); ui.add_child(p); p.mouse_filter = Control.MOUSE_FILTER_STOP; p.pivot_offset = Vector2(68, 80)
		var g := Sprite2D.new(); g.texture = _glow(); g.position = Vector2(68, 46); g.scale = Vector2(0.8, 0.8); g.modulate = Color(1, 0.75, 0.3, 0.7); p.add_child(g)
		var ic := Cards.relic_icon(id, Vector2(44, 20), 4); p.add_child(ic)
		var tw := ic.create_tween().set_loops(); tw.tween_property(ic, "position:y", 17.0, 0.8).set_trans(Tween.TRANS_SINE); tw.tween_property(ic, "position:y", 23.0, 0.8).set_trans(Tween.TRANS_SINE)
		p.add_child(UI.label(DB.RELICS[id].n, 12, UI.INK, Vector2(0, 80), 136, 1)); p.add_child(UI.label(DB.RELICS[id].d, 9, UI.SUB, Vector2(12, 97), 112, 1))
		p.add_child(UI.button("받기", "gold", Rect2(28, 128, 80, 24), func(): Sfx.play("levelup"); run.pick_relic(i); Game.save(); show_phase(), 11))
		UI.pop(p, 0.8, 0.3, 0.09 * i)
