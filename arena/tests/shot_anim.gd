extends Node
## 애니메이션 목록용 촬영: 모든 캐릭터를 한 줄로 세우고 동작마다 장면을 뜬다. tools/animlist.sh 가 부른다
const W := 184; const H := 176
const ACTS := {"idle": [12, 30], "walk": [10, 8], "attack": [20, 26], "skill": [20, 34], "hurt": [20, 16], "stun": [20, 8], "death": [20, 44], "win": [20, 10]}      # 초당 장수, 장수
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[1]; var ids: Array = Art.J.chars.keys(); var vp := SubViewport.new(); vp.size = Vector2i(W * ids.size(), H); vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST; add_child(vp)
	var meta := {"ids": ids, "w": W, "h": H, "acts": {}}
	for act in ACTS:
		var fps: int = ACTS[act][0]; var n: int = ACTS[act][1]; var dt := 1.0 / fps
		var L: Array[UnitView] = []
		for i in ids.size():
			var u := BUnit.new(); u.cls = ids[i]; u.def = Classes.LIST[u.cls]; u.info = {"cls": u.cls}; u.hp = 1.0; u.face = 1.0
			var o := BUnit.new(); o.pos = Vector2(60, 0); u.target = o
			var v := UnitView.new().setup(u, "teal"); v.phase = 1.5 if act == "idle" else 0.0; v.last = u.pos; vp.add_child(v); L.append(v)
		for f in n:
			for i in ids.size(): var v := L[i]; _step(v, act, f, dt); v.tick(dt); if v.fire != null: v.fire.set_process(false); v.fire._process(dt)      # 불꽃도 촬영 간격에 맞춰 흐르게
			for i in ids.size(): L[i].position = Vector2(i * W + 88, H - 44)
			await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s_%02d.png" % [out, act, f])
		meta.acts[act] = {"fps": fps, "n": n}
		for v in L: v.queue_free()
		await get_tree().process_frame
	FileAccess.open(out + "/meta.json", FileAccess.WRITE).store_string(JSON.stringify(meta)); print("찍음"); get_tree().quit()

func _step(v: UnitView, act: String, f: int, dt: float) -> void:
	var u := v.u; var t := f * dt
	match act:
		"walk": u.pos.x += u.def.spd * dt; u.target = null
		"attack":
			var w: float = u.def.wind; v.wind_total = w
			if t < 0.1: u.state = BUnit.IDLE
			elif t < 0.1 + w: u.state = BUnit.WIND; u.t = 0.1 + w - t
			elif u.state == BUnit.WIND: u.state = BUnit.RECOVER; v.since = 0.0
		"skill":
			var s: float = t - 0.15
			var ch: Array = {"sword": ["whirl", 1.2], "puppet": ["whirl", 1.2], "hammer": ["slam", 0.42], "monk": ["flurry", 1.0], "bomber": ["bombs", 0.9], "storm": ["bolts", 0.9], "spear": ["dash", 0.4], "beast": ["dash", 0.6]}.get(u.cls, [])
			if s < 0.0: return
			if f == 3: v.since = 0.0
			if not ch.is_empty(): u.ch = {"k": ch[0], "t": ch[1] - s} if s < ch[1] else {}
			if u.cls == "duelist": u.riposte = maxf(0.0, 1.1 - s)
		"hurt": if f == 3: v.flash = 0.07; v.hurt = 0.12
		"stun": u.stun = 1.0
		"death": if f == 4: u.hp = 0.0; u.state = BUnit.DEAD; v.pop(105.0); v.flash = 0.07
		"win": v.won = true
