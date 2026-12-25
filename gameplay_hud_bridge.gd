extends Control

@export var delivery_radius: float = 150.0

const LEVEL_SETTINGS: Dictionary = {
	1: {"map": "Level1", "plants": "PLevel1", "npcs": "NLevel1", "buildings": "BLevel1", "title": "LOW WATER"},
	2: {"map": "LevelTwo", "plants": "PLevel2", "npcs": "NLevel2", "buildings": "BLevel2", "title": "HIGH WATER"},
	3: {"map": "LevelThree", "plants": "Plevel3", "npcs": "NLevel3", "buildings": "BLevel3", "title": "STORM"},
}

const DEFAULT_MISSIONS: Array[Dictionary] = [
	{"id": "longhouse_1", "destination": "Sarikei", "package": "Medicine", "map_position": Vector2(0.57, 0.72), "world_node_path": NodePath("Buildings/BLevel1/Longhouse 1（Level 1）")},
	{"id": "longhouse_2", "destination": "Bintangor", "package": "Food", "map_position": Vector2(0.68, 0.49), "world_node_path": NodePath("Buildings/BLevel1/Longhouse 2（Level 1）")},
	{"id": "longhouse_3", "destination": "Sibu", "package": "Supplies", "map_position": Vector2(0.89, 0.34), "world_node_path": NodePath("Buildings/BLevel1/StiltHouse/Longhouse 3（Level 1）")},
]

const SUPPLY_HOUSE_PATH: NodePath = NodePath("Buildings/BLevel1/Supply house （Level 1）")

@onready var player_boat: CharacterBody2D = $PlayerBoat
@onready var mission_hud = $NavigationMissionHUD

var current_level: int = 1
var missions_by_level: Dictionary = {
	1: DEFAULT_MISSIONS.duplicate(true),
	2: DEFAULT_MISSIONS.duplicate(true),
	3: DEFAULT_MISSIONS.duplicate(true),
}


func _ready() -> void:
	_set_active_level(current_level)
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
	var supply_house := get_node_or_null(SUPPLY_HOUSE_PATH) as Node2D
	if supply_house != null:
		world_anchors.append(_world_position_to_normalized(supply_house.global_position, world_bounds))
		map_anchors.append(Vector2(0.28, 0.80))
	for mission in level_missions:
		if not mission.has("world_node_path") or world_bounds.size.x <= 0.0 or world_bounds.size.y <= 0.0:
			continue
		var destination := get_node_or_null(mission["world_node_path"]) as Node2D
		if destination == null:
			continue
		world_anchors.append(_world_position_to_normalized(destination.global_position, world_bounds))
		map_anchors.append(mission["map_position"])
	mission_hud.set_world_anchors(world_anchors, map_anchors)
	mission_hud.set_level_data(
		current_level,
		str(LEVEL_SETTINGS[current_level]["title"]),
		level_missions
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
	_set_active_level(current_level)
	_bind_boat_and_hud()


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
