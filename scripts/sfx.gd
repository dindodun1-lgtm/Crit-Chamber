extends Node
## Autoload "Sfx". Swap a sound by replacing its file in assets/sfx/.

const SOUNDS := {
	"shot": preload("res://assets/sfx/shot.wav"),
	"hit": preload("res://assets/sfx/hit.wav"),
	"enemy_death": preload("res://assets/sfx/enemy_death.wav"),
	"reload": preload("res://assets/sfx/reload.wav"),
	"reward_pick": preload("res://assets/sfx/reward_pick.wav"),
	"player_hurt": preload("res://assets/sfx/player_hurt.wav"),
}
const VOICES := 4 # per sound, so rapid shots overlap instead of cutting off

var _players: Dictionary = {}


func _ready() -> void:
	for key: String in SOUNDS:
		var p := AudioStreamPlayer.new()
		p.stream = SOUNDS[key]
		p.max_polyphony = VOICES
		add_child(p)
		_players[key] = p


func play(sound: String) -> void:
	(_players[sound] as AudioStreamPlayer).play()
