extends CanvasLayer

signal dismissed

const RULES := {
	1: ["Avoid rocks."],
	2: ["Avoid rocks.", "Avoid floating wood."],
	3: ["Avoid rocks.", "Avoid floating wood.", "Wind can push your boat. Steer against it."]
}

class HazardIcon extends Control:
	var kind: String = "rock"

	func _draw() -> void:
		var c := size * 0.5
		match kind:
			"rock":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 8), c + Vector2(-9, -4), c + Vector2(-2, -11), c + Vector2(8, -7), c + Vector2(14, 7), c + Vector2(5, 11)]), Color("#555d65"))
				draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -4), c + Vector2(-2, -11), c + Vector2(8, -7), c + Vector2(-1, 1)]), Color("#92999a"))
			"wood":
				draw_line(c + Vector2(-14, 4), c + Vector2(13, -3), Color("#55331e"), 11.0, true)
				draw_line(c + Vector2(-13, 3), c + Vector2(12, -4), Color("#a56b38"), 8.0, true)
				draw_circle(c + Vector2(12, -4), 4.0, Color("#e3b576"))
			"wind":
				for y in [-7, 0, 7]:
					draw_line(c + Vector2(-13, y), c + Vector2(11, y), Color("#287c98"), 2.5, true)
					draw_line(c + Vector2(5, y - 4), c + Vector2(11, y), Color("#287c98"), 2.5, true)

func show_rules(level_number: int) -> void:
	layer = 100
	var shade := ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.07, 0.12, 0.72)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#f1d29b")
	style.border_color = Color("#583720")
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var title := Label.new()
	title.text = "LEVEL %d — RULES" % level_number
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#352116"))
	column.add_child(title)
	var kinds := ["rock", "wood", "wind"]
	var rules: Array = RULES.get(level_number, [])
	for index in range(rules.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		column.add_child(row)
		var icon := HazardIcon.new()
		icon.kind = kinds[index]
		icon.custom_minimum_size = Vector2(32, 28)
		row.add_child(icon)
		var body := Label.new()
		body.text = rules[index]
		body.add_theme_color_override("font_color", Color("#352116"))
		row.add_child(body)
	var button := Button.new()
	button.text = "CLOSE"
	column.add_child(button)
	button.pressed.connect(func(): AudioManager.play_sfx("UI_Button_Click.mp3"))
	button.pressed.connect(_on_start)
	button.grab_focus()

func _on_start() -> void:
	dismissed.emit()
	queue_free()
