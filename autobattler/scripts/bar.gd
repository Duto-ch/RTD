class_name Bar
extends Node2D
## 머리 위 체력·보호막·마나 막대 (줄어든 만큼 흰 자국이 따라 줄어듦)

var u: Battle.U
var cam: Node2D
var w := 20.0
var lag := 1.0

func _process(dt: float) -> void:
	visible = u.alive
	var r := u.hp / u.mhp
	lag = maxf(r, lag - dt * 0.7) if lag > r else r
	scale = Vector2.ONE / cam.scale.x  # 확대돼도 제 도트 크기
	queue_redraw()

func _draw() -> void:
	var x := -w / 2
	draw_rect(Rect2(x - 1, -1, w + 2, 5 if u.mmax > 0 and not u.sk.is_empty() else 4), Color(0.09, 0.05, 0.1, 0.85))
	draw_rect(Rect2(x, 0, w * lag, 2), Color("fff3d6"))
	draw_rect(Rect2(x, 0, w * u.hp / u.mhp, 2), Color("7be04a") if u.side == 0 else Color("f0563c"))
	if u.sh > 0: draw_rect(Rect2(x, 0, w * minf(1, u.sh / u.mhp), 1), Color("9fe0ff"))
	if not u.sk.is_empty(): draw_rect(Rect2(x, 3, w * clampf(u.mana / u.mmax, 0, 1), 1), Color("5fb4ff") if u.mana < u.mmax else Color.WHITE)
	for i in u.star if u.side == 0 else 0:
		if u.star > 1: draw_rect(Rect2(-u.star * 2 + i * 4, -5, 3, 3), Color(0.1, 0.05, 0.1)); draw_rect(Rect2(-u.star * 2 + i * 4 + 0.5, -4.5, 2, 2), Color("ffd24a"))
