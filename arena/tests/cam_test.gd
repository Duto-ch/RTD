extends Node
## 카메라: 경기장 밖을 비추지 않는가 · 손으로 옮기면 그 자리에 머물다 싸움터로 돌아오는가 · 대장 조종 때 대장이 화면 안에 있는가
func _ready() -> void:
	var bad := 0; var lim := BattleSim.WORLD - BattleView.VIEW
	var v := BattleView.new(); add_child(v); v.set_process(false)
	v.begin(BattleSim.new().setup(Bots.team(["sword", "archer"], 2, 1), Bots.team(["guard", "pyro"], 2, 2), 3), {"arena": "sand", "clubs": ["teal", "coral"], "names": ["가", "나"]})
	v.phase = "fight"; v.sim.units[0].captain = true
	for p in [Vector2(-900, -900), Vector2(9000, 9000), Vector2(0, 9000)]:
		v.look(p); v._camera(0.016)
		if v.off.x < 0.0 or v.off.y < 0.0 or v.off.x > lim.x or v.off.y > lim.y: bad += 1; print("경기장 밖: ", p, " -> ", v.off)
	v.look(Vector2(0, 0)); for i in 60: v._camera(1.0 / 60.0)
	if v.off.x > 1.0: bad += 1; print("옮긴 자리에 머물지 않음 ", v.off)
	for i in 400: v._camera(1.0 / 60.0)
	if absf(v.off.x + 320.0 - BattleSim.START.x) > 200.0: bad += 1; print("싸움터로 안 돌아옴 ", v.off)
	v.sim.units[0].pos = Vector2(1180, 400); v._toggle(); for i in 200: v._camera(1.0 / 60.0)
	if not Rect2(v.off, BattleView.VIEW).has_point(v.sim.units[0].pos): bad += 1; print("대장이 화면 밖 ", v.off)
	print("카메라 검사: ", "통과" if bad == 0 else "실패 %d" % bad); get_tree().quit(bad)
