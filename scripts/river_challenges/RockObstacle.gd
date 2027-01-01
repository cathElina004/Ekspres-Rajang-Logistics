@tool
extends Node2D
## Duplicate this scene in GameWorld under Buildings/BLevel3.

@export_range(8.0, 60.0, 1.0) var collision_radius: float = 19.0:
	set(value):
		collision_radius = value
		queue_redraw()

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("manual_rocks")
	queue_redraw()

func contains_world_point(point: Vector2) -> bool:
	return to_local(point).length() <= collision_radius

func _draw() -> void:
	var factor := collision_radius / 19.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * factor)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-16, 6), Vector2(-12, -6), Vector2(-3, -13),
		Vector2(10, -9), Vector2(17, 4), Vector2(8, 10)
	]), Color("#555d65"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12, -6), Vector2(-3, -13), Vector2(7, -8), Vector2(-2, 0)
	]), Color("#92999a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
