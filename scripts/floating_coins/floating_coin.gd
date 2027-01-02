extends Node2D
## A collectible that checks the boat's position without blocking movement.

signal collected(value: int)

@export var coin_value: int = 10
@export var pickup_radius: float = 42.0
var boat: Node2D
var taken := false
var phase := 0.0
var previous_boat_position: Vector2
var has_previous_position := false

func _ready() -> void:
	phase = fmod(global_position.x * 0.031 + global_position.y * 0.017, TAU)
	z_index = 8

func _process(delta: float) -> void:
	if taken:
		return
	phase = fmod(phase + delta * 3.5, TAU)
	queue_redraw()
	if is_instance_valid(boat) and boat.is_visible_in_tree():
		var current_position := boat.global_position
		var closest := current_position
		if has_previous_position and previous_boat_position != current_position and previous_boat_position.distance_to(current_position) < 100.0:
			closest = Geometry2D.get_closest_point_to_segment(global_position, previous_boat_position, current_position)
		previous_boat_position = current_position
		has_previous_position = true
		# Include the hull's bow and stern even when approaching sideways.
		var hull_front := boat.to_global(Vector2(0, -20))
		var hull_back := boat.to_global(Vector2(0, 20))
		var hull_closest := Geometry2D.get_closest_point_to_segment(global_position, hull_front, hull_back)
		if global_position.distance_to(closest) <= pickup_radius or global_position.distance_to(hull_closest) <= pickup_radius:
			taken = true
			AudioManager.play_sfx("rewarded.mp3", -8.0)
			collected.emit(coin_value)
			queue_free()

func _draw() -> void:
	var bob := sin(phase) * 3.0
	var width := 5.0 + absf(cos(phase)) * 5.0
	var center := Vector2(0, bob)
	draw_circle(Vector2(0, 8), 9.0, Color(0.10, 0.31, 0.42, 0.45))
	draw_set_transform(center, 0.0, Vector2(width / 10.0, 1.0))
	draw_circle(Vector2.ZERO, 11.0, Color("#754114"))
	draw_circle(Vector2.ZERO, 9.0, Color("#f4ae28"))
	draw_circle(Vector2.ZERO, 6.5, Color("#ffe06a"))
	draw_line(Vector2(0, -4), Vector2(0, 4), Color("#c17a19"), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if sin(phase * 2.0) > 0.65:
		draw_line(center + Vector2(10, -9), center + Vector2(16, -9), Color("#fff3bc"), 2.0)
		draw_line(center + Vector2(13, -12), center + Vector2(13, -6), Color("#fff3bc"), 2.0)
