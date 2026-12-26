extends Control

@export var delivery_radius: float = 150.0

const LEVEL_SETTINGS: Dictionary = {
	1: {
		"map": "Level1", "plants": "PLevel1", "npcs": "NLevel1", "buildings": "BLevel1", "title": "LOW WATER",
		"supply_path": NodePath("Buildings/BLevel1/Supply house （Level 1）"),
		"supply_map_position": Vector2(0.28, 0.80),
	},
	2: {
		"map": "LevelTwo", "plants": "PLevel2", "npcs": "NLevel2", "buildings": "BLevel2", "title": "HIGH WATER",
		"supply_path": NodePath("Buildings/BLevel2/Supply house (Level 2)"),
		"supply_map_position": Vector2(0.06, 0.10),
	},
	3: {
		"map": "LevelThree", "plants": "Plevel3", "npcs": "NLevel3", "buildings": "BLevel3", "title": "STORM",
		"supply_path": NodePath("Buildings/BLevel3/Supply house (Level 3)"),
		"supply_map_position": Vector2(0.07, 0.88),
		"spawn_offset": Vector2(0.0, 90.0),
		"spawn_rotation": PI / 2.0,
	},
}

var level_2_route_points: PackedVector2Array = PackedVector2Array([
	Vector2(0.04, 0.10), Vector2(0.08, 0.18), Vector2(0.09, 0.28),
	Vector2(0.15, 0.35), Vector2(0.22, 0.43), Vector2(0.29, 0.53),
	Vector2(0.36, 0.62), Vector2(0.43, 0.61), Vector2(0.50, 0.57),
	Vector2(0.57, 0.55), Vector2(0.64, 0.59), Vector2(0.71, 0.64),
	Vector2(0.77, 0.73), Vector2(0.84, 0.83), Vector2(0.93, 0.90),
])

var level_3_route_points: PackedVector2Array = PackedVector2Array([
	Vector2(0.04, 0.88), Vector2(0.14, 0.91), Vector2(0.27, 0.89),
	Vector2(0.36, 0.94), Vector2(0.45, 0.88), Vector2(0.45, 0.77),
	Vector2(0.42, 0.68), Vector2(0.48, 0.61), Vector2(0.57, 0.62),
	Vector2(0.64, 0.55), Vector2(0.70, 0.47), Vector2(0.67, 0.39),
	Vector2(0.72, 0.31), Vector2(0.80, 0.25), Vector2(0.88, 0.19),
	Vector2(0.91, 0.12), Vector2(0.96, 0.08),
])

const DEFAULT_MISSIONS: Array[Dictionary] = [
	{"id": "longhouse_1", "destination": "Sarikei", "package": "Medicine", "map_position": Vector2(0.57, 0.72), "world_node_path": NodePath("Buildings/BLevel1/Longhouse 1（Level 1）")},
	{"id": "longhouse_2", "destination": "Bintangor", "package": "Food", "map_position": Vector2(0.68, 0.49), "world_node_path": NodePath("Buildings/BLevel1/Longhouse 2（Level 1）")},
	{"id": "longhouse_3", "destination": "Sibu", "package": "Supplies", "map_position": Vector2(0.89, 0.34), "world_node_path": NodePath("Buildings/BLevel1/StiltHouse/Longhouse 3（Level 1）")},
]
const LEVEL_2_MISSIONS: Array[Dictionary] = [
	{"id": "longhouse_1", "destination": "KANNOWIT", "package": "Medicine", "map_position": Vector2(0.36, 0.62), "world_node_path": NodePath("Buildings/BLevel2/Longhouse 1（Level 2）")},
	{"id": "longhouse_2", "destination": "SONG 1", "package": "Food", "map_position": Vector2(0.57, 0.55), "world_node_path": NodePath("Buildings/BLevel2/Longhouse 2（Level 2）")},
	{"id": "longhouse_3", "destination": "SONG 2", "package": "Supplies", "map_position": Vector2(0.84, 0.83), "world_node_path": NodePath("Buildings/BLevel2/Longhouse 3 (Level 2)")},
]
const LEVEL_3_MISSIONS: Array[Dictionary] = [
	{"id": "longhouse_1", "destination": "KAPIT", "package": "Medicine", "map_position": Vector2(0.39, 0.91), "world_node_path": NodePath("Buildings/BLevel3/Longhouse 1（Level 3）")},
	{"id": "longhouse_2", "destination": "JERAM PELAGUS", "package": "Food", "map_position": Vector2(0.65, 0.55), "world_node_path": NodePath("Buildings/BLevel3/Longhouse 2（Level 3）")},
	{"id": "longhouse_3", "destination": "BELAGA", "package": "Supplies", "map_position": Vector2(0.91, 0.13), "world_node_path": NodePath("Buildings/BLevel3/Longhouse 3（Level 3）")},
]

