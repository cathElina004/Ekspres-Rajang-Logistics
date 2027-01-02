
extends CharacterBody2D

signal health_changed(current_health: float, max_health: float)
signal fuel_changed(percent: float)
signal condition_changed(condition_name: String)
signal boat_destroyed
signal critical_timer_updated(time_left: float)
signal delivery_point_reached(location_name: String)

@export_group("Boat Movement")
@export var forward_speed: float = 150.0
@export var reverse_speed: float = 65.0
@export var turn_speed: float = 3.2
@export var acceleration: float = 100.0
@export var deceleration: float = 140.0

@export_group("Fuel")
@export var max_fuel: float = 100.0
@export var fuel_consumption_per_second: float = 1.0

@export_group("Boat Health")
@export var max_health: float = 100.0
@export var damage_per_collision: float = 34.0
@export var collision_damage_cooldown: float = 0.8

@export_range(0.0, 1.0)
var damaged_threshold: float = 0.60

@export_range(0.0, 1.0)
var critical_threshold: float = 0.25

@export_group("Critical Timer")
@export var critical_time_limit: float = 30.0

@export_group("Game Over")
@export_file("*.tscn")
var game_over_scene_path: String = "res://GameOverScreen.tscn"

@export_file("*.tscn")
var main_menu_scene_path: String = ""

@export_group("Delivery Detection")
@export var delivery_detection_radius: float = 60.0
var current_delivery_point: Marker2D = null

@export_group("Level 2 Blue Pixel Check")
@export var bypass_water_pixel_check_for_testing: bool = false
@export var debug_water_pixel_checks: bool = false
@export var hull_check_radius: float = 4.0
@export_range(1, 9, 1) var min_blue_samples_per_check: int = 2
@export_range(0.0, 1.0, 0.01) var min_blue_alpha: float = 0.35
@export_range(0.0, 1.0, 0.01) var min_blue_saturation: float = 0.08
@export_range(0.0, 1.0, 0.01) var min_blue_value: float = 0.06
@export_range(0.0, 1.0, 0.01) var blue_hue_min: float = 0.48
@export_range(0.0, 1.0, 0.01) var blue_hue_max: float = 0.74
@export var require_majority_water_points: bool = false

# Legacy exported values retained so existing Inspector/scene data stays compatible.
@export_storage var min_blue_channel: float = 0.15
@export_storage var blue_vs_red_ratio: float = 0.90
@export_storage var blue_vs_green_ratio: float = 0.70
@export var known_water_atlas_coords: Array[Vector2i] = [
	Vector2i(6, 0),
]

var current_health: float = 100.0
var current_fuel: float = 100.0
var current_speed: float = 0.0
var current_condition: String = "Healthy"

var river_texture_cache: Dictionary = {}
var building_texture_cache: Dictionary = {}
var active_river_map: TileMapLayer
var original_collision_mask: int = 1
var last_reported_navigation_level: int = -1
var last_water_debug_cell: Vector2i = Vector2i(-999999, -999999)

# Collision audio players (kept separate so both sounds can play together).
var collision_audio_player: AudioStreamPlayer
var splash_audio_player: AudioStreamPlayer
var boat_water_audio_playing: bool = false

var is_destroyed: bool = false
var is_u_turning: bool = false

var collision_timer: float = 0.0
var u_key_was_pressed: bool = false
var u_turn_target_rotation: float = 0.0

var j_was_pressed: bool = false
var k_was_pressed: bool = false

var critical_timer: float = 0.0
var is_critical_timer_running: bool = false


# -------------------------
# NODE REFERENCES
# -------------------------

@onready var water_splash: AnimatedSprite2D = get_node_or_null("WaterSplash") as AnimatedSprite2D
@onready var damage_smoke: GPUParticles2D = get_node_or_null("DamageSmoke") as GPUParticles2D
@onready var critical_timer_label: Label = get_node_or_null("BoatHUD/CriticalTimerLabel") as Label


