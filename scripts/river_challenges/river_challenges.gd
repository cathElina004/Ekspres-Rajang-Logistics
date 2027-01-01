extends Node2D
## River challenges are independent of the mission and wallet systems.

@export var obstacle_radius: float = 19.0
@export var current_radius: float = 115.0
var boat: Node2D
var obstacles: Array[Vector2] = []
var driftwood: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var active_contact: int = -1
var elapsed := 0.0
var level := 1
var rain_layer: CanvasLayer

func configure(level_number: int, player_boat: Node2D, route: Array[Vector2]) -> void:
	level = level_number
	boat = player_boat
	obstacles.clear()
	driftwood.clear()
	zones.clear()
	active_contact = -1
	if is_instance_valid(rain_layer):
		rain_layer.visible = level == 3
	queue_redraw()

func _clear_water(point: Vector2, radius: float) -> bool:
	if not is_instance_valid(boat) or not boat.has_method("is_navigable_position"):
		return false
	for index in range(9):
		var sample := point if index == 8 else point + Vector2.from_angle(TAU * float(index) / 8.0) * radius
		if not bool(boat.call("is_navigable_position", sample)):
			return false
		if boat.has_method("_is_gray_rock_tile_at") and bool(boat.call("_is_gray_rock_tile_at", sample)):
			return false
		if boat.has_method("_is_building_at") and bool(boat.call("_is_building_at", sample)):
			return false
	return true

func current_at(point: Vector2) -> Vector2:
	if level == 3:
		var manual_zones := get_tree().get_nodes_in_group("manual_wind_zones")
		var has_manual_zone := false
		var manual_force := Vector2.ZERO
		for zone in manual_zones:
			if zone is Node2D and zone.is_visible_in_tree() and zone.has_method("push_at"):
				has_manual_zone = true
				manual_force += Vector2(zone.call("push_at", point))
		if has_manual_zone:
			return manual_force

	var result := Vector2.ZERO
	for zone in zones:
		var distance := point.distance_to(zone["center"])
		if distance < current_radius:
			# Strong wind across most of the zone, fading near its edge.
			var strength := clampf((1.0 - distance / current_radius) * 3.0, 0.0, 1.0)
			result += Vector2(zone["direction"]) * strength * (180.0 if level == 3 else 25.0)
	return result
func check_obstacle(point: Vector2) -> bool:
	var hit := -1
	for rock in get_tree().get_nodes_in_group("manual_rocks"):
		if rock is Node2D and rock.is_visible_in_tree() and rock.has_method("contains_world_point"):
			var samples: Array[Vector2] = [point]
			if is_instance_valid(boat):
				for offset: Vector2 in [Vector2(0, -20), Vector2(0, 20), Vector2(-10, 0), Vector2(10, 0)]:
					samples.append(point + boat.to_global(offset) - boat.global_position)
			for sample in samples:
				if bool(rock.call("contains_world_point", sample)):
					hit = rock.get_instance_id()
					break
			if hit >= 0:
				break
	for index in range(obstacles.size()):
		if point.distance_to(obstacles[index]) <= obstacle_radius:
			hit = index
			break
	if hit < 0 and level >= 2:
		for wood in get_tree().get_nodes_in_group("manual_driftwood"):
			if wood is Node2D and wood.is_visible_in_tree() and wood.has_method("contains_world_point"):
				var samples: Array[Vector2] = [point]
				if is_instance_valid(boat):
					for offset: Vector2 in [Vector2(0, -20), Vector2(0, 20), Vector2(-10, 0), Vector2(10, 0)]:
						samples.append(point + boat.to_global(offset) - boat.global_position)
				for sample in samples:
					if bool(wood.call("contains_world_point", sample)):
						hit = wood.get_instance_id()
						break
				if hit >= 0:
					break
	if hit < 0:
		active_contact = -1
		return false
	if hit != active_contact:
		active_contact = hit
		if is_instance_valid(boat) and boat.has_method("take_damage"):
			if boat.has_method("play_collision_audio"):
				boat.call("play_collision_audio")
			else:
				AudioManager.play_sfx("SFX_Boat_Collision.mp3")
			boat.call("take_damage", 34.0)
	return true

func _ready() -> void:
	z_index = 6
	rain_layer = CanvasLayer.new()
	rain_layer.layer = 2
	add_child(rain_layer)
	var rain := Control.new()
	rain.set_script(preload("res://scripts/river_challenges/rain_overlay.gd"))
	rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rain_layer.add_child(rain)
	rain_layer.visible = level == 3

func _process(delta: float) -> void:
	elapsed = fmod(elapsed + delta, 1000.0)
	queue_redraw()

func _draw() -> void:
	for point in obstacles:
		var local_point := to_local(point)
		draw_colored_polygon(PackedVector2Array([
			local_point + Vector2(-16, 6), local_point + Vector2(-12, -6),
			local_point + Vector2(-3, -13), local_point + Vector2(10, -9),
			local_point + Vector2(17, 4), local_point + Vector2(8, 10)
		]), Color("#555d65"))
		draw_colored_polygon(PackedVector2Array([
			local_point + Vector2(-12, -6), local_point + Vector2(-3, -13),
			local_point + Vector2(7, -8), local_point + Vector2(-2, 0)
		]), Color("#92999a"))
	for zone in zones:
		var center := to_local(zone["center"])
		var direction: Vector2 = zone["direction"]
		for index in range(3):
			var progress := fmod(elapsed * 0.35 + float(index) / 3.0, 1.0)
			var arrow := center + direction * (progress * 120.0 - 60.0)
			var side := direction.orthogonal()
			var tint := Color(0.72, 0.93, 1.0, 0.55 * sin(progress * PI))
			draw_line(arrow - direction * 9.0, arrow + direction * 8.0, tint, 2.0)
			draw_line(arrow + direction * 8.0, arrow + side * 5.0, tint, 2.0)
			draw_line(arrow + direction * 8.0, arrow - side * 5.0, tint, 2.0)
func _near_route_stop(point: Vector2, route: Array[Vector2]) -> bool:
	for stop in route:
		if point.distance_to(stop) < 180.0:
			return true
	return false

func is_near_obstacle(point: Vector2, clearance: float) -> bool:
	for rock in get_tree().get_nodes_in_group("manual_rocks"):
		if rock is Node2D and rock.is_visible_in_tree():
			var radius := float(rock.get("collision_radius")) * maxf(absf(rock.global_scale.x), absf(rock.global_scale.y))
			if point.distance_to(rock.global_position) < radius + clearance:
				return true
	for obstacle in obstacles:
		if point.distance_to(obstacle) < obstacle_radius + clearance:
			return true
	return false
