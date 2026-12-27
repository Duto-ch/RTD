class_name BUnit
extends RefCounted
## 전투 중인 한 명. 화면과 무관한 순수 상태 — 규칙은 BattleSim·Skills 가 바꾼다.
const HP_K := 1.62           # 경기 길이를 정하는 값 (클수록 길다)
enum { IDLE, WIND, RECOVER, CAST, DASH, DEAD }

var id := 0
var team := 0
var cls := ""
var def: Dictionary
var info: Dictionary          # 용병 원본(이름·외모·레벨). 화면이 쓴다
var name := ""
var level := 1
var perks := {}
var captain := false
var controlled := false

var hp := 1.0
var maxhp := 1.0
var atk := 1.0
var interval := 1.0
var reach := 24.0
var spd := 50.0
var armor := 0.0
var crit := 0.08
var radius := 13.0

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var push := Vector2.ZERO      # 밀려나는 속도 (빨리 줄어듦)
var face := 1.0
var state := IDLE
var t := 0.0                  # 지금 상태의 남은 시간
var cd := 0.0                 # 다음 기본 공격까지
var think := 0.0
var target: BUnit = null
var energy := 0.0
var shield := 0.0
var combo := 0
var strikes := 0
var kite := 0.0
var kite_cd := 0.0
var dodge_cd := 0.0
var home := Vector2.ZERO      # 진형 자리
var life := -1.0              # 소환수 수명 (-1 = 무한)
var wait := 0.0               # 기력이 찬 채 기다린 시간
var ch := {}                  # 지금 쓰는 지속 스킬 (Skills 가 관리)

# 남은 시간들
var stun := 0.0
var slow := 0.0
var slow_amt := 0.0
var haste := 0.0
var haste_amt := 0.0
var burn := 0.0
var burn_dps := 0.0
var burn_src: BUnit = null
var dr := 0.0
var dr_amt := 0.0
var invuln := 0.0
var stealth := 0.0
var rage := 0.0
var riposte := 0.0
var taunt := 0.0
var taunter: BUnit = null
var mark := 0.0
var bonus_atk := 0.0          # 쌓이는 공격력 (복수심·사자왕)

# 기록
var dealt := 0.0
var taken := 0.0
var healed := 0.0
var kills := 0

func has(p: String) -> bool: return perks.has(p)
func alive() -> bool: return state != DEAD
func ratio() -> float: return hp / maxhp
func ranged() -> bool: return reach > 80.0
func power() -> float: return atk * (1.0 + bonus_atk)
func ready() -> bool: return state == IDLE or state == RECOVER

func setup(m: Dictionary, team_: int, id_: int) -> BUnit:
	info = m; cls = m.cls; def = Classes.LIST[cls]; team = team_; id = id_
	name = m.get("name", def.name); level = m.get("level", 1); captain = m.get("captain", false)
	for p in m.get("perks", []): perks[p] = true
	var g: float = 1.0 + 0.09 * (level - 1)
	var q: float = m.get("talent", 1.0)      # 재능: 같은 직업이라도 0.9~1.12
	maxhp = def.hp * HP_K * g * q * m.get("hp_mul", 1.0) * (1.22 if has("tough") else 1.0)
	atk = def.atk * g * q * m.get("atk_mul", 1.0) * (1.16 if has("sharp") else 1.0)
	interval = def.int / (1.16 if has("quick") else 1.0)
	reach = def.range; armor = def.armor
	spd = def.spd * (1.25 if has("hunter") else 1.0)
	crit = 0.08 + (0.10 if has("star") else 0.0)
	if captain: maxhp *= 1.12; atk *= 1.08
	if def.get("boss", false): radius = 17.0
	hp = maxhp
	energy = 60.0 if has("ready") else 0.0
	return self
