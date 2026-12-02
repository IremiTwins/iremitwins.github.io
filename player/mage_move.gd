class_name MageMove
extends RefCounted
## How the mage (or the Knight) moves each physics frame, split out of player/player.gd (loop
## run 150): gravity, the jump, walking and running relative to the camera (only walking while
## casting, unless a boon allows running), the dodge carrying it along, the landing crouch,
## turning the body (to the aim while casting or swinging, else to the way it goes), and back
## to the start if it falls off the world.


static func step(m: CharacterBody3D, delta: float) -> void:
	# Gravity.
	if not m.is_on_floor():
		m.velocity.y -= m.gravity * delta

	# Jump (not while casting).
	if Input.is_action_just_pressed("jump") and m.is_on_floor() and not m._casting:
		m.velocity.y = m.jump_velocity
		Sound.at(m.get_parent(), "jump", m.global_position, -6.0)
		m._anim.play_once("Jump_Start", 0.3, 1.6, 0.22)   # skip the crouch: the mage is already leaving the ground

	# Which way is the player pushing, relative to where the camera is looking?
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, m.camera_pivot.rotation.y)

	# Speed up / slow down smoothly towards the wanted velocity.
	# While casting the mage can walk but not run (unless a boon says otherwise).
	var shield_up: bool = m.knight != null and m.knight.blocking
	var may_run: bool = (not m._casting or m.spellbook.run_while_casting) and not shield_up
	var speed: float = (m.run_speed if Input.is_action_pressed("run") and may_run else m.walk_speed) * m.aura.speed()
	if shield_up:   # behind the shield the Knight only edges along
		speed *= Knight.BLOCK_SLOW
	var accel: float = m.acceleration if m.is_on_floor() else m.air_acceleration
	var wanted: Vector3 = direction * speed
	m.dodging.update(delta, direction)
	if m.dodging.left > 0.0:   # mid-dodge: carried along, slowing to a run by the end
		wanted = m.dodging.way * m.dodging.speed(m.run_speed)
		accel = 200.0
	m.velocity.x = move_toward(m.velocity.x, wanted.x, accel * delta)
	m.velocity.z = move_toward(m.velocity.z, wanted.z, accel * delta)

	var falling_speed: float = -m.velocity.y
	m.move_and_slide()
	steps(m, delta, falling_speed)

	# Landing: a short crouch after a real fall (hardly any after a hop while running).
	if m.is_on_floor() and m._air_time > 0.3 and not m._casting and m.dodging.left <= 0.0:
		m._anim.play_once("Jump_Land", 0.3 if direction == Vector3.ZERO else 0.12, 1.7)
	m._air_time = 0.0 if m.is_on_floor() else m._air_time + delta

	# Turn the body: towards the target while casting, otherwise towards travel.
	var face: Vector3 = m._aim_direction if m._casting else m.facing() if m.knight != null and (m.knight.swinging or m.knight.blocking) else m.dodging.facing() if m.dodging.left > 0.0 else direction
	if face.length() > 0.01:
		var target_yaw: float = atan2(-face.x, -face.z)
		var turn: float = m.turn_speed * (2.0 if m._casting or (m.knight != null and (m.knight.swinging or m.knight.blocking)) else 1.0)
		m.visual.rotation.y = lerp_angle(m.visual.rotation.y, target_yaw, minf(turn * delta, 1.0))

	m.casting.update(delta)
	m._anim.update(delta, m._casting)

	# Fell off the world? Go back to the start.
	if m.global_position.y < -20.0:
		m.global_position = m._spawn_position
		m.velocity = Vector3.ZERO


## Footsteps (one every stride, quicker when running), the thump of landing, and the prints
## the hero leaves (player/footprints.gd). Moved from player/player.gd in run 175.
static func steps(m: CharacterBody3D, delta: float, falling_speed: float) -> void:
	if m.is_on_floor() and not m._was_on_floor and falling_speed > 2.0:
		Sound.at(m.get_parent(), "land", m.global_position, clampf(falling_speed - 10.0, -8.0, 0.0))
		LandRing.land(m.get_parent(), m.global_position, falling_speed)   # a ring of dust round the feet (player/land_ring.gd, run 274)
	m._was_on_floor = m.is_on_floor()
	if m.footprints != null:
		m.footprints.follow(delta, m.global_position, m.velocity, m.is_on_floor(), m.dodging.left > 0.0)
	var pace := Vector2(m.velocity.x, m.velocity.z).length()
	if not m.is_on_floor() or pace < 0.5:
		m._stride = 0.0
		return
	m._stride += pace * delta
	var stride_length := 0.85 if pace < 2.5 else 1.5
	if m._stride >= stride_length:
		m._stride = 0.0
		Sound.at(m.get_parent(), "step", m.global_position, -9.0 if pace < 2.5 else -5.0, 1.0, 0.18)
		StepRipple.step(m.get_parent(), m.global_position)   # in water: a ring of ripples (player/step_ripple.gd, run 263)
		if pace >= 2.5 and StepPuff.here():   # running on snow: a puff kicked up behind (player/step_puff.gd, run 258)
			StepPuff.puff(m.get_parent(), m.global_position, m.velocity)
