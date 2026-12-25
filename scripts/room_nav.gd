@tool
extends RefCounted
## Line of sight, pathfinding and open-floor queries for the current room's solid rects.

const HALF := Vector2(640, 460)
const CELL := 20.0
const GROW := 18.0 # keeps paths a body's half-width away from solids

var solids: Array[Rect2] = [] # inner solids plus the outer walls
var grid := AStarGrid2D.new()


func setup(inner: Array[Rect2], outer: Array[Rect2]) -> void:
	solids = inner + outer
	grid.region = Rect2i(0, 0, int(HALF.x * 2.0 / CELL), int(HALF.y * 2.0 / CELL))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = -HALF + Vector2(CELL, CELL) * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region, false) # update() keeps the last room's cells if the size is unchanged
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id := Vector2i(x, y)
			var p := grid.get_point_position(id)
			for r in solids:
				if r.grow(GROW).has_point(p):
					grid.set_point_solid(id)
					break


## Fraction (0..1) of the way from a to b where a solid is first hit; 1.0 if clear.
func hit_t(a: Vector2, b: Vector2, pad := 0.0) -> float:
	var best := 1.0
	var d := b - a
	for r in solids:
		var g := r.grow(pad)
		var t0 := 0.0
		var t1 := best
		var miss := false
		for axis in 2:
			if is_zero_approx(d[axis]):
				miss = miss or a[axis] <= g.position[axis] or a[axis] >= g.end[axis]
				continue
			var near := (g.position[axis] - a[axis]) / d[axis]
			var far := (g.end[axis] - a[axis]) / d[axis]
			t0 = maxf(t0, minf(near, far))
			t1 = minf(t1, maxf(near, far))
		if not miss and t0 < t1:
			best = t0
	return best


func blocked(a: Vector2, b: Vector2, pad := 0.0) -> bool:
	return hit_t(a, b, pad) < 1.0


func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(((pos + HALF) / CELL).floor()).clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)


## Nearest walkable cell: bodies can stand closer to a solid than the grid allows paths.
func open_cell(pos: Vector2) -> Vector2i:
	var c := cell_of(pos)
	if not grid.is_point_solid(c):
		return c
	for ring in range(1, 6):
		var best := Vector2i(-1, -1)
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var n := c + Vector2i(x, y)
				if not grid.is_in_boundsv(n) or grid.is_point_solid(n):
					continue
				if best.x < 0 or grid.get_point_position(n).distance_to(pos) < grid.get_point_position(best).distance_to(pos):
					best = n
		if best.x >= 0:
			return best
	return c


## Unit direction to walk from `from` to reach `to`.
func steer(from: Vector2, to: Vector2, body_half: float) -> Vector2:
	# close in directly even when the target hugs a wall the padded check would touch
	if not blocked(from, to, body_half) or (from.distance_to(to) < 60.0 and not blocked(from, to)):
		return from.direction_to(to)
	var path := grid.get_point_path(open_cell(from), open_cell(to), true)
	if path.is_empty():
		return from.direction_to(to)
	var target := path[0]
	# head for the furthest nearby path point that is in clear view (smooths the grid steps)
	for i in range(1, mini(path.size(), 6)):
		if i > 1 and blocked(from, path[i], body_half):
			break
		target = path[i]
	return from.direction_to(target)


## Random walkable point at least min_dist from `avoid`, kept off the outer walls and
## `spacing` from each of `taken` (bodies spawned on top of each other get shoved into walls).
func random_open(avoid: Vector2, min_dist: float, taken: Array = [], spacing := 64.0) -> Vector2:
	var options: Array[Vector2] = []
	for x in range(2, grid.region.size.x - 2):
		for y in range(2, grid.region.size.y - 2):
			var id := Vector2i(x, y)
			var p := grid.get_point_position(id)
			if not grid.is_point_solid(id) and p.distance_to(avoid) >= min_dist and taken.all(func(t: Vector2) -> bool: return p.distance_to(t) >= spacing):
				options.append(p)
	if options.is_empty() and not taken.is_empty():
		return random_open(avoid, min_dist) # crowded: overlapping beats spawning on the player
	return options.pick_random() if not options.is_empty() else avoid
