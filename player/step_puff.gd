class_name StepPuff
extends RefCounted
## Where the ground is snow (a place whose row in world/biomes.gd has "step_puff"), each running
## step kicks up a small puff of it behind the hero's feet (run 258), in the colour of what a
## rising skeleton throws up there (the row's "rise" dust), a shade darker so it shows. Each puff is a few bits, thrown up
## once and gone within PUFF_LIFE.

const BITS := 10             ## bits of snow in one puff
const PUFF_LIFE := 0.55      ## seconds a bit lasts
const SIZE := 0.18           ## metres across a bit
const SHADE := 0.86          ## the puff a little darker than the snow's own white, so it shows against the ground
const KICK := 1.3            ## metres a second it is thrown up and back, at most
const BEHIND := 0.15         ## metres behind the feet it starts


## True where the ground is soft enough to puff (the place's own row says so).
static func here() -> bool:
	return Biomes.now().get("step_puff", false)


## A puff at `feet`, thrown back from the way the hero runs (`velocity`), on `parent`.
static func puff(parent: Node, feet: Vector3, velocity: Vector3) -> CPUParticles3D:
	var back := -Vector3(velocity.x, 0.0, velocity.z).normalized()
	var dust: Color = Biomes.now()["rise"]["dust"]
	var colour := Color(dust.r * SHADE, dust.g * SHADE, dust.b * SHADE * 1.04, dust.a)
	var bits := DustTrail.emitter(parent, 0.08, BITS, PUFF_LIFE, SphereMesh.new(), SIZE, colour, Vector3(0, -2.5, 0), KICK * 0.4, KICK, 45.0)
	bits.name = "StepPuff"
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.direction = (Vector3.UP + back * 0.8).normalized()
	bits.global_position = feet + back * BEHIND + Vector3.UP * 0.05
	bits.emitting = true
	bits.get_tree().create_timer(PUFF_LIFE + 0.3, false).timeout.connect(bits.queue_free)
	return bits
