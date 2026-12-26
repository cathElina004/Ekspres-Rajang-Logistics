extends Control

@export var large_map: bool = false

var destination_positions: Dictionary = {
	"longhouse_1": Vector2(0.57, 0.72),
	"longhouse_2": Vector2(0.68, 0.49),
	"longhouse_3": Vector2(0.89, 0.34),
}
const DESTINATION_IDS: Array[String] = ["longhouse_1", "longhouse_2", "longhouse_3"]
var default_route_points: PackedVector2Array = PackedVector2Array([
	Vector2(0.00, 0.82), Vector2(0.17, 0.82), Vector2(0.25, 0.81),
	Vector2(0.29, 0.77), Vector2(0.29, 0.69), Vector2(0.36, 0.68),
	Vector2(0.42, 0.70), Vector2(0.48, 0.74), Vector2(0.53, 0.78),
	Vector2(0.56, 0.75), Vector2(0.57, 0.72), Vector2(0.59, 0.64),
	Vector2(0.62, 0.57), Vector2(0.65, 0.52), Vector2(0.68, 0.49),
	Vector2(0.74, 0.50), Vector2(0.79, 0.52), Vector2(0.83, 0.49),
	Vector2(0.84, 0.43), Vector2(0.86, 0.38), Vector2(0.89, 0.34),
	Vector2(0.96, 0.35), Vector2(1.00, 0.38),
])

var boat_position: Vector2 = Vector2(0.12, 0.82)
var supply_position: Vector2 = Vector2(0.28, 0.80)
var active_destination_id: String = "longhouse_1"
var delivered_ids: Array[String] = []
var world_anchor_positions := PackedVector2Array()
var map_anchor_positions := PackedVector2Array()
var route_points_normalized: PackedVector2Array = default_route_points.duplicate()


func set_world_map(_layer: TileMapLayer) -> void:
	# The route is a clean schematic. Do not copy the world's tile texture here.
	queue_redraw()


func set_boat_position(normalized_position: Vector2) -> void:
	boat_position = world_position_to_route(normalized_position)
	queue_redraw()


func set_world_anchors(world_positions: PackedVector2Array, map_positions: PackedVector2Array) -> void:
	if world_positions.size() < 2 or world_positions.size() != map_positions.size():
		return
	world_anchor_positions = world_positions.duplicate()
	map_anchor_positions = map_positions.duplicate()
	supply_position = map_positions[0]
	queue_redraw()


func world_position_to_route(normalized_position: Vector2) -> Vector2:
	var world_position := Vector2(clampf(normalized_position.x, 0.0, 1.0), clampf(normalized_position.y, 0.0, 1.0))
	if world_anchor_positions.size() >= 2 and world_anchor_positions.size() == map_anchor_positions.size():
		var closest_map_position := map_anchor_positions[0]
		var closest_distance := INF
		for index in range(world_anchor_positions.size() - 1):
			var world_start: Vector2 = world_anchor_positions[index]
			var world_end: Vector2 = world_anchor_positions[index + 1]
			var world_segment := world_end - world_start
			var segment_length_squared := world_segment.length_squared()
			if segment_length_squared <= 0.000001:
				continue
			var weight := clampf((world_position - world_start).dot(world_segment) / segment_length_squared, 0.0, 1.0)
			var nearest_world_point := world_start + world_segment * weight
			var distance := world_position.distance_squared_to(nearest_world_point)
			if distance < closest_distance:
				closest_distance = distance
				closest_map_position = map_anchor_positions[index].lerp(map_anchor_positions[index + 1], weight)
		return closest_map_position
	return _project_onto_route(world_position)


func set_mission_markers(active_id: String, completed_ids: Array[String]) -> void:
	active_destination_id = active_id
	delivered_ids = completed_ids.duplicate()
	queue_redraw()


func set_destination_positions(positions: Dictionary) -> void:
	if positions.is_empty():
		return
	destination_positions = positions.duplicate(true)
	queue_redraw()


func set_route_points(points: PackedVector2Array) -> void:
	if points.size() >= 2:
		route_points_normalized = points.duplicate()
	else:
		route_points_normalized = default_route_points.duplicate()
	queue_redraw()


