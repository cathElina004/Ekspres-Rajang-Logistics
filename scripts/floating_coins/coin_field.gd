extends Node2D
## Places coins on navigable water between the supply house and destinations.

signal coins_collected(value: int)
const COIN_SCENE: PackedScene = preload("res://scripts/floating_coins/FloatingCoin.tscn")

@export var coins_per_leg: int = 5
@export var minimum_coins_per_level: int = 10
@export var coin_value: int = 10
@export var bank_clearance: float = 72.0
@export var rock_clearance: float = 112.0
@export var building_clearance: float = 144.0
var boat: Node2D
var reachable_water: Dictionary = {}
var grid_origin: Vector2
var building_bounds: Array[Rect2] = []
const GRID_STEP: float = 24.0

func configure(player_boat: Node2D, route: Array[Vector2]) -> void:
	for child in get_children():
		child.queue_free()
		remove_child(child)
	boat = player_boat
	if not is_instance_valid(boat) or not boat.has_method("_is_water_at"):
		return
	_build_reachable_water()
	var placed: Array[Vector2] = []
	for leg in range(1, route.size()):
		var start := route[leg - 1]
		var finish := route[leg]
		var direction := (finish - start).normalized()
		var side := Vector2(-direction.y, direction.x)
		for index in range(coins_per_leg):
			var fraction := float(index + 1) / float(coins_per_leg + 1)
			var center := start.lerp(finish, fraction)
			var best_position := Vector2.ZERO
			var best_score := -INF
			for offset in [0.0, 32.0, -32.0, 64.0, -64.0, 96.0, -96.0, 144.0, -144.0, 192.0, -192.0]:
				var candidate: Vector2 = center + side * float(offset)
				if not _can_reach_coin(candidate):
					continue
				if not bool(boat.call("_is_water_at", candidate)):
					continue
				var score := _river_center_score(candidate, side)
				if score <= best_score:
					continue
				if not _has_clear_water(candidate):
					continue
				var too_close := false
				for previous in placed:
					if previous.distance_to(candidate) < 55.0:
						too_close = true
						break
				if too_close:
					continue
				best_position = candidate
				best_score = score
			if best_score == -INF:
				continue
			var coin = COIN_SCENE.instantiate()
			coin.coin_value = coin_value
			coin.boat = boat
			add_child(coin)
			coin.global_position = best_position
			coin.collected.connect(_on_coin_collected)
			placed.append(best_position)
	# Route segments may cross land or be too narrow for the preferred spacing.
	# Fill remaining slots along navigable water near the route.
	if placed.size() < minimum_coins_per_level:
		for clearance_scale in [1.0, 0.65, 0.35]:
			for leg in range(1, route.size()):
				var start := route[leg - 1]
				var finish := route[leg]
				var side := (finish - start).normalized().orthogonal()
				for step in range(1, 40):
					if placed.size() >= minimum_coins_per_level:
						return
					var center := start.lerp(finish, float(step) / 40.0)
					for offset in [0.0, 32.0, -32.0, 64.0, -64.0, 96.0, -96.0, 160.0, -160.0]:
						var candidate: Vector2 = center + side * float(offset)
						if not _can_reach_coin(candidate):
							continue
						if not _has_clear_water(candidate, clearance_scale):
							continue
						var too_close := false
						for previous in placed:
							if previous.distance_to(candidate) < 55.0:
								too_close = true
								break
						if too_close:
							continue
						var coin = COIN_SCENE.instantiate()
						coin.coin_value = coin_value
						coin.boat = boat
						add_child(coin)
						coin.global_position = candidate
						coin.collected.connect(_on_coin_collected)
						placed.append(candidate)
						break
	if placed.size() < minimum_coins_per_level:
		push_warning("Only %d safe coin locations found; target is %d." % [placed.size(), minimum_coins_per_level])

