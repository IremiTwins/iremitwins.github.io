class_name Knight
extends RefCounted
## The Knight (George's idea, via Nika, 2026-11-30; loop/CHARACTERS_PLAN.md section 3): a
## second hero, chosen on the title screen with C (Settings.hero). This first slice is the
## body and the sword: KayKit's Adventurers 2.0 Knight with a sword and a shield, moving as the
## mage does (the same shared animations), and a left click swings the sword instead of casting:
## three swings make a combo, the third the hardest. Slice 2 (run 151): holding the right
## mouse button raises the shield: a hit or a hex from in front (within BLOCK_ARC) does
## nothing but shove the Knight back a little, and the Knight edges along at BLOCK_SLOW,
## facing the crosshair. Seals are still there for a full surge (H). Slice 3 (run 154): E
## charges the sword with the chosen seal's element for CHARGES swings (CHARGE_COST mana,
## whatever the seal's size or stamps): the blade glows its colour, and each charged swing
## that hits sets off a small burst of it in front (Elements.infuse, sparing the Knight).
## Slice 4 (run 157): the Knight's dodge (tap Shift) is a dash, forwards when standing still,
## DASH_BOOST faster, shield first: whatever it runs into (within DASH_REACH) is hurt a little
## and bowled aside, once each per dash.

const MODEL := preload("res://characters/knight/Knight.glb")
const SWORD := preload("res://characters/knight/sword_1handed.gltf")
const SHIELD := preload("res://characters/knight/shield_badge_color.gltf")
const SWING_TIME := 0.45     ## seconds a swing takes; the next can start after it
const HIT_AT := 0.2          ## seconds into a swing that the blade connects
const COMBO_WINDOW := 0.6    ## seconds after a swing in which the next one carries the combo on
const REACH := 2.4           ## metres in front the sword reaches
const ARC := 110.0           ## degrees across in front of the knight that a swing sweeps
const DAMAGE := [2, 2, 3]    ## what each swing of the combo does; the third hits hardest
const PUSH := [2.0, 2.0, 6.0]   ## how hard each swing shoves what it hits
const STEEL := Color(0.85, 0.9, 1.0)   ## a sword hit's flash and bits (creatures/status.gd hit_tint)
const SWINGS := ["Sword_1", "Sword_2", "Sword_3"]   ## the combo's animations (RigAnims.KNIGHT)
const BLOCK_ARC := 140.0     ## degrees across in front of the Knight that the raised shield covers
const BLOCK_SLOW := 0.5      ## walking speed behind the shield, as a share of walking (no running)
const BLOCK_SHOVE := 3.0     ## how hard a blocked hit still pushes the Knight back
const BLOCK_SPARK := Color(1.0, 0.82, 0.45)   ## the bits off the shield when it takes a hit
const CHARGES := 3           ## swings one charge lasts
const CHARGE_COST := 8       ## mana a charge costs (a one-mark bolt's price), whatever the seal
const CHARGE_RADIUS := 1.0   ## the burst a charged swing sets off where it hits (Elements.infuse radius)
const CHARGE_AHEAD := 0.6    ## that burst's centre, as a share of REACH in front of the Knight
const FINISH_SCALE := 1.6     ## a charged swing that fells something: its burst is this much wider (a finishing flourish; 1 = as any other)
const BASH_TIME := 0.5        ## seconds a shield bash takes (left click with the shield up); the shield is back up after it
const BASH_HIT_AT := 0.18     ## seconds into the bash that the shield connects
const BASH_REST := 1.5        ## seconds after a bash before the next (so it is not a stun lock)
const BASH_REACH := 1.9       ## metres in front the shield reaches
const BASH_ARC := 100.0       ## degrees across in front that it covers
const BASH_STUN := 1.2        ## seconds what it hits stands stunned
const BASH_DAMAGE := 1
const BASH_PUSH := 4.0        ## how hard it shoves what it hits
const BASH_DB := -2.0         ## how loud the bash's thud is when it meets something (6 dB quieter when it meets nothing)
const DASH_BOOST := 1.35     ## the dash is this much faster than the mage's dodge (MageDodge.SPEED)
const DASH_REACH := 1.1      ## what comes this close to the Knight during a dash is bowled over
const DASH_DAMAGE := 1
const DASH_PUSH := 8.0       ## how hard it is thrown aside (and a little up)
const SHIELD_FLASH := 0.35    ## seconds the shield flashes gold when it takes a hit (run 238; 0 = none)
const SHIELD_FLASH_ALPHA := 0.85   ## how solid the gold is at the flash's start
const DASH_DUST := 26         ## puffs of dust a dash throws up behind it (run 236; 0 = none)
const DASH_DUST_SIZE := 0.32  ## metres across a puff
const ARC_STEEL := Color(0.7, 0.85, 1.0)   ## the arc a plain swing leaves (player/sword_trail.gd): a cool steel, to show on daylight
const BLADE_GLOW := 0.8      ## how much of the charged blade's look is its element's colour (drawn over it, unlit)

