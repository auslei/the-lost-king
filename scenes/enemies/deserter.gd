extends Enemy
## Deserter: a runaway soldier with a long spear and a round shield.
## He walks and fights like the Skeleton (Patrol → Chase → Attack), with one twist:
## while he walks, his shield stops every hit that comes from the side he faces.
##
## How to get past the shield:
##   - hit him in the back (roll through him, or jump over),
##   - hit him while he attacks: the shield is down from the wind-up to the end of his recovery,
##   - or break his guard with one strong hit (`guard_break_damage` or more, e.g. the
##     Lance's heavy attack). That hit does no damage, but it stuns him ("Stagger"),
##     so your next hit is a critical.

@export_group("Shield")
## A hit this strong (or stronger) on the shield breaks his guard and stuns him.
## The Lance hits for 12 (light) and 30 (heavy): only the heavy one breaks it.
@export var guard_break_damage := 25.0
## Where the block spark appears: this far in front of him, this high above his feet.
@export var shield_spot := Vector2(12, -26)

const BLOCK_COLOR := Color(0.6, 0.8, 1.0)
const BREAK_COLOR := Color(1.0, 0.4, 0.3)


## True if his shield is in the way of this hit: he is walking (not attacking,
## stunned or dead) and the hit comes from the side he faces.
func guards(hit: Hitbox) -> bool:
	var shield_up := machine.is_in(&"Patrol") or machine.is_in(&"Chase")
	var from_front := signf(hit.global_position.x - global_position.x) == facing()
	return shield_up and from_front


func _on_hurt(hit: Hitbox) -> void:
	if not guards(hit):
		super(hit)  # no shield in the way: a normal hit (see Enemy._on_hurt)
		return
	var spot := Vector2(facing() * shield_spot.x, shield_spot.y)
	if hit.damage >= guard_break_damage:
		Sfx.play(self, Sfx.PARRY, 0.8)
		Spark.spawn(self, spot, BREAK_COLOR, 16.0)
		PopupText.spawn(self, "GUARD BREAK", BREAK_COLOR, Vector2(-24, -60))
		machine.change_to(&"Stagger")
	else:
		Sfx.play(self, Sfx.BLOCK)
		Spark.spawn(self, spot, BLOCK_COLOR, 8.0)
		if machine.is_in(&"Patrol"):
			machine.change_to(engage_state)  # hit from afar: now he is angry (as Enemy._on_hurt does)
