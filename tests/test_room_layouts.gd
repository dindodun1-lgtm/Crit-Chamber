@tool
extends McpTestSuite

const LAYOUTS := preload("res://scripts/room_layouts.gd")
const SETS := preload("res://scripts/room_sets.gd")
const NAV := preload("res://scripts/room_nav.gd")


func suite_name() -> String:
	return "room_layouts"


func _nav(layout: Dictionary) -> RefCounted:
	var inner: Array[Rect2] = []
	for s: Dictionary in layout.solids:
		inner.append(s.rect)
	var outer: Array[Rect2] = [Rect2(-680, -500, 1360, 40), Rect2(-680, 460, 1360, 40), Rect2(-680, -460, 40, 920), Rect2(640, -460, 40, 920)]
	var nav := NAV.new()
	nav.setup(inner, outer)
	return nav


func test_all_open_floor_reachable_from_spawn() -> void:
	for layout: Dictionary in LAYOUTS.all() + SETS.all():
		var nav := _nav(layout)
		var start: Vector2i = nav.cell_of(layout.spawn)
		assert_false(nav.grid.is_point_solid(start), layout.name + ": spawn is inside a solid")
		var seen := {start: true}
		var queue: Array[Vector2i] = [start]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := c + d
				if nav.grid.is_in_boundsv(n) and not nav.grid.is_point_solid(n) and not seen.has(n):
					seen[n] = true
					queue.append(n)
		var open := 0
		for x in nav.grid.region.size.x:
			for y in nav.grid.region.size.y:
				if not nav.grid.is_point_solid(Vector2i(x, y)):
					open += 1
		assert_eq(seen.size(), open, layout.name + ": some floor is cut off")


func test_grid_forgets_the_previous_room() -> void:
	var reused := NAV.new()
	for layout: Dictionary in LAYOUTS.all():
		var fresh := _nav(layout)
		var inner: Array[Rect2] = []
		for s: Dictionary in layout.solids:
			inner.append(s.rect)
		reused.setup(inner, [])
		var extra := 0
		for x in fresh.grid.region.size.x:
			for y in fresh.grid.region.size.y:
				if reused.grid.is_point_solid(Vector2i(x, y)) and not fresh.grid.is_point_solid(Vector2i(x, y)):
					extra += 1
		assert_eq(extra, 0, layout.name + ": cells left over from an earlier room")


func test_no_narrow_gaps() -> void:
	var half: Vector2 = LAYOUTS.HALF
	for layout: Dictionary in LAYOUTS.all():
		var rects: Array[Rect2] = []
		for s: Dictionary in layout.solids:
			rects.append(s.rect)
		for i in rects.size():
			var a := rects[i]
			var strips: Array[Rect2] = [
				Rect2(-half.x, a.position.y, a.position.x + half.x, a.size.y),
				Rect2(a.end.x, a.position.y, half.x - a.end.x, a.size.y),
				Rect2(a.position.x, -half.y, a.size.x, a.position.y + half.y),
				Rect2(a.position.x, a.end.y, a.size.x, half.y - a.end.y),
			]
			for k in 4:
				var gap: float = strips[k].size.x if k < 2 else strips[k].size.y
				# a narrow strip is fine when another solid fills it (stacked crates)
				var filled := rects.any(func(r: Rect2) -> bool: return r.encloses(strips[k]))
				assert_true(gap == 0.0 or gap >= 96.0 or filled, "%s: %s is %d from the outer wall" % [layout.name, a, gap])
			for j in range(i + 1, rects.size()):
				var b := rects[j]
				var dx := maxf(maxf(b.position.x - a.end.x, a.position.x - b.end.x), 0.0)
				var dy := maxf(maxf(b.position.y - a.end.y, a.position.y - b.end.y), 0.0)
				var g := maxf(dx, dy)
				assert_true(g == 0.0 or g >= 96.0, "%s: %s and %s are %d apart" % [layout.name, a, b, g])


func test_solids_block_sight_and_paths_go_round() -> void:
	var nav := _nav(LAYOUTS.all()[4]) # Great block
	var a := Vector2(-400, 0)
	var b := Vector2(400, 0)
	assert_true(nav.blocked(a, b), "block should stop a shot")
	assert_false(nav.blocked(Vector2(-400, -300), Vector2(400, -300)), "clear lane")
	# walk a chaser with the real steering until it arrives
	var pos := a
	for i in 600:
		pos += nav.steer(pos, b, 14.0) * 1.5
		assert_false(Rect2(-160, -110, 320, 220).grow(13.0).has_point(pos), "walked into the block at %s" % pos)
		if pos.distance_to(b) < 20.0:
			break
	assert_true(pos.distance_to(b) < 20.0, "never arrived")


func test_stations_can_be_reached() -> void:
	for layout: Dictionary in SETS.all():
		var nav := _nav(layout)
		var best := INF
		for x in nav.grid.region.size.x:
			for y in nav.grid.region.size.y:
				var id := Vector2i(x, y)
				if not nav.grid.is_point_solid(id):
					best = minf(best, nav.grid.get_point_position(id).distance_to(layout.station.pos))
		assert_true(best < 70.0, "%s: closest open floor is %d from the station" % [layout.name, best])
		assert_true(layout.spawn.distance_to(layout.station.pos) > 85.0, layout.name + ": prompt shows at spawn")
