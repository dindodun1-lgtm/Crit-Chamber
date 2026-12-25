@tool
extends RefCounted
## The one place act themes live. One run is one act, so each run gets a major theme.
## floor_tiles: floor_N.png picks (repeats = more common). faces: art hung on walls that face
## the floor, base (optional): art on the floor right below it.

const ALL: Array[Dictionary] = [
	{
		"name": "stone",
		"floor_tint": Color(0.72, 1.0, 1.35), # brown art -> cool slate, so warm sprites and walls stand out
		"wall_tint": Color.WHITE,
		"floor_tiles": [1, 2, 3, 4, 5, 6, 7, 8],
		"faces": [{"tex": "wall_banner_blue"}, {"tex": "wall_banner_yellow"}],
	},
	{
		"name": "mossy",
		"floor_tint": Color(0.62, 1.12, 0.72),
		"wall_tint": Color(0.72, 1.0, 0.68),
		"floor_tiles": [1, 1, 1, 2, 3, 4],
		"faces": [{"tex": "wall_goo", "base": "wall_goo_base"}, {"tex": "wall_goo", "base": "wall_goo_base"}, {"tex": "wall_banner_green"}],
	},
	{
		"name": "cracked",
		"floor_tint": Color(1.25, 1.12, 0.95),
		"wall_tint": Color(1.3, 1.15, 0.95),
		"floor_tiles": [2, 3, 4, 5, 6, 7, 8, 8],
		"faces": [{"tex": "wall_hole_1"}, {"tex": "wall_hole_2"}],
	},
	{
		"name": "blood",
		"floor_tint": Color(0.95, 0.52, 0.6),
		"wall_tint": Color(1.05, 0.62, 0.62),
		"floor_tiles": [1, 1, 1, 1, 5, 6, 7],
		"faces": [{"tex": "wall_banner_red"}, {"tex": "wall_fountain_mid_red_anim_f0", "base": "wall_fountain_basin_red_anim_f0"}],
	},
]

static var _last := -1 # survives the scene reload between runs


## A random theme, never the previous run's.
static func next() -> Dictionary:
	var i := randi() % ALL.size()
	if i == _last:
		i = (i + 1 + randi() % (ALL.size() - 1)) % ALL.size()
	_last = i
	return ALL[i]
