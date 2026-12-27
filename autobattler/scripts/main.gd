extends Node2D
## 화면 갈아 끼우기 + 마름모 전환 + 메뉴

var screen: Node
var wipe: ColorRect
var over: CanvasLayer
var busy := false

const WIPE := "shader_type canvas_item;
uniform float p = 0.0; uniform bool rev = false;
void fragment(){ vec2 g = UV * vec2(32.0, 18.0); vec2 c = floor(g); vec2 f = fract(g) - 0.5; float d = (c.x / 32.0 + c.y / 18.0) * 0.5; if (rev) d = 1.0 - d;
float k = clamp(p * 2.0 - d, 0.0, 1.0); COLOR = vec4(0.075, 0.045, 0.085, step(abs(f.x) + abs(f.y), k * 1.02 - 0.01)); }"

func _ready() -> void:
	name = "Main"; get_window().title = "Blades on Credit"  # 프로젝트 이름은 그대로 — 바꾸면 저장 폴더가 달라져 기록을 잃는다
	over = CanvasLayer.new(); over.layer = 10; add_child(over)
	wipe = ColorRect.new(); wipe.size = Vector2(640, 360); wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = WIPE; wipe.material = m; over.add_child(wipe)
	swap(Title.new(), true)

func swap(n: Node, now := false) -> void:
	if busy: return
	busy = true
	var m: ShaderMaterial = wipe.material
	m.set_shader_parameter("rev", false)
	if not now:
		Sfx.play("whoosh", 0.6)
		var a := create_tween(); a.tween_method(func(x): m.set_shader_parameter("p", x), 0.0, 1.0, 0.32); await a.finished
	if screen: screen.queue_free()
	screen = n; add_child(n)
	await get_tree().process_frame
	m.set_shader_parameter("rev", true)
	var z := create_tween(); z.tween_method(func(x): m.set_shader_parameter("p", x), 1.0, 0.0, 0.34)
	busy = false

## 지금 판 단계에 맞는 화면으로
func go() -> void:
	var r := Game.run
	if r == null: swap(Title.new()); return
	match r.phase:
		"prep":
			var f := Field.new(r); f.done.connect(go); swap(f)
		"settle": r.after_settle(); go()  # 정산 중에 껐다 켠 경우
		"over", "clear":
			Game.finish(r.phase == "clear"); swap(Result.new(r))
		_:
			var t := Tavern.new(r); t.done.connect(go); swap(t)

func menu() -> void:
	if over.has_node("menu"): over.get_node("menu").queue_free(); return
	var c := Control.new(); c.name = "menu"; c.size = Vector2(640, 360); c.mouse_filter = Control.MOUSE_FILTER_STOP; over.add_child(c); over.move_child(c, 0)
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, 0.55); dim.size = c.size; dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(dim)
	var p := UI.panel("paper", Rect2(220, 70, 200, 220), 6); c.add_child(p); UI.pop(p, 0.85, 0.2)
	p.add_child(UI.label("설정", 12, UI.INK, Vector2(0, 10), 200, 1))
	var y := 38.0
	for k in [["배경음", "music"], ["효과음", "sfx"]]:
		p.add_child(UI.label(k[0], 11, UI.INK, Vector2(20, y)))
		var s := HSlider.new(); s.position = Vector2(72, y - 1); s.size = Vector2(108, 16); s.max_value = 1; s.step = 0.05; s.value = Game.meta[k[1]]; p.add_child(s)
		s.value_changed.connect(func(v): Game.meta[k[1]] = v; Sfx.apply_volume(); Game.save()); y += 24
	p.add_child(UI.button("계속하기", "green", Rect2(30, 96, 140, 26), menu))
	p.add_child(UI.button("도움말", "plain", Rect2(30, 126, 140, 26), func(): menu(); help()))
	var in_run := Game.run != null and not (screen is Title)
	if in_run:
		var q := UI.button("판 포기", "red", Rect2(30, 156, 140, 26), Callable()); p.add_child(q); q.set_meta("n", 0)
		q.pressed.connect(func():
			if q.get_meta("n") == 0: q.set_meta("n", 1); q.text = "정말 포기?"; return
			menu(); Game.run.phase = "over"; go())
		p.add_child(UI.button("처음 화면으로", "plain", Rect2(30, 186, 140, 24), func(): menu(); Game.save(); swap(Title.new()), 9))

func help() -> void:
	var c := Control.new(); c.size = Vector2(640, 360); c.mouse_filter = Control.MOUSE_FILTER_STOP; over.add_child(c); over.move_child(c, 0)
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, 0.6); dim.size = c.size; dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(dim)
	var p := UI.panel("paper", Rect2(40, 18, 560, 324), 6); c.add_child(p); UI.pop(p, 0.9, 0.2)
	p.add_child(UI.label("용병단 운영 지침", 12, UI.INK, Vector2(0, 10), 560, 1))
	var y := 34.0
	for s in [["돈 = 목숨", "전투에 져도 끝나지 않음 · 사흘마다 오는 수금일에 빚을 못 갚으면 파산"], ["의뢰", "적 구성·진형·보수를 보고 고름 · 지면 처치한 만큼만 받음 · 쓰러진 용병마다 치료비 1G"],
		["인연", "용병마다 정해진 칸의 동료를 강하게 함 · 카드의 작은 칸 그림에서 색칠된 곳 · 끌어 보면 이어질 선이 미리 보임"], ["외상", "한 주에 한 번 돈을 빌림 · 다음 주 빚에 이자까지 더해짐 · 6주차부터는 안 빌려줌"], ["별 승급", "같은 용병 3명 → ★2 · 다시 3명 → ★3 · 체력과 공격력, 인연이 모두 강해짐"],
		["명당", "전장마다 빛나는 칸 둘 · 거기 선 용병만 그 장소의 힘을 받음 · 장소는 의뢰 그림에서 미리 보임"], ["파벌", "필드에 같은 파벌의 서로 다른 용병이 2·4·6명이면 효과"], ["성과급", "전투 중 용병을 누르면 돈을 내고 스킬 즉시 발동 · 1G부터, 한 전투에서 줄 때마다 1G씩 비싸짐"], ["연장전", "이긴 뒤 받은 돈을 걸고 40% 강한 적과 한 번 더 · 이기면 1.5배, 지면 0G · 한 주에 한 번"], ["조작", "끌어서 배치 · 오른쪽 클릭 해고 · R 리롤 · E 인원 늘리기 · Q 외상 · Space 출전"]]:
		p.add_child(UI.label(s[0], 12, Color("a8501c"), Vector2(18, y))); p.add_child(UI.label(s[1], 9, UI.INK, Vector2(86, y + 1), 456)); y += 10 + 12 * UI.lines(s[1], 9, 456)
	p.add_child(UI.button("확인", "green", Rect2(230, 290, 100, 26), func(): c.queue_free()))

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: menu()