var mage: CharacterBody3D    ## the player (it is still the player script; the knight is its body and sword)
var _combo := 0              ## which swing comes next, 0 to 2
var _since := 99.0           ## seconds since the last swing started
var swinging := false
var shield_held := false     ## the right mouse button is down (player.gd)
var blocking := false        ## the shield is up: held, and not mid-swing or casting
var charge_element := ""     ## what the sword is charged with ("" for nothing)
var charges_left := 0        ## swings left on the charge
var last_burst := 0.0         ## the radius of the last charged swing's burst (tests read it)
var bashing := false          ## a shield bash is under way (the shield is not up for it)
var _since_bash := 99.0      ## seconds since the last bash started
var _bowled: Array = []      ## what this dash has already run into
var dust: CPUParticles3D = null   ## the dash's dust at the Knight's feet (world/dust_trail.gd), made at the first dash
var trail: SwordTrail = null ## the arc the blade leaves (player/sword_trail.gd), made once the sword is in hand


func _init(player: CharacterBody3D) -> void:
	mage = player


## Puts the Knight in the mage's place (named Mage, so the rest of the player script finds
## it as before), with the sword in its right hand and the shield on its left arm. Returns
## the sword hand, where bolts start from.
static func dress(player: Node3D) -> Node3D:
	var visual: Node3D = player.get_node("Visual")
	var old: Node3D = visual.get_node("Mage")
	var body: Node3D = MODEL.instantiate()
	body.transform = old.transform
	visual.remove_child(old)
	old.free()
	body.name = "Mage"
	visual.add_child(body)
	var skeleton: Skeleton3D = body.find_child("Skeleton3D")
	var hand := _hold(skeleton, "handslot.r", "handslot_r", SWORD)
	_hold(skeleton, "handslot.l", "handslot_l", SHIELD)
	return hand


static func _hold(skeleton: Skeleton3D, bone: String, name: String, prop: PackedScene) -> Node3D:
	var slot := BoneAttachment3D.new()
	slot.name = name
	slot.bone_name = bone
	skeleton.add_child(slot)
	slot.add_child(prop.instantiate())
	return slot


## Each frame: the combo's clock.
func update(delta: float) -> void:
	_since += delta
	if _since > SWING_TIME:
		swinging = false
	_since_bash += delta
	bashing = _since_bash < BASH_TIME
	var was_blocking := blocking
	blocking = shield_held and not swinging and not bashing and not mage.dead and not mage._casting
	if blocking and not was_blocking:
		_lesson("block")
	if mage.dodging.left > 0.0:
		_bowl()
	if dust != null:   # the dash's dust stays at the Knight's feet and stops with the dash
		dust.global_position = mage.global_position + Vector3.UP * 0.1
		dust.emitting = mage.dodging.left > 0.05


## A dash starts (player.dodged): the shield goes up in front for it.
func dashed() -> void:
	_bowled.clear()
	if dust == null and DASH_DUST > 0:
		dust = DustTrail.emitter(mage, 0.3, DASH_DUST, 0.7, SphereMesh.new(), DASH_DUST_SIZE,
			Color(Biomes.now()["rise"]["dust"]).lightened(0.25), Vector3(0, 0.5, 0), 0.6, 1.6, 60.0)
	_lesson("dash")
	mage._anim.play_once("Blocking", MageDodge.SECONDS, 1.0)
	Sound.at(mage.get_parent(), "earth", mage.global_position, -10.0, 1.5)


## Mid-dash: everything close in front of or beside the Knight is hurt a little and thrown aside.
func _bowl() -> void:
	for creature in mage.get_tree().get_nodes_in_group("creature"):
		if creature == mage or creature in _bowled or not creature is Node3D:
			continue
		var to: Vector3 = creature.global_position - mage.global_position
		to.y = 0.0
		if to.length() > DASH_REACH:
			continue
		_bowled.append(creature)
		var status = creature.get_node_or_null("Status")
		if status != null:
			status.hit_tint = STEEL
			status.hurt(DASH_DAMAGE)
		if creature.has_method("apply_push"):
			var aside: Vector3 = (to.normalized() if to.length() > 0.05 else mage.dodging.way) + mage.dodging.way * 0.5
			creature.apply_push(aside.normalized() * DASH_PUSH + Vector3.UP * 2.0)
		Sound.at(mage.get_parent(), "hit", creature.global_position + Vector3.UP, -4.0, 0.8, 0.05)


