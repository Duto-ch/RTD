extends Node
## 지금 판·설정·저장

const SAVE := "user://save.json"

var run: Run
var meta := {best_week = 0, clears = 0, max_rate = 0, runs = 0, music = 0.6, sfx = 0.8, speed = 1, seen = {}}

func _ready() -> void:
	var d := _read()
	if d.has("meta"):
		for k in meta: if d.meta.has(k): meta[k] = d.meta[k]
	if d.get("run") != null: run = Run.from_dict(d.run)

func _read() -> Dictionary:
	if not FileAccess.file_exists(SAVE): return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return j if j is Dictionary else {}

func save() -> void:
	if run: for u in run.units: meta.seen[u.id] = maxi(int(meta.seen.get(u.id, 0)), u.star)  # 용병 명부
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({meta = meta, run = run.to_dict() if run and run.phase not in ["over", "clear"] else null}))

func start(rate: int) -> void:
	run = Run.create(randi(), rate); meta.runs += 1; save()

func finish(clear: bool) -> void:
	meta.best_week = maxi(int(meta.best_week), run.week)
	if clear:
		meta.clears += 1
		if run.rate >= int(meta.max_rate): meta.max_rate = mini(8, run.rate + 1)
	save()
