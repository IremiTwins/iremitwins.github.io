class_name MageCast
extends RefCounted
## The timing of a cast, split out of player/player.gd: starting it (paying, the length from
## its cost, turning to face the crosshair), what the HUD needs to draw the casting ring, the
## cast running on (the gesture, the spell leaving, cast twice when flawless, a blend found),
## and the seal flashing in the air as it goes. The mage keeps the cast's state (_casting,
## _cast_time, _cast_length, _cast_recipe... tests read them there) and the tuning numbers in
## the Inspector; the beats are player/mage_beats.gd.

var _m: Node


func _init(mage: Node) -> void:
	_m = mage


## Starts casting the chosen slot's seal, if the mage is ready and can pay for it. Returns
## true if the cast started. `with_surge`: spend a full surge instead of mana (right click).
func start(with_surge: bool) -> bool:
	var m := _m
	var book: Spellbook = m.spellbook
	if m._casting or m._cooldown > 0.0 or m.dead:
		return false
	var problem := book.pay_for_chosen(with_surge)
	if problem != "":
		m.say(problem)
		m.get_tree().call_group("hud", "mana_short")   # the mana bar flashes red (ui/hud.gd)
		return false
	var chosen: Dictionary = book.chosen()
	m._spell_in_hand = chosen["tree"]
	m._slot_in_hand = book.active
	m._casting = true
	m._fired = false
	m._gestured = false
	m._cast_time = 0.0
	m._cast_cost = chosen["cost"]
	m._cast_recipe = chosen["reading"]["recipe"].duplicate(true)
	m._cast_changed = false
	m._surging = with_surge
	if with_surge:
		m._pop("SURGE!", Color(1.0, 0.8, 0.3))
	m._cast_length = clampf(m.cast_seconds_min + m._cast_cost * m.cast_seconds_per_mana, m.cast_seconds_min, m.cast_seconds_max) * book.cast_haste
	m.beats.start(m._cast_length)
	m._cooldown = m._cast_length + m.cast_recovery
	# Turn to face where the camera is facing.
	var forward: Vector3 = -m.camera_pivot.global_basis.z
	m._aim_direction = Vector3(forward.x, 0.0, forward.z).normalized()
	m._anim.play_cast("Spellcasting")   # gathering the spell, until it is time for the gesture
	Sound.at(m.get_parent(), "cast_burst", m.global_position + Vector3.UP, -4.0)
	return true


## What the HUD needs to draw the casting ring, or {} when nothing is being cast.
func view() -> Dictionary:
	var m := _m
	if not m._casting or m._fired:
		return {}
	var element := Seal.element_of(m._cast_recipe)
	return {"progress": clampf(m._cast_time / m._cast_length, 0.0, 1.0), "length": m._cast_length, "window": m.beat_window * m.spellbook.beat_ease,
		"beats": m.beats.list, "name": SealWords.short_name(m._cast_recipe), "changed": m._cast_changed,
		"color": Elements.INFO[element]["color"] if element != "" else Color(0.85, 0.87, 0.95),
		"surging": m._surging}


## Each physics frame: the cast runs on; the gesture, then the spell leaves, then recovery.
func update(delta: float) -> void:
	var m := _m
	if not m._casting:
		return
	var book: Spellbook = m.spellbook
	m._cast_time += delta
	m.beats.pass_by(m._cast_time)
	if not m._gestured and m._cast_time >= m._cast_length - m.cast_release_time:
		m._gestured = true
		m._anim.play_gesture(m._cast_recipe)   # a throw for a bolt, both arms raised for a burst, a weave for a ward
	if not m._fired and m._cast_time >= m._cast_length:
		m._fired = true
		if m._cast_changed:
			m._spell_in_hand = Seal.to_tree(m._cast_recipe, book.recipes(), null, [m._slot_in_hand])
		show_seal()
		m.spell_caster.cast(m._spell_in_hand)
		if m.beats.flawless:   # every beat was hit: once more, a moment later
			var again = m._spell_in_hand
			var caster = m.spell_caster
			m.get_tree().create_timer(0.4, false).timeout.connect(func(): caster.cast(again))
		if m._cast_cost >= CameraShake.BIG_CAST:   # a big seal leaving gives the camera a kick
			m.shaker.kick("big_cast")
		if m._surging:
			m.shaker.kick("surge")
			Sound.at(m.get_parent(), "lightning", m.global_position + Vector3.UP, 0.0, 0.7)
		m.get_tree().call_group("waves", "count_cast", m._spell_in_hand, SealWords.short_name(m._cast_recipe))
		for element in book.discover(m._spell_in_hand):
			var parts := Elements.parts_of(element)
			m.say("New blend: %s (%s + %s). %d of %d found." % [Elements.INFO[element]["name"], parts[0], parts[1],
				book.notes["found"].size(), Elements.BLENDS.size()])
			Sound.ui(m, "chime_blend", -4.0)
	if m._cast_time >= m._cast_length + m.cast_recovery:
		m._casting = false


## Flashes the seal being cast in the air in front of the mage as the spell goes off.
func show_seal() -> void:
	var m := _m
	var flash: Node3D = m.SEAL_FLASH.instantiate()
	var slot: Dictionary = m.spellbook.slots[m._slot_in_hand]   # the slot the cast began with, even if another is chosen by now
	flash.marks = slot["marks"]
	flash.reading = slot["reading"]
	if m._cast_changed:   # show the seal as it ended up, not as it was written
		flash.marks = InkWriter.ink_for(m._cast_recipe)
		flash.reading = InkReader.read(flash.marks)
	flash.slots = m.spellbook.slots
	var aim: Vector3 = m._aim_direction
	Elements.place(m.get_parent(), flash, m.global_position + aim * 1.1 + Vector3.UP * 1.5)
	flash.look_at(flash.global_position + aim)
