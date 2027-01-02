
extends Control

@export var delivery_radius: float = 60.0

const ASSET_PATH: String = "res://assets/InGameObject/"

# Background music for each gameplay level.
const LEVEL_BGM: Dictionary = {
	1: "low water.mp3",
	2: "Highwater.mp3",
	3: "Stormy.mp3",
}

const LEVEL_SETTINGS: Dictionary = {
	1: {
		"map": "LevelOne",
		"plants": "PLevel1",
		"npcs": "NLevel1",
		"buildings": "BLevel1",
		"title": "LOW WATER",
		"supply_path": NodePath("Buildings/BLevel1/Supply house （Level 1）"),
		"supply_map_position": Vector2(0.28, 0.80),
	},
	2: {
		"map": "LevelTwo",
		"plants": "PLevel2",
		"npcs": "NLevel2",
		"buildings": "BLevel2",
		"title": "HIGH WATER",
		"supply_path": NodePath("Buildings/BLevel2/Supply house (Level 2)"),
		"supply_map_position": Vector2(0.06, 0.10),
		"spawn_offset": Vector2(-100.0, 20.0),
	},
	3: {
		"map": "LevelThree",
		"plants": "Plevel3",
		"npcs": "NLevel3",
		"buildings": "BLevel3",
		"title": "STORM",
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
	{"id": "longhouse_1", "destination": "Sarikei", "package": "Medicine", "map_position": Vector2(0.57, 0.72), "world_node_path": NodePath("Buildings/BLevel1/Longhouse 1（Level 1）/DeliveryPoint")},
	{"id": "longhouse_2", "destination": "Bintangor", "package": "Food", "map_position": Vector2(0.68, 0.49), "world_node_path": NodePath("Buildings/BLevel1/Longhouse 2（Level 1）/DeliveryPoint")},
	{"id": "longhouse_3", "destination": "Sibu", "package": "Supplies", "map_position": Vector2(0.89, 0.34), "world_node_path": NodePath("Buildings/BLevel1/StiltHouse/Longhouse 3（Level 1）/DeliveryPoint")},
]

const LEVEL_2_MISSIONS: Array[Dictionary] = [
	{"id": "longhouse_1", "destination": "KANNOWIT", "package": "Medicine", "map_position": Vector2(0.36, 0.62), "world_node_path": NodePath("Buildings/BLevel2/Longhouse 1（Level 2）/DeliveryPoint")},
	{"id": "longhouse_2", "destination": "SONG 1", "package": "Food", "map_position": Vector2(0.57, 0.55), "world_node_path": NodePath("Buildings/BLevel2/Longhouse 2（Level 2）/DeliveryPoint")},
	{"id": "longhouse_3", "destination": "SONG 2", "package": "Supplies", "map_position": Vector2(0.84, 0.83), "world_node_path": NodePath("Buildings/BLevel2/Longhouse 3 (Level 2)/DeliveryPoint")},
]

const LEVEL_3_MISSIONS: Array[Dictionary] = [
	{
		"id": "longhouse_1",
		"destination": "KAPIT",
		"package": "Medicine",
		"map_position": Vector2(0.39, 0.91),
		"world_node_path": NodePath("Buildings/BLevel3/Longhouse 1（Level 3）/DeliveryPoint")
	},
	{
		"id": "longhouse_2",
		"destination": "JERAM PELAGUS",
		"package": "Food",
		"map_position": Vector2(0.65, 0.55),
		"world_node_path": NodePath("Buildings/BLevel3/StiltHouse4/DeliveryPoint")
	},
	{
		"id": "longhouse_3",
		"destination": "BELAGA",
		"package": "Supplies",
		"map_position": Vector2(0.91, 0.13),
		"world_node_path": NodePath("Buildings/BLevel3/Longhouse 3（Level 3）/DeliveryPoint")
	},
]

@onready var player_boat: CharacterBody2D = $PlayerBoat
@onready var mission_hud = $NavigationMissionHUD

var current_level: int = 1

var missions_by_level: Dictionary = {
	1: DEFAULT_MISSIONS.duplicate(true),
	2: LEVEL_2_MISSIONS.duplicate(true),
	3: LEVEL_3_MISSIONS.duplicate(true),
}

# WALLET AND SHOP
var wallet_label: Label
var shop_balance_label: Label
var shop_status_label: Label
var shop_panel: PanelContainer
var shop_buy_buttons: Array[Dictionary] = []

# CARGO DISPLAY
var cargo_icon_rect: TextureRect
var cargo_label: Label

const KAREN_CHALLENGES := preload("res://scripts/river_challenges/RiverChallenges.tscn")
const KAREN_COINS := preload("res://scripts/floating_coins/CoinField.tscn")
var river_challenges: Node2D
var coin_field: Node2D
var engine_upgrade_purchased: bool = false
var level_locked_dialog: AcceptDialog


func _ready() -> void:
	current_level = clampi(GameSession.selected_level, 1, GameSession.highest_unlocked_level)
	_play_level_bgm(current_level)
	_setup_level_gate_system()
	_create_level_locked_popup()

	_set_active_level(current_level)
	_place_boat_at_supply(current_level)

	mission_hud.next_level_requested.connect(_on_next_level_requested)
	mission_hud.refuel_requested.connect(_on_refuel_requested)
	var refuel_button := mission_hud.get_node_or_null("Overlay/ActionButtons/RefuelButton")
	if refuel_button != null:
		refuel_button.hide()
	mission_hud.level_completed.connect(_on_level_completed)

	_bind_boat_and_hud()

	if player_boat.has_signal("fuel_changed"):
		player_boat.connect("fuel_changed", Callable(mission_hud, "set_fuel_percent"))
		mission_hud.set_fuel_percent(
			float(player_boat.get("current_fuel")) /
			maxf(float(player_boat.get("max_fuel")), 1.0) * 100.0
		)

	if player_boat.has_signal("health_changed"):
		player_boat.connect("health_changed", _on_boat_health_changed)
		_on_boat_health_changed(
			float(player_boat.get("current_health")),
			float(player_boat.get("max_health"))
		)

	if player_boat.has_signal("delivery_point_reached"):
		player_boat.connect(
			"delivery_point_reached",
			_on_boat_delivery_point_reached
		)
	
	_create_wallet_shop_ui()

	if not GameSession.coins_changed.is_connected(_update_wallet_display):
		GameSession.coins_changed.connect(_update_wallet_display)

	_update_wallet_display(GameSession.coins)
	_update_cargo_display()
	_configure_karen_features()
	mission_hud.rules_requested.connect(_show_karen_rules)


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

	var active_delivery_radius: float = delivery_radius

	if current_level == 3:
		active_delivery_radius = 120.0

	for mission in get_missions_for_level(current_level):
		if str(mission.get("id", "")) != active_id:
			continue

		var target := _get_delivery_point_marker(mission)

		if (
			target != null
			and target.is_visible_in_tree()
			and player_boat.global_position.distance_to(target.global_position) <= active_delivery_radius
		):
			complete_delivery(active_id)

		return


func _get_delivery_point_marker(mission: Dictionary) -> Marker2D:
	var marker_path: NodePath = mission.get("world_node_path", NodePath())

	if marker_path.is_empty():
		push_warning(
			"Mission '%s' has no DeliveryPoint Marker2D path." %
			str(mission.get("id", "unknown"))
		)
		return null

	var marker := get_node_or_null(marker_path) as Marker2D

	if marker == null:
		push_warning(
			"DeliveryPoint Marker2D not found for mission '%s': %s" %
			[str(mission.get("id", "unknown")), str(marker_path)]
		)

	return marker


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
		world_anchors.append(
			_world_position_to_normalized(supply_house.global_position, world_bounds)
		)

		var supply_map_position: Vector2 = setting.get(
			"supply_map_position",
			Vector2(0.28, 0.80)
		)

		map_anchors.append(supply_map_position)

	for mission in level_missions:
		if world_bounds.size.x <= 0.0 or world_bounds.size.y <= 0.0:
			continue

		var destination := _get_delivery_point_marker(mission)

		if destination == null or not destination.is_visible_in_tree():
			continue

		world_anchors.append(
			_world_position_to_normalized(destination.global_position, world_bounds)
		)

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
		mission_hud.set_fuel_percent(
			float(player_boat.get("current_fuel")) /
			maxf(float(player_boat.get("max_fuel")), 1.0) * 100.0
		)

	_update_cargo_display()


const KAREN_RULES := preload("res://scripts/level_rules_popup.gd")
var karen_rules_open := false

func _show_karen_rules() -> void:
	if karen_rules_open:
		return
	karen_rules_open = true
	player_boat.set_physics_process(false)
	player_boat.velocity = Vector2.ZERO
	player_boat.set("current_speed", 0.0)
	var popup := KAREN_RULES.new()
	add_child(popup)
	popup.dismissed.connect(_close_karen_rules)
	popup.show_rules(current_level)

func _close_karen_rules() -> void:
	karen_rules_open = false
	player_boat.set_physics_process(true)

func _configure_karen_features() -> void:
	if not is_instance_valid(river_challenges):
		river_challenges = KAREN_CHALLENGES.instantiate() as Node2D
		river_challenges.name = "RiverChallenges"
		add_child(river_challenges)
	var route: Array[Vector2] = [player_boat.global_position]
	for mission in get_missions_for_level(current_level):
		var target := _get_delivery_point_marker(mission)
		if target != null:
			route.append(target.global_position)
	river_challenges.call("configure", current_level, player_boat, route)
	if not is_instance_valid(coin_field):
		coin_field = KAREN_COINS.instantiate() as Node2D
		coin_field.name = "CoinField"
		add_child(coin_field)
		coin_field.connect("coins_collected", _on_karen_coins_collected)
	coin_field.call("configure", player_boat, route)

func _on_karen_coins_collected(value: int) -> void:
	GameSession.add_coins(value, "Floating coin")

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
		mission_hud.set_level_data(
			current_level,
			str(LEVEL_SETTINGS[current_level]["title"]),
			get_missions_for_level(current_level)
		)

		_update_cargo_display()


# DELIVERY REWARD SYSTEM
func complete_delivery(destination_id: String) -> bool:
	var delivered: bool = mission_hud.complete_delivery(destination_id)

	if not delivered:
		return false

	GameSession.add_coins(100, "Delivery to " + destination_id)
	AudioManager.play_delivery_sfx()
	_update_cargo_display()

	return true


func _on_boat_delivery_point_reached(location_name: String) -> void:
	var active_id: String = mission_hud.get_active_destination_id()

	if active_id.is_empty():
		return

	for mission in get_missions_for_level(current_level):
		if str(mission.get("id", "")) != active_id:
			continue

		var marker := _get_delivery_point_marker(mission)

		if marker == null or not marker.is_visible_in_tree():
			return

		var expected_name := _get_delivery_point_location_name(marker)

		if location_name == expected_name:
			complete_delivery(active_id)

		return


func _get_delivery_point_location_name(point: Marker2D) -> String:
	for property_info in point.get_property_list():
		if property_info.get("name", "") == "location_name":
			var value := str(point.get("location_name")).strip_edges()

			if not value.is_empty():
				return value

	if point.get_parent() != null:
		return str(point.get_parent().name)

	return str(point.name)
	

# LEVEL COMPLETION BONUS
func _on_level_completed(level_number: int) -> void:
	GameSession.add_coins(
		150,
		"Level %d Completion Bonus" % level_number
	)
	AudioManager.play_sfx("rewarded.mp3")


func _on_next_level_requested(level_number: int) -> void:
	if level_number < 1 or level_number > 3:
		return

	current_level = level_number
	GameSession.selected_level = level_number
	_play_level_bgm(current_level)

	_set_active_level(current_level)
	_place_boat_at_supply(current_level)
	_bind_boat_and_hud()
	_configure_karen_features()


func _place_boat_at_supply(level_number: int) -> void:
	var setting: Dictionary = LEVEL_SETTINGS[level_number]

	if not setting.has("supply_path"):
		return

	var supply_path: NodePath = setting["supply_path"]
	var supply_house := get_node_or_null(supply_path) as Node2D

	if supply_house != null:
		var spawn_offset: Vector2 = setting.get("spawn_offset", Vector2(-159.0, 20.0))
		var spawn_position := supply_house.global_position + spawn_offset
		var verify_river_spawn := level_number >= 2 and player_boat.has_method("is_navigable_position")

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
			push_warning("No nearby river tile found beside the Level %d supply house; boat spawn was not moved." % level_number)

		player_boat.rotation = float(setting.get("spawn_rotation", 0.0))
		player_boat.velocity = Vector2.ZERO
		player_boat.set("current_speed", 0.0)


func _play_level_bgm(level_number: int) -> void:
	var music_file: String = str(LEVEL_BGM.get(level_number, "low water.mp3"))
	AudioManager.play_bgm(music_file)


func _set_active_level(level_number: int) -> void:
	var setting: Dictionary = LEVEL_SETTINGS[level_number]

	for map_name in ["LevelOne", "LevelTwo", "LevelThree"]:
		var map_layer := get_node_or_null(map_name) as CanvasItem

		if map_layer != null:
			map_layer.visible = map_name == str(setting["map"])

	for pair in [
		["Plants", str(setting["plants"])],
		["NPCs", str(setting["npcs"])],
		["Buildings", str(setting["buildings"])]
	]:
		var parent := get_node_or_null(str(pair[0]))

		if parent == null:
			continue

		for child in parent.get_children():
			if child is CanvasItem:
				child.visible = child.name == str(pair[1])


func _setup_level_gate_system() -> void:
	# The StaticBody2D nodes are kept only as editor containers for the gate zones.
	# They are disabled as physical colliders so they never damage the boat.
	for gate_path in ["Gate12Marker/Gate12", "Gate23Marker/Gate23"]:
		var gate_body := get_node_or_null(gate_path) as StaticBody2D
		if gate_body != null:
			gate_body.collision_layer = 0
			gate_body.collision_mask = 0

		var gate_shape := get_node_or_null(gate_path + "/CollisionShape2D") as CollisionShape2D
		if gate_shape != null:
			gate_shape.set_deferred("disabled", true)
		else:
			push_warning("Gate zone shape not found: " + gate_path + "/CollisionShape2D")


func is_locked_gate_at(world_position: Vector2) -> bool:
	# Both level boundaries are one-way progression barriers.
	# The boat cannot enter an unfinished next level or return to a previous level.
	if _point_is_inside_gate(
		"Gate12Marker/Gate12/CollisionShape2D",
		world_position
	):
		return true

	if _point_is_inside_gate(
		"Gate23Marker/Gate23/CollisionShape2D",
		world_position
	):
		return true

	return false


func _point_is_inside_gate(shape_path: String, world_position: Vector2) -> bool:
	var gate_shape := get_node_or_null(shape_path) as CollisionShape2D

	if gate_shape == null or gate_shape.shape == null:
		return false

	var rectangle := gate_shape.shape as RectangleShape2D
	if rectangle == null:
		return false

	# Convert the boat's predicted world position into the gate shape's local space.
	var local_position := gate_shape.to_local(world_position)
	var half_size := rectangle.size * 0.5

	return (
		absf(local_position.x) <= half_size.x
		and absf(local_position.y) <= half_size.y
	)


func _create_level_locked_popup() -> void:
	level_locked_dialog = AcceptDialog.new()
	level_locked_dialog.name = "LevelLockedPopup"
	level_locked_dialog.title = "Level Locked"
	level_locked_dialog.dialog_text = "Level Locked! complete the level to proceed"
	add_child(level_locked_dialog)


func show_level_locked_popup() -> void:
	if not is_instance_valid(level_locked_dialog):
		_create_level_locked_popup()

	# Avoid stacking the same popup while the boat remains against the gate.
	if not level_locked_dialog.visible:
		level_locked_dialog.popup_centered(Vector2i(440, 160))


func _apply_camera_limits(layer: TileMapLayer) -> void:
	var camera := player_boat.get_node_or_null("Camera2D") as Camera2D

	if camera == null:
		return

	var bounds := _get_world_bounds(layer)
	# Pan Level 2 slightly along the river so its opening view favors the route ahead.
	camera.offset = Vector2(40.0, 0.0) if current_level == 2 else Vector2.ZERO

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


# --------------------------------------------------
# SPRITE LOADER
# --------------------------------------------------

func _load_ui_texture(file_name: String) -> Texture2D:
	var path: String = ASSET_PATH + file_name

	if not ResourceLoader.exists(path):
		push_warning("Sprite not found: " + path)
		return null

	return load(path) as Texture2D


func _make_icon(file_name: String, icon_size: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = _load_ui_texture(file_name)
	icon.custom_minimum_size = icon_size
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE

	return icon


func _make_texture_button(
	file_name: String,
	button_size: Vector2,
	action: Callable
) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _load_ui_texture(file_name)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.custom_minimum_size = button_size
	button.size = button_size
	button.pressed.connect(action)

	return button


func _make_panel_style(background_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background_color
	style.border_color = Color(0.55, 0.65, 0.75, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)

	return style


# --------------------------------------------------
# WALLET AND SHOP UI
# --------------------------------------------------

func _create_wallet_shop_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "WalletShopCanvas"
	canvas.layer = 10
	add_child(canvas)

	var ui := Control.new()
	ui.name = "WalletShopUI"
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(ui)

	# WALLET PANEL
	var wallet_background := _make_icon(
		"wallet_panel.png",
		Vector2(155, 60)
	)

	wallet_background.anchor_left = 0.5
	wallet_background.anchor_top = 1.0
	wallet_background.anchor_right = 0.5
	wallet_background.anchor_bottom = 1.0
	wallet_background.offset_left = -315.0
	wallet_background.offset_top = -66.0
	wallet_background.offset_right = -160.0
	wallet_background.offset_bottom = -6.0
	ui.add_child(wallet_background)

	# WALLET LABEL
	wallet_label = Label.new()
	wallet_label.text = str(GameSession.coins)
	wallet_label.anchor_left = 0.5
	wallet_label.anchor_top = 1.0
	wallet_label.anchor_right = 0.5
	wallet_label.anchor_bottom = 1.0
	wallet_label.offset_left = -244.0
	wallet_label.offset_top = -41.0
	wallet_label.offset_right = -176.0
	wallet_label.offset_bottom = -19.0
	wallet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wallet_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wallet_label.add_theme_color_override("font_color", Color.WHITE)
	wallet_label.add_theme_font_size_override("font_size", 14)
	wallet_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(wallet_label)

	# SHOP BUTTON
	var shop_button := _make_texture_button(
		"shop_button.png",
		Vector2(100, 43),
		_toggle_shop
	)

	shop_button.anchor_left = 0.5
	shop_button.anchor_top = 1.0
	shop_button.anchor_right = 0.5
	shop_button.anchor_bottom = 1.0
	shop_button.offset_left = -160.0
	shop_button.offset_top = -59.0
	shop_button.offset_right = -60.0
	shop_button.offset_bottom = -16.0
	ui.add_child(shop_button)

	# CARGO DISPLAY
	var cargo_panel := PanelContainer.new()
	cargo_panel.anchor_left = 0.5
	cargo_panel.anchor_top = 1.0
	cargo_panel.anchor_right = 0.5
	cargo_panel.anchor_bottom = 1.0
	cargo_panel.offset_left = -50.0
	cargo_panel.offset_top = -64.0
	cargo_panel.offset_right = 115.0
	cargo_panel.offset_bottom = -9.0
	cargo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cargo_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.10, 0.16, 0.22, 0.95))
	)
	ui.add_child(cargo_panel)

	var cargo_row := HBoxContainer.new()
	cargo_row.add_theme_constant_override("separation", 6)
	cargo_panel.add_child(cargo_row)

	cargo_icon_rect = _make_icon("cargo_box.png", Vector2(45, 45))
	cargo_row.add_child(cargo_icon_rect)

	cargo_label = Label.new()
	cargo_label.text = "CARGO\nSupplies"
	cargo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cargo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cargo_label.add_theme_color_override("font_color", Color.WHITE)
	cargo_label.add_theme_font_size_override("font_size", 11)
	cargo_row.add_child(cargo_label)

	# SHOP WINDOW
	shop_panel = PanelContainer.new()
	shop_panel.name = "ShopPanel"
	shop_panel.anchor_left = 0.5
	shop_panel.anchor_right = 0.5
	shop_panel.offset_left = -215.0
	shop_panel.offset_top = 48.0
	shop_panel.offset_right = 215.0
	shop_panel.offset_bottom = 313.0
	shop_panel.visible = false
	shop_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	shop_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.08, 0.12, 0.19, 0.98))
	)
	ui.add_child(shop_panel)

	var shop_box := VBoxContainer.new()
	shop_box.add_theme_constant_override("separation", 5)
	shop_panel.add_child(shop_box)

	# SHOP TITLE
	var title := Label.new()
	title.text = "RAJANG BOAT SHOP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1.0, 0.83, 0.42))
	title.add_theme_font_size_override("font_size", 18)
	shop_box.add_child(title)

	# BALANCE
	var balance_row := HBoxContainer.new()
	balance_row.alignment = BoxContainer.ALIGNMENT_CENTER
	shop_box.add_child(balance_row)

	var coin_icon := _make_icon("coins.png", Vector2(28, 28))
	balance_row.add_child(coin_icon)

	shop_balance_label = Label.new()
	shop_balance_label.text = "Balance: 0 coins"
	shop_balance_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shop_balance_label.add_theme_color_override("font_color", Color.WHITE)
	shop_balance_label.add_theme_font_size_override("font_size", 13)
	balance_row.add_child(shop_balance_label)

	# SHOP ITEMS
	var items_row := HBoxContainer.new()
	items_row.add_theme_constant_override("separation", 8)
	shop_box.add_child(items_row)

	items_row.add_child(
		_create_shop_item_card(
			"REPAIR KIT",
			"+30 HP\n75 coins",
			"repair_kit.png",
			75,
			_buy_repair
		)
	)

	items_row.add_child(
		_create_shop_item_card(
			"ENGINE",
			"+20% speed\n200 coins",
			"engine_upgrade.png",
			200,
			_buy_engine_upgrade
		)
	)

	items_row.add_child(
		_create_shop_item_card(
			"FUEL CAN",
			"+50 fuel\n50 coins",
			"fuel_can.png",
			50,
			_buy_fuel
		)
	)

	# STATUS MESSAGE
	shop_status_label = Label.new()
	shop_status_label.text = "Choose an upgrade."
	shop_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_status_label.add_theme_color_override("font_color", Color.WHITE)
	shop_status_label.add_theme_font_size_override("font_size", 11)
	shop_box.add_child(shop_status_label)

	# BACK BUTTON
	var back_button := _make_texture_button(
		"back_button.png",
		Vector2(90, 34),
		_close_shop
	)

	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	shop_box.add_child(back_button)


