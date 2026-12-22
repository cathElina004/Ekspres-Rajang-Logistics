
extends CharacterBody2D

# ==========================================
# EKSPRES RAJANG LOGISTICS
# BOAT CONTROLLER - GODOT 4.7.2
# ==========================================

signal health_changed(current_health: float, max_health: float)
signal condition_changed(condition_name: String)
signal boat_destroyed


# ==========================================
# MOVEMENT SETTINGS
# ==========================================

@export_group("Boat Movement")

@export var forward_speed: float = 150.0
@export var reverse_speed: float = 65.0
@export var turn_speed: float = 2.0
@export var acceleration: float = 100.0
@export var deceleration: float = 140.0


# ==========================================
# HEALTH SETTINGS
# ==========================================

@export_group("Boat Health")

@export var max_health: float = 100.0
@export var damage_per_collision: float = 10.0
@export var collision_damage_cooldown: float = 0.8


# ==========================================
# CONDITION SETTINGS
# ==========================================

@export_range(0.0, 1.0)
var damaged_threshold: float = 0.60

@export_range(0.0, 1.0)
var critical_threshold: float = 0.25


# ==========================================
# VARIABLES
# ==========================================

var current_health: float = 100.0
var current_speed: float = 0.0

var current_condition: String = "Healthy"

var is_destroyed: bool = false
var is_u_turning: bool = false

var collision_timer: float = 0.0

var u_key_was_pressed: bool = false
var u_turn_target_rotation: float = 0.0

# TEST KEY VARIABLES
var j_was_pressed: bool = false
var k_was_pressed: bool = false


# ==========================================
# INITIALIZATION
# ==========================================

func _ready() -> void:

	current_health = max_health

	update_boat_condition()

	health_changed.emit(current_health, max_health)

	print("================================")
	print("EKSPRES RAJANG LOGISTICS")
	print("BOAT CONTROLLER STARTED")
	print("Health: ", current_health)
	print("Condition: ", current_condition)
	print("================================")


# ==========================================
# PROCESS
# ==========================================

func _process(_delta: float) -> void:

	handle_health_test()


# ==========================================
# PHYSICS PROCESS
# ==========================================

func _physics_process(delta: float) -> void:

	if is_destroyed:
		velocity = Vector2.ZERO
		return

	if collision_timer > 0.0:
		collision_timer -= delta

	handle_u_turn(delta)

	handle_movement(delta)

	move_and_slide()

	check_collision_damage()


# ==========================================
# BOAT MOVEMENT
# BUTTON + KEYBOARD CONTROL
# ==========================================

func handle_movement(delta: float) -> void:

	if is_u_turning:
		current_speed = 0.0
		velocity = Vector2.ZERO
		return

	var forward_input: float = 0.0
	var steering_input: float = 0.0

	# FORWARD
	if Input.is_action_pressed("boat_forward") \
	or Input.is_key_pressed(KEY_W) \
	or Input.is_key_pressed(KEY_UP):

		forward_input += 1.0

	# REVERSE
	if Input.is_action_pressed("boat_reverse") \
	or Input.is_key_pressed(KEY_S) \
	or Input.is_key_pressed(KEY_DOWN):

		forward_input -= 1.0

	# LEFT
	if Input.is_action_pressed("boat_left") \
	or Input.is_key_pressed(KEY_A) \
	or Input.is_key_pressed(KEY_LEFT):

		steering_input -= 1.0

	# RIGHT
	if Input.is_action_pressed("boat_right") \
	or Input.is_key_pressed(KEY_D) \
	or Input.is_key_pressed(KEY_RIGHT):

		steering_input += 1.0

	# TARGET SPEED
	var target_speed: float = 0.0

	if forward_input > 0.0:
		target_speed = get_current_forward_speed()

	elif forward_input < 0.0:
		target_speed = -reverse_speed

	# ACCELERATION / DECELERATION
	var movement_rate: float = acceleration

	if abs(target_speed) < abs(current_speed):
		movement_rate = deceleration

	current_speed = move_toward(
		current_speed,
		target_speed,
		movement_rate * delta
	)

	# TURNING
	if abs(current_speed) > 1.0:

		var reverse_steering: float = 1.0

		if current_speed < 0.0:
			reverse_steering = -1.0

		rotation += (
			steering_input
			* turn_speed
			* reverse_steering
			* delta
		)

	# BOAT FORWARD DIRECTION
	var forward_direction: Vector2 = Vector2.UP.rotated(rotation)

	velocity = forward_direction * current_speed


