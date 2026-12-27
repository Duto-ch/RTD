class_name Card
## 용병 정보 판. 시장·막사·편성·상대 정찰이 모두 같은 판을 쓴다
const ROLE := {"front": "앞줄", "dive": "침투", "support": "지원", "back": "뒷줄"}
const STANCE := {"charge": ["돌격", "시작 8초 동안 공격 +12%, 받는 피해 조금 증가"], "even": ["균형", "강점도 약점도 없음"], "hold": ["수비", "자리를 지키며 받는 피해 조금 감소, 뒷줄이 안전"]}
const AIM := {"near": ["가까운 적", "가장 가까운 적부터"], "weak": ["약한 적", "체력이 적은 적부터"], "back": ["뒷줄", "궁수·마법사부터"], "captain": ["대장", "대장을 쓰러뜨리면 상대가 6초 동안 느려짐"]}

static func talent(t: float) -> Array:
	return ["S", Color("e0702a")] if t >= 1.07 else (["A", Color("c8489a")] if t >= 1.02 else (["B", Color("3f8fd0")] if t >= 0.97 else ["C", Color("8a7788")]))
static func stars(par: Node, n: int, p: Vector2) -> void: for i in n: UI.image(par, Art.icon("s_star"), p + Vector2(i * 9, 0))
static func mood(c: int) -> String: return "good" if c >= 80 else ("mid" if c >= 45 else "bad")

## btns = [[글자, 색, 함수, 켜짐, 설명]]
static func detail(par: Node, m: Dictionary, club: String, r: Rect2, btns: Array) -> Control:
	var D: Dictionary = Classes.LIST[m.cls]; var p := UI.panel(par, r); var W := r.size.x
	var stage := UI.panel(p, Rect2(8, 8, 76, 72), "panel_in")
	var big: bool = D.get("boss", false); stage.add_child(Actor.make(m, club, Vector2(30, 62), 2.0 if big else 3.0))
	UI.label(p, m.name if m.name != "" else D.name, Rect2(96, 9, W - 100, 18), "h"); var sub: String = D.name if m.name != "" else ""
	UI.label(p, (sub + " · " if sub != "" else "") + ROLE[D.role], Rect2(96, 28, W - 100, 12), "s", UI.SUB); stars(p, m.level, Vector2(95, 42))
	if not big and m.name != "": var t := talent(m.talent); UI.label(p, "재능", Rect2(96, 54, 30, 12), "s", UI.SUB); UI.label(p, t[0], Rect2(122, 53, 20, 14), "b", t[1])
	if m.get("wins", 0) > 0 or m.get("kills", 0) > 0: UI.label(p, "%d승 %d처치" % [m.wins, m.kills], Rect2(96, 67, W - 100, 12), "s", UI.SUB)
	var lv = 1.0 + 0.09 * (m.level - 1); var y := 84.0
	var st := [["체력", D.hp * lv * m.talent, 1300.0, "6fd06a"], ["공격", D.atk * lv * m.talent / D.int, 130.0, "ff8a5c"], ["사거리", D.range, 190.0, "6fb4f0"], ["이동", D.spd, 85.0, "c79af0"]]
	for i in 4:
		@warning_ignore("integer_division") var q := Vector2(10 + (i % 2) * ((W - 16) * 0.5), y + (i / 2) * 13); UI.label(p, st[i][0], Rect2(q, Vector2(32, 12)), "s", UI.SUB); UI.bar(p, Rect2(q + Vector2(32, 3), Vector2((W - 16) * 0.5 - 38, 7)), clampf(st[i][1] / st[i][2], 0.04, 1.0), Color(st[i][3]))
	y += 28.0
	if m.has("uid") and m.has("cond"):
		UI.image(p, Art.icon("s_" + mood(m.cond)), Vector2(9, y - 1)); UI.label(p, "컨디션", Rect2(21, y - 1, 40, 12), "s", UI.SUB); UI.bar(p, Rect2(56, y + 2, W * 0.5 - 60, 7), m.cond / 100.0, Color("ffd84d") if m.cond >= 45 else Color("7fb0f0"))
		var top: bool = m.level >= 5; UI.label(p, "경험", Rect2(W * 0.5 + 4, y - 1, 30, 12), "s", UI.SUB); UI.bar(p, Rect2(W * 0.5 + 28, y + 2, W * 0.5 - 38, 7), 1.0 if top else inverse_lerp(Career.XP[m.level], Career.XP[m.level + 1], m.xp), Color("8ad0ff")); y += 15.0
	var sk := UI.panel(p, Rect2(7, y, W - 14, 58), "panel_in")
	UI.label(sk, "필살 " + D.skill, Rect2(7, 4, W - 28, 13), "b", UI.ORANGE); UI.para(sk, D.desc, Rect2(7, 18, W - 28, 24), "s")
	UI.label(sk, D.pas, Rect2(7, 43, W - 28, 11), "xs", Color("7a5a9a")); y += 61.0
	for k in m.perks:
		var P: Dictionary = Perks.LIST[k]; UI.label(p, P.name, Rect2(12, y, W - 20, 12), "s", Color("b0486a") if P.has("cls") else UI.INK); UI.label(p, P.desc, Rect2(12, y + 11, W - 20, 10), "xs", UI.SUB); y += 23.0
	if not m.has("uid"):                    # 새 용병단 고르기: 5레벨에 얻을 비기 미리 보기
		var X: Dictionary = Perks.LIST["x_" + m.cls]; UI.label(p, X.name, Rect2(12, y + 2, W - 20, 12), "s", Color("b0486a")); UI.para(p, X.desc, Rect2(12, y + 15, W - 24, 26), "s", UI.SUB); y += 48.0
		UI.para(p, "레벨이 오를 때마다 특성 셋 중 하나를 고름. 비기는 4레벨부터 나옴", Rect2(12, y, W - 24, 30), "s", UI.SUB)
	if m.perks.is_empty() and m.has("uid") and btns.size() > 0: UI.label(p, "특성 없음 — 레벨이 오르면 하나씩 고름", Rect2(12, y, W - 20, 12), "xs", UI.SUB)
	var by := r.size.y - 32.0; var bw := (W - 12.0) / maxf(btns.size(), 1.0)
	for i in btns.size(): var b: Array = btns[i]; var o := UI.button(p, b[0], Rect2(6 + i * bw, by, bw - 2, 26), b[2], b[1], "", "s" if btns.size() > 2 else "b"); o.disabled = not b[3]; o.tooltip_text = b[4]
	return p

