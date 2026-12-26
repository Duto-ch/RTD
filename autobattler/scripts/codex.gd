class_name Codex
extends Node2D
## 용병 명부: 한 번이라도 고용한 용병이 채워진다

var tip_box: Control

func _ready() -> void:
	var bg := Sprite2D.new(); bg.centered = false; bg.texture = load("res://assets/bg/tavern.png"); bg.modulate = Color(0.55, 0.48, 0.5); add_child(bg)
	add_child(Ambient.new("tavern"))
	var seen: Dictionary = Game.meta.seen; var ui := Control.new(); add_child(ui)
	ui.add_child(UI.sign_("용병 명부  %d / %d" % [seen.size(), DB.UNITS.size()], 8))
	ui.add_child(UI.panel("paper", Rect2(86, 40, 468, 288), 6)); tip_box = Control.new()
	var y := 46.0
	for f in DB.FAC:
		ui.add_child(Cards.badge(Cards.FAC_ICON[f], DB.FAC[f].col, Vector2(98, y + 8))); ui.add_child(UI.label(DB.FAC[f].s, 11, DB.FAC[f].col.darkened(0.45), Vector2(94, y + 22), 26, 1))
		var ids := DB.UNITS.keys().filter(func(k): return DB.UNITS[k].f == f); ids.sort_custom(func(a, b): return DB.UNITS[a].t < DB.UNITS[b].t)
		for i in ids.size():
			var id: String = ids[i]; var on: bool = seen.has(id)
			var p := UI.panel("card%d" % DB.UNITS[id].t if on else "slot", Rect2(130 + i * 51, y, 48, 44), 6); p.mouse_filter = Control.MOUSE_FILTER_STOP; ui.add_child(p)
			var c := Cards.Face.new(id, Vector2(42, 38), 1.334); c.position = Vector2(3, 3); p.add_child(c)
			if not on: c.modulate = Color(0.08, 0.05, 0.1, 0.8); continue
			for s in int(seen[id]) if seen[id] > 1 else 0: p.add_child(UI.icon("star_on", Color.WHITE, Vector2(4 + s * 8, 3), "ui/"))
			p.mouse_entered.connect(func():
				UI.clear(tip_box); var t := Cards.unit_tip(id, 1); tip_box.add_child(t)
				t.position = Vector2(p.position.x + 52 if i < 4 else p.position.x - t.size.x - 4, clampf(p.position.y - 30, 4, 356 - t.size.y)))
			p.mouse_exited.connect(func(): UI.clear(tip_box))
		y += 47
	add_child(tip_box)
	ui.add_child(UI.button("돌아가기", "green", Rect2(270, 332, 100, 24), func(): get_tree().root.get_node("Main").swap(Title.new())))