@onready var player_boat: CharacterBody2D = $PlayerBoat
@onready var mission_hud = $NavigationMissionHUD

var current_level: int = 1
var missions_by_level: Dictionary = {
	1: DEFAULT_MISSIONS.duplicate(true),
	2: LEVEL_2_MISSIONS.duplicate(true),
	3: LEVEL_3_MISSIONS.duplicate(true),
}


func _ready() -> void:
	current_level = clampi(GameSession.selected_level, 1, 3)
	_set_active_level(current_level)
	_place_boat_at_supply(current_level)
	mission_hud.next_level_requested.connect(_on_next_level_requested)
	mission_hud.refuel_requested.connect(_on_refuel_requested)
	_bind_boat_and_hud()
	if player_boat.has_signal("fuel_changed"):
		player_boat.connect("fuel_changed", Callable(mission_hud, "set_fuel_percent"))
		mission_hud.set_fuel_percent(float(player_boat.get("current_fuel")) / maxf(float(player_boat.get("max_fuel")), 1.0) * 100.0)
	if player_boat.has_signal("health_changed"):
		player_boat.connect("health_changed", _on_boat_health_changed)
		_on_boat_health_changed(float(player_boat.get("current_health")), float(player_boat.get("max_health")))
	if player_boat.has_signal("delivery_completed"):
		player_boat.connect("delivery_completed", _on_delivery_completed)


func _on_boat_health_changed(current_health: float, maximum_health: float) -> void:
	mission_hud.set_health(current_health, maximum_health)


func _on_refuel_requested() -> void:
	if player_boat.has_method("refuel"):
		player_boat.call("refuel")


func _process(_delta: float) -> void:
	if not is_instance_valid(player_boat) or not is_instance_valid(mission_hud):
		return

	var active_id: String = mission_hud.get_active_destination_id()
	if active_id.is_empty():
		return

	for mission in get_missions_for_level(current_level):
		if str(mission.get("id", "")) != active_id or not mission.has("world_node_path"):
			continue
		var target := get_node_or_null(mission["world_node_path"]) as Node2D
		if target != null and target.is_visible_in_tree() and player_boat.global_position.distance_to(target.global_position) <= delivery_radius:
			complete_delivery(active_id)
		return


func _bind_boat_and_hud() -> void:
	var layer := get_node_or_null(str(LEVEL_SETTINGS[current_level]["map"])) as TileMapLayer
	var world_bounds := Rect2(Vector2.ZERO, Vector2(640.0, 360.0))
	if layer != null:
		world_bounds = _get_world_bounds(layer)
		mission_hud.bind_boat_tracking(player_boat, world_bounds)
		mission_hud.set_world_map(layer)
		_apply_camera_limits(layer)
	var level_missions := get_missions_for_level(current_level)
	var world_anchors := PackedVector2Array()
	var map_anchors := PackedVector2Array()
	var setting: Dictionary = LEVEL_SETTINGS[current_level]
	var supply_path: NodePath = setting.get("supply_path", NodePath())
	var supply_house := get_node_or_null(supply_path) as Node2D
	if supply_house != null:
		world_anchors.append(_world_position_to_normalized(supply_house.global_position, world_bounds))
		var supply_map_position: Vector2 = setting.get("supply_map_position", Vector2(0.28, 0.80))
		map_anchors.append(supply_map_position)
	for mission in level_missions:
		if not mission.has("world_node_path") or world_bounds.size.x <= 0.0 or world_bounds.size.y <= 0.0:
			continue
		var destination := get_node_or_null(mission["world_node_path"]) as Node2D
		if destination == null:
			continue
		world_anchors.append(_world_position_to_normalized(destination.global_position, world_bounds))
		map_anchors.append(mission["map_position"])
	mission_hud.set_world_anchors(world_anchors, map_anchors)
	var route_points := PackedVector2Array()
	if current_level == 2:
		route_points = level_2_route_points
	elif current_level == 3:
		route_points = level_3_route_points
	mission_hud.set_level_data(
		current_level,
		str(LEVEL_SETTINGS[current_level]["title"]),
		level_missions,
		route_points
	)
	if player_boat.has_signal("fuel_changed"):
		mission_hud.set_fuel_percent(float(player_boat.get("current_fuel")) / maxf(float(player_boat.get("max_fuel")), 1.0) * 100.0)