## 상대 구단 요약
static func foe(par: Node, t: Dictionary, r: Rect2, title: String, cb: Callable) -> void:
	var p := UI.panel(par, r); var c := ColorRect.new(); c.color = Art.club_color(t.club); c.position = Vector2(8, 8); c.size = Vector2(5, 34); p.add_child(c)
	UI.label(p, title, Rect2(18, 7, 170, 11), "s", UI.ORANGE); UI.label(p, t.name, Rect2(18, 19, 176, 17), "h"); UI.label(p, t.motto, Rect2(18, 37, 178, 11), "xs", UI.SUB)
	var y := 52.0
	for m in t.units:
		var b := Button.new(); b.flat = true; b.position = Vector2(7, y); b.size = Vector2(r.size.x - 14, 33); b.focus_mode = Control.FOCUS_NONE; UI.panel(p, Rect2(b.position, b.size), "panel_in")
		UI.face(p, m, t.club, Rect2(10, y + 2, 32, 28), 1.0 if Classes.LIST[m.cls].get("boss", false) else 2.0); UI.label(p, m.name, Rect2(46, y + 3, 80, 13), "b"); UI.label(p, Classes.LIST[m.cls].name, Rect2(46, y + 17, 80, 11), "s", UI.SUB); stars(p, m.level, Vector2(r.size.x - 62, y + 6))
		if m.get("captain", false): UI.image(p, Art.icon("s_crown"), Vector2(r.size.x - 28, y + 17))
		b.pressed.connect(func(): Sfx.play("pick"); cb.call(m)); p.add_child(b); y += 35.0
	if y < r.size.y - 26.0: UI.label(p, "태세 %s · %s 노림" % [STANCE[t.stance][0], AIM[t.aim][0]], Rect2(10, r.size.y - 20, 180, 12), "s", UI.SUB)