func _create_shop_item_card(
	item_name: String,
	description: String,
	icon_file: String,
	price: int,
	action: Callable
) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(125, 145)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.16, 0.22, 0.30, 1.0))
	)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	card.add_child(box)

	var icon := _make_icon(icon_file, Vector2(54, 54))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)

	var name_label := Label.new()
	name_label.text = item_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_color", Color.WHITE)
	name_label.add_theme_font_size_override("font_size", 11)
	box.add_child(name_label)

	var description_label := Label.new()
	description_label.text = description
	description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.50))
	description_label.add_theme_font_size_override("font_size", 10)
	box.add_child(description_label)

	var buy_button := _make_texture_button(
		"buy_button.png",
		Vector2(82, 30),
		action
	)

	buy_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var can_afford := GameSession.coins >= price
	buy_button.disabled = not can_afford
	buy_button.modulate = Color.WHITE if can_afford else Color(0.48, 0.50, 0.53, 1.0)
	shop_buy_buttons.append({"button": buy_button, "price": price})
	box.add_child(buy_button)

	return card


func _update_wallet_display(new_balance: int) -> void:
	if is_instance_valid(wallet_label):
		wallet_label.text = str(new_balance)

	if is_instance_valid(shop_balance_label):
		shop_balance_label.text = "Balance: %d coins" % new_balance

	for entry in shop_buy_buttons:
		var button: TextureButton = entry["button"]
		var can_afford := new_balance >= int(entry["price"])
		button.disabled = not can_afford
		button.modulate = Color.WHITE if can_afford else Color(0.48, 0.50, 0.53, 1.0)


