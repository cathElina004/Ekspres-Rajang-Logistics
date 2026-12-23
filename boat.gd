
extends Node2D

signal hearts_changed(current_hearts: int, maximum_hearts: int)

@export var speed: float = 300.0

# BOAT HEALTH SYSTEM
var max_health: int = 100
var health: int = 100

# THREE COLLISION HEARTS (separate from boat condition health)
var max_hearts: int = 3
var hearts: int = 3

# CRITICAL TIMER
var critical_time: float = 30.0
var time_left: float = 30.0
var critical_timer_active: bool = false
var last_displayed_second: int = 30

# GAME STATUS
var game_over: bool = false

func _ready():
	print("Boat system started!")
	print("Boat Health: ", health)
	
	$CanvasLayer/Control/HealthBar.value = health
	$CanvasLayer/Control/Label.text = "BOAT HEALTH: " + str(health) + " / " + str(max_health)
	$CanvasLayer/Control/TimerLabel.visible = false
	$CanvasLayer/Control/GameOverLabel.visible = false
	$CanvasLayer/Control/GameOverBackground.visible = false
	update_hearts_display()
	update_boat_condition()

func _process(delta):
	if game_over:
		return

	# CRITICAL TIMER COUNTDOWN
	if critical_timer_active:
		time_left -= delta

		var seconds_left = ceili(time_left)

		if seconds_left != last_displayed_second:
			last_displayed_second = seconds_left
			print("CRITICAL TIMER: ", seconds_left, " seconds")
			$CanvasLayer/Control/TimerLabel.text = "CRITICAL: " + str(seconds_left) + "s"

		if time_left <= 0:
			time_left = 0
			critical_timer_active = false
			game_over = true
			print("GAME OVER - TIME'S UP!")
			$CanvasLayer/Control/GameOverLabel.visible = true
			$CanvasLayer/Control/GameOverBackground.visible = true
			$CanvasLayer/Control/GameOverLabel.text = "GAME OVER - TIME'S UP!"
			$CanvasLayer/Control/TimerLabel.visible = false
			return

	# BOAT MOVEMENT
	var direction = Vector2.ZERO

	if Input.is_action_pressed("ui_left"):
		direction.x -= 1

	if Input.is_action_pressed("ui_right"):
		direction.x += 1

	if Input.is_action_pressed("ui_up"):
		direction.y -= 1

	if Input.is_action_pressed("ui_down"):
		direction.y += 1

	if direction != Vector2.ZERO:
		direction = direction.normalized()

		var target_rotation = direction.angle() - PI / 2

		rotation = lerp_angle(
			rotation,
			target_rotation,
			5.0 * delta
		)

		position += direction * speed * delta

# KEYBOARD INPUT
func _input(event):
	if game_over:
		return

	if event is InputEventKey:
		if event.pressed and not event.echo:

			# TEST DAMAGE - H
			if event.keycode == KEY_H:
				print("H DETECTED!")
				take_obstacle_hit()

			# TEST REPAIR - R
			if event.keycode == KEY_R:
				repair_boat(25)

# DAMAGE SYSTEM
# Call this function from an obstacle collision signal.
func take_obstacle_hit() -> void:
	if game_over:
		return

	hearts = maxi(hearts - 1, 0)
	update_hearts_display()
	take_damage(25)

	if hearts == 0 and not game_over:
		game_over = true
		critical_timer_active = false
		$CanvasLayer/Control/TimerLabel.visible = false
		$CanvasLayer/Control/GameOverLabel.text = "GAME OVER - NO HEARTS LEFT"
		$CanvasLayer/Control/GameOverLabel.visible = true
		$CanvasLayer/Control/GameOverBackground.visible = true

func update_hearts_display() -> void:
	var hearts_text := ""
	for i in range(max_hearts):
		if i > 0:
			hearts_text += " "
		hearts_text += "♥" if i < hearts else "♡"
	$CanvasLayer/Control/HeartsDisplay.text = hearts_text
	hearts_changed.emit(hearts, max_hearts)

# UPDATE BOAT CONDITION HUD
func update_boat_condition():
	$SmokeEffect.visible = health <= 30 and health > 0
	
	if health > 60:
		$CanvasLayer/Control/ConditionLabel.text = "BOAT CONDITION: GOOD"

	elif health > 30:
		$CanvasLayer/Control/ConditionLabel.text = "BOAT CONDITION: LIGHTLY DAMAGED"

	elif health > 0:
		$CanvasLayer/Control/ConditionLabel.text = "BOAT CONDITION: CRITICAL"

	else:
		$CanvasLayer/Control/ConditionLabel.text = "BOAT CONDITION: DESTROYED"
func take_damage(amount: int):
	if game_over:
		return

	health -= amount
	health = clampi(health, 0, max_health)
	$CanvasLayer/Control/HealthBar.value = health
	$CanvasLayer/Control/Label.text = "BOAT HEALTH: " + str(health) + " / " + str(max_health)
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
		print("GAME OVER - BOAT DESTROYED")
		game_over = true
		$CanvasLayer/Control/GameOverLabel.visible = true
		$CanvasLayer/Control/GameOverBackground.visible = true
		$CanvasLayer/Control/GameOverLabel.text = "GAME OVER - BOAT DESTROYED"
		critical_timer_active = false
		$CanvasLayer/Control/TimerLabel.visible = false

# START CRITICAL TIMER
func start_critical_timer():
	critical_timer_active = true
	time_left = critical_time
	last_displayed_second = 30
	
	$CanvasLayer/Control/TimerLabel.visible = true
	$CanvasLayer/Control/TimerLabel.text = "CRITICAL: 30s"

	print("WARNING! BOAT IS CRITICAL!")
	print("30 SECOND TIMER STARTED!")

# REPAIR BOAT
func repair_boat(amount: int):
	if game_over:
		return
		
	health += amount
	health = clampi(health, 0, max_health)
	$CanvasLayer/Control/HealthBar.value = health
	$CanvasLayer/Control/Label.text = "BOAT HEALTH: " + str(health) + " / " + str(max_health)
	update_boat_condition()

	print("BOAT REPAIRED!")
	print("Boat Health: ", health)

	if health > 30:
		critical_timer_active = false
		time_left = critical_time
		print("CRITICAL TIMER STOPPED!")
		$CanvasLayer/Control/TimerLabel.visible = false

	if health > 60:
		print("Boat Condition: GOOD")

	elif health > 30:
		print("Boat Condition: LIGHTLY DAMAGED")

	elif health > 0:
		print("Boat Condition: CRITICAL")
