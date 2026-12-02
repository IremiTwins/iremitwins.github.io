class_name SpellWatch
extends RefCounted
## The parts of a spell that wait for something (sigil/spell_caster.gd calls them): a Curse
## waiting for its creature to fall, a Shatter or a Siphon watching the creatures it hit for a
## moment, and a Delay's fuse closing in. Split out of spell_caster.gd (loop run 140).


## Marks a creature. When it falls, `effect` happens where it fell (Intruder = that creature).
static func curse(c: SpellCaster, victim: Node3D, effect, env: Dictionary) -> void:
	if not victim.has_signal("fell"):
		SpellSmall.fizzle(c, env)
		return
	# The mark: a dark ring turning over its head until it falls.
	var mark := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.26
	ring.outer_radius = 0.34
	ring.rings = 12
	ring.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.72, 0.35, 0.95)
	ring.material = material
	mark.mesh = ring
	mark.position.y = 2.25
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	victim.add_child(mark)
	mark.create_tween().set_loops().tween_property(mark, "rotation:x", TAU, 2.0).from(0.0)
	Sound.at(c._world(), "frost", victim.global_position, -8.0, 0.6)
	victim.fell.connect(func(_who):
		if is_instance_valid(mark):
			mark.queue_free()
		c._run(effect, c._with(env, "it", victim), 0.0), CONNECT_ONE_SHOT)


## For a moment (shatter_window), if `victim` falls, `effect` happens where it fell.
static func watch_fall(c: SpellCaster, victim: Node3D, effect, env: Dictionary) -> void:
	var on_fall := func(_who):
		if is_instance_valid(victim):
			var shards := SpellCaster.SHARDS.new()
			shards.color = Seal.COLORS.get(Runes.first_essence(effect), Seal.COLORS["stamp"])
			Elements.place(c._world(), shards, victim.global_position)
			c._run(effect, c._with(env, "land", victim.global_position + Vector3.UP * 0.3), 0.0)
	victim.fell.connect(on_fall, CONNECT_ONE_SHOT)
	await c.get_tree().create_timer(c.shatter_window, false).timeout
	if is_instance_valid(victim) and victim.fell.is_connected(on_fall):
		victim.fell.disconnect(on_fall)


## For a moment (siphon_window), if `victim` falls, the mage gets Runes.SIPHON_MANA back.
static func watch_siphon(c: SpellCaster, victim: Node3D) -> void:
	var on_fall := func(_who):
		# Once per creature, however many repeats of the spell were watching it.
		if is_instance_valid(victim) and is_instance_valid(c.caster) and not victim.has_meta("siphoned"):
			victim.set_meta("siphoned", true)
			var book = c.caster.get("spellbook")
			if book != null:
				book.mana = minf(book.mana + Runes.SIPHON_MANA, book.mana_max)
			var spark := SpellCaster.MANA_SPARK.new()
			spark.to = c.caster
			Elements.place(c._world(), spark, victim.global_position + Vector3.UP * 0.8)
	victim.fell.connect(on_fall, CONNECT_ONE_SHOT)
	await c.get_tree().create_timer(c.siphon_window, false).timeout
	if is_instance_valid(victim) and victim.fell.is_connected(on_fall):
		victim.fell.disconnect(on_fall)


## The Delay mark's fuse: a ring closing in where the held spell's first burst will be.
static func fuse(c: SpellCaster, node, env: Dictionary, essence: String) -> void:
	var infuse: Variant = Runes.find(node, "infuse")
	var area: Variant = c._value(infuse["k"][1], env) if infuse != null else null
	var spot: Vector3 = area["pos"] if area != null else env.get("land", env["held"])
	var floor_point = Elements.ground_below(c.caster, spot)
	var ring := SpellCaster.FUSE.new()
	ring.time = c.wait_delay
	ring.radius = area["r"] if area != null else 1.0
	ring.color = Seal.COLORS.get(essence, Seal.COLORS["stamp"])
	Elements.place(c._world(), ring, floor_point if floor_point != null else spot)