# -------------------------
# READY
# -------------------------

func _ready() -> void:
	original_collision_mask = collision_mask
	max_health = maxf(max_health, 1.0)
	max_fuel = maxf(max_fuel, 1.0)
	critical_time_limit = maxf(critical_time_limit, 1.0)

	current_health = max_health
	current_fuel = max_fuel

	condition_changed.connect(_on_condition_changed)
	critical_timer_updated.connect(_on_critical_timer_updated)
	boat_destroyed.connect(_on_boat_destroyed)

	_setup_collision_audio()

	# Play the engine-start sound once, then keep the engine idling.
	AudioManager.play_boat_start()
	AudioManager.set_boat_moving(false)
	if AudioManager.boat_player.stream != null and not AudioManager.boat_player.playing:
		AudioManager.boat_player.play()

	if damage_smoke != null:
		damage_smoke.emitting = false

	if critical_timer_label != null:
		critical_timer_label.visible = false

	update_boat_condition()

	health_changed.emit(current_health, max_health)
	fuel_changed.emit(100.0)
	critical_timer_updated.emit(0.0)

	_on_condition_changed(current_condition)



# -------------------------
# PROCESS
# -------------------------

func _process(delta: float) -> void:
	handle_health_test()
	handle_critical_timer(delta)


func _physics_process(delta: float) -> void:
	if is_destroyed:
		velocity = Vector2.ZERO
		return

	handle_movement(delta)
	handle_u_turn(delta)

	var active_level := _get_active_level_number()
	var use_blue_pixel_navigation := active_level == 2

	# Level 2 uses blue-pixel navigation only. Disable the boat's physics
	# collision mask so water-tile polygons cannot stop or damage the boat.
	# Levels 1 and 3 retain the original physical collision mask.
	collision_mask = 0 if use_blue_pixel_navigation else original_collision_mask

	if active_level != last_reported_navigation_level:
		var navigation_mode := (
			"BLUE PIXEL ONLY"
			if use_blue_pixel_navigation
			else "PHYSICAL COLLISION"
		)
		print(
			"BOAT NAVIGATION MODE: Level ", active_level,
			" | ", navigation_mode,
			" | collision_mask=", collision_mask
		)
		last_reported_navigation_level = active_level

	var blocked_by_locked_gate := false
	var hit_obstacle := false
	var obstacle_position := global_position
	var obstacle_type := "River bank / non-water tile"
	var last_safe_position := global_position

	var challenges := get_parent().get_node_or_null("RiverChallenges") if get_parent() != null else null
	if challenges != null and challenges.has_method("current_at"):
		velocity += Vector2(challenges.call("current_at", global_position))
	var intended_velocity := velocity
	if intended_velocity.length_squared() > 0.001:
		var next_position := global_position + intended_velocity * delta

		if challenges != null and challenges.has_method("check_obstacle") and bool(challenges.call("check_obstacle", next_position)):
			intended_velocity = Vector2.ZERO
			current_speed = 0.0
		elif _is_locked_gate_at(next_position):
			blocked_by_locked_gate = true
			intended_velocity = Vector2.ZERO
			current_speed = 0.0
			_show_level_locked_popup()
		elif use_blue_pixel_navigation and not _boat_fits_in_river(next_position):
			hit_obstacle = true
			obstacle_position = next_position
			obstacle_type = "Building" if _is_building_at(next_position) else "Non-water / land tile"
			intended_velocity = Vector2.ZERO
			current_speed = 0.0

	velocity = intended_velocity
	_consume_fuel(delta)

	if is_destroyed:
		return

	# Level 2 uses blue-pixel recognition; Levels 1 and 3 use scene physics collisions.
	var check_level2_destination := (
		use_blue_pixel_navigation
		and not blocked_by_locked_gate
		and not hit_obstacle
		and velocity.length_squared() > 0.001
	)
	move_and_slide()

	if check_level2_destination and not _boat_fits_in_river(global_position):
		obstacle_position = global_position
		obstacle_type = "Building" if _is_building_at(global_position) else "Non-water / land tile"
		global_position = last_safe_position
		velocity = Vector2.ZERO
		current_speed = 0.0
		hit_obstacle = true

	_check_delivery_point_detection()
	update_boat_effects()
	_update_boat_audio()

	# Locked gates are progression barriers, not damaging collisions.
	if not blocked_by_locked_gate:
		check_collision_damage(delta, hit_obstacle, obstacle_position, obstacle_type)


