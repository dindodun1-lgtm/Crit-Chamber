extends RefCounted
## One act: an Array of columns, each an Array of {"type", "next"} (indices in the next column).

enum Type { FIGHT, SHOP, EVENT, REST, BOSS }

const NAMES := ["Fight", "Shop", "Event", "Rest", "Boss"]
const COLUMNS := 7


static func generate() -> Array:
	var map: Array = []
	for c in COLUMNS:
		var count := 1 if c >= COLUMNS - 2 else randi_range(2, 3)
		var col: Array = []
		for i in count:
			var type := Type.FIGHT
			if c == COLUMNS - 1:
				type = Type.BOSS
			elif c == COLUMNS - 2:
				type = Type.REST
			elif c > 0:
				type = [Type.FIGHT, Type.FIGHT, Type.FIGHT, Type.FIGHT, Type.SHOP, Type.EVENT, Type.EVENT, Type.REST].pick_random()
				if type == Type.REST and c == COLUMNS - 3: # column 6 is already Rest
					type = Type.FIGHT
			col.append({"type": type, "next": []})
		map.append(col)
	_ensure_shop(map)
	for c in COLUMNS - 1:
		_link(map[c], map[c + 1].size())
	return map


static func _ensure_shop(map: Array) -> void:
	for c in range(1, COLUMNS - 2):
		for n: Dictionary in map[c]:
			if n.type == Type.SHOP:
				return
	map[randi_range(1, COLUMNS - 3)].pick_random().type = Type.SHOP


## Staircase walk over both columns: links never cross and every node gets a way in and out.
static func _link(from: Array, to_count: int) -> void:
	var i := 0
	var j := 0
	from[0].next.append(0)
	while i < from.size() - 1 or j < to_count - 1:
		var step := randi_range(0, 2) # 0: advance i, 1: advance j, 2: both
		if i == from.size() - 1:
			step = 1
		elif j == to_count - 1:
			step = 0
		if step != 1:
			i += 1
		if step != 0:
			j += 1
		from[i].next.append(j)
