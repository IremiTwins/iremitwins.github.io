class_name KnightShield
extends RefCounted
## The Knight's shield (run 250, out of player/knight.gd, which keeps when it is up and when a
## bash may start): what the raised shield turns away and what happens when it does (runs
## 151 and 238), and where a shield bash lands (run 211). Each takes the Knight
## (player/knight.gd); the hero is `k.mage`.

const BLOCK_ARC := 140.0     ## degrees across in front of the Knight that the raised shield covers
const BLOCK_SHOVE := 3.0     ## how hard a blocked hit still pushes the Knight back
const BLOCK_SPARK := Color(1.0, 0.82, 0.45)   ## the bits off the shield when it takes a hit (and when a bash lands)
const BASH_HIT_AT := 0.18     ## seconds into the bash that the shield connects
const BASH_REACH := 1.9       ## metres in front the shield reaches
const BASH_ARC := 100.0       ## degrees across in front that it covers
const BASH_STUN := 1.2        ## seconds what it hits stands stunned
const BASH_DAMAGE := 1
const BASH_PUSH := 4.0        ## how hard it shoves what it hits
const BASH_DB := -2.0         ## how loud the bash's thud is when it meets something (6 dB quieter when it meets nothing)
const SHIELD_FLASH := 0.35    ## seconds the shield flashes gold when it takes a hit (run 238; 0 = none)
const SHIELD_FLASH_ALPHA := 0.85   ## how solid the gold is at the flash's start


## True if the raised shield takes a hit from `from` (a creature, or a hex in flight): it must
## be up, and `from` in front of where the Knight looks, within BLOCK_ARC.
static func blocks(k: Knight, from: Node) -> bool:
	if not k.blocking or not from is Node3D:
		return false
	var to: Vector3 = (from as Node3D).global_position - k.mage.global_position
	to.y = 0.0
	return to.length() < 0.3 or rad_to_deg(k.mage.facing().angle_to(to.normalized())) <= BLOCK_ARC / 2.0


## The shield took a hit: a jolt in the arm, sparks off the shield, a clang, a small shove back.
static func on_block(k: Knight, from: Node) -> void:
	var mage := k.mage
	mage._anim.play_once("Block_Hit", 0.3, 1.5)
	flash(k)
	SkeletonLook.hit_spark(mage, BLOCK_SPARK)
	Sound.at(mage.get_parent(), "hit", mage.global_position + Vector3.UP, -2.0, 1.6, 0.05)
	mage.shaker.kick("beat")
	var away: Vector3 = mage.global_position - (from as Node3D).global_position
	away.y = 0.0
	mage.apply_push(away.normalized() * BLOCK_SHOVE if away.length() > 0.01 else Vector3.ZERO)


## The shield flashes gold a moment (an unlit layer over it, fading), as it takes a hit (run 238).
static func flash(k: Knight) -> void:
	if SHIELD_FLASH <= 0.0:
		return
	var holder: Node = k.mage.find_child("handslot_l", true, false)
	if holder == null:
		return
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold.albedo_color = Color(BLOCK_SPARK, SHIELD_FLASH_ALPHA)
	var meshes := holder.find_children("*", "MeshInstance3D", true, false)
	for mesh in meshes:
		(mesh as MeshInstance3D).material_overlay = gold
	if k.flash_tween != null:
		k.flash_tween.kill()
	k.flash_tween = k.mage.create_tween()
	k.flash_tween.tween_property(gold, "albedo_color:a", 0.0, SHIELD_FLASH)
	k.flash_tween.tween_callback(func():
		for mesh in meshes:
			if is_instance_valid(mesh) and mesh.material_overlay == gold:
				mesh.material_overlay = null)


## The bash connects: what is in front, within BASH_REACH and BASH_ARC, is stunned, hurt a
## little and shoved back.
static func bash_hit(k: Knight) -> void:
	var mage := k.mage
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