func _is_locked_gate_at(test_position: Vector2) -> bool:
	var world := get_parent()

	if world != null and world.has_method("is_locked_gate_at"):
		return bool(world.call("is_locked_gate_at", test_position))

	return false


func _show_level_locked_popup() -> void:
	var world := get_parent()

	if world != null and world.has_method("show_level_locked_popup"):
		world.call_deferred("show_level_locked_popup")


# -------------------------
# COLLISION AUDIO
# -------------------------

func _setup_collision_audio() -> void:
	collision_audio_player = AudioStreamPlayer.new()
	collision_audio_player.name = "CollisionAudioPlayer"
	add_child(collision_audio_player)

	splash_audio_player = AudioStreamPlayer.new()
	splash_audio_player.name = "CollisionSplashPlayer"
	add_child(splash_audio_player)

	var collision_path := "res://assets/audio/SFX_Boat_Collision.mp3"
	var splash_path := "res://assets/audio/SFX_Collision_Splash.mp3"

	if ResourceLoader.exists(collision_path):
		collision_audio_player.stream = load(collision_path) as AudioStream
	else:
		push_warning("Collision audio not found: " + collision_path)

	if ResourceLoader.exists(splash_path):
		splash_audio_player.stream = load(splash_path) as AudioStream
	else:
		push_warning("Collision splash audio not found: " + splash_path)


func play_collision_audio() -> void:
	if collision_audio_player != null and collision_audio_player.stream != null:
		collision_audio_player.play()

	if splash_audio_player != null and splash_audio_player.stream != null:
		splash_audio_player.play()


# -------------------------
# BOAT ENGINE AND WATER AUDIO
# -------------------------

func _update_boat_audio() -> void:
	if is_destroyed:
		_stop_boat_audio()
		return

	var is_moving := absf(current_speed) > 2.0 and current_fuel > 0.0

	# Switch between the looping idle-engine and moving-engine sounds.
	AudioManager.set_boat_moving(is_moving)

	# Play the looping water sound only while the boat is moving.
	if is_moving and not boat_water_audio_playing:
		AudioManager.play_boat_water()
		boat_water_audio_playing = true
	elif not is_moving and boat_water_audio_playing:
		AudioManager.stop_boat_water()
		boat_water_audio_playing = false


func _stop_boat_audio() -> void:
	if is_instance_valid(AudioManager.boat_player):
		AudioManager.boat_player.stop()

	AudioManager.stop_boat_water()
	boat_water_audio_playing = false


# -------------------------
# BOAT EFFECTS
# -------------------------

func update_boat_effects() -> void:
	if water_splash == null:
		return

	if absf(current_speed) > 0.1:
		water_splash.position.y = 26.0 if current_speed >= 0.0 else -26.0

		if not water_splash.is_playing():
			water_splash.play("wake")

	elif water_splash.is_playing():
		water_splash.stop()
		water_splash.frame = 0


# -------------------------
# BOAT MOVEMENT
# -------------------------