## A left click: the next swing of the combo, if the last one is over; with the shield up, a
## shield bash instead (run 211). Returns true if it swung or bashed.
func swing() -> bool:
	if blocking:
		return bash()
	if swinging or bashing or mage.dead:
		return false
	_combo = _combo + 1 if _since < SWING_TIME + COMBO_WINDOW and _combo < SWINGS.size() - 1 else 0
	if _since >= SWING_TIME + COMBO_WINDOW:
		_combo = 0
	_since = 0.0
	swinging = true
	var which := _combo
	if which == SWINGS.size() - 1:
		_lesson("combo")
	var element := charge_element if charges_left > 0 else ""
	if element != "":
		charges_left -= 1
		if charges_left == 0:
			charge_element = ""
			_glow(Color.TRANSPARENT)
	mage._anim.play_once(SWINGS[which], SWING_TIME, 1.4)
	if trail == null and mage.staff_hand != null:
		trail = SwordTrail.attach(mage, mage.staff_hand)
	if trail != null:
		trail.swing(Elements.INFO[element]["color"].lightened(0.3) if element != "" else ARC_STEEL)
	Sound.at(mage.get_parent(), "cast_bolt", mage.global_position, -8.0, 0.6 + 0.15 * which)
	mage.get_tree().create_timer(HIT_AT, false).timeout.connect(func(): _strike(which, element))
	return true


## A shield bash: the shield thrust out in front, stunning what it meets for a moment.
## Returns true if it bashed (not while the last one rests, BASH_REST).
func bash() -> bool:
	if bashing or swinging or mage.dead or _since_bash < BASH_REST:
		return false
	_since_bash = 0.0
	bashing = true
	blocking = false
	_lesson("bash")
	mage._anim.play_once("Shield_Bash", BASH_TIME, 1.6)
	mage.get_tree().create_timer(BASH_HIT_AT, false).timeout.connect(_bash_hit)
	return true


## The shield connects: what is in front, within BASH_REACH and BASH_ARC, is stunned, hurt a
## little and shoved back.
func _bash_hit() -> void:
	if not is_instance_valid(mage) or mage.dead:
		return
	var facing: Vector3 = mage.facing()
	var hit := false
	for creature in mage.get_tree().get_nodes_in_group("creature"):
		if creature == mage or not creature is Node3D:
			continue
		var to: Vector3 = creature.global_position - mage.global_position
		to.y = 0.0
		if to.length() > BASH_REACH or (to.length() > 0.3 and rad_to_deg(facing.angle_to(to.normalized())) > BASH_ARC / 2.0):
			continue
		var status = creature.get_node_or_null("Status")
		if status != null:
			status.hit_tint = Status.TINTS["stunned"]
			status.hurt(BASH_DAMAGE)
			status.stun(BASH_STUN)
		if creature.has_method("apply_push"):
			creature.apply_push(to.normalized() * BASH_PUSH)
		hit = true
	# Run 227: its own sound, a heavy wooden thud with a ring of metal (louder when it meets something).
	Sound.at(mage.get_parent(), "bash", mage.global_position + Vector3.UP, BASH_DB if hit else BASH_DB - 6.0)
	if hit:
		SkeletonLook.hit_spark(mage, BLOCK_SPARK)
		mage.shaker.kick("beat")
		HitStop.hit(mage.get_tree(), false, HitStop.BASH_SECONDS)   # a short hold, so the bash lands with weight (run 242)


## E: charges the sword with the chosen seal's element, for CHARGES swings. Returns true if it did.
func charge() -> bool:
	if mage.dead:
		return false
	var book: Spellbook = mage.spellbook
	var recipe = book.chosen()["reading"]["recipe"]
	if not Seal.is_complete(recipe) or Seal.essence_count(recipe) == 0:
		mage.say("Nothing to charge the sword with: put an essence in slot %d (Q)." % (book.active + 1))
		return false
	if not book.unlimited:
		if book.mana < CHARGE_COST:
			mage.say("Charging the sword costs %d mana; you hold %d." % [CHARGE_COST, int(book.mana)])
			return false
		book.mana -= CHARGE_COST
	charge_element = Seal.element_of(recipe)
	charges_left = CHARGES
	var info: Dictionary = Elements.INFO[charge_element]
	_glow(info["color"])
	Sound.at(mage.get_parent(), "cast_burst", mage.global_position + Vector3.UP, -6.0, 1.3)
	mage.say("%s on the sword: the next %d swings." % [info["name"], CHARGES], 2.5)
	_lesson("charge")
	return true