func _world_position_to_normalized(world_position: Vector2, world_bounds: Rect2) -> Vector2:
	return Vector2(
		(world_position.x - world_bounds.position.x) / maxf(world_bounds.size.x, 1.0),
		(world_position.y - world_bounds.position.y) / maxf(world_bounds.size.y, 1.0)
	)


func get_missions_for_level(level_number: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var source: Array = missions_by_level.get(level_number, DEFAULT_MISSIONS)
	for mission in source:
		if mission is Dictionary:
			result.append(mission.duplicate(true))
	return result


func set_missions_for_level(level_number: int, missions: Array[Dictionary]) -> void:
	missions_by_level[level_number] = missions.duplicate(true)
	if level_number == current_level:
		mission_hud.set_level_data(current_level, str(LEVEL_SETTINGS[current_level]["title"]), get_missions_for_level(current_level))


func complete_delivery(destination_id: String) -> bool:
	return mission_hud.complete_delivery(destination_id)


func _on_delivery_completed(destination_id: String) -> void:
	complete_delivery(destination_id)


func _on_next_level_requested(level_number: int) -> void:
	if level_number < 1 or level_number > 3:
		return
	current_level = level_number
	GameSession.selected_level = level_number
	_set_active_level(current_level)
	_place_boat_at_supply(current_level)
	_bind_boat_and_hud()


func _place_boat_at_supply(level_number: int) -> void:
	var setting: Dictionary = LEVEL_SETTINGS[level_number]
	if not setting.has("supply_path"):
		return
	var supply_path: NodePath = setting["supply_path"]
	var supply_house := get_node_or_null(supply_path) as Node2D
	if supply_house != null:
		var spawn_offset: Vector2 = setting.get("spawn_offset", Vector2(-159.0, 20.0))
		var spawn_position := supply_house.global_position + spawn_offset
		var verify_river_spawn := level_number == 3 and player_boat.has_method("is_navigable_position")
		if verify_river_spawn and not bool(player_boat.call("is_navigable_position", spawn_position)):
			var found_water := false
			for radius in range(16, 145, 16):
				for direction_index in range(16):
					var angle := TAU * float(direction_index) / 16.0
					var candidate := spawn_position + Vector2.from_angle(angle) * float(radius)
					if bool(player_boat.call("is_navigable_position", candidate)):
						spawn_position = candidate
						found_water = true
						break
				if found_water:
					break
		if not verify_river_spawn or bool(player_boat.call("is_navigable_position", spawn_position)):
			player_boat.global_position = spawn_position
		else:
			push_warning("No nearby river tile found beside the Level 3 supply house; boat spawn was not moved.")
		player_boat.rotation = float(setting.get("spawn_rotation", 0.0))
		player_boat.velocity = Vector2.ZERO
		player_boat.set("current_speed", 0.0)


func _set_active_level(level_number: int) -> void:
	var setting: Dictionary = LEVEL_SETTINGS[level_number]
	for map_name in ["Level1", "LevelTwo", "LevelThree"]:
		var map_layer := get_node_or_null(map_name) as CanvasItem
		if map_layer != null:
			map_layer.visible = map_name == str(setting["map"])
	for pair in [["Plants", str(setting["plants"])], ["NPCs", str(setting["npcs"])], ["Buildings", str(setting["buildings"])]]:
		var parent := get_node_or_null(str(pair[0]))
		if parent == null:
			continue
		for child in parent.get_children():
			if child is CanvasItem:
				child.visible = child.name == str(pair[1])


func _apply_camera_limits(layer: TileMapLayer) -> void:
	var camera := player_boat.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return

	var bounds := _get_world_bounds(layer)
	camera.limit_left = floori(bounds.position.x)
	camera.limit_top = floori(bounds.position.y)
	camera.limit_right = ceili(bounds.end.x)
	camera.limit_bottom = ceili(bounds.end.y)


func _get_world_bounds(layer: TileMapLayer) -> Rect2:
	var used_rect: Rect2i = layer.get_used_rect()
	if used_rect.size.x <= 0 or used_rect.size.y <= 0:
		return Rect2(Vector2.ZERO, Vector2(640.0, 360.0))
	var start: Vector2 = layer.to_global(layer.map_to_local(used_rect.position))
	var end: Vector2 = layer.to_global(layer.map_to_local(used_rect.position + used_rect.size))
	return Rect2(start, end - start).abs()