func handle_movement(delta: float) -> void:
	if current_fuel <= 0.0:
		current_speed = 0.0
		velocity = Vector2.ZERO
		destroy_boat()
		return

	var horizontal_input := Input.get_action_strength("boat_right") - Input.get_action_strength("boat_left")
	var vertical_input := Input.get_action_strength("boat_reverse") - Input.get_action_strength("boat_forward")

	var direction := Vector2(horizontal_input, vertical_input)

	if is_u_turning:
		return

	if direction.length_squared() > 0.0:
		direction = direction.normalized()

		current_speed = move_toward(
			current_speed,
			get_current_forward_speed(),
			acceleration * delta
		)

		var target_rotation := direction.angle() + PI / 2.0
		rotation = rotate_toward(rotation, target_rotation, turn_speed * delta)

	else:
		current_speed = move_toward(
			current_speed,
			0.0,
			deceleration * delta
		)

	velocity = Vector2.UP.rotated(rotation) * current_speed


func _consume_fuel(delta: float) -> void:
	if absf(current_speed) <= 2.0 or current_fuel <= 0.0:
		return

	var previous_displayed_fuel := ceili(current_fuel)

	current_fuel = maxf(
		current_fuel - fuel_consumption_per_second * delta,
		0.0
	)

	if ceili(current_fuel) != previous_displayed_fuel or current_fuel <= 0.0:
		fuel_changed.emit((current_fuel / max_fuel) * 100.0)

	if current_fuel <= 0.0:
		current_speed = 0.0
		velocity = Vector2.ZERO
		destroy_boat()


func refuel() -> void:
	if is_destroyed or current_fuel >= max_fuel:
		return

	current_fuel = max_fuel
	fuel_changed.emit(100.0)

	print("Boat refueled!")


# -------------------------
# DELIVERY POINT DETECTION
# -------------------------

func _check_delivery_point_detection() -> void:
	var nearest_point := _find_nearest_delivery_point()

	if nearest_point == current_delivery_point:
		return

	if current_delivery_point != null:
		print("LEFT DELIVERY POINT: ",
			_get_delivery_point_location_name(current_delivery_point))

	current_delivery_point = nearest_point

	if current_delivery_point != null:
		var location_name := _get_delivery_point_location_name(
			current_delivery_point
		)

		print("DELIVERY POINT REACHED: ", location_name)
		delivery_point_reached.emit(location_name)


func _find_nearest_delivery_point() -> Marker2D:
	var world := get_parent()

	if world == null:
		return null

	var buildings := world.get_node_or_null("Buildings")

	if buildings == null:
		return null

	var points: Array[Marker2D] = []
	_collect_delivery_points(buildings, points)

	var nearest_point: Marker2D = null
	var nearest_distance := delivery_detection_radius

	for point in points:
		var distance := global_position.distance_to(point.global_position)

		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_point = point

	return nearest_point


func _collect_delivery_points(
	parent_node: Node,
	points: Array[Marker2D]
) -> void:
	for child in parent_node.get_children():
		if child is Marker2D and child.name == "DeliveryPoint":
			var marker := child as Marker2D

			if marker.is_visible_in_tree():
				points.append(marker)

		_collect_delivery_points(child, points)


func _get_delivery_point_location_name(point: Marker2D) -> String:
	for property_info in point.get_property_list():
		if property_info.get("name", "") == "location_name":
			var location_name := str(point.get("location_name")).strip_edges()

			if not location_name.is_empty():
				return location_name

	var parent_node := point.get_parent()

	if parent_node != null:
		return str(parent_node.name)

	return str(point.name)


# -------------------------
# LEVEL-AWARE NAVIGATION
# -------------------------

func _get_active_level_number() -> int:
	var world := get_parent()

	if world != null:
		for property_info in world.get_property_list():
			if str(property_info.get("name", "")) == "current_level":
				return clampi(int(world.get("current_level")), 1, 3)

	# Fallback to the visible map if this controller is used outside GameWorld.
	var layer := _get_active_river_map()
	if layer != null:
		match str(layer.name):
			"LevelTwo":
				return 2
			"LevelThree":
				return 3

	return 1


