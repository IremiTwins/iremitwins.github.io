class_name Knight
extends RefCounted
## The Knight (George's idea, via Nika, 2026-11-30; loop/CHARACTERS_PLAN.md section 3): a
## second hero, chosen on the title screen with C (Settings.hero). This first slice is the
## body and the sword: KayKit's Adventurers 2.0 Knight with a sword and a shield, moving as the
## mage does (the same shared animations), and a left click swings the sword instead of casting:
## three swings make a combo, the third the hardest. Seals are still there for a full surge
## (right click); the shield and seals that charge the sword come next.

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

var mage: CharacterBody3D    ## the player (it is still the player script; the knight is its body and sword)
var _combo := 0              ## which swing comes next, 0 to 2
var _since := 99.0           ## seconds since the last swing started
var swinging := false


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


## A left click: the next swing of the combo, if the last one is over. Returns true if it swung.
func swing() -> bool:
	if swinging or mage.dead:
		return false
	_combo = _combo + 1 if _since < SWING_TIME + COMBO_WINDOW and _combo < SWINGS.size() - 1 else 0
	if _since >= SWING_TIME + COMBO_WINDOW:
		_combo = 0
	_since = 0.0
	swinging = true
	var which := _combo
	mage._anim.play_once(SWINGS[which], SWING_TIME, 1.4)
	Sound.at(mage.get_parent(), "cast_bolt", mage.global_position, -8.0, 0.6 + 0.15 * which)
	mage.get_tree().create_timer(HIT_AT, false).timeout.connect(func(): _strike(which))
	return true


## The blade connects: everything in front, within REACH and ARC, is hit.
func _strike(which: int) -> void:
	if not is_instance_valid(mage) or mage.dead:
		return
	var facing: Vector3 = mage.facing()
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
		if creature.has_method("apply_push"):
			creature.apply_push(to.normalized() * PUSH[which])
