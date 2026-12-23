extends CharacterBody2D

signal health_changed(current_health: float, max_health: float)
signal condition_changed(condition_name: String)
signal boat_destroyed
signal critical_timer_updated(time_left: float)


# =====================================
# BOAT MOVEMENT
# =====================================

@export_group("Boat Movement")
@export var forward_speed: float = 150.0
@export var reverse_speed: float = 65.0
@export var turn_speed: float = 2.0
@export var acceleration: float = 100.0
@export var deceleration: float = 140.0


# =====================================
# BOAT HEALTH
# =====================================

@export_group("Boat Health")
@export var max_health: float = 100.0
@export var damage_per_collision: float = 10.0
@export var collision_damage_cooldown: float = 0.8

@export_range(0.0, 1.0)
var damaged_threshold: float = 0.60

@export_range(0.0, 1.0)
var critical_threshold: float = 0.25


# =====================================
# CRITICAL TIMER
# =====================================

@export_group("Critical Timer")
@export var critical_time_limit: float = 30.0


# =====================================
# GAME OVER
# =====================================

@export_group("Game Over")
@export_file("*.tscn")
var main_menu_scene_path: String = ""


# =====================================
# BOAT AUDIO
# =====================================

@export_group("Boat Audio")
@export var engine_min_pitch: float = 0.85
@export var engine_max_pitch: float = 1.15
@export var engine_speed_threshold: float = 5.0


# =====================================
# VARIABLES
# =====================================

var current_health: float = 100.0
var current_speed: float = 0.0
var current_condition: String = "Healthy"

# ORIGINAL BOAT STARTING POINT
var starting_position: Vector2 = Vector2.ZERO
var starting_rotation: float = 0.0

var is_destroyed: bool = false
var is_u_turning: bool = false

var collision_timer: float = 0.0
var u_key_was_pressed: bool = false
var u_turn_target_rotation: float = 0.0

var j_was_pressed: bool = false
var k_was_pressed: bool = false

var critical_timer: float = 0.0
var is_critical_timer_running: bool = false


# =====================================
# NODE REFERENCES
# =====================================

@onready var damage_smoke: GPUParticles2D = get_node_or_null("DamageSmoke") as GPUParticles2D

@onready var boat_engine: AudioStreamPlayer = get_node_or_null("BoatEngine") as AudioStreamPlayer

@onready var water_wake: AnimatedSprite2D = get_node_or_null("WaterWake") as AnimatedSprite2D

@onready var critical_warning: AudioStreamPlayer = get_node_or_null("CriticalWarning") as AudioStreamPlayer

@onready var game_over_sound: AudioStreamPlayer = get_node_or_null("GameOverSound") as AudioStreamPlayer

@onready var critical_timer_label: Label = get_node_or_null("BoatHUD/CriticalTimerLabel") as Label

@onready var health_bar: TextureProgressBar = get_node_or_null("BoatHUD/HealthBar") as TextureProgressBar

@onready var game_over_panel: Control = get_node_or_null("BoatHUD/GameOverPanel") as Control

@onready var restart_button: Button = get_node_or_null("BoatHUD/GameOverPanel/GameOverButtons/RestartButton") as Button

@onready var main_menu_button: Button = get_node_or_null("BoatHUD/GameOverPanel/GameOverButtons/MainMenuButton") as Button


# =====================================
# READY
# =====================================

func _ready() -> void:

	# SAVE THE BOAT'S ORIGINAL STARTING POSITION AND DIRECTION
	starting_position = position
	starting_rotation = rotation

	max_health = maxf(max_health, 1.0)
	critical_time_limit = maxf(critical_time_limit, 1.0)

	current_health = max_health

	condition_changed.connect(_on_condition_changed)
	critical_timer_updated.connect(_on_critical_timer_updated)
	health_changed.connect(_on_health_changed)
	boat_destroyed.connect(_on_boat_destroyed)

	# GAME OVER PANEL

	if game_over_panel != null:
		game_over_panel.hide()

	# RESTART BUTTON

	if restart_button != null:
		restart_button.pressed.connect(_on_restart_button_pressed)
	else:
		push_warning("RestartButton not found!")

	# MAIN MENU BUTTON

	if main_menu_button != null:
		main_menu_button.pressed.connect(_on_main_menu_button_pressed)
	else:
		push_warning("MainMenuButton not found!")

	# DAMAGE SMOKE

	if damage_smoke != null:
		damage_smoke.emitting = false

	# WATER WAKE

	if water_wake != null:
		water_wake.stop()
		water_wake.visible = false
	else:
		push_warning("WaterWake node not found!")

	# BOAT ENGINE AUDIO

	if boat_engine != null:
		boat_engine.stop()

		var engine_stream: AudioStreamMP3 = boat_engine.stream as AudioStreamMP3

		if engine_stream != null:
			engine_stream.loop = true
	else:
		push_warning("BoatEngine node not found!")

	# CRITICAL WARNING AUDIO

	if critical_warning != null:
		critical_warning.stop()

		if not critical_warning.finished.is_connected(_on_critical_warning_finished):
			critical_warning.finished.connect(_on_critical_warning_finished)
	else:
		push_warning("CriticalWarning node not found!")

	# GAME OVER AUDIO

	if game_over_sound != null:
		game_over_sound.stop()
	else:
		push_warning("GameOverSound node not found!")

	# CRITICAL TIMER LABEL

	if critical_timer_label != null:
		critical_timer_label.visible = false

	# HEALTH BAR

	if health_bar != null:
		health_bar.min_value = 0.0
		health_bar.max_value = max_health
		health_bar.value = current_health

	update_boat_condition()

	health_changed.emit(current_health, max_health)
	critical_timer_updated.emit(0.0)

	_on_condition_changed(current_condition)


