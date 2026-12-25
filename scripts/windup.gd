@tool
extends RefCounted
## Attack telegraph clock. It runs inside the tail of the attack cooldown, so a steady
## attacker keeps exactly the same rate; only a first, sudden attack waits for the tell.

const GRACE := 0.12 # a target may slip out this long before the tell resets

var duration := 0.2
var time := 0.0
var _lost := 0.0


func _init(seconds := 0.2) -> void:
	duration = seconds


## in_range: the target could be attacked now. cooldown: seconds left on the attack.
func tick(delta: float, in_range: bool, cooldown: float) -> void:
	if in_range and cooldown <= duration + delta:
		time = minf(time + delta, duration)
		_lost = 0.0
	elif time > 0.0:
		_lost += delta
		if _lost >= GRACE:
			reset()


func ready() -> bool:
	return time >= duration - 0.0001


func progress() -> float:
	return time / duration


func reset() -> void:
	time = 0.0
	_lost = 0.0
