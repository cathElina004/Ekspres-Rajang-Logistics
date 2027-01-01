
extends Control


var how_to_play_button: Button


func _ready() -> void:
	# Play Main Menu Background Music
	AudioManager.play_bgm("Main_Menu.mp3")

	# Add Sound Settings
	add_sound_settings()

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

	GameSession.selected_level = 1
	get_tree().change_scene_to_file("res://LevelSelectScreen.tscn")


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

# ==========================================
# SOUND SETTINGS
# ==========================================

func add_sound_settings() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var open_button := Button.new()
	open_button.text = "⚙"
	open_button.add_theme_font_size_override("font_size", 32)
	open_button.position = Vector2(576, 12)
	open_button.size = Vector2(52, 52)
	open_button.flat = true
	open_button.focus_mode = Control.FOCUS_NONE
	layer.add_child(open_button)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.2, 0.28, 0.97)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(20)

	var big_text := Theme.new()
	big_text.default_font_size = 22

	var panel := PanelContainer.new()
	panel.position = Vector2(120, 24)
	panel.custom_minimum_size = Vector2(400, 310)
	panel.theme = big_text
	panel.add_theme_stylebox_override("panel", style)
	panel.hide()
	layer.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = "Sound Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	for bus_name in ["Music", "SFX"]:
		var label := Label.new()
		label.text = bus_name + " Volume"
		box.add_child(label)

		var bus := AudioServer.get_bus_index(bus_name)
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(0, 28)
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = db_to_linear(AudioServer.get_bus_volume_db(bus))
		slider.value_changed.connect(
			func(v): AudioServer.set_bus_volume_db(bus, linear_to_db(v))
		)
		box.add_child(slider)

	var mute := CheckButton.new()
	mute.text = "Mute"
	mute.button_pressed = AudioServer.is_bus_mute(0)
	mute.toggled.connect(func(on): AudioServer.set_bus_mute(0, on))
	box.add_child(mute)

	var back := Button.new()
	back.text = "Back"
	box.add_child(back)

	open_button.pressed.connect(panel.show)
	back.pressed.connect(panel.hide)

	open_button.pressed.connect(
		func(): AudioManager.play_sfx("UI_Button_Click.mp3")
	)
	back.pressed.connect(
		func(): AudioManager.play_sfx("UI_Button_Click.mp3")
	)

	open_button.pivot_offset = Vector2(26, 26)

	var glow := func():
		open_button.modulate = Color(1.6, 1.5, 0.8)
		open_button.scale = Vector2(1.2, 1.2)

	var normal := func():
		open_button.modulate = Color.WHITE
		open_button.scale = Vector2.ONE

	open_button.mouse_entered.connect(glow)
	open_button.mouse_exited.connect(normal)
	open_button.button_down.connect(glow)
	open_button.button_up.connect(normal)
