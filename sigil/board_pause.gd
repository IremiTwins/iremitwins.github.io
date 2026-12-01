class_name BoardPause
extends RefCounted
## What the fight does while the seal board is open (run 191). By default it pauses, as it
## always has. With SLOW_MOTION above 0, in wave runs it goes on slowly instead: the world runs
## at that speed and the mage stands still (its node is switched off, so no key moves it) until
## the board shuts. If the mage falls meanwhile the board shuts first (`drop`, from
## player/mage_hurt.gd), so the end-of-run screen comes up as usual.
## Time is scaled by multiplying and dividing, so it combines with hit-stop (player/hit_stop.gd).

const SLOW_MOTION := 0.0   ## 0: the fight pauses while the board is open. Above 0 (e.g. 0.2): in wave runs it goes on at this speed instead


## True if opening the board now slows the fight (at `speed`) rather than pausing it.
static func slows(speed := SLOW_MOTION) -> bool:
	return speed > 0.0 and Game.mode == "waves"


## The board opened: pauses the world, or slows it to `speed` and stills the mage. Returns the
## speed it slowed to, or 0 if it paused; `release` takes it back.
static func hold(board: Node, speed := SLOW_MOTION) -> float:
	if not slows(speed):
		board.get_tree().paused = true
		return 0.0
	Engine.time_scale *= speed
	var mage := board.get_tree().get_first_node_in_group("player")
	if mage != null:
		mage.process_mode = Node.PROCESS_MODE_DISABLED
	return speed


## The board shut: undoes what `hold` did (`held`: what it returned).
static func release(board: Node, held: float) -> void:
	if held <= 0.0:
		board.get_tree().paused = false
		return
	Engine.time_scale = snapped(Engine.time_scale / held, 0.0001)
	var mage := board.get_tree().get_first_node_in_group("player")
	if mage != null:
		mage.process_mode = Node.PROCESS_MODE_INHERIT
