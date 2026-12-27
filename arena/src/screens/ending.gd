class_name EndScreen
extends Control
## 왕관을 얻었거나 하트를 모두 잃었을 때
var main: Node
var c: Career
var t := 0.0
var bits := Crowd.new()

func open() -> void:
	var win: bool = c.d.over == "win"; Sfx.music("title" if win else "camp"); UI.image(self, Art.tex("arenas/crown" if win else "arenas/camp"), Vector2(-320 if win else 0, 0), 2.0)
	if not win: var d := ColorRect.new(); d.color = Color(0.12, 0.08, 0.25, 0.55); d.size = size; add_child(d)
	var us: Array = c.d.roster.duplicate(); us.sort_custom(func(a, b): return a.uid == c.d.captain or a.mvp > b.mvp and b.uid != c.d.captain)
	for i in mini(us.size(), 7):
		var k: int = [0, 1, -1, 2, -2, 3, -3][i]; var a := Actor.make(us[i], c.d.club, Vector2(320 + k * 74, 244 + absi(k) * 6), 5.0 if i == 0 else 3.0, 1.0 if k <= 0 else -1.0); a.v.won = win; add_child(a)
	UI.label(self, "왕관을 얻었다!" if win else "용병단 해산", Rect2(0, 14, 640, 48), "huge", Color("ffd84d") if win else Color("d8d0f0"), HORIZONTAL_ALIGNMENT_CENTER, UI.INK)
	var s := UI.panel(self, Rect2(150, 276, 340, 74)); var cap := c.by_id(c.d.captain)
	UI.label(s, "%s · %d번째 시즌 · %d승 %d패" % [c.d.name, c.d.season - 1, c.d.stats.win, c.d.stats.loss], Rect2(0, 8, 340, 16), "b", UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(s, "대장 %s 함께 %s" % [UI.josa(cap.get("name", "용병"), "과", "와"), "전설로 남았다" if win else "다음을 기약했다"], Rect2(0, 24, 340, 14), "s", UI.SUB, HORIZONTAL_ALIGNMENT_CENTER); UI.button(s, "타이틀로", Rect2(110, 42, 120, 26), func(): Game.clear(); main.title(), "orange")
	if win: bits.scale = Vector2(2, 2); add_child(bits); var b := Crowd.Bits.new(); b.c = bits; bits.add_child(b)

func _process(dt: float) -> void:
	t += dt
	if c.d.over == "win": bits.tick(dt); if randf() < dt * 6.0: bits.confetti(Vector2(randf_range(40, 280), 0), 7)