func _get_active_river_map() -> TileMapLayer:
	var world := get_parent()

	if world == null:
		return null

	for map_name in ["LevelOne", "LevelTwo", "LevelThree"]:
		var candidate := world.get_node_or_null(map_name) as TileMapLayer

		if candidate != null and candidate.visible:
			active_river_map = candidate
			return candidate

	active_river_map = null
	return null


func _boat_fits_in_river(test_position: Vector2) -> bool:
	if bypass_water_pixel_check_for_testing:
		return true

	var offsets := [
		Vector2.ZERO,
		Vector2(hull_check_radius, 0.0),
		Vector2(-hull_check_radius, 0.0),
		Vector2(0.0, hull_check_radius),
		Vector2(0.0, -hull_check_radius),
	]

	var valid_count := 0
	for offset in offsets:
		if _is_water_at(test_position + offset):
			valid_count += 1

	if require_majority_water_points:
		return valid_count >= 3

	return valid_count >= 1


func is_navigable_position(test_position: Vector2) -> bool:
	if _get_active_level_number() == 2:
		return _boat_fits_in_river(test_position)

	# Levels 1 and 3 use the Physics Collision Shapes configured in the scene.
	var world := get_world_2d()
	if world == null:
		return true

	var query := PhysicsPointQueryParameters2D.new()
	query.position = test_position
	query.collision_mask = original_collision_mask
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [get_rid()]

	return world.direct_space_state.intersect_point(query, 1).is_empty()


func _is_water_at(world_position: Vector2) -> bool:
	if _is_building_at(world_position):
		return false

	var layer := _get_active_river_map()
	if layer == null or layer.tile_set == null:
		return false

	var map_position := layer.to_local(world_position)
	var cell := layer.local_to_map(map_position)
	var source_id := layer.get_cell_source_id(cell)
	if source_id < 0:
		return false

	var atlas_coords := layer.get_cell_atlas_coords(cell)
	if known_water_atlas_coords.has(atlas_coords):
		return true

	var source := layer.tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null or source.texture == null:
		return false

	var image := river_texture_cache.get(source_id) as Image
	if image == null:
		image = source.texture.get_image()
		if image == null:
			return false
		river_texture_cache[source_id] = image

	var region := source.get_tile_texture_region(atlas_coords)
	var tile_size := Vector2(layer.tile_set.tile_size)
	if tile_size.x <= 0.0 or tile_size.y <= 0.0:
		return false

	var tile_center := layer.map_to_local(cell)
	var local_in_tile := (map_position - tile_center) / tile_size + Vector2(0.5, 0.5)
	local_in_tile.x = clampf(local_in_tile.x, 0.0, 0.999)
	local_in_tile.y = clampf(local_in_tile.y, 0.0, 0.999)

	var px := clampi(
		region.position.x + int(local_in_tile.x * float(region.size.x)),
		region.position.x,
		region.end.x - 1
	)
	var py := clampi(
		region.position.y + int(local_in_tile.y * float(region.size.y)),
		region.position.y,
		region.end.y - 1
	)

	# Sample 9 nearby pixels so a white wave highlight or one unusual pixel
	# does not incorrectly classify a blue water tile as land.
	var blue_samples := 0
	var last_sample_color := Color.TRANSPARENT

	for y_offset in [-2, 0, 2]:
		for x_offset in [-2, 0, 2]:
			var sample_x := clampi(
				px + x_offset,
				region.position.x,
				region.end.x - 1
			)
			var sample_y := clampi(
				py + y_offset,
				region.position.y,
				region.end.y - 1
			)
			var sample_color := image.get_pixel(sample_x, sample_y)
			last_sample_color = sample_color

			if _is_blue_water_color(sample_color):
				blue_samples += 1

	var is_blue_water := blue_samples >= min_blue_samples_per_check

	if debug_water_pixel_checks and not is_blue_water and cell != last_water_debug_cell:
		last_water_debug_cell = cell
		print(
			"NON-BLUE WATER CHECK @ cell ", cell,
			" atlas ", atlas_coords,
			" blue samples=", blue_samples, "/9",
			" last HSV=(%.2f, %.2f, %.2f)" % [
				last_sample_color.h,
				last_sample_color.s,
				last_sample_color.v
			]
		)

	return is_blue_water


