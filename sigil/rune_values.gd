class_name RuneValues
extends RefCounted
## The runes that answer a question (where, who, how wide), split out of
## sigil/spell_caster.gd, which asks them through its `_value`. `c` is the caster: its
## reaches (chain_reach, orbit_reach, return_short), gaze and the mage it belongs to.

## Works out what a value node means right now.
## Returns a Vector3 (point), a Node3D (creature), {"pos", "r"} (area),
## a String (essence), or null if it can't be answered (a hole, or a creature that is gone).
static func of(c: Node, node, env: Dictionary):
	if node == null:
		return null
	var kids: Array = node["k"]
	match node["r"]:
		"gaze":
			return SpellAim.turned(c.caster, c.gaze_point(), env.get("turn", 0.0))
		"here":
			return env.get("land")
		"ahead":
			# Where a chained seal's bolt flies: a fixed way ahead of where it starts.
			var from = of(c, kids[0], env)
			if from == null:
				return null
			return from + env["aim"].rotated(Vector3.UP, -deg_to_rad(env.get("turn", 0.0))) * c.chain_reach
		"beside":
			var middle = of(c, kids[0], env)
			if middle == null:
				return null
			return middle + env["aim"].rotated(Vector3.UP, -deg_to_rad(env.get("turn", 0.0))) * c.orbit_reach + Vector3.UP * 0.3
		"homeward":
			var out = of(c, kids[0], env)
			if out == null:
				return null
			var home: Vector3 = c.caster.global_position
			var back: Vector3 = out - home
			back.y = 0.0
			if back.length() <= c.return_short:
				return home + back * 0.5 + Vector3.UP * 0.3
			return home + back.normalized() * c.return_short + Vector3.UP * 0.3
		"spot":
			var base = of(c, kids[0], env)
			return base + env.get("shift", Vector3.ZERO) if base != null else null
		"seek":
			var near = of(c, kids[0], env)
			return SpellAim.nearest_point(c.caster, near, c.seek_range) if near != null else null
		"self":
			return c.caster
		"it":
			var intruder = env.get("it")
			return intruder if is_instance_valid(intruder) else null
		"pos":
			if env.has("held") and kids[0] != null and kids[0]["r"] == "self":
				return env["held"]
			var creature = of(c, kids[0], env)
			return creature.global_position if creature != null else null
		"orb", "dome", "vault", "expanse":
			var point = of(c, kids[0], env)
			return {"pos": point, "r": Runes.R[node["r"]]["reach"] * env.get("scale", 1.0)} if point != null else null
	if Runes.R[node["r"]]["out"] == "Elem":
		return node["r"]
	return null
