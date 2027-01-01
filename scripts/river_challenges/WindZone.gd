@tool
extends Node2D
## The local right direction (red arrow) is the direction of the wind.

@export_range(20.0, 250.0, 1.0) var radius: float = 115.0:
	set(value):
		radius = value
		queue_redraw()

@export_range(0.0, 400.0, 1.0) var push_strength: float = 180.0

func _ready() -> void:
	if not Engine.is_editor_hint() and not is_in_group("manual_wind_zones"):
		add_to_group("manual_wind_zones")
	z_index = 6
	queue_redraw()

func push_at(world_point: Vector2) -> Vector2:
	var distance := global_position.distance_to(world_point)
	if distance >= radius:
		return Vector2.ZERO
	var strength := clampf((1.0 - distance / radius) * 3.0, 0.0, 1.0)
	return Vector2.RIGHT.rotated(global_rotation) * push_strength * strength

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if Engine.is_editor_hint():
		draw_circle(Vector2.ZERO, radius, Color(0.25, 0.8, 1.0, 0.12))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.4, 0.85, 1.0, 0.7), 2.0)
	var phase := 0.0 if Engine.is_editor_hint() else fmod(Time.get_ticks_msec() * 0.00035, 1.0)
	for index in range(3):
		var progress := fmod(phase + float(index) / 3.0, 1.0)
		var arrow := Vector2(progress * 120.0 - 60.0, 0.0)
		var tint := Color(0.72, 0.93, 1.0, 0.55 * sin(progress * PI))
		draw_line(arrow - Vector2(9, 0), arrow + Vector2(8, 0), tint, 2.0)
		draw_line(arrow + Vector2(8, 0), arrow + Vector2(0, 5), tint, 2.0)
		draw_line(arrow + Vector2(8, 0), arrow - Vector2(0, 5), tint, 2.0)
	if Engine.is_editor_hint():
		draw_line(Vector2(0, 20), Vector2(45, 20), Color.ORANGE, 3.0)
		draw_line(Vector2(45, 20), Vector2(35, 14), Color.ORANGE, 3.0)
		draw_line(Vector2(45, 20), Vector2(35, 26), Color.ORANGE, 3.0)
