class_name SpellSmall
extends RefCounted
## Small things a spell does (run 280, out of sigil/spell_caster.gd): a bounce jumping on from
## creature to creature, a push, the grey puff of a part with nothing to do. Each takes the
## caster (`c`, sigil/spell_caster.gd) for its numbers and its world.

## Jumps from `from` to the nearest creature not yet visited, does `effect` there, and goes again.
static func bounce(c: Node, effect, env: Dictionary, from, visited: Array, left: int) -> void:
	if from == null or left <= 0:
		return
	if visited.is_empty():   # whoever the bolt itself just hit does not count as a jump
		for creature in c.get_tree().get_nodes_in_group("creature"):
			if creature.global_position.distance_to(from) < 1.3:
				visited.append(creature)
	var next: Node3D = SpellAim.creature_near(c.caster, from, c.bounce_range, visited)
	if next == null:
		return
	visited.append(next)
	var bolt = c.BOLT.instantiate()
	bolt.target = next.global_position + Vector3.UP * 0.6
	bolt.shooter = c.caster
	bolt.grace = 0.05
	bolt.speed = 22.0
	var essence := Runes.first_essence(effect)
	bolt.tint = Elements.INFO[essence]["color"] if essence != "" else Color(0.8, 0.8, 0.9)
	bolt.element = essence
	bolt.landed.connect(func(where: Vector3):
		c._run(effect, c._with(c._with(env, "land", where), "above", false), 0.0)
		bounce(c, effect, env, where, visited, left - 1))
	Elements.place(c._world(), bolt, from + Vector3.UP * 0.4)
	Sound.at(c._world(), "cast_bolt", from, -6.0, 1.3)


## Shoves a creature. Others are shoved away from the mage; the mage is
## shoved away from where they are looking.
static func push(c: Node, creature: Node3D) -> void:
	var away: Vector3
	if creature == c.caster:
		away = c.caster.global_position + Vector3.UP - c.gaze_point()
	else:
		away = creature.global_position - c.caster.global_position
		away.y = 0.0
	if away.length() < 0.01:
		away = Vector3.UP
	creature.apply_push(away.normalized() * c.push_force + Vector3.UP * 2.5)
	puff(c, creature.global_position + Vector3.UP * 0.8, 0.7, Color(0.94, 0.48, 0.64))


## The small grey puff of a spell part that had nothing to do.
static func fizzle(c: Node, env: Dictionary) -> void:
	var where: Vector3 = env.get("land", c.hand.global_position + Vector3.UP * 0.3)
	puff(c, where, 0.35, Color(0.6, 0.62, 0.68))
	Sound.at(c._world(), "fizzle", where)


static func puff(c: Node, where: Vector3, radius: float, color: Color) -> void:
	var blob = c.BURST.instantiate()
	blob.radius = radius
	blob.tint = color
	blob.spark_tint = Color(color.r, color.g, color.b) * 0.9
	Elements.place(c._world(), blob, where)