# SHOP OPEN AND CLOSE SOUND
func _toggle_shop() -> void:
	if is_instance_valid(shop_panel):
		if shop_panel.visible:
			AudioManager.play_sfx("close_shop.mp3")
			shop_panel.hide()
		else:
			AudioManager.play_sfx("open_shop.mp3")
			shop_panel.show()


func _close_shop() -> void:
	if is_instance_valid(shop_panel) and shop_panel.visible:
		AudioManager.play_sfx("close_shop.mp3")
		shop_panel.hide()


func _set_shop_status(message: String, success: bool = true) -> void:
	if not is_instance_valid(shop_status_label):
		return

	shop_status_label.text = message

	if success:
		shop_status_label.add_theme_color_override(
			"font_color",
			Color(0.45, 1.0, 0.55)
		)
	else:
		shop_status_label.add_theme_color_override(
			"font_color",
			Color(1.0, 0.45, 0.40)
		)


# --------------------------------------------------
# SHOP PURCHASES
# --------------------------------------------------

func _buy_repair() -> void:
	if bool(player_boat.get("is_destroyed")):
		_set_shop_status("Boat destroyed! Restart first.", false)
		return

	var current_health: float = float(player_boat.get("current_health"))
	var max_health: float = float(player_boat.get("max_health"))

	if current_health >= max_health:
		_set_shop_status("Boat health is already full.", false)
		return

	if not GameSession.spend_coins(75):
		_set_shop_status("Not enough coins!", false)
		return

	player_boat.call("repair_boat", 30)
	_set_shop_status("Repair successful! +30 HP")
	AudioManager.play_sfx("Purchase_success.mp3")
	print("REPAIR KIT PURCHASED!")


