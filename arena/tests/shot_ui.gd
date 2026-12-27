extends Node
## 운영 화면을 차례로 찍는다: tests/view.sh shot_ui <폴더> [씨앗]
var dir := ""
var main: Control
func snap(n: String, wait := 0.5) -> void:
	await load("res://tests/run.gd").shoot(self, wait, "%s/u_%s.png" % [dir, n])
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); dir = a[1]; seed(7)
	main = load("res://src/main.tscn").instantiate(); add_child(main); await snap("title", 2.0)
	main.show_now(NewClub.new()); await snap("new")
	Game.c = Career.new().start("새벽 용병단", "teal", "sword", 5); var c := Game.c; c.d.money = 900
	for i in 3: c.buy(0)
	c.auto_slots(); c.d.roster[0].xp = 120; c.d.league = 2; c.d.season = 3; c.d.relics = {"drum": true, "boots": true}; c.new_season(); c.d.event = ""; c.level_up(c.d.roster[1], "tough"); c.level_up(c.d.roster[1], "leech"); c.d.roster[2].wins = 4
	for t in ["camp", "market", "lineup", "league"]: c.d.tut[t] = t != "camp"
	c.d.tut.erase("camp")
	for t in ["camp", "market", "lineup", "league"]:
		var h := HubScreen.new(); h.tab = t; main.show_now(h)
		if t == "market": h._pick(c.d.market[0], "buy")
		if t == "lineup": h._pick(c.d.roster[1])
		await snap(t, 1.2 if t == "camp" else 0.4)
	var h := HubScreen.new(); main.show_now(h); h._level(c.d.roster[0]); await snap("level")
	for m in h.get_children(): if m is Modal: m.queue_free()
	c.d.event = "master"; c.d.event_who = c.d.roster[2].uid; h._event(); await snap("event"); c.d.event = ""
	c.fill_lineup(); var x := MatchScreen.new(); main.show_now(x); await snap("versus", 3.5)
	var s := c.make_battle(); while s.winner < 0: s.step(); s.events.clear()
	x.sum = c.settle(s, 1.8); x.sum.league = 2; UI.clear(x); x._crowd = null; x._table(); await snap("result", 1.8)
	c.d.over = "win"; var e := EndScreen.new(); e.c = c; main.show_now(e); await snap("end", 1.5); get_tree().quit()
