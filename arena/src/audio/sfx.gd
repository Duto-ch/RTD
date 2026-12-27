extends Node
## 효과음·배경음. 같은 소리가 한꺼번에 겹치지 않게 짧은 간격을 둔다
const LOUD := 0.3      # 전체 음량 (사용자 결정 2026-12-28: 너무 커서 70% 줄임) — 설정 막대는 이 안에서 움직인다
var vol_sfx := 0.8
var vol_bgm := 0.6
var _pool: Array[AudioStreamPlayer] = []
var _last := {}
var _bgm: AudioStreamPlayer
var _now := ""

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	AudioServer.set_bus_volume_db(0, linear_to_db(LOUD))
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); _pool.append(p)
	_bgm = AudioStreamPlayer.new(); add_child(_bgm)

func play(n: String, db := 0.0, pitch := 0.06) -> void:
	var path := "res://assets/sfx/%s.ogg" % n; var t := Time.get_ticks_msec()
	if vol_sfx <= 0.0 or t - _last.get(n, -999) < 45 or not ResourceLoader.exists(path): return
	_last[n] = t
	for p in _pool:
		if p.playing: continue
		p.stream = load(path); p.volume_db = db + linear_to_db(vol_sfx); p.pitch_scale = 1.0 + randf_range(-pitch, pitch); p.play(); return

func music(n: String) -> void:
	if n == _now: return
	_now = n; var path := "res://assets/bgm/%s.ogg" % n
	var tw := create_tween()
	if _bgm.playing: tw.tween_property(_bgm, "volume_db", -40.0, 0.4)
	tw.tween_callback(func():
		_bgm.stop()
		if n == "" or not ResourceLoader.exists(path): return
		var s: AudioStreamOggVorbis = load(path); s.loop = true; _bgm.stream = s; _bgm.volume_db = linear_to_db(maxf(vol_bgm, 0.0001)); _bgm.play())

func set_bgm(v: float) -> void: vol_bgm = v; _bgm.volume_db = linear_to_db(maxf(v, 0.0001))