func _is_blue_water_color(color: Color) -> bool:
	if color.a < min_blue_alpha:
		return false

	if color.s < min_blue_saturation or color.v < min_blue_value:
		return false

	return color.h >= blue_hue_min and color.h <= blue_hue_max


func _is_building_at(world_position: Vector2) -> bool:
	var world := get_parent()
	if world == null:
		return false

	var buildings := world.get_node_or_null("Buildings")
	if buildings == null:
		return false

	var pending: Array[Node] = [buildings]

	while not pending.is_empty():
		var current: Node = pending.pop_back()

		if current is Sprite2D:
			var sprite := current as Sprite2D

			if sprite.is_visible_in_tree() and sprite.texture != null:
				var local_position := sprite.to_local(world_position)
				var local_rect := sprite.get_rect()

				if local_rect.size.x > 0.0 and local_rect.size.y > 0.0:
					if local_rect.has_point(local_position):
						var texture_id := sprite.texture.get_instance_id()
						var image := building_texture_cache.get(texture_id) as Image

						if image == null:
							image = sprite.texture.get_image()
							if image != null:
								building_texture_cache[texture_id] = image

						if image != null and not image.is_empty():
							var source_rect := Rect2(
								Vector2.ZERO,
								Vector2(image.get_width(), image.get_height())
							)

							if sprite.region_enabled:
								source_rect = Rect2(
									sprite.region_rect.position,
									sprite.region_rect.size
								)
							elif sprite.hframes > 1 or sprite.vframes > 1:
								var frame_size := Vector2(
									float(image.get_width()) / sprite.hframes,
									float(image.get_height()) / sprite.vframes
								)

								var frame_column := sprite.frame % sprite.hframes
								var frame_row := int(sprite.frame / sprite.hframes)

								source_rect = Rect2(
									Vector2(frame_column, frame_row) * frame_size,
									frame_size
								)

							var uv := (
								local_position - local_rect.position
							) / local_rect.size

							uv.x = clampf(uv.x, 0.0, 0.9999)
							uv.y = clampf(uv.y, 0.0, 0.9999)

							if sprite.flip_h:
								uv.x = 1.0 - uv.x
							if sprite.flip_v:
								uv.y = 1.0 - uv.y

							var pixel_x := clampi(
								int(source_rect.position.x + uv.x * source_rect.size.x),
								0,
								image.get_width() - 1
							)

							var pixel_y := clampi(
								int(source_rect.position.y + uv.y * source_rect.size.y),
								0,
								image.get_height() - 1
							)

							var pixel_alpha := image.get_pixel(
								pixel_x,
								pixel_y
							).a * sprite.modulate.a * sprite.self_modulate.a

							# Only visible building pixels block the boat.
							if pixel_alpha >= 0.20:
								if debug_water_pixel_checks:
									print(
										"BUILDING PIXEL BLOCK: ",
										sprite.name,
										" | alpha=",
										snappedf(pixel_alpha, 0.01)
									)
								return true

		for child in current.get_children():
			pending.append(child)

	return false


# -------------------------
# BOAT CONDITION SPEED
# -------------------------

func get_current_forward_speed() -> float:
	match current_condition:
		"Healthy":
			return forward_speed

		"Damaged":
			return forward_speed * 0.75

		"Critical":
			return forward_speed * 0.45

		"Destroyed":
			return 0.0

	return forward_speed


# -------------------------
# U-TURN SYSTEM
# -------------------------

