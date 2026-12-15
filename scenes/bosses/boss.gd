class_name Boss
extends Enemy
## A boss: an Enemy with a name, a health bar, two phases and a big reward.
##
##   - Asleep until wake() (the fog gate calls it when you walk in).
##   - Below `phase_two_at` health it roars and enters phase 2: everything gets
##     faster (tempo) and phase-2-only moves unlock.
##   - Beaten once = beaten forever (GameState.defeated_bosses). Drops Ashes,
##     rare shards and a weapon.

signal woke
signal phase_changed(phase: int)

## Unique name used by the save file. Never reuse one.
@export var boss_id := "boss"
@export var display_name := "Boss"

@export_group("Phases")
## Phase 2 starts at this fraction of health (0.5 = half).
@export_range(0.0, 1.0) var phase_two_at := 0.5
## Phase 2 speed: wind-ups and pauses are this many times shorter (1.35 = 35% faster).
@export var phase_two_tempo := 1.35

@export_group("Boss rewards")
@export var drop_weapon: Weapon
@export var rare_shard_reward := 2

var phase := 1
var awake := false


func _ready() -> void:
	if boss_id in GameState.defeated_bosses:
		queue_free()  # already beaten
		return
	add_to_group("boss")
	super()
	health.changed.connect(_on_health_changed)


## Speed factor for the current phase. States divide their timings by it.
func tempo() -> float:
	return phase_two_tempo if phase == 2 else 1.0


func wake() -> void:
	if awake:
		return
	awake = true
	woke.emit()
	machine.change_to(engage_state)


func _on_health_changed(current: float, maximum: float) -> void:
	if phase == 1 and current > 0.0 and current <= maximum * phase_two_at:
		phase = 2
		phase_changed.emit(2)
		machine.change_to(&"Roar")


func _give_rewards() -> void:
	super()  # Ashes (Enemy saves once all rewards are in)
	GameState.rare_shards += rare_shard_reward
	GameState.defeated_bosses.append(boss_id)
	PopupText.spawn(self, "+%d RARE SHARDS" % rare_shard_reward, Color(0.9, 0.6, 1.0), Vector2(-36, -96))
	if drop_weapon and not drop_weapon.resource_path in GameState.found_weapons:
		GameState.found_weapons.append(drop_weapon.resource_path)
		var p := player()
		if p is Player:
			p.arsenal.add_weapon(drop_weapon)
		PopupText.spawn(self, "NEW WEAPON: %s" % drop_weapon.display_name, Color(1.0, 0.85, 0.4), Vector2(-56, -110))
	GameState.changed.emit()
