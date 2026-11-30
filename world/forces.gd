class_name Forces
extends RefCounted
## What the elements do to things by force, split out of world/elements.gd (run 160): shoving
## everything away from a burst (fire, water, wind, rupture), Lodestone dragging it together, a
## Boulder set rolling, and a pillar of stone or ice pushing up. Elements.infuse decides which,
## and how hard (its *_FORCE constants); this file does it.

const PILLAR := preload("res://world/pillar.gd")
const BOULDER := preload("res://world/boulder.gd")
const EARTH_JOLT := 8.0       ## how hard a rising pillar hits (enough to shatter something frozen)
const BOULDER_SPEED := 12.0   ## metres per second
const LODESTONE_PULL := 13.0  ## the fastest a lodestone drags something, in metres per second


# --- Throwing and dragging ----------------------------------------------------------

## Pushes every body away from the centre. A frozen creature shatters instead of flying.
static func shove(bodies: Array, center: Vector3, radius: float, force: float) -> void:
	for body in bodies:
		var offset: Vector3 = (body.global_position + Vector3.UP * 0.5) - center
		var falloff := clampf(1.0 - offset.length() / (radius + 1.0), 0.25, 1.0)  # weaker further away
		var push := (offset.normalized() + Vector3.UP * 0.6).normalized() * force * falloff
		if body is RigidBody3D:
			body.apply_central_impulse(push * body.mass)
		elif body.is_in_group("creature"):
			var status := body.get_node_or_null("Status") as Status
			if status != null and status.jolt(force):
				continue
			body.apply_push(push)


## Lodestone: everything in reach is dragged to the centre, faster the further away it is.
static func drag_together(world: Node, center: Vector3, radius: float, bodies: Array) -> void:
	for body in bodies:
		var offset: Vector3 = center - body.global_position
		offset.y = 0.0
		if offset.length() < 0.3:
			continue
		var pull := offset.normalized() * minf(offset.length() * 2.5, LODESTONE_PULL) + Vector3.UP * 2.5
		Elements._show_arc(world, center, body.global_position + Vector3.UP * 0.6)
		if body is RigidBody3D:
			body.apply_central_impulse(pull * body.mass)
		elif body.is_in_group("creature"):
			body.apply_push(pull)


static func roll_boulder(world: Node, center: Vector3, radius: float, aim: Vector3) -> void:
	var boulder := BOULDER.new()
	boulder.radius = clampf(radius * 0.45, 0.6, 1.5)
	Elements.place(world, boulder, center + Vector3.UP * boulder.radius)
	boulder.linear_velocity = aim.normalized() * BOULDER_SPEED


# --- Earth ---------------------------------------------------------------------------------

## A pillar pushes up, lifting whatever stands there. Creatures on the spot
## are hurt by stone, or frozen solid by a pillar of ice.
static func raise_pillar(world: Node, ground, radius: float, statuses: Array, icy: bool) -> void:
	if ground == null:
		return
	var pillar := PILLAR.new()
	pillar.radius = clampf(radius * (0.6 if icy else 0.45), 0.7, 2.2)
	pillar.icy = icy
	for status in statuses:
		var flat: Vector3 = status.get_parent().global_position - ground
		flat.y = 0.0
		if flat.length() > pillar.radius + 0.5:
			continue
		if icy:
			status.freeze()
		elif not status.jolt(EARTH_JOLT):
			status.hurt(1)
	Elements.place(world, pillar, ground)
	pillar.rise_from(ground)
