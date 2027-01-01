
extends Control


var how_to_play_button: Button


func _ready() -> void:
	# Play Main Menu Background Music
	AudioManager.play_bgm("Main_Menu.mp3")

	# Hide Story elements
	for node_name in ["StoryButton", "StoryDimmer", "StoryPanel"]:
		var node = get_node_or_null(node_name)
		if node:
			node.hide()

	# Create How To Play Button
	_create_how_to_play_button()


# ==========================================
# START GAME BUTTON
# ==========================================

func _on_start_game_pressed() -> void:
	AudioManager.play_sfx("UI_Button_Click.mp3")

	# Stop Main Menu music before entering the game
	AudioManager.stop_bgm()

	get_tree().change_scene_to_file("res://GameWorld.tscn")


# ==========================================
# HOW TO PLAY BUTTON
# ==========================================

func _create_how_to_play_button() -> void:

	how_to_play_button = Button.new()
	how_to_play_button.name = "HowToPlayButton"
	how_to_play_button.text = "HOW TO PLAY"

	# Find the existing START GAME button
	var start_button = _find_start_button(self)

	if start_button:

		# Copy the same theme
		how_to_play_button.theme = start_button.theme

		# Copy font
		var button_font = start_button.get_theme_font("font")
		if button_font:
			how_to_play_button.add_theme_font_override(
				"font", button_font
			)

		# Copy font size
		var button_font_size = start_button.get_theme_font_size("font_size")
		how_to_play_button.add_theme_font_size_override(
			"font_size", button_font_size
		)

		# Copy button styles
		for style_name in [
			"normal",
			"hover",
			"pressed",
			"disabled",
			"focus"
		]:
			var style = start_button.get_theme_stylebox(style_name)

			if style:
				how_to_play_button.add_theme_stylebox_override(
					style_name, style.duplicate()
				)

		# Copy font colours
		for color_name in [
			"font_color",
			"font_hover_color",
			"font_pressed_color",
			"font_disabled_color"
		]:
			var font_color = start_button.get_theme_color(color_name)

			how_to_play_button.add_theme_color_override(
				color_name, font_color
			)

	# ======================================
	# BUTTON POSITION AND SIZE
	# ======================================

	how_to_play_button.anchor_left = 0.5
	how_to_play_button.anchor_right = 0.5
	how_to_play_button.anchor_top = 0.5
	how_to_play_button.anchor_bottom = 0.5

	# Same width and height as START GAME
	how_to_play_button.offset_left = -105
	how_to_play_button.offset_right = 105

	# Move down to create a clear gap
	how_to_play_button.offset_top = 85
	how_to_play_button.offset_bottom = 125

	how_to_play_button.custom_minimum_size = Vector2(210, 40)

	# Connect button signal
	how_to_play_button.pressed.connect(
		_on_how_to_play_pressed
	)

	add_child(how_to_play_button)


# ==========================================
# FIND START GAME BUTTON
# ==========================================

func _find_start_button(node: Node) -> Button:

	for child in node.get_children():

		if child is Button:
			if child.text.strip_edges().to_upper() == "START GAME":
				return child

		var result = _find_start_button(child)

		if result:
			return result

	return null


# ==========================================
# HOW TO PLAY BUTTON PRESSED
# ==========================================

func _on_how_to_play_pressed() -> void:

	AudioManager.play_sfx("UI_Button_Click.mp3")
	AudioManager.stop_bgm()

	get_tree().change_scene_to_file(
		"res://HowToPlay/scenes/HowToPlay.tscn"
	)


# ==========================================
# STORY BUTTON HANDLERS
# ==========================================

func _on_story_pressed() -> void:
	pass


func _on_story_back_pressed() -> void:
	pass