# =====================================
# PROCESS
# =====================================

func _process(delta: float) -> void:

	handle_health_test()
	handle_critical_timer(delta)


func _physics_process(delta: float) -> void:

	if is_destroyed:
		velocity = Vector2.ZERO
		update_boat_engine_audio()
		update_water_wake()
		return

	handle_movement(delta)
	handle_u_turn(delta)

	update_boat_engine_audio()
	update_water_wake()

	move_and_slide()

	check_collision_damage(delta)


# =====================================
# HEALTH BAR HUD
# =====================================

func _on_health_changed(current: float, maximum: float) -> void:

	if health_bar == null:
		return

	health_bar.min_value = 0.0
	health_bar.max_value = maximum
	health_bar.value = current


# =====================================
# BOAT MOVEMENT
# =====================================

func handle_movement(delta: float) -> void:

	var forward_input := Input.get_action_strength("boat_forward")
	var reverse_input := Input.get_action_strength("boat_reverse")

	var turn_input := Input.get_action_strength("boat_right") - Input.get_action_strength("boat_left")

	if is_u_turning:
		return

	if forward_input > 0.0:

		current_speed = move_toward(
			current_speed,
			get_current_forward_speed(),
			acceleration * delta
		)

	elif reverse_input > 0.0:

		current_speed = move_toward(
			current_speed,
			-reverse_speed,
			acceleration * delta
		)

	else:

		current_speed = move_toward(
			current_speed,
			0.0,
			deceleration * delta
		)

	if abs(current_speed) > 1.0:

		# TURN WHILE MOVING (REVERSE STEERING IS PRESERVED)
		rotation += turn_input * turn_speed * delta * sign(current_speed)

	else:

		# ALLOW THE BOAT TO TURN EVEN WHEN IT IS STOPPED
		rotation += turn_input * turn_speed * delta

	velocity = Vector2.UP.rotated(rotation) * current_speed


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


# =====================================
# BOAT ENGINE AUDIO
# =====================================

func update_boat_engine_audio() -> void:

	if boat_engine == null:
		return

	if is_destroyed or abs(current_speed) < engine_speed_threshold:

		if boat_engine.playing:
			boat_engine.stop()

	else:

		if not boat_engine.playing:
			boat_engine.play()

		var speed_ratio: float = abs(current_speed) / maxf(forward_speed, 1.0)

		boat_engine.pitch_scale = clampf(
			engine_min_pitch + speed_ratio * (engine_max_pitch - engine_min_pitch),
			engine_min_pitch,
			engine_max_pitch
		)


# =====================================
# WATER WAKE EFFECT
# =====================================

func update_water_wake() -> void:

	if water_wake == null:
		return

	if is_destroyed or abs(current_speed) < engine_speed_threshold:
		water_wake.stop()
		water_wake.visible = false
	else:
		water_wake.visible = true
		if not water_wake.is_playing():
			water_wake.play("default")


# =====================================
# U-TURN SYSTEM
# =====================================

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


# =====================================
# COLLISION DAMAGE
# =====================================

func check_collision_damage(delta: float) -> void:

	collision_timer -= delta

	if get_slide_collision_count() > 0 and collision_timer <= 0.0:

		take_damage(damage_per_collision)
		collision_timer = collision_damage_cooldown


# =====================================
# HEALTH SYSTEM
# =====================================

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

	var health_percentage: float = current_health / max_health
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


# =====================================
# CONDITION AND SMOKE
# =====================================

func _on_condition_changed(condition_name: String) -> void:

	print("Boat condition: ", condition_name)

	# STOP CRITICAL WARNING WHEN CONDITION CHANGES

	if condition_name != "Critical":

		critical_timer = 0.0
		is_critical_timer_running = false
		critical_timer_updated.emit(0.0)

		if critical_warning != null:
			critical_warning.stop()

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


# =====================================
# CRITICAL TIMER
# =====================================

