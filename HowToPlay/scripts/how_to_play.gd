
extends Control

# ==========================================
# EKSPRES RAJANG - HOW TO PLAY
# ==========================================

const JOYSTICK_PATH = "res://HowToPlay/assets/joystick.png"
const KEYBOARD_PATH = "res://HowToPlay/assets/keyboard_controls.png"
const LIVES_RESPAWN_PATH = "res://HowToPlay/assets/lives_respawn.png"
const FUEL_SYSTEM_PATH = "res://HowToPlay/assets/fuel_system.png"
const DELIVERY_MINIMAP_PATH = "res://HowToPlay/assets/delivery_minimap.png"
const GAME_OVER_IMAGE_PATH = "res://HowToPlay/assets/game_over_title.png"

const MAIN_MENU_PATH = "res://MainMenu.tscn"


# ==========================================
# PAGE CONTENT
# ==========================================

const PAGE_DATA = [
	{
		"title": "BOAT CONTROLS",
		"description": "Learn how to control your Rajang boat.",
		"points": [
			"Use the virtual joystick to control the boat.",
			"UP Arrow: Move forward.",
			"DOWN Arrow: Move backward.",
			"LEFT and RIGHT Arrows: Turn the boat.",
			"Press U to perform a U-turn."
		]
	},
	{
		"title": "LIVES & RESPAWN",
		"description": "Take care of your boat during the journey.",
		"points": [
			"The boat has 3 lives.",
			"Collisions reduce the boat's health.",
			"When all 3 lives are lost, the boat respawns at the starting point of the current level.",
			"All 3 lives are restored after respawning.",
			"You do not need to restart from Level 1."
		]
	},
	{
		"title": "FUEL SYSTEM",
		"description": "Monitor your fuel while navigating.",
		"points": [
			"Fuel decreases while the boat is moving.",
			"Monitor the green fuel bar at the top of the screen.",
			"Smoke appears when the fuel level is low.",
			"Refuel when necessary using the Refuel button or Fuel Can from the Shop."
		]
	},
	{
		"title": "DELIVERY MISSIONS",
		"description": "Complete your delivery objectives.",
		"points": [
			"Follow the assigned delivery objectives.",
			"Use the minimap to locate the required destinations.",
			"Navigate the boat to the correct delivery locations.",
			"Complete all 3 deliveries to progress to the next level.",
			"Earn 100 coins for each successful delivery."
		]
	},
	{
		"title": "GAME OVER CONDITIONS",
		"description": "Understand when the game can end.",
		"points": [
			"The boat's health reaches zero due to damage.",
			"The boat reaches Critical condition and the 30-second timer expires without repair.",
			"The boat runs out of fuel.",
			"Remember: Losing all 3 lives triggers a respawn, not necessarily a Game Over screen."
		]
	}
]


# ==========================================
# VARIABLES
# ==========================================

var current_page: int = 0

var page_indicator: Label
var page_title_label: Label
var description_label: Label

var points_container: VBoxContainer

var controls_image_container: HBoxContainer
var joystick_image: TextureRect
var keyboard_image: TextureRect

var lives_image_container: CenterContainer
var lives_respawn_image: TextureRect

var fuel_image_container: CenterContainer
var fuel_system_image: TextureRect

var delivery_row: HBoxContainer
var delivery_points_container: VBoxContainer
var delivery_minimap_container: CenterContainer
var delivery_minimap_image: TextureRect

var game_over_row: HBoxContainer
var game_over_points_container: VBoxContainer
var game_over_image_container: CenterContainer
var game_over_image: TextureRect

var previous_button: Button
var next_button: Button


# ==========================================
# READY
# ==========================================

func _ready() -> void:
	_build_interface()
	_show_page(0)


# ==========================================
# BUILD INTERFACE
# ==========================================