func handle_u_turn(delta: float) -> void:
	var u_pressed := Input.is_key_pressed(KEY_U)

	if u_pressed and not u_key_was_pressed and not is_u_turning:
		is_u_turning = true
		u_turn_target_rotation = rotation + PI
		current_speed = 0.0

	u_key_was_pressed = u_pressed

	if is_u_turning:
		rotation = rotate_toward(
			rotation,
			u_turn_target_rotation,
			turn_speed * 2.0 * delta
		)

		if abs(angle_difference(rotation, u_turn_target_rotation)) < 0.05:
			rotation = u_turn_target_rotation
			is_u_turning = false


# -------------------------
# COLLISION DAMAGE
# -------------------------

func check_collision_damage(
	delta: float,
	hit_obstacle: bool = false,
	obstacle_position: Vector2 = Vector2.ZERO,
	obstacle_type: String = "Obstacle"
) -> void:
	collision_timer = maxf(collision_timer - delta, 0.0)

	var hit_physics_object := (
		_get_active_level_number() != 2
		and get_slide_collision_count() > 0
	)

	if (hit_obstacle or hit_physics_object) and collision_timer <= 0.0:
		var collision_position := obstacle_position
		var collision_type := obstacle_type

		# Use the actual physics contact point in Levels 1 and 3 only.
		if hit_physics_object:
			var slide_collision := get_slide_collision(0)
			collision_position = slide_collision.get_position()
			collision_type = "Physics object"
			var collider := slide_collision.get_collider()
			if collider != null:
				print("PHYSICS COLLIDER: ", collider.name)

		print("COLLISION DETECTED!")
		play_collision_audio()
		print_collision_tile(collision_position, collision_type)

		take_damage(damage_per_collision)

		collision_timer = collision_damage_cooldown


func print_collision_tile(world_position: Vector2, collision_type: String) -> void:
	var layer := _get_active_river_map()

	print("========== COLLISION LOCATION ==========")
	print("Collision type: ", collision_type)
	print("World position: ", world_position)

	if layer == null:
		print("No active river TileMapLayer found.")
		print("========================================")
		return

	var local_position := layer.to_local(world_position)
	var cell := layer.local_to_map(local_position)
	var source_id := layer.get_cell_source_id(cell)
	var atlas_coords := layer.get_cell_atlas_coords(cell)

	print("TileMapLayer: ", layer.name)
	print("Tile cell coordinate: ", cell)
	print("Tile source ID: ", source_id)

	if source_id >= 0:
		print("Tile atlas coordinate: ", atlas_coords)
	else:
		print("No tile exists at this coordinate (possible river edge/gap).")

	print("========================================")


# -------------------------
# HEALTH SYSTEM
# -------------------------

func take_damage(amount: float) -> void:
	if is_destroyed:
		return

	current_health = maxf(current_health - amount, 0.0)

	print("Boat damaged! Health: ", current_health)

	health_changed.emit(current_health, max_health)

	update_boat_condition()


func repair_boat(amount: float) -> void:
	if is_destroyed:
		return

	current_health = minf(current_health + amount, max_health)

	print("Boat repaired! Health: ", current_health)

	health_changed.emit(current_health, max_health)

	update_boat_condition()


func update_boat_condition() -> void:
	var health_percentage := current_health / max_health
	var new_condition := "Healthy"

	if current_health <= 0.0:
		new_condition = "Destroyed"

	elif health_percentage <= critical_threshold:
		new_condition = "Critical"

	elif health_percentage <= damaged_threshold:
		new_condition = "Damaged"

	if new_condition != current_condition:
		current_condition = new_condition
		condition_changed.emit(current_condition)

	if current_health <= 0.0:
		destroy_boat()


# -------------------------
# CONDITION AND SMOKE
# -------------------------