func _buy_engine_upgrade() -> void:
	if engine_upgrade_purchased:
		_set_shop_status("Engine upgrade already purchased!", false)
		return

	if bool(player_boat.get("is_destroyed")):
		_set_shop_status("Boat destroyed! Restart first.", false)
		return

	if not GameSession.spend_coins(200):
		_set_shop_status("Not enough coins!", false)
		return

	var current_speed: float = float(player_boat.get("forward_speed"))
	var upgraded_speed: float = current_speed * 1.2

	player_boat.set("forward_speed", upgraded_speed)
	engine_upgrade_purchased = true

	_set_shop_status("Engine upgraded! +20% speed")
	AudioManager.play_sfx("Purchase_success.mp3")
	print("ENGINE UPGRADE PURCHASED!")
	print("New forward speed: ", upgraded_speed)


func _buy_fuel() -> void:
	if bool(player_boat.get("is_destroyed")):
		_set_shop_status("Boat destroyed! Restart first.", false)
		return

	var current_fuel: float = float(player_boat.get("current_fuel"))
	var max_fuel: float = float(player_boat.get("max_fuel"))

	if current_fuel >= max_fuel:
		_set_shop_status("Fuel tank is already full.", false)
		return

	if not GameSession.spend_coins(50):
		_set_shop_status("Not enough coins!", false)
		return

	var new_fuel: float = minf(current_fuel + 50.0, max_fuel)
	player_boat.set("current_fuel", new_fuel)

	if player_boat.has_signal("fuel_changed"):
		player_boat.emit_signal(
			"fuel_changed",
			(new_fuel / max_fuel) * 100.0
		)

	_set_shop_status("Fuel purchased! +50 fuel")
	AudioManager.play_sfx("Purchase_success.mp3")
	print("FUEL CAN PURCHASED!")
	print("Current fuel: ", new_fuel)


# --------------------------------------------------
# CARGO DISPLAY
# --------------------------------------------------

func _update_cargo_display() -> void:
	if not is_instance_valid(cargo_icon_rect):
		return

	if not is_instance_valid(cargo_label):
		return

	var active_id: String = mission_hud.get_active_destination_id()

	if active_id.is_empty():
		cargo_icon_rect.texture = _load_ui_texture("cargo_box.png")
		cargo_label.text = "CARGO\nCOMPLETED"
		return

	for mission in get_missions_for_level(current_level):
		if str(mission.get("id", "")) != active_id:
			continue

		var package_name: String = str(mission.get("package", "Supplies"))
		
		var icon_file: String = "cargo_box.png"

		match package_name.to_lower():
			"medicine":
				icon_file = "medicine_kit.png"
			"food":
				icon_file = "food_supplies_basket.png"
			"supplies":
				icon_file = "supply_chest.png"

		cargo_icon_rect.texture = _load_ui_texture(icon_file)
		cargo_label.text = "CARGO\n" + package_name.to_upper()
		return