func handle_critical_timer(delta: float) -> void:

	if is_destroyed:
		return

	if current_condition != "Critical":
		return

	# START CRITICAL TIMER

	if not is_critical_timer_running:

		critical_timer = critical_time_limit
		is_critical_timer_running = true

		print("CRITICAL TIMER STARTED!")

		# PLAY CRITICAL WARNING

		if critical_warning != null:
			critical_warning.play()

	critical_timer = maxf(critical_timer - delta, 0.0)

	critical_timer_updated.emit(critical_timer)

	if critical_timer <= 0.0:

		is_critical_timer_running = false

		print("CRITICAL TIMER FINISHED!")

		current_health = 0.0

		health_changed.emit(current_health, max_health)

		update_boat_condition()


# =====================================
# CRITICAL WARNING AUDIO LOOP
# =====================================

func _on_critical_warning_finished() -> void:

	if current_condition == "Critical" and is_critical_timer_running and not is_destroyed:

		if critical_warning != null:
			critical_warning.play()


# =====================================
# CRITICAL TIMER HUD
# =====================================

func _on_critical_timer_updated(time_left: float) -> void:

	if critical_timer_label == null:
		return

	if current_condition == "Critical" and time_left > 0.0:

		critical_timer_label.visible = true

		var seconds := int(ceil(time_left))

		critical_timer_label.text = "CRITICAL: %02d s" % seconds

	else:

		critical_timer_label.visible = false


# =====================================
# DESTROY BOAT
# =====================================

func destroy_boat() -> void:

	if is_destroyed:
		return

	is_destroyed = true

	current_health = 0.0
	current_speed = 0.0
	velocity = Vector2.ZERO

	# STOP BOAT ENGINE

	if boat_engine != null:
		boat_engine.stop()

	# STOP WATER WAKE

	if water_wake != null:
		water_wake.stop()
		water_wake.visible = false

	# STOP CRITICAL WARNING

	if critical_warning != null:
		critical_warning.stop()

	critical_timer = 0.0
	is_critical_timer_running = false

	critical_timer_updated.emit(0.0)

	if damage_smoke != null:
		damage_smoke.emitting = false

	# PLAY GAME OVER SOUND ONCE

	if game_over_sound != null:
		game_over_sound.play()

	print("BOAT DESTROYED!")
	print("GAME OVER!")

	boat_destroyed.emit()


# =====================================
# GAME OVER PANEL
# =====================================

func _on_boat_destroyed() -> void:

	if game_over_panel != null:
		game_over_panel.show()

	print("GAME OVER PANEL SHOWN!")


# =====================================
# RESTART BUTTON
# =====================================

func _on_restart_button_pressed() -> void:

	print("RESTART BUTTON PRESSED!")

	reset_boat()


# =====================================
# MAIN MENU BUTTON
# =====================================

func _on_main_menu_button_pressed() -> void:

	print("MAIN MENU BUTTON PRESSED!")

	if main_menu_scene_path.is_empty():

		push_warning("Please set Main Menu Scene Path in Boat Inspector!")

		return

	if not ResourceLoader.exists(main_menu_scene_path):

		push_error("Main Menu scene not found: " + main_menu_scene_path)

		return

	get_tree().change_scene_to_file(main_menu_scene_path)


# =====================================
# RESET BOAT
# =====================================

func reset_boat() -> void:

	is_destroyed = false

	# RETURN BOAT TO ITS ORIGINAL STARTING POSITION AND DIRECTION
	position = starting_position
	rotation = starting_rotation

	current_health = max_health
	current_speed = 0.0
	velocity = Vector2.ZERO

	collision_timer = 0.0

	critical_timer = 0.0
	is_critical_timer_running = false

	is_u_turning = false
	u_key_was_pressed = false
	u_turn_target_rotation = starting_rotation

	j_was_pressed = false
	k_was_pressed = false

	current_condition = "Healthy"

	# STOP ALL AUDIO

	if boat_engine != null:
		boat_engine.stop()

	if water_wake != null:
		water_wake.stop()
		water_wake.visible = false

	if critical_warning != null:
		critical_warning.stop()

	if game_over_sound != null:
		game_over_sound.stop()

	# HIDE GAME OVER PANEL

	if game_over_panel != null:
		game_over_panel.hide()

	# STOP DAMAGE SMOKE

	if damage_smoke != null:
		damage_smoke.emitting = false

	health_changed.emit(current_health, max_health)

	condition_changed.emit(current_condition)

	critical_timer_updated.emit(0.0)

	print("BOAT RESET!")
	print("Health restored: ", current_health)


# =====================================
# HEALTH TEST KEYS
# J = DAMAGE 10 HP
# K = REPAIR 10 HP
# =====================================

func handle_health_test() -> void:

	var j_pressed := Input.is_key_pressed(KEY_J)
	var k_pressed := Input.is_key_pressed(KEY_K)

	if j_pressed and not j_was_pressed:
		take_damage(10.0)

	if k_pressed and not k_was_pressed:
		repair_boat(10.0)

	j_was_pressed = j_pressed
	k_was_pressed = k_pressed
