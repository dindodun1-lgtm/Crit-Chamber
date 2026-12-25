class_name Sprites
extends RefCounted

const DIR := "res://assets/0x72_DungeonTilesetII_v1.7/frames/"
const SCALE := 3.0


## Animated 3x sprite from "<prefix>_idle_anim_fN" / "<prefix>_run_anim_fN".
## Single-anim characters (necromancer) use "<prefix>_anim_fN" for both.
## Heroes also get a one-frame "hit" animation.
static func make(prefix: String) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	for anim: String in ["idle", "run"]:
		var base := DIR + prefix + "_" + anim + "_anim_f"
		if not ResourceLoader.exists(base + "0.png"):
			base = DIR + prefix + "_anim_f"
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 8.0)
		for i in 4:
			frames.add_frame(anim, load(base + str(i) + ".png"))
	var hurt := DIR + prefix + "_hit_anim_f0.png"
	if ResourceLoader.exists(hurt):
		frames.add_animation("hit")
		frames.add_frame("hit", load(hurt))
	var s := AnimatedSprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.sprite_frames = frames
	s.scale = Vector2(SCALE, SCALE)
	s.autoplay = "idle"
	return s