# ==========================================
# SPEED BASED ON BOAT CONDITION
# ==========================================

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

		_:
			return forward_speed


# ==========================================
# U-TURN SYSTEM
# BUTTON + KEYBOARD U
# ==========================================

func handle_u_turn(delta: float) -> void:

	var u_pressed: bool = (
		Input.is_action_pressed("boat_uturn")
		or Input.is_key_pressed(KEY_U)
	)

	if u_pressed and not u_key_was_pressed and not is_u_turning:

		is_u_turning = true

		current_speed = 0.0
		velocity = Vector2.ZERO

		u_turn_target_rotation = rotation + PI

	u_key_was_pressed = u_pressed

	if not is_u_turning:
		return

	rotation = rotate_toward(
		rotation,
		u_turn_target_rotation,
		turn_speed * 2.5 * delta
	)

	if abs(angle_difference(rotation, u_turn_target_rotation)) < 0.03:

		rotation = u_turn_target_rotation

		is_u_turning = false


# ==========================================
# COLLISION DAMAGE SYSTEM
# ==========================================

func check_collision_damage() -> void:

	if get_slide_collision_count() > 0:

		if collision_timer <= 0.0:

			take_damage(damage_per_collision)

			collision_timer = collision_damage_cooldown


# ==========================================
# DAMAGE SYSTEM
# ==========================================

func take_damage(amount: float) -> void:

	if is_destroyed:
		return

	if amount <= 0.0:
		return

	current_health = clampf(
		current_health - amount,
		0.0,
		max_health
	)

	health_changed.emit(current_health, max_health)

	print("Boat damaged!")
	print("Current health: ", current_health)

	update_boat_condition()


# ==========================================
# REPAIR SYSTEM
# ==========================================

func repair_boat(amount: float) -> void:

	if is_destroyed:
		return

	if amount <= 0.0:
		return

	current_health = clampf(
		current_health + amount,
		0.0,
		max_health
	)

	health_changed.emit(current_health, max_health)

	print("Boat repaired!")
	print("Current health: ", current_health)

	update_boat_condition()


# ==========================================
# BOAT CONDITION SYSTEM
# ==========================================

func update_boat_condition() -> void:

	var health_percentage: float = 0.0

	if max_health > 0.0:
		health_percentage = current_health / max_health

	var new_condition: String = "Healthy"

	if current_health <= 0.0:

		new_condition = "Destroyed"

	elif health_percentage <= critical_threshold:

		new_condition = "Critical"

	elif health_percentage <= damaged_threshold:

		new_condition = "Damaged"

	if new_condition != current_condition:

		current_condition = new_condition

		condition_changed.emit(current_condition)

		print("Boat Condition: ", current_condition)

	if current_health <= 0.0:

		destroy_boat()


# ==========================================
# DESTROYED SYSTEM
# ==========================================

func destroy_boat() -> void:

	if is_destroyed:
		return

	is_destroyed = true

	current_speed = 0.0
	velocity = Vector2.ZERO

	print("BOAT DESTROYED!")
	print("GAME OVER!")

	boat_destroyed.emit()


# ==========================================
# RESET BOAT
# ==========================================

func reset_boat() -> void:

	is_destroyed = false
	is_u_turning = false

	current_speed = 0.0
	velocity = Vector2.ZERO

	current_health = max_health

	collision_timer = 0.0

	u_key_was_pressed = false
	u_turn_target_rotation = rotation

	update_boat_condition()

	health_changed.emit(current_health, max_health)

	print("Boat Reset Successfully!")


# ==========================================
# TEMPORARY HEALTH TEST
# J = DAMAGE 10
# K = REPAIR 10
# ==========================================

func handle_health_test() -> void:

	var j_pressed := Input.is_key_pressed(KEY_J)
	var k_pressed := Input.is_key_pressed(KEY_K)

	if j_pressed and not j_was_pressed:

		take_damage(10.0)

		print("TEST DAMAGE: ", current_health)

	if k_pressed and not k_was_pressed:

		repair_boat(10.0)

		print("TEST REPAIR: ", current_health)

	j_was_pressed = j_pressed
	k_was_pressed = k_pressed
