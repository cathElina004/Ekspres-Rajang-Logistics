extends CharacterBody2D

signal hearts_changed(current_hearts: int, maximum_hearts: int)

@export_group("Boat Movement")
@export var speed: float = 300.0
@export var turn_lerp_speed: float = 5.0

@export_group("Collision")
@export var collision_damage_cooldown: float = 1.0

@export_group("River Detection")
@export var use_water_detection: bool = true

# BOAT HEALTH SYSTEM
var max_health: int = 100
var health: int = 100

# THREE COLLISION HEARTS
var max_hearts: int = 3
var hearts: int = 3

# CRITICAL TIMER
var critical_time: float = 30.0
var time_left: float = 30.0
var critical_timer_active: bool = false
var last_displayed_second: int = 30

# GAME STATUS
var game_over: bool = false

# COLLISION STATE
var collision_cooldown_left: float = 0.0
var was_colliding: bool = false

# WATER DETECTION CACHE
var river_texture_cache: Dictionary = {}
var active_river_map: TileMapLayer

# UI / EFFECT REFERENCES
@onready var health_bar: Range = get_node_or_null("CanvasLayer/Control/HealthBar") as Range
@onready var health_label: Label = get_node_or_null("CanvasLayer/Control/Label") as Label
@onready var timer_label: Label = get_node_or_null("CanvasLayer/Control/TimerLabel") as Label
@onready var game_over_label: Label = get_node_or_null("CanvasLayer/Control/GameOverLabel") as Label
@onready var game_over_background: CanvasItem = get_node_or_null("CanvasLayer/Control/GameOverBackground") as CanvasItem
@onready var hearts_display: Label = get_node_or_null("CanvasLayer/Control/HeartsDisplay") as Label
@onready var condition_label: Label = get_node_or_null("CanvasLayer/Control/ConditionLabel") as Label
@onready var smoke_effect: CanvasItem = get_node_or_null("SmokeEffect") as CanvasItem


func _ready() -> void:
	print("Boat system started!")
	print("Boat Health: ", health)

	if health_bar != null:
		health_bar.value = health

	_update_health_label()

	if timer_label != null:
		timer_label.visible = false

	if game_over_label != null:
		game_over_label.visible = false

	if game_over_background != null:
		game_over_background.visible = false

	update_hearts_display()
	update_boat_condition()


# Timer and cooldown updates run every rendered frame.
func _process(delta: float) -> void:
	if collision_cooldown_left > 0.0:
		collision_cooldown_left = maxf(collision_cooldown_left - delta, 0.0)

	if game_over:
		return

	if critical_timer_active:
		time_left = maxf(time_left - delta, 0.0)
		var seconds_left := ceili(time_left)

		if seconds_left != last_displayed_second:
			last_displayed_second = seconds_left
			print("CRITICAL TIMER: ", seconds_left, " seconds")

			if timer_label != null:
				timer_label.text = "CRITICAL: " + str(seconds_left) + "s"

		if time_left <= 0.0:
			critical_timer_active = false
			_set_game_over("GAME OVER - TIME'S UP!")


# CharacterBody2D movement must use velocity + move_and_slide().
func _physics_process(delta: float) -> void:
	if game_over:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction := Vector2.ZERO

	if Input.is_action_pressed("ui_left"):
		direction.x -= 1.0

	if Input.is_action_pressed("ui_right"):
		direction.x += 1.0

	if Input.is_action_pressed("ui_up"):
		direction.y -= 1.0

	if Input.is_action_pressed("ui_down"):
		direction.y += 1.0

	if direction != Vector2.ZERO:
		direction = direction.normalized()

		var target_rotation := direction.angle() - PI / 2.0
		rotation = lerp_angle(rotation, target_rotation, turn_lerp_speed * delta)

		# Check the next position before moving so the boat stays on water.
		var next_position := global_position + direction * speed * delta

		if not use_water_detection or _is_water_at(next_position):
			velocity = direction * speed
		else:
			velocity = Vector2.ZERO
	else:
		velocity = Vector2.ZERO

	move_and_slide()
	_check_physics_collision()


func _check_physics_collision() -> void:
	var collided := get_slide_collision_count() > 0

	# Apply damage once when a new collision begins, not every physics frame.
	if collided and not was_colliding and collision_cooldown_left <= 0.0:
		take_obstacle_hit()
		collision_cooldown_left = collision_damage_cooldown

	was_colliding = collided


# KEYBOARD INPUT
func _input(event: InputEvent) -> void:
	if game_over:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		# TEST DAMAGE - H
		if event.keycode == KEY_H:
			print("H DETECTED!")
			take_obstacle_hit()

		# TEST REPAIR - R
		elif event.keycode == KEY_R:
			repair_boat(25)


