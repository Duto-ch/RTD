extends Node
## 효과음(동시 14개)과 배경음(부드럽게 바꿈)

var _pool: Array[AudioStreamPlayer] = []
var _bgm: AudioStreamPlayer
var _cache := {}
var _last := {}
var _cur := ""

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 14:
		var p := AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); _pool.append(p)
	_bgm = AudioStreamPlayer.new(); _bgm.bus = "Music"; add_child(_bgm)
	apply_volume()

func apply_volume() -> void:
	AudioServer.set_bus_volume_db(1, linear_to_db(maxf(0.0001, Game.meta.music * 0.5)))
	AudioServer.set_bus_volume_db(2, linear_to_db(maxf(0.0001, Game.meta.sfx)))

## 같은 소리는 gap 초 안에 겹치지 않게
func play(n: String, vol := 1.0, pitch := 1.0, gap := 0.04) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last.get(n, -9.0) < gap: return
	_last[n] = now
	if not _cache.has(n): _cache[n] = load("res://assets/sfx/%s.wav" % n)
	for p in _pool:
		if not p.playing:
			p.stream = _cache[n]; p.volume_db = linear_to_db(vol); p.pitch_scale = pitch * randf_range(0.97, 1.03); p.play()
			return

func music(n: String, pitch := 1.0) -> void:
	if n == _cur: return
	_cur = n
	var tw := create_tween()
	if _bgm.playing: tw.tween_property(_bgm, "volume_db", -40.0, 0.4)
	tw.tween_callback(func():
		if n == "": _bgm.stop(); return
		var s: AudioStreamMP3 = load("res://assets/audio/%s.mp3" % n); s.loop = true
		_bgm.stream = s; _bgm.pitch_scale = pitch; _bgm.volume_db = -30; _bgm.play())
	if n != "": tw.tween_property(_bgm, "volume_db", 0.0, 0.6)