func _build_reachable_water() -> void:
	reachable_water.clear()
	building_bounds.clear()
	var buildings := get_parent().get_node_or_null("Buildings")
	if buildings != null:
		var pending: Array[Node] = [buildings]
		while not pending.is_empty():
			var node: Node = pending.pop_back()
			if node is Sprite2D and node.is_visible_in_tree():
				var sprite := node as Sprite2D
				building_bounds.append(sprite.global_transform * sprite.get_rect())
			for child in node.get_children():
				pending.append(child)
	grid_origin = boat.global_position
	# Flood-fill only connected navigable water from the boat's spawn.
	# Bound the search to the active map's used rectangle.
	if not boat.has_method("_get_active_river_map"):
		return
	var layer := boat.call("_get_active_river_map") as TileMapLayer
	if layer == null:
		return
	var used := layer.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return
	var a := layer.to_global(layer.map_to_local(used.position))
	var b := layer.to_global(layer.map_to_local(used.end))
	var bounds := Rect2(a, b - a).abs().grow(64.0)
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var visited: Dictionary = {Vector2i.ZERO: true}
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		var point := grid_origin + Vector2(cell) * GRID_STEP
		reachable_water[cell] = true
		for direction in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + direction
			if visited.has(next):
				continue
			var next_point := grid_origin + Vector2(next) * GRID_STEP
			if not bounds.has_point(next_point):
				visited[next] = true
				continue
			if not bool(boat.call("_is_water_at", next_point)):
				visited[next] = true
				continue
			if not bool(boat.call("_is_water_at", point.lerp(next_point, 0.5))):
				continue
			var challenges := get_parent().get_node_or_null("RiverChallenges")
			if challenges != null and challenges.has_method("is_near_obstacle") and bool(challenges.call("is_near_obstacle", next_point, 8.0)):
				continue
			var in_building := false
			for bounds_rect in building_bounds:
				if bounds_rect.has_point(next_point):
					in_building = true
					break
			if in_building:
				visited[next] = true
				continue
			visited[next] = true
			queue.append(next)

func _can_reach_coin(point: Vector2) -> bool:
	var cell := Vector2i(((point - grid_origin) / GRID_STEP).round())
	for y in range(-1, 2):
		for x in range(-1, 2):
			var nearby := cell + Vector2i(x, y)
			if reachable_water.has(nearby):
				var water_point := grid_origin + Vector2(nearby) * GRID_STEP
				if water_point.distance_to(point) <= 32.0:
					return true
	return false

func _on_coin_collected(value: int) -> void:
	coins_collected.emit(value)
## Sample around each candidate to keep coins in open water.
## Skip the spot if no suitable water is found.
func _has_clear_water(position: Vector2, clearance_scale: float = 1.0) -> bool:
	var challenges := get_parent().get_node_or_null("RiverChallenges")
	if challenges != null and challenges.has_method("is_near_obstacle") and bool(challenges.call("is_near_obstacle", position, rock_clearance)):
		return false
	if not bool(boat.call("_is_water_at", position)):
		return false
	if _near_building(position):
		return false
	if _near_rock(position):
		return false
	for index in range(8):
		var direction := Vector2.from_angle(TAU * float(index) / 8.0)
		var water_point := position + direction * bank_clearance * clearance_scale
		if not bool(boat.call("_is_water_at", water_point)):
			return false
		if _near_rock(position + direction * rock_clearance * clearance_scale):
			return false
		if _near_building(position + direction * building_clearance * clearance_scale):
			return false
	return true

func _near_rock(position: Vector2) -> bool:
	return boat.has_method("_is_gray_rock_tile_at") and bool(boat.call("_is_gray_rock_tile_at", position))

func _near_building(position: Vector2) -> bool:
	return boat.has_method("_is_building_at") and bool(boat.call("_is_building_at", position))
## Estimate the distance to each bank across the river.
func _river_center_score(position: Vector2, side: Vector2) -> float:
	var left := 0.0
	var right := 0.0
	for step in range(1, 11):
		var distance := float(step) * 32.0
		if left == float(step - 1) * 32.0 and bool(boat.call("_is_water_at", position - side * distance)):
			left = distance
		if right == float(step - 1) * 32.0 and bool(boat.call("_is_water_at", position + side * distance)):
			right = distance
	return minf(left, right) - absf(left - right) * 0.25