func _on_condition_changed(condition_name: String) -> void:
	print("Boat condition: ", condition_name)

	if condition_name != "Critical":
		critical_timer = 0.0
		is_critical_timer_running = false
		critical_timer_updated.emit(0.0)

	if damage_smoke == null:
		return

	match condition_name:
		"Healthy":
			damage_smoke.emitting = false

		"Damaged":
			damage_smoke.amount = 2
			damage_smoke.lifetime = 1.0
			damage_smoke.emitting = true
			damage_smoke.restart()

		"Critical":
			damage_smoke.amount = 14
			damage_smoke.lifetime = 1.2
			damage_smoke.emitting = true
			damage_smoke.restart()

		"Destroyed":
			damage_smoke.emitting = false


# -------------------------
# CRITICAL TIMER
# -------------------------

func handle_critical_timer(delta: float) -> void:
	if is_destroyed:
		return

	if current_condition != "Critical":
		return

	if not is_critical_timer_running:
		critical_timer = critical_time_limit
		is_critical_timer_running = true

		print("CRITICAL TIMER STARTED!")

	critical_timer = maxf(critical_timer - delta, 0.0)

	critical_timer_updated.emit(critical_timer)

	if critical_timer <= 0.0:
		is_critical_timer_running = false

		print("CRITICAL TIMER FINISHED!")

		current_health = 0.0
		health_changed.emit(current_health, max_health)

		update_boat_condition()


# -------------------------
# CRITICAL TIMER HUD
# -------------------------

func _on_critical_timer_updated(time_left: float) -> void:
	if critical_timer_label == null:
		return

	if current_condition == "Critical" and time_left > 0.0:
		critical_timer_label.visible = true

		var seconds := int(ceil(time_left))
		critical_timer_label.text = "CRITICAL: %02d s" % seconds

	else:
		critical_timer_label.visible = false


# -------------------------
# DESTROY BOAT
# -------------------------

func destroy_boat() -> void:
	if is_destroyed:
		return

	is_destroyed = true

	current_health = 0.0
	current_speed = 0.0
	velocity = Vector2.ZERO

	critical_timer = 0.0
	is_critical_timer_running = false

	critical_timer_updated.emit(0.0)

	if damage_smoke != null:
		damage_smoke.emitting = false

	_stop_boat_audio()

	print("BOAT DESTROYED!")
	print("GAME OVER!")

	boat_destroyed.emit()


# -------------------------
# GAME OVER SCENE
# -------------------------

func _on_boat_destroyed() -> void:
	if game_over_scene_path.is_empty() or not ResourceLoader.exists(game_over_scene_path):
		push_error("Game Over scene not found: " + game_over_scene_path)
		return

	get_tree().call_deferred(
		"change_scene_to_file",
		game_over_scene_path
	)


# -------------------------
# RESET BOAT
# -------------------------

func reset_boat() -> void:
	is_destroyed = false

	current_health = max_health
	current_speed = 0.0
	velocity = Vector2.ZERO

	collision_timer = 0.0

	critical_timer = 0.0
	is_critical_timer_running = false

	is_u_turning = false
	u_key_was_pressed = false

	j_was_pressed = false
	k_was_pressed = false

	current_condition = "Healthy"

	if damage_smoke != null:
		damage_smoke.emitting = false

	boat_water_audio_playing = false
	AudioManager.play_boat_start()
	AudioManager.set_boat_moving(false)
	if AudioManager.boat_player.stream != null and not AudioManager.boat_player.playing:
		AudioManager.boat_player.play()

	health_changed.emit(current_health, max_health)
	condition_changed.emit(current_condition)
	critical_timer_updated.emit(0.0)

	print("BOAT RESET!")
	print("Health restored: ", current_health)


# -------------------------
# HEALTH TEST KEYS
# J = DAMAGE 10 HP
# K = REPAIR 10 HP
# -------------------------

func handle_health_test() -> void:
	var j_pressed := Input.is_key_pressed(KEY_J)
	var k_pressed := Input.is_key_pressed(KEY_K)

	if j_pressed and not j_was_pressed:
		take_damage(10.0)

	if k_pressed and not k_was_pressed:
		repair_boat(10.0)

	j_was_pressed = j_pressed
	k_was_pressed = k_pressed