## Tells the lessons the Knight did `action` (ui/tutorial.gd); a passed one says so with a chime.
func _lesson(action: String) -> void:
	var tutorial: Tutorial = mage._tutorial() if mage.has_method("_tutorial") else null
	var news := tutorial.did(action) if tutorial != null else ""
	if news != "":
		mage.say(news, 6.0)
		Sound.ui(mage, "chime_lesson", -4.0)


## The blade glows `color` (an unlit layer over the sword's own look: additive washed out in
## daylight), or stops (transparent).
func _glow(color: Color) -> void:
	var glow: StandardMaterial3D = null
	if color.a > 0.0:
		glow = StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.albedo_color = Color(color, BLADE_GLOW)
	for mesh in mage.staff_hand.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = glow


## The blade connects: everything in front, within REACH and ARC, is hit. A charged swing
## (`element`) that hits anything sets off a small burst of it there too; wider (FINISH_SCALE)
## if the swing felled something.
func _strike(which: int, element := "") -> void:
	if not is_instance_valid(mage) or mage.dead:
		return
	var facing: Vector3 = mage.facing()
	var hit := false
	var felled := false
	for creature in mage.get_tree().get_nodes_in_group("creature"):
		if creature == mage or not creature.has_method("hurt"):
			continue
		var to: Vector3 = creature.global_position - mage.global_position
		to.y = 0.0
		if to.length() > REACH or (to.length() > 0.3 and rad_to_deg(facing.angle_to(to.normalized())) > ARC / 2.0):
			continue
		var status = creature.get_node_or_null("Status")
		if status != null:
			status.hit_tint = STEEL
			status.hurt(DAMAGE[which])
			if creature.has_method("health_fraction") and creature.health_fraction() <= 0.0:
				felled = true
		if creature.has_method("apply_push"):
			creature.apply_push(to.normalized() * PUSH[which])
		hit = true
	if hit and element != "":
		last_burst = CHARGE_RADIUS * (FINISH_SCALE if felled else 1.0)
		Elements.infuse(mage, element, mage.global_position + facing * REACH * CHARGE_AHEAD + Vector3.UP * 0.5, last_burst, facing, true)


## True if the raised shield takes a hit from `from` (a creature, or a hex in flight): it must
## be up, and `from` in front of where the Knight looks, within BLOCK_ARC.
func blocks(from: Node) -> bool:
	if not blocking or not from is Node3D:
		return false
	var to: Vector3 = (from as Node3D).global_position - mage.global_position
	to.y = 0.0
	return to.length() < 0.3 or rad_to_deg(mage.facing().angle_to(to.normalized())) <= BLOCK_ARC / 2.0


## The shield took a hit: a jolt in the arm, sparks off the shield, a clang, a small shove back.
func on_block(from: Node) -> void:
	mage._anim.play_once("Block_Hit", 0.3, 1.5)
	flash_shield()
	SkeletonLook.hit_spark(mage, BLOCK_SPARK)
	Sound.at(mage.get_parent(), "hit", mage.global_position + Vector3.UP, -2.0, 1.6, 0.05)
	mage.shaker.kick("beat")
	var away: Vector3 = mage.global_position - (from as Node3D).global_position
	away.y = 0.0
	mage.apply_push(away.normalized() * BLOCK_SHOVE if away.length() > 0.01 else Vector3.ZERO)


## The shield flashes gold a moment (an unlit layer over it, fading), as it takes a hit (run 238).
var _flash_tween: Tween
func flash_shield() -> void:
	if SHIELD_FLASH <= 0.0:
		return
	var holder: Node = mage.find_child("handslot_l", true, false)
	if holder == null:
		return
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold.albedo_color = Color(BLOCK_SPARK, SHIELD_FLASH_ALPHA)
	var meshes := holder.find_children("*", "MeshInstance3D", true, false)
	for mesh in meshes:
		(mesh as MeshInstance3D).material_overlay = gold
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_tween = mage.create_tween()
	_flash_tween.tween_property(gold, "albedo_color:a", 0.0, SHIELD_FLASH)
	_flash_tween.tween_callback(func():
		for mesh in meshes:
			if is_instance_valid(mesh) and mesh.material_overlay == gold:
				mesh.material_overlay = null)
