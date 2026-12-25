class_name QuestMark
extends Node2D
## The gold "!" over somebody who has a quest for you. Drawn in code; made by Npc.
## Its position is the bottom of the dot.

const GOLD := Color(1.0, 0.8, 0.25)

## The quest it stands for.
var quest := ""


func _ready() -> void:
	GameState.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = Quests.is_waiting(quest)


func _draw() -> void:
	# The black shapes behind are 1 px bigger all round: an outline.
	draw_colored_polygon([Vector2(-4, -15), Vector2(4, -15), Vector2(2.5, -4), Vector2(-2.5, -4)], Color.BLACK)
	draw_rect(Rect2(-2.5, -4, 5, 5), Color.BLACK)
	draw_colored_polygon([Vector2(-2.8, -14), Vector2(2.8, -14), Vector2(1.5, -5), Vector2(-1.5, -5)], GOLD)
	draw_rect(Rect2(-1.5, -3, 3, 3), GOLD)
