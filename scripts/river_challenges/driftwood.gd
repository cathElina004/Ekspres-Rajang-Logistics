@tool
extends Node2D
## Place instances under Buildings/BLevel2 in GameWorld to control positions.

@export var drift_distance: float = 8.0
@export var drift_speed: float = 0.7
@export var collision_width: float = 14.0
@export var collision_half_length: float = 26.0
var phase := 0.0

func _ready() -> void:
	if not is_in_group("manual_driftwood"):
		add_to_group("manual_driftwood")
	z_index = 6
	queue_redraw()

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	phase = fmod(phase + delta * drift_speed, TAU)
	queue_redraw()

func _drift_offset() -> Vector2:
	return Vector2(0, sin(phase) * drift_distance)

func contains_world_point(point: Vector2) -> bool:
	var local_point := to_local(point) - _drift_offset()
	var nearest := Geometry2D.get_closest_point_to_segment(local_point, Vector2(-collision_half_length, 0), Vector2(collision_half_length, 0))
	return local_point.distance_to(nearest) <= collision_width

func _draw() -> void:
	var center := _drift_offset()
	var angle := sin(phase) * 0.08
	draw_set_transform(center + Vector2(0, 4), angle, Vector2.ONE)
	draw_line(Vector2(-29, 0), Vector2(29, 0), Color(0.05, 0.22, 0.27, 0.55), 16.0, true)
	draw_set_transform(center, angle, Vector2.ONE)
	draw_line(Vector2(-28, 0), Vector2(28, 0), Color("#55331e"), 16.0, true)
	draw_line(Vector2(-27, 0), Vector2(27, 0), Color("#a56b38"), 12.0, true)
	draw_line(Vector2(-9, -2), Vector2(0, -13), Color("#704421"), 5.0, true)
	draw_line(Vector2(-20, -3), Vector2(17, -3), Color("#d39b58"), 2.0)
	draw_circle(Vector2(27, 0), 6.0, Color("#e3b576"))
	draw_circle(Vector2(27, 0), 2.5, Color("#936036"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
