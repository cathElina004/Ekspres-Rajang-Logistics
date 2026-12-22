extends Control

@export var large_map: bool = false

# Placeholder coordinates for layout demonstration only. Replace with the
# shared GameWorld route and real longhouse coordinates during integration.
const DESTINATION_POSITIONS: Dictionary = {
	"longhouse_1": Vector2(0.28, 0.72),
	"longhouse_2": Vector2(0.56, 0.46),
	"longhouse_3": Vector2(0.82, 0.22),
}

var boat_position: Vector2 = Vector2(0.12, 0.82)
var active_destination_id: String = "longhouse_1"
var delivered_ids: Array[String] = []


func set_boat_position(normalized_position: Vector2) -> void:
	boat_position = Vector2(clampf(normalized_position.x, 0.0, 1.0), clampf(normalized_position.y, 0.0, 1.0))
	queue_redraw()


func set_mission_markers(active_id: String, completed_ids: Array[String]) -> void:
	active_destination_id = active_id
	delivered_ids = completed_ids.duplicate()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("355332"))
	var normalized_route := PackedVector2Array([
		Vector2(0.03, 0.78), Vector2(0.20, 0.80), Vector2(0.32, 0.61),
		Vector2(0.43, 0.53), Vector2(0.57, 0.46), Vector2(0.69, 0.34),
		Vector2(0.82, 0.22), Vector2(0.97, 0.17),
	])
	var route_points := PackedVector2Array()
	for point in normalized_route:
		route_points.append(Vector2(point.x * size.x, point.y * size.y))
	var bank_width: float = 13.0 if large_map else 8.0
	var water_width: float = 8.0 if large_map else 5.0
	var destination_radius: float = 6.0 if large_map else 3.0
	var inner_marker_radius: float = 4.0 if large_map else 2.0
	draw_polyline(route_points, Color("d9ba76"), bank_width, true)
	draw_polyline(route_points, Color("2588b5"), water_width, true)

	for destination_id in DESTINATION_POSITIONS:
		var marker_position: Vector2 = DESTINATION_POSITIONS[destination_id]
		var marker_color := Color("e0c35b")
		if delivered_ids.has(destination_id):
			marker_color = Color("72d267")
		elif destination_id == active_destination_id:
			marker_color = Color("f05649")
		var point := Vector2(marker_position.x * size.x, marker_position.y * size.y)
		draw_circle(point, destination_radius, Color("1a1422"))
		draw_circle(point, inner_marker_radius, marker_color)

	var boat_point := Vector2(boat_position.x * size.x, boat_position.y * size.y)
	var boat_radius: float = 6.0 if large_map else 4.0
	var boat_inner_radius: float = 4.0 if large_map else 2.5
	draw_circle(boat_point, boat_radius, Color("17243a"))
	draw_circle(boat_point, boat_inner_radius, Color("74dcff"))