func _draw() -> void:
	var map_rect := Rect2(Vector2.ZERO, size)
	draw_rect(map_rect, Color("355332"))

	# Stretch the hand-drawn route to the inner edges of the panel. The full TileMap
	# texture is omitted so unrelated tiles cannot peek out below the route.
	var route_points := PackedVector2Array()
	for point in route_points_normalized:
		route_points.append(_map_point(point, map_rect))
	route_points = _smooth_route(route_points)
	var bank_width: float = 15.0 if large_map else 12.0
	var water_width: float = 9.0 if large_map else 7.0
	draw_polyline(route_points, Color("d9ba76"), bank_width, true)
	draw_polyline(route_points, Color("36b8d5"), water_width, true)

	var destination_radius: float = 9.0 if large_map else 6.0

	var destination_number: int = 1
	for destination_id in destination_positions:
		var marker_position: Vector2 = destination_positions[destination_id]
		var marker_color := Color("e0c35b")
		if delivered_ids.has(destination_id):
			marker_color = Color("72d267")
		elif destination_id == active_destination_id:
			marker_color = Color("f05649")
		var marker_point := _map_point(marker_position, map_rect)
		draw_circle(marker_point, destination_radius, Color("1a1422"))
		draw_circle(marker_point, destination_radius - 1.5, marker_color)
		var marker_text := str(destination_number)
		if large_map:
			marker_text = "Longhouse " + marker_text
		var text_size: int = 11 if large_map else 8
		var text_width: float = 75.0 if large_map else 10.0
		var text_offset := Vector2(11.0, 4.0) if large_map else Vector2(-5.0, 3.0)
		var text_color := Color("fff0cf") if large_map else Color("1a1422")
		draw_string(ThemeDB.fallback_font, marker_point + text_offset, marker_text, HORIZONTAL_ALIGNMENT_LEFT, text_width, text_size, text_color)
		destination_number += 1

	var supply_point := _map_point(supply_position, map_rect)
	var supply_radius: float = 5.0 if large_map else 3.5
	draw_rect(Rect2(supply_point - Vector2(supply_radius, supply_radius), Vector2.ONE * supply_radius * 2.0), Color("1a1422"))
	draw_rect(Rect2(supply_point - Vector2(supply_radius - 1.5, supply_radius - 1.5), Vector2.ONE * (supply_radius - 1.5) * 2.0), Color("f2c85b"))
	if large_map:
		draw_string(ThemeDB.fallback_font, supply_point + Vector2(8.0, 4.0), "SUPPLY", HORIZONTAL_ALIGNMENT_LEFT, 55.0, 11, Color("fff0cf"))

	var boat_point := _map_point(boat_position, map_rect)
	var boat_radius: float = 6.0 if large_map else 4.0
	var boat_inner_radius: float = 4.0 if large_map else 2.5
	draw_circle(boat_point, boat_radius, Color("17243a"))
	draw_circle(boat_point, boat_inner_radius, Color("74dcff"))
	if large_map:
		draw_string(ThemeDB.fallback_font, boat_point + Vector2(9.0, 4.0), "Boat", HORIZONTAL_ALIGNMENT_LEFT, 40.0, 11, Color("74dcff"))


func _map_point(normalized_point: Vector2, map_rect: Rect2) -> Vector2:
	# Fit each level's hand-drawn river bounds to the panel, leaving space for banks.
	var minimum := route_points_normalized[0]
	var maximum := route_points_normalized[0]
	for route_point in route_points_normalized:
		minimum.x = minf(minimum.x, route_point.x)
		minimum.y = minf(minimum.y, route_point.y)
		maximum.x = maxf(maximum.x, route_point.x)
		maximum.y = maxf(maximum.y, route_point.y)
	var x_span := maxf(maximum.x - minimum.x, 0.001)
	var y_span := maxf(maximum.y - minimum.y, 0.001)
	var x := 0.04 + ((normalized_point.x - minimum.x) / x_span) * 0.92
	var y := 0.06 + ((normalized_point.y - minimum.y) / y_span) * 0.88
	return map_rect.position + Vector2(x * map_rect.size.x, y * map_rect.size.y)


func _project_onto_route(point: Vector2) -> Vector2:
	if route_points_normalized.size() < 2:
		return point
	var closest := route_points_normalized[0]
	var closest_distance := point.distance_squared_to(closest)
	for index in range(route_points_normalized.size() - 1):
		var start: Vector2 = route_points_normalized[index]
		var finish: Vector2 = route_points_normalized[index + 1]
		var segment := finish - start
		var segment_length_squared := segment.length_squared()
		if segment_length_squared <= 0.000001:
			continue
		var weight := clampf((point - start).dot(segment) / segment_length_squared, 0.0, 1.0)
		var candidate := start + segment * weight
		var distance := point.distance_squared_to(candidate)
		if distance < closest_distance:
			closest = candidate
			closest_distance = distance
	return closest


func _smooth_route(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var smoothed := PackedVector2Array()
	for index in range(points.size() - 1):
		var p0: Vector2 = points[maxi(index - 1, 0)]
		var p1: Vector2 = points[index]
		var p2: Vector2 = points[index + 1]
		var p3: Vector2 = points[mini(index + 2, points.size() - 1)]
		for step in range(6):
			var t := float(step) / 6.0
			var t2 := t * t
			var t3 := t2 * t
			var point := 0.5 * (
				2.0 * p1
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			smoothed.append(point)
	smoothed.append(points[points.size() - 1])
	return smoothed
