
extends CharacterBody2D

signal health_changed(current_health: float, max_health: float)
signal condition_changed(condition_name: String)
signal boat_destroyed
signal critical_timer_updated(time_left: float)

@export_group("Boat Movement")
@export var forward_speed: float = 150.0
@export var reverse_speed: float = 65.0
@export var turn_speed: float = 3.2
@export var acceleration: float = 100.0
@export var deceleration: float = 140.0

@export_group("Boat Health")
@export var max_health: float = 100.0
@export var damage_per_collision: float = 10.0
@export var collision_damage_cooldown: float = 0.8

@export_range(0.0, 1.0)
var damaged_threshold: float = 0.60

@export_range(0.0, 1.0)
var critical_threshold: float = 0.25

@export_group("Critical Timer")
@export var critical_time_limit: float = 30.0

@export_group("Game Over")
@export_file("*.tscn")
var main_menu_scene_path: String = ""

var current_health: float = 100.0
var current_speed: float = 0.0
var current_condition: String = "Healthy"
var river_texture_cache: Dictionary = {}
var active_river_map: TileMapLayer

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

@onready var health_bar: TextureProgressBar = get_node_or_null("BoatHUD/HealthBar") as TextureProgressBar

@onready var game_over_panel: Control = get_node_or_null("BoatHUD/GameOverPanel") as Control

@onready var restart_button: Button = get_node_or_null("BoatHUD/GameOverPanel/GameOverButtons/RestartButton") as Button

@onready var main_menu_button: Button = get_node_or_null("BoatHUD/GameOverPanel/GameOverButtons/MainMenuButton") as Button


# -------------------------
# READY
# -------------------------

func _ready() -> void:
	max_health = maxf(max_health, 1.0)
	critical_time_limit = maxf(critical_time_limit, 1.0)

	current_health = max_health

	condition_changed.connect(_on_condition_changed)
	critical_timer_updated.connect(_on_critical_timer_updated)
	health_changed.connect(_on_health_changed)

	boat_destroyed.connect(_on_boat_destroyed)

	# Hide Game Over at the beginning
	if game_over_panel != null:
		game_over_panel.hide()

	# Connect Restart Button
	if restart_button != null:
		restart_button.pressed.connect(_on_restart_button_pressed)
	else:
		push_warning("RestartButton not found!")

	# Connect Main Menu Button
	if main_menu_button != null:
		main_menu_button.pressed.connect(_on_main_menu_button_pressed)
	else:
		push_warning("MainMenuButton not found!")

	if damage_smoke != null:
		damage_smoke.emitting = false

	if critical_timer_label != null:
		critical_timer_label.visible = false

	if health_bar != null:
		health_bar.min_value = 0.0
		health_bar.max_value = max_health
		health_bar.value = current_health

	update_boat_condition()

	health_changed.emit(current_health, max_health)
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

	if velocity.length_squared() > 0.0 and not _boat_fits_in_river(global_position + velocity * delta):
		velocity = Vector2.ZERO
		current_speed = 0.0
	move_and_slide()
	update_boat_effects()
	check_collision_damage(delta)


# HEALTH BAR HUD
# -------------------------

func update_boat_effects() -> void:
	if water_splash == null:
		return

	if absf(current_speed) > 1.0:
		water_splash.position.y = 26.0 if current_speed >= 0.0 else -26.0
		if not water_splash.is_playing():
			water_splash.play("wake")
	elif water_splash.is_playing():
		water_splash.stop()
		water_splash.frame = 0


func _on_health_changed(current: float, maximum: float) -> void:
	if health_bar == null:
		return

	health_bar.min_value = 0.0
	health_bar.max_value = maximum
	health_bar.value = current


# -------------------------
# BOAT MOVEMENT
# -------------------------

func handle_movement(delta: float) -> void:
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

func _get_active_river_map() -> TileMapLayer:
	if active_river_map != null and active_river_map.visible:
		return active_river_map
	active_river_map = null
	var world := get_parent()
	if world == null:
		return null
	for map_name in ["Level1", "LevelTwo", "LevelThree"]:
		var candidate := world.get_node_or_null(map_name) as TileMapLayer
		if candidate != null and candidate.visible:
			active_river_map = candidate
			return active_river_map
	return null


func _boat_fits_in_river(test_position: Vector2) -> bool:
	# On narrow rivers, checking the whole boat footprint falsely blocks turns
	# when the sprite edges overlap the bank. Keep the boat center on the river.
	return _is_water_at(test_position)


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
	var source := layer.tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null or source.texture == null:
		return false
	var image := river_texture_cache.get(source_id) as Image
	if image == null:
		image = source.texture.get_image()
		if image == null:
			return false
		river_texture_cache[source_id] = image
	var region := source.get_tile_texture_region(layer.get_cell_atlas_coords(cell))
	var tile_center := layer.map_to_local(cell)
	var tile_origin := map_position - tile_center + Vector2(layer.tile_set.tile_size) * 0.5
	var tile_pixel := Vector2i(floori(tile_origin.x), floori(tile_origin.y))
	var pixel := region.position + tile_pixel
	var water_samples := 0
	for y_offset in range(-2, 3, 2):
		for x_offset in range(-2, 3, 2):
			var px := clampi(pixel.x + x_offset, region.position.x, region.end.x - 1)
			var py := clampi(pixel.y + y_offset, region.position.y, region.end.y - 1)
			var color := image.get_pixel(px, py)
			# Recognize the river's blue/cyan water first, including its lighter shallows.
			# Grass and sandy banks do not have a blue-dominant color.
			var is_blue_water := color.a > 0.5 and color.b > 0.25 and color.b > color.r * 1.08 and color.b > color.g * 0.90
			if is_blue_water:
				water_samples += 1
	# Require several nearby water pixels; this keeps land blocked while accepting pale blue shallows.
	return water_samples >= 2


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
			if sprite.is_visible_in_tree() and sprite.get_rect().has_point(sprite.to_local(world_position)):
				return true
		for child in current.get_children():
			pending.append(child)
	return false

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

func check_collision_damage(delta: float) -> void:
	collision_timer -= delta

	if get_slide_collision_count() > 0 and collision_timer <= 0.0:
		take_damage(damage_per_collision)
		collision_timer = collision_damage_cooldown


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

	print("BOAT DESTROYED!")
	print("GAME OVER!")

	boat_destroyed.emit()


# -------------------------
# GAME OVER PANEL
# -------------------------

func _on_boat_destroyed() -> void:
	if game_over_panel != null:
		game_over_panel.show()

	print("GAME OVER PANEL SHOWN!")


# -------------------------
# RESTART BUTTON
# -------------------------

func _on_restart_button_pressed() -> void:
	print("RESTART BUTTON PRESSED!")

	reset_boat()


# -------------------------
# MAIN MENU BUTTON
# -------------------------

func _on_main_menu_button_pressed() -> void:
	print("MAIN MENU BUTTON PRESSED!")

	if main_menu_scene_path.is_empty():
		push_warning("Please set Main Menu Scene Path in Boat Inspector!")
		return

	if not ResourceLoader.exists(main_menu_scene_path):
		push_error("Main Menu scene not found: " + main_menu_scene_path)
		return

	get_tree().change_scene_to_file(main_menu_scene_path)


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

	if game_over_panel != null:
		game_over_panel.hide()

	if damage_smoke != null:
		damage_smoke.emitting = false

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
