extends SceneTree
# Checks the Knight, first slice (player/knight.gd): with Settings.hero "knight" the player is
# the Adventurers 2.0 Knight with sword and shield, moving with the shared animations; a left
# click swings the sword instead of casting, three swings make a combo, the third hardest, and
# a swing hits what is in front within reach, not what is behind. Slice 2: holding the right
# mouse button raises the shield, which takes hits from in front (not behind) and slows the Knight.
#   godot --headless --path . -s tests/test_knight.gd
const Skeleton = preload("res://creatures/skeleton.gd")
var failures := 0
func check(label: String, ok: bool, detail := "") -> void:
	print(("PASS  " if ok else "FAIL  ") + label + ("" if ok else "  " + detail))
	if not ok: failures += 1
func frames(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	Spellbook.use_saves = false
	Settings.hero = "knight"
	check("every swing of the combo has an animation", Knight.SWINGS.all(func(n): return RigAnims.library(RigAnims.KNIGHT).has_animation(n)))
	Game.mode = "sandbox"
	var scene: Node = load("res://forest.tscn").instantiate()
	root.add_child(scene)
	await frames(30)
	var p = get_first_node_in_group("player")
	check("the player is the Knight", p.knight != null and p.get_node("Visual/Mage").scene_file_path.ends_with("knight/Knight.glb"))
	check("...with a sword in the right hand and a shield on the left", p.staff_hand.name == "handslot_r" and p.staff_hand.get_child_count() > 0
		and p.get_node("Visual/Mage").find_child("handslot_l", true, false) != null)
	check("...and it moves (an animation playing)", p.anim.is_playing())
	# A skeleton just in front, and one behind.
	var skeletons: Array = get_nodes_in_group("creature").filter(func(c): return c.get_script() == Skeleton)
	var ahead: Vector3 = p.facing()
	var front = skeletons[0]
	var back = skeletons[1]
	for s in [front, back]:
		s.walk_speed = 0.0
		s.set_physics_process(false)
		s._health_left = 50
	front.global_position = p.global_position + ahead * 1.6
	back.global_position = p.global_position - ahead * 1.6
	var mana_before: float = p.spellbook.mana
	check("a click swings", p.knight.swing())
	check("...and casts nothing", not p._casting and is_equal_approx(p.spellbook.mana, mana_before))
	await create_timer(Knight.HIT_AT + 0.1, false).timeout
	check("the blade hits what is in front", front._health_left == 50 - Knight.DAMAGE[0], str(front._health_left))
	check("...not what is behind", back._health_left == 50, str(back._health_left))
	check("no second swing before the first is over", not p.knight.swing())
	await create_timer(Knight.SWING_TIME, false).timeout
	p.knight.swing()
	await create_timer(Knight.SWING_TIME + 0.05, false).timeout
	front._health_left = 50
	p.knight.swing()
	await create_timer(Knight.HIT_AT + 0.1, false).timeout
	check("the third swing of a combo hits hardest", front._health_left == 50 - Knight.DAMAGE[2], str(front._health_left))
	# Slice 2: the shield on the right mouse button.
	check("the shield has its animations", RigAnims.library(RigAnims.KNIGHT).has_animation("Blocking") and RigAnims.library(RigAnims.KNIGHT).has_animation("Block_Hit"))
	await create_timer(Knight.SWING_TIME + 0.1, false).timeout
	p.knight.shield_held = true
	await frames(3)
	check("holding right click raises the shield", p.knight.blocking)
	check("...in its pose", p.anim.current_animation.begins_with("Blocking"), p.anim.current_animation)
	check("...with walking legs made for it", p.anim.has_animation("BlockingWalk") and p.anim.has_animation("BlockingBack"))
	Game.mode = "waves"   # only a wave run can hurt the hero
	p._grace = 0.0
	var hp: int = p.health
	p.hurt(3, front)
	check("a hit from in front is blocked", p.health == hp, "%d -> %d" % [hp, p.health])
	var shield_mesh: MeshInstance3D = p.find_child("handslot_l", true, false).find_children("*", "MeshInstance3D", true, false)[0]
	check("...and the shield flashes gold (run 238)", shield_mesh.material_overlay != null)
	await create_timer(KnightShield.SHIELD_FLASH + 0.1, false).timeout
	check("...for a moment", shield_mesh.material_overlay == null)
	p._grace = 0.0
	p.hurt(3, back)
	check("...one from behind is not", p.health == hp - 3, "%d -> %d" % [hp, p.health])
	check("...and the hero knows what hit them (run 248)", p.felled_by == back.kind, p.felled_by)
	p.health = hp
	p._grace = 0.0
	Game.mode = "sandbox"
	front.global_position += Vector3(40.0, 0.0, 40.0)   # out of the way while walking
	Input.action_press("move_forward")
	Input.action_press("run")
	await frames(40)
	var pace := Vector2(p.velocity.x, p.velocity.z).length()
	check("behind the shield the Knight only edges along, even running", pace > 0.3 and pace <= p.walk_speed * Knight.BLOCK_SLOW + 0.05, str(pace))
	p.knight.shield_held = false
	await frames(40)
	pace = Vector2(p.velocity.x, p.velocity.z).length()
	check("...and runs again with it down", pace > p.walk_speed, str(pace))
	Input.action_release("move_forward")
	Input.action_release("run")
	await frames(30)
	front.global_position = p.global_position + p.facing() * 1.6
	Game.mode = "waves"
	p._grace = 0.0
	p.hurt(3, front)
	check("with the shield down, a hit from in front hurts", p.health == hp - 3, "%d -> %d" % [hp, p.health])
	Game.mode = "sandbox"
	check("H is the Knight's surge; right click is on the key sheet as the shield", InputMap.action_has_event("surge_cast", _key(KEY_H)) and HudKeys.SHEET.any(func(r): return "block" in r[2]))
	# Slice 3: E charges the sword with the chosen seal's element.
	var book: Spellbook = p.spellbook
	book.set_marks(0, InkWriter.ink_for(Seal.recipe({"fire": 2, "arrows": [0.0], "fork": true})))
	book.active = 0
	book.unlimited = false
	await create_timer(Knight.SWING_TIME + Knight.COMBO_WINDOW, false).timeout
	book.mana = 30.0   # (mana comes back over time: set just before)
	check("E charges the sword", p.knight.charge() and p.knight.charge_element == "fire" and p.knight.charges_left == Knight.CHARGES)
	check("...for its own price, not the seal's", is_equal_approx(book.mana, 30.0 - Knight.CHARGE_COST), str(book.mana))
	var sword: MeshInstance3D = p.staff_hand.find_children("*", "MeshInstance3D", true, false)[0]
	check("...and the blade glows", sword.material_overlay != null)
	front.global_position = p.global_position + p.facing() * 1.6
	front._health_left = 50
	var status = front.get_node("Status")
	p.knight.swing()
	await create_timer(Knight.HIT_AT + 0.1, false).timeout
	check("a charged swing hits harder than the sword alone", front._health_left < 50 - Knight.DAMAGE[0], str(front._health_left))
	check("...and burns", status.burning > 0.0, str(status.burning))
	check("...with the charge's own burst, as it fells nothing", is_equal_approx(p.knight.last_burst, Knight.CHARGE_RADIUS), str(p.knight.last_burst))
	# Run 189: a charged swing that fells something bursts wider, a finishing flourish.
	await create_timer(Knight.SWING_TIME + 0.05, false).timeout
	var front_at: Vector3 = front.global_position
	front.global_position = p.global_position - p.facing() * 6.0   # out of the way: the one behind is felled instead
	back.global_position = p.global_position + p.facing() * 1.6
	back._health_left = 1
	p.knight.swing()
	await create_timer(Knight.HIT_AT + 0.1, false).timeout
	front.global_position = front_at
	check("a charged swing that fells one bursts wider", Knight.FINISH_SCALE > 1.0 and is_equal_approx(p.knight.last_burst, Knight.CHARGE_RADIUS * Knight.FINISH_SCALE), str(p.knight.last_burst))
	for k in Knight.CHARGES - 2:
		await create_timer(Knight.SWING_TIME + 0.05, false).timeout
		p.knight.swing()
	await create_timer(Knight.SWING_TIME, false).timeout
	check("after %d swings the charge is spent and the glow gone" % Knight.CHARGES, p.knight.charges_left == 0 and p.knight.charge_element == "" and sword.material_overlay == null)
	book.mana = 3.0
	check("no charge without the mana", not p.knight.charge() and p.knight.charges_left == 0)
	# Slice 4: tapping Shift is a dash, forwards, bowling over what it runs into.
	await create_timer(MageDodge.REST, false).timeout
	front.global_position = p.global_position + p.facing() * 1.4
	front._health_left = 50
	front.get_node("Status").clear()   # no burn left over from the charged swings to tick during the dash
	check("standing still, the Knight dashes forwards", p.dodge(Vector3.ZERO) and not p.dodging.backwards and p.dodging.way.dot(p.facing()) > 0.9)
	await create_timer(MageDodge.SECONDS, false).timeout
	check("...and bowls over what it runs into", front._health_left == 50 - Knight.DASH_DAMAGE, str(front._health_left))
	check("...once per dash", p.knight._bowled.count(front) == 1)
	check("a dash throws up dust at the Knight's feet (run 236)", p.knight.dust != null and p.knight.dust.top_level and p.knight.dust.global_position.distance_to(p.global_position) < 0.5)
	await create_timer(0.2, false).timeout
	check("...which stops with the dash", not p.knight.dust.emitting)
	# Run 171: the sword's arc.
	var k: Knight = p.knight
	await create_timer(Knight.SWING_TIME + 0.1).timeout
	k.swing()
	await frames(6)
	check("a swing leaves an arc behind the blade", k.trail != null and k.trail.showing())
	check("...in steel when the sword is not charged", k.trail != null and Color(k.trail._color, 1.0) == Color(Knight.ARC_STEEL, 1.0))
	var tip: Vector3 = k.trail._tip if k.trail != null else Vector3.ZERO
	check("...from near the hilt out to the tip", k.trail != null and tip.length() > k.trail._hilt.length())
	await create_timer(SwordTrail.DRAW_TIME + SwordTrail.LIFE + 0.1).timeout
	check("...and it fades away after the swing", k.trail != null and not k.trail.showing())
	Settings.hero = "mage"
	scene.queue_free()
	await frames(5)
	print("knight: %d failures" % failures)
	quit(1 if failures > 0 else 0)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	return e
