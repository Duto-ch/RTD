class_name TitleScreen
extends Control
var main: Node
var road: Array[Actor] = []
var clock := 0.0
var logo: Node2D

func open() -> void:
	UI.image(self, Art.tex("arenas/title"), Vector2.ZERO, 2.0); Sfx.music("title")
	for b in [[118, 134], [185, 134]]: var f := Fx.make("brazier", Vector2(b[0], b[1])); f.scale = Vector2(2, 2); f.position *= 2.0; add_child(f)
	var team := ["bard", "guard", "sword", "priest", "archer", "pyro", "rogue", "hammer"]
	for i in team.size():
		var a := Actor.make({"cls": team[i]}, ["teal", "coral", "royal", "gold"][i % 4], Vector2(-30 - i * 52, 322 + (i % 2) * 14), 3.0); road.append(a); add_child(a)
	logo = Logo.new(); logo.position = Vector2(320, 78); add_child(logo)
	var y := 132.0
	if Game.has_save(): UI.button(self, "이어하기", Rect2(250, y, 140, 30), _continue, "orange"); y += 34.0
	UI.button(self, "새 용병단", Rect2(250, y, 140, 30), func(): main.go(func(): return NewClub.new()), "white" if Game.has_save() else "orange"); y += 34.0
	var web := OS.has_feature("web"); UI.button(self, "설정", Rect2(250, y, 140 if web else 68, 26), func(): add_child(Modal.settings()), "white")
	if not web: UI.button(self, "끝내기", Rect2(322, y, 68, 26), func(): get_tree().quit(), "white")

func _continue() -> void:
	if Game.load_save(): main.hub()
	else: add_child(Modal.message("저장을 읽지 못함", "저장 파일이 망가졌거나 다른 판의 것. 새 용병단으로 시작해야 함"))

func _process(dt: float) -> void:
	clock += dt; logo.position.y = 78.0 + roundf(sin(clock * 1.6) * 2.0)
	for a in road:
		a.position.x += 34.0 * dt; a.u.pos.x += 34.0 * dt
		if a.position.x > 690.0: a.position.x -= 52.0 * road.size() + 330.0

class Logo extends Node2D:
	func _draw() -> void:
		draw_set_transform(Vector2(12, -86), 0.0, Vector2(2, 2)); draw_texture(Art.icon("crown"), Vector2.ZERO); draw_set_transform(Vector2.ZERO)
		var f := UI.font("big"); var s := "모래왕관"
		for layer in [[5, 26, "2a1830"], [0, 22, "5a2a44"], [0, 10, "fffaf0"], [3, 0, "c8481c"], [0, 0, "ff9a2e"]]:      # 겹마다 네 글자를 모두 그려야 옆 글자 테두리가 덮지 않는다
			for i in s.length():
				var p := Vector2(-146.0 + i * 74.0, 26.0 - [0, 5, 5, 0][i] + layer[0])
				if layer[1] > 0: draw_string_outline(f, p, s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 72, layer[1], Color(layer[2]))
				else: draw_string(f, p, s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color(layer[2]))