func _build_interface() -> void:

	# Background
	var background = ColorRect.new()
	background.color = Color("#142638")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	# Main layout
	var main = VBoxContainer.new()
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.add_theme_constant_override("separation", 3)
	main.add_theme_constant_override("margin_left", 18)
	main.add_theme_constant_override("margin_right", 18)
	main.add_theme_constant_override("margin_top", 8)
	main.add_theme_constant_override("margin_bottom", 8)
	add_child(main)


	# ======================================
	# HEADER
	# ======================================

	var header_row = HBoxContainer.new()
	header_row.custom_minimum_size = Vector2(0, 32)
	main.add_child(header_row)

	var left_space = Control.new()
	left_space.custom_minimum_size = Vector2(75, 0)
	header_row.add_child(left_space)

	var header = Label.new()
	header.text = "HOW TO PLAY"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_font_size_override("font_size", 26)
	header.add_theme_color_override("font_color", Color("#F5D477"))
	header_row.add_child(header)

	page_indicator = Label.new()
	page_indicator.custom_minimum_size = Vector2(75, 0)
	page_indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page_indicator.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page_indicator.add_theme_font_size_override("font_size", 12)
	page_indicator.add_theme_color_override("font_color", Color.WHITE)
	header_row.add_child(page_indicator)


	# ======================================
	# CONTENT PANEL
	# ======================================

	var panel = PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(panel)

	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("#203B50")
	panel_style.border_color = Color("#D9B96B")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 8
	panel_style.content_margin_right = 8
	panel_style.content_margin_top = 5
	panel_style.content_margin_bottom = 5

	panel.add_theme_stylebox_override("panel", panel_style)

	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	panel.add_child(content)


	# Page title
	page_title_label = Label.new()
	page_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_title_label.add_theme_font_size_override("font_size", 20)
	page_title_label.add_theme_color_override("font_color", Color("#F5D477"))
	content.add_child(page_title_label)

	# Description
	description_label = Label.new()
	description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description_label.add_theme_font_size_override("font_size", 13)
	description_label.add_theme_color_override("font_color", Color.WHITE)
	content.add_child(description_label)


	# ======================================
	# PAGE 1 - JOYSTICK AND KEYBOARD
	# ======================================

	controls_image_container = HBoxContainer.new()
	controls_image_container.custom_minimum_size = Vector2(0, 85)
	controls_image_container.alignment = BoxContainer.ALIGNMENT_CENTER
	controls_image_container.add_theme_constant_override("separation", 8)
	content.add_child(controls_image_container)

	# Joystick
	var joystick_container = CenterContainer.new()
	joystick_container.custom_minimum_size = Vector2(130, 85)
	controls_image_container.add_child(joystick_container)

	joystick_image = TextureRect.new()
	joystick_image.texture = _load_image(JOYSTICK_PATH)
	joystick_image.custom_minimum_size = Vector2(100, 80)
	joystick_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	joystick_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	joystick_container.add_child(joystick_image)

	# Keyboard
	var keyboard_container = CenterContainer.new()
	keyboard_container.custom_minimum_size = Vector2(130, 85)
	controls_image_container.add_child(keyboard_container)

	keyboard_image = TextureRect.new()
	keyboard_image.texture = _load_image(KEYBOARD_PATH)
	keyboard_image.custom_minimum_size = Vector2(120, 80)
	keyboard_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	keyboard_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	keyboard_container.add_child(keyboard_image)


	# ======================================
	# PAGE 2 - LIVES AND RESPAWN
	# ======================================

	lives_image_container = CenterContainer.new()
	lives_image_container.custom_minimum_size = Vector2(0, 65)
	content.add_child(lives_image_container)

	lives_respawn_image = TextureRect.new()
	lives_respawn_image.texture = _load_image(LIVES_RESPAWN_PATH)
	lives_respawn_image.custom_minimum_size = Vector2(210, 65)
	lives_respawn_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lives_respawn_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lives_image_container.add_child(lives_respawn_image)


	# ======================================
	# PAGE 3 - FUEL SYSTEM
	# ======================================

	fuel_image_container = CenterContainer.new()
	fuel_image_container.custom_minimum_size = Vector2(0, 65)
	content.add_child(fuel_image_container)

	fuel_system_image = TextureRect.new()
	fuel_system_image.texture = _load_image(FUEL_SYSTEM_PATH)
	fuel_system_image.custom_minimum_size = Vector2(260, 65)
	fuel_system_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fuel_system_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fuel_image_container.add_child(fuel_system_image)


	# ======================================
	# GENERAL INSTRUCTION POINTS
	# ======================================

	points_container = VBoxContainer.new()
	points_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	points_container.add_theme_constant_override("separation", 3)
	content.add_child(points_container)


	# ======================================
	# PAGE 4 - DELIVERY MISSIONS
	# ======================================

	delivery_row = HBoxContainer.new()
	delivery_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	delivery_row.add_theme_constant_override("separation", 4)
	content.add_child(delivery_row)

	# Delivery instructions - left
	delivery_points_container = VBoxContainer.new()
	delivery_points_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	delivery_points_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	delivery_points_container.add_theme_constant_override("separation", 5)
	delivery_row.add_child(delivery_points_container)

	# Minimap - right
	delivery_minimap_container = CenterContainer.new()
	delivery_minimap_container.custom_minimum_size = Vector2(175, 165)
	delivery_minimap_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	delivery_row.add_child(delivery_minimap_container)

	delivery_minimap_image = TextureRect.new()
	delivery_minimap_image.texture = _load_image(DELIVERY_MINIMAP_PATH)
	delivery_minimap_image.custom_minimum_size = Vector2(165, 165)
	delivery_minimap_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	delivery_minimap_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	delivery_minimap_container.add_child(delivery_minimap_image)

	var minimap_right_spacer = Control.new()
	minimap_right_spacer.custom_minimum_size = Vector2(12, 0)
	delivery_row.add_child(minimap_right_spacer)


	# ======================================
	# PAGE 5 - GAME OVER CONDITIONS
	# ======================================

	game_over_row = HBoxContainer.new()
	game_over_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game_over_row.add_theme_constant_override("separation", 4)
	content.add_child(game_over_row)

	# Game Over instructions - left
	game_over_points_container = VBoxContainer.new()
	game_over_points_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_over_points_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	game_over_points_container.add_theme_constant_override("separation", 5)
	game_over_row.add_child(game_over_points_container)

	# Game Over image - right
	game_over_image_container = CenterContainer.new()
	game_over_image_container.custom_minimum_size = Vector2(235, 120)
	game_over_image_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	game_over_row.add_child(game_over_image_container)

	game_over_image = TextureRect.new()
	game_over_image.texture = _load_image(GAME_OVER_IMAGE_PATH)
	game_over_image.custom_minimum_size = Vector2(225, 110)
	game_over_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	game_over_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	game_over_image_container.add_child(game_over_image)


	# ======================================
	# NAVIGATION BUTTONS
	# ======================================

	var navigation = HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("separation", 12)
	main.add_child(navigation)

	previous_button = Button.new()
	previous_button.text = "PREVIOUS"
	previous_button.pressed.connect(_previous_page)
	navigation.add_child(previous_button)

	next_button = Button.new()
	next_button.text = "NEXT"
	next_button.pressed.connect(_next_page)
	navigation.add_child(next_button)

	# Back to menu
	var back_button = Button.new()
	back_button.text = "BACK TO MENU"
	back_button.pressed.connect(_back_to_menu)
	main.add_child(back_button)