# DAMAGE SYSTEM
func take_obstacle_hit() -> void:
	if game_over:
		return

	hearts = maxi(hearts - 1, 0)
	update_hearts_display()
	take_damage(25)

	if hearts == 0 and not game_over:
		critical_timer_active = false
		_set_game_over("GAME OVER - NO HEARTS LEFT")


func update_hearts_display() -> void:
	var hearts_text := ""

	for i in range(max_hearts):
		if i > 0:
			hearts_text += " "

		hearts_text += "♥" if i < hearts else "♡"

	if hearts_display != null:
		hearts_display.text = hearts_text

	hearts_changed.emit(hearts, max_hearts)


# UPDATE BOAT CONDITION HUD
func update_boat_condition() -> void:
	if smoke_effect != null:
		smoke_effect.visible = health <= 30 and health > 0

	if condition_label == null:
		return

	if health > 60:
		condition_label.text = "BOAT CONDITION: GOOD"
	elif health > 30:
		condition_label.text = "BOAT CONDITION: LIGHTLY DAMAGED"
	elif health > 0:
		condition_label.text = "BOAT CONDITION: CRITICAL"
	else:
		condition_label.text = "BOAT CONDITION: DESTROYED"


func take_damage(amount: int) -> void:
	if game_over:
		return

	health = clampi(health - amount, 0, max_health)
	_update_health_label()
	if health_bar != null:
		health_bar.value = health

	update_boat_condition()
	print("Boat Health: ", health)

	if health > 60:
		print("Boat Condition: GOOD")
	elif health > 30:
		print("Boat Condition: LIGHTLY DAMAGED")
	elif health > 0:
		print("Boat Condition: CRITICAL")
		if not critical_timer_active:
			start_critical_timer()
	else:
		critical_timer_active = false
		_set_game_over("GAME OVER - BOAT DESTROYED")


func _update_health_label() -> void:
	if health_label != null:
		health_label.text = "BOAT HEALTH: " + str(health) + " / " + str(max_health)


# START CRITICAL TIMER
func start_critical_timer() -> void:
	critical_timer_active = true
	time_left = critical_time
	last_displayed_second = ceili(critical_time)

	if timer_label != null:
		timer_label.visible = true
		timer_label.text = "CRITICAL: " + str(last_displayed_second) + "s"

	print("WARNING! BOAT IS CRITICAL!")
	print(str(ceili(critical_time)) + " SECOND TIMER STARTED!")


# REPAIR BOAT
func repair_boat(amount: int) -> void:
	if game_over:
		return

	health = clampi(health + amount, 0, max_health)

	if health_bar != null:
		health_bar.value = health

	_update_health_label()
	update_boat_condition()

	print("BOAT REPAIRED!")
	print("Boat Health: ", health)

	if health > 30:
		critical_timer_active = false
		time_left = critical_time
		print("CRITICAL TIMER STOPPED!")
		if timer_label != null:
			timer_label.visible = false

	if health > 60:
		print("Boat Condition: GOOD")
	elif health > 30:
		print("Boat Condition: LIGHTLY DAMAGED")
	elif health > 0:
		print("Boat Condition: CRITICAL")


func _set_game_over(message: String) -> void:
	game_over = true
	critical_timer_active = false
	velocity = Vector2.ZERO

	if game_over_label != null:
		game_over_label.text = message
		game_over_label.visible = true

	if game_over_background != null:
		game_over_background.visible = true

	if timer_label != null:
		timer_label.visible = false

	print(message)


# -------------------------
# RIVER / WATER DETECTION
# -------------------------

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


func _is_water_at(world_position: Vector2) -> bool:
	# Buildings are blocked even if their artwork overlaps a water tile.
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

	var region := source.get_tile_texture_region(
		layer.get_cell_atlas_coords(cell)
	)

	var tile_center := layer.map_to_local(cell)
	var tile_origin := (
		map_position
		- tile_center
		+ Vector2(layer.tile_set.tile_size) * 0.5
	)

	var tile_pixel := Vector2i(
		floori(tile_origin.x),
		floori(tile_origin.y)
	)

	var pixel := region.position + tile_pixel
	var water_samples := 0

	# Sample nearby pixels around the boat's center.
	for y_offset in range(-2, 3, 2):
		for x_offset in range(-2, 3, 2):
			var px := clampi(
				pixel.x + x_offset,
				region.position.x,
				region.end.x - 1
			)

			var py := clampi(
				pixel.y + y_offset,
				region.position.y,
				region.end.y - 1
			)

			var color := image.get_pixel(px, py)

			var is_blue_water := (
				color.a > 0.5
				and color.b > 0.25
				and color.b > color.r * 1.08
				and color.b > color.g * 0.90
			)

			if is_blue_water:
				water_samples += 1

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