# ==========================================
# LOAD IMAGE
# ==========================================

func _load_image(image_path: String) -> Texture2D:

	if ResourceLoader.exists(image_path):
		return load(image_path) as Texture2D

	push_warning("Image not found: " + image_path)
	return null


# ==========================================
# CREATE INSTRUCTION LABEL
# ==========================================

func _create_instruction_label(point: String) -> Label:

	var label = Label.new()
	label.text = "• " + point
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_font_size_override("font_size", 12)

	return label


# ==========================================
# SHOW PAGE
# ==========================================

func _show_page(page_index: int) -> void:

	current_page = clampi(page_index, 0, PAGE_DATA.size() - 1)

	var page = PAGE_DATA[current_page]

	page_title_label.text = page["title"]
	description_label.text = page["description"]

	page_indicator.text = "PAGE %d / %d" % [
		current_page + 1,
		PAGE_DATA.size()
	]

	# Show the relevant image or layout
	controls_image_container.visible = current_page == 0
	lives_image_container.visible = current_page == 1
	fuel_image_container.visible = current_page == 2

	points_container.visible = current_page < 3
	delivery_row.visible = current_page == 3
	game_over_row.visible = current_page == 4

	# Clear general instructions
	for child in points_container.get_children():
		child.queue_free()

	# Clear delivery instructions
	for child in delivery_points_container.get_children():
		child.queue_free()

	# Clear Game Over instructions
	for child in game_over_points_container.get_children():
		child.queue_free()

	# Populate instructions for the active page
	if current_page == 3:

		for point in page["points"]:
			delivery_points_container.add_child(
				_create_instruction_label(point)
			)

	elif current_page == 4:

		for point in page["points"]:
			game_over_points_container.add_child(
				_create_instruction_label(point)
			)

	else:

		for point in page["points"]:
			points_container.add_child(
				_create_instruction_label(point)
			)

	# Previous button
	previous_button.disabled = current_page == 0

	# Next / Finish button
	if current_page == PAGE_DATA.size() - 1:
		next_button.text = "FINISH"
	else:
		next_button.text = "NEXT"


# ==========================================
# NEXT PAGE
# ==========================================

func _next_page() -> void:

	if current_page < PAGE_DATA.size() - 1:
		_show_page(current_page + 1)
	else:
		_back_to_menu()


# ==========================================
# PREVIOUS PAGE
# ==========================================

func _previous_page() -> void:

	if current_page > 0:
		_show_page(current_page - 1)


# ==========================================
# BACK TO MAIN MENU
# ==========================================

func _back_to_menu() -> void:

	if ResourceLoader.exists(MAIN_MENU_PATH):
		get_tree().change_scene_to_file(MAIN_MENU_PATH)
	else:
		push_warning("Main Menu scene not found: " + MAIN_MENU_PATH)
