extends CharacterBody3D
## A skeleton. There are two ways it behaves:
##
##   training (sandbox)  walks slowly toward the mage and stops a few steps
##                       away. It never attacks, and gets back up at its
##                       starting spot a few seconds after it falls.
##   hostile (waves)     runs at the mage and hits when it gets there. When it
##                       falls it stays down.
##
## Hostile skeletons come in kinds (KINDS below). The kinds differ in what
## hurts them and in how they fight, so no one seal answers all of them:
## most walk up and swing, hexers throw bolts from a distance, callers raise
## more skeletons, bursters blow up, and the Bone King slams the ground.
##
## Its states (wet, burning, frozen...) are kept by its Status child.

signal fell(skeleton: Node)

## Each kind: how tough, how fast, how hard it hits, how big, what colour, and its quirks.
##   immune       states it cannot be put in          armour   taken off every hit, unless it is frozen or stunned
##   burn_damage  what each burn tick does to it       hurt_by_water   a soaking hurts it
##   word         a line telling the mage about it the first time one appears
##   model        which skeleton model it wears (Minion if not given)
##   windup       seconds its attack takes to land (attack_windup if not given)
##   ranged       it keeps its distance and throws hexes       calls   it keeps its distance and raises this many skeletons at a time
##   weave        it runs in a zigzag                           bursts  it blows up when it reaches the mage, and when it falls
##   slam         it hits everything on the ground this far around it      heavy   shoves barely move it
const KINDS := {
	"training": {"health": 6, "speed": 1.0, "damage": 0, "size": 1.0, "tint": Color.WHITE},
	"minion": {"health": 3, "speed": 2.3, "damage": 1, "size": 1.0, "tint": Color.WHITE},
	"ember": {"health": 4, "speed": 2.6, "damage": 1, "size": 1.0, "tint": Color(1.25, 0.5, 0.3), "immune": ["burning"], "hurt_by_water": true,
		"word": "Ember skeletons do not burn. Water hurts them."},
	"frost": {"health": 5, "speed": 2.0, "damage": 1, "size": 1.05, "tint": Color(0.55, 0.85, 1.35), "immune": ["chilled", "frozen"], "burn_damage": 2,
		"word": "Frost skeletons cannot be frozen. Fire burns them twice as hard."},
	"brute": {"health": 9, "speed": 1.5, "damage": 2, "size": 1.35, "tint": Color(0.75, 0.75, 0.85), "armour": 1, "model": "Warrior",
		"word": "Brutes are armoured: weak hits bounce off. Stun or freeze one and its armour does not count."},
	"hexer": {"health": 3, "speed": 2.2, "damage": 1, "size": 1.0, "tint": Color.WHITE, "model": "Mage", "ranged": true, "windup": 0.7,
		"word": "Hexers throw bolts from far off. Step aside, or stand behind something solid."},
	"stalker": {"health": 2, "speed": 4.3, "damage": 1, "size": 0.95, "tint": Color.WHITE, "model": "Rogue", "weave": true, "windup": 0.35,
		"word": "Stalkers are fast and strike quickly. Slow them: ice, mud, a freeze."},
	"burster": {"health": 2, "speed": 3.3, "damage": 2, "size": 0.9, "tint": Color(0.65, 1.45, 0.4), "bursts": true, "windup": 0.8,
		"word": "Bursters blow up when they reach you, and when they fall. Drop them among the others."},
	"caller": {"health": 8, "speed": 1.8, "damage": 0, "size": 1.15, "tint": Color(1.0, 0.6, 1.5), "model": "Mage", "calls": 2, "windup": 1.2,
		"word": "A caller raises more skeletons for as long as it stands. Bring it down first."},
	"king": {"health": 30, "speed": 1.8, "damage": 3, "size": 2.2, "tint": Color(1.3, 1.0, 0.5), "model": "Warrior", "armour": 1, "slam": 4.5, "heavy": true, "windup": 1.1,
		"word": "The Bone King. When the ring appears, jump as it lands or get out of it."},
}

const MODELS := {
	"Mage": preload("res://characters/skeleton/Skeleton_Mage.glb"),
	"Rogue": preload("res://characters/skeleton/Skeleton_Rogue.glb"),
	"Warrior": preload("res://characters/skeleton/Skeleton_Warrior.glb"),
}
const HEX := preload("res://creatures/hex.gd")
const KEEP_NEAR := 8.0       ## hexers and callers back away when the mage is closer than this
const KEEP_FAR := 13.0       ## ...and come closer when the mage is further than this
const HEX_SPEED := 11.0      ## metres per second
const BURST_RADIUS := 3.2
const BONE_BURST := preload("res://creatures/bone_burst.gd")
const KNOCK_DISTANCE := 0.2  ## how far a hit jolts the body back from the mage, in metres (looks only)
const KNOCK_TIME := 0.18     ## seconds the jolt takes to settle
const CRUMBLE_DELAY := 0.75  ## seconds after falling before it comes apart into bones
const PROPS := ["Hat", "Hood", "Helmet"]   ## a kind's headgear (part names in the KayKit models) falls among its bones

@export var kind := "training"
@export var hostile := false         ## true: it attacks and stays down when it falls
@export var walk_speed := 1.0        ## metres per second
@export var stop_distance := 3.0     ## how close to the mage it comes
@export var health := 6              ## damage it can take before it falls
@export var respawn_delay := 6.0     ## seconds before it gets back up (training only)
@export var attack_reach := 1.7      ## it starts a swing when the mage is this close
@export var attack_windup := 0.5     ## seconds from starting a swing to it landing: time to get away or stop it
@export var attack_rest := 1.2       ## seconds between swings

@onready var visual: Node3D = $Visual
@onready var anim: AnimationPlayer = $Visual/Model/AnimationPlayer
@onready var status: Status = $Status

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var damage := 0       ## what its swing does
var armour := 0       ## taken off every hit it takes
var _spawn_position: Vector3
var _health_left: int
var _down := false
var _stagger := 0.0   ## seconds left of being knocked about (no walking)
var _immune_said := 0.0   ## seconds until "immune" may be shown over it again
var _swing := -1.0    ## seconds until the swing in progress lands (-1 = not swinging)
var _rest := 0.0      ## seconds until it may swing again
var bonus_health := 0 ## extra health, set by the wave before it appears
var _traits: Dictionary
var _burst_done := false
var _calls_left := 2  ## how many more times the Bone King raises help (at two thirds and one third health)
var _ring: MeshInstance3D   ## the warning ring of a slam in progress
var _weave := randf() * TAU
var _visual_home: Vector3   ## where the body sits when nothing has jolted it
var _knock: Tween


func _ready() -> void:
	_spawn_position = global_position
	_visual_home = visual.position
	var traits: Dictionary = KINDS[kind]
	_traits = traits
	if traits.has("model"):   # swap the plain skeleton for this kind's own model
		var plain := $Visual/Model
		var model: Node3D = MODELS[traits["model"]].instantiate()
		model.transform = plain.transform
		visual.remove_child(plain)
		plain.free()
		model.name = "Model"
		visual.add_child(model)
		anim = model.get_node("AnimationPlayer")
	if kind != "training":   # a training skeleton keeps whatever the level set
		health = traits["health"] + bonus_health
		walk_speed = traits["speed"]
		attack_windup = traits.get("windup", attack_windup)
	if traits.has("slam"):
		attack_reach = 3.0
		attack_rest = 2.2
	elif traits.has("ranged"):
		attack_rest = 2.6
	elif traits.has("calls"):
		attack_rest = 7.0
		_rest = 3.0
	damage = traits["damage"]
	armour = traits.get("armour", 0)
	status.immune = traits.get("immune", [])
	status.burn_damage = traits.get("burn_damage", 1)
	status.hurt_by_water = traits.get("hurt_by_water", false)
	scale = Vector3.ONE * traits["size"]
	_tint(traits["tint"])
	KindFx.attach(visual, kind)   # embers, frost or a glowing core: creatures/kind_fx.gd
	if hostile:
		stop_distance = 1.2
	_health_left = health
	for anim_name in ["Idle", "Walking_A", "Running_A"]:
		anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	anim.play("Idle")
	status.setup($Visual/Model)
	status.damaged.connect(hurt)
	status.shrugged_off.connect(func(_what):
		if _immune_said <= 0.0:   # say it once, not on every tick of a patch of flames
			_immune_said = 1.5
			_show_damage(-1))
	if hostile:   # it climbs out of the ground before it can do anything
		anim.play("Spawn_Ground")
		_stagger = 1.3


## Colours the model, keeping its texture (the colour multiplies it).
func _tint(color: Color) -> void:
	if color == Color.WHITE:
		return
	for mesh: MeshInstance3D in $Visual/Model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			if material is StandardMaterial3D:
				var tinted: StandardMaterial3D = material.duplicate()
				tinted.albedo_color = color
				mesh.set_surface_override_material(surface, tinted)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	_stagger = maxf(_stagger - delta, 0.0)
	var able := not _down and _stagger <= 0.0 and status.can_move()

	var wanted := Vector3.ZERO
	var target := get_tree().get_first_node_in_group("player") as Node3D
	_rest = maxf(_rest - delta, 0.0)
	_immune_said = maxf(_immune_said - delta, 0.0)
	if not able:
		_swing = -1.0   # knocked about, stunned or frozen: the attack is lost
		_clear_ring()
	if target != null and able:
		var to_target := target.global_position - global_position
		to_target.y = 0.0
		var distance := to_target.length()
		var keeps_away: bool = _traits.has("ranged") or _traits.has("calls")
		if _swing >= 0.0:
			# Mid-attack: it stands still. When the wind-up ends, the attack lands.
			_swing -= delta
			if _swing < 0.0:
				_rest = attack_rest
				_land_attack(target, to_target)
		elif hostile and _rest <= 0.0 and not target.get("dead") and _may_attack(distance):
			_start_attack()
		elif keeps_away and hostile:
			# Stay in a band around the mage: close in when far, back off when near.
			if distance > KEEP_FAR:
				wanted = to_target.normalized() * walk_speed * status.speed_factor()
			elif distance < KEEP_NEAR:
				wanted = -to_target.normalized() * walk_speed * 0.8 * status.speed_factor()
		elif distance > stop_distance:
			var heading := to_target.normalized()
			if _traits.has("weave") and distance > 3.0:   # a zigzag: harder to hit with a straight bolt
				_weave += delta * 4.0
				heading = heading.rotated(Vector3.UP, sin(_weave) * 0.8)
			wanted = heading * walk_speed * status.speed_factor()
		if distance > 0.1:  # always face the mage
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-to_target.x, -to_target.z), 6.0 * delta)

	# Grip: how fast it can change its own speed. Low while staggered, almost none on ice.
	var grip := 10.0 if able else 4.0
	if status.on_ice > 0.0:
		grip = 0.6
	if is_on_floor() or wanted != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, wanted.x, grip * delta)
		velocity.z = move_toward(velocity.z, wanted.z, grip * delta)
	move_and_slide()

	anim.speed_scale = 0.0 if status.frozen > 0.0 else status.speed_factor()  # frozen: stopped mid-pose
	if able and _swing < 0.0 and not anim.current_animation.contains("Attack") and not anim.current_animation.contains("Spellcast"):
		var moving := Vector2(velocity.x, velocity.z).length() > 0.2
		var target_anim := ("Running_A" if hostile else "Walking_A") if moving else "Idle"
		if anim.current_animation != target_anim:
			anim.play(target_anim, 0.2)

	if global_position.y < -20.0:  # shoved off the world
		if hostile:   # back to where it came from, as hurt as it was
			global_position = _spawn_position
			velocity = Vector3.ZERO
		else:
			_respawn()


# --- Attacks ----------------------------------------------------------------------

## Whether this kind would start its attack with the mage this far away.
func _may_attack(distance: float) -> bool:
	if _traits.has("ranged"):
		return distance < 18.0
	if _traits.has("calls"):
		var waves := get_tree().get_first_node_in_group("waves")
		return waves != null and waves.has_room()
	if _traits.has("bursts"):
		return distance < 2.0
	return damage > 0 and distance < attack_reach


func _start_attack() -> void:
	_swing = attack_windup
	if _traits.has("ranged"):
		anim.play("Spellcast_Shoot", 0.05, 1.3)
	elif _traits.has("calls"):
		anim.play("Spellcast_Summon", 0.05)
	elif _traits.has("bursts"):
		anim.play("Hit_B", 0.05)
		_flash_fuse()
	elif _traits.has("slam"):
		anim.play("2H_Melee_Attack_Chop", 0.05, 1.0)
		_show_ring(_traits["slam"])
	else:
		anim.play("1H_Melee_Attack_Chop", 0.05, 1.6)


## The wind-up is over: the attack happens now.
func _land_attack(target: Node3D, to_target: Vector3) -> void:
	if _traits.has("ranged"):
		var hex := HEX.new()
		var from := global_position + Vector3.UP * 1.3 * scale.y
		hex.velocity = (target.global_position + Vector3.UP * 0.9 - from).normalized() * HEX_SPEED
		hex.damage = damage
		Elements.place(get_parent(), hex, from)
		Sound.at(get_parent(), "cast_bolt", from, -6.0, 0.7)
	elif _traits.has("calls"):
		for i in int(_traits["calls"]):
			var beside := global_position + Vector3(randf_range(-2.5, 2.5), 0.0, randf_range(-2.5, 2.5))
			get_tree().call_group("waves", "summon", "minion", beside)
		Sound.at(get_parent(), "earth", global_position, -4.0, 1.3)
	elif _traits.has("bursts"):
		burst()
	elif _traits.has("slam"):
		var reach: float = _traits["slam"]
		_clear_ring()
		Elements._show_burst(get_parent(), "earth", global_position + Vector3.UP * 0.3, reach)
		# The shock runs along the ground: a mage in the air is spared.
		if to_target.length() < reach and target.is_on_floor() and target.has_method("hurt"):
			target.hurt(damage, self)
			target.apply_push(to_target.normalized() * 7.0 + Vector3.UP * 4.0)
	elif to_target.length() < attack_reach + 0.5 and target.has_method("hurt"):
		target.hurt(damage, self)


## Blows up: hurts the mage and every creature close by. A burster does this once, then is gone.
func burst() -> void:
	if _burst_done:
		return
	_burst_done = true
	var center := global_position + Vector3.UP * 0.6
	Elements._show_burst(get_parent(), "fire", center, BURST_RADIUS)
	for creature in get_tree().get_nodes_in_group("creature"):
		if creature == self or creature.global_position.distance_to(global_position) > BURST_RADIUS:
			continue
		if creature.is_in_group("player"):
			creature.hurt(damage, self)
		elif creature.get("status") != null:
			creature.status.hurt(3)
			creature.apply_push((creature.global_position - global_position).normalized() * 6.0 + Vector3.UP * 3.0)
	if not _down:
		_health_left = 0
		_fall()


## A burster about to blow: it blinks bright.
func _flash_fuse() -> void:
	var tween := create_tween().set_loops(4)
	tween.tween_property(visual, "scale", Vector3.ONE * 1.25, 0.1)
	tween.tween_property(visual, "scale", Vector3.ONE, 0.1)


## A red ring on the ground that fills in as the slam comes: everything inside it is about to be hit.
func _show_ring(reach: float) -> void:
	_clear_ring()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.2, 0.1, 0.12)
	var disc := CylinderMesh.new()
	disc.top_radius = reach / scale.x   # the skeleton is scaled up, and the ring with it
	disc.bottom_radius = disc.top_radius
	disc.height = 0.02
	disc.material = material
	_ring = MeshInstance3D.new()
	_ring.mesh = disc
	_ring.position.y = 0.06
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	create_tween().tween_property(material, "albedo_color:a", 0.6, attack_windup)


func _clear_ring() -> void:
	if _ring != null:
		_ring.queue_free()
		_ring = null


## Shoves the skeleton. Called by spells.
func apply_push(impulse: Vector3) -> void:
	if _traits.get("heavy", false):   # too big to throw about
		velocity += impulse * 0.2
		return
	velocity += impulse
	_stagger = maxf(_stagger, 0.8)


## Takes damage. Called by its Status whenever an essence hurts it.
func hurt(amount: int = 1) -> void:
	if _down:
		return
	# Armour takes the edge off every hit, unless the skeleton cannot defend itself.
	if armour > 0 and status.frozen <= 0.0 and status.stunned <= 0.0:
		amount -= armour
		if amount <= 0:
			_show_damage(0)
			Sound.at(get_parent(), "hit", global_position + Vector3.UP, -6.0, 1.9, 0.1)
			return
	_health_left -= amount
	_show_damage(amount)
	status.flash()
	_jolt()
	# Hurting things fills the mage's surge; finishing one off fills it more.
	get_tree().call_group("player", "gain_surge", 0.03 * amount + (0.05 if _health_left <= 0 else 0.0))
	get_tree().call_group("player", "landed_hit", amount)
	Sound.at(get_parent(), "hit", global_position + Vector3.UP, -2.0, 1.0, 0.15)
	if _health_left <= 0:
		_fall()
		return
	# The Bone King raises help when it is down to two thirds, and again at one third.
	if _traits.has("slam") and _calls_left > 0 and _health_left * 3 <= health * _calls_left:
		_calls_left -= 1
		for i in 3:
			get_tree().call_group("waves", "summon", "minion", global_position + Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0)))
	if status.frozen <= 0.0 and _swing < 0.0 and not _traits.get("heavy", false):
		anim.play("Hit_A", 0.05)


func _fall() -> void:
	_down = true
	status.clear()
	anim.speed_scale = 1.0
	anim.play("Death_A", 0.05)
	Sound.at(get_parent(), "bones", global_position + Vector3.UP * 0.5)
	remove_from_group("creature")  # wards and spells ignore it while it is down
	collision_layer = 0             # nothing bumps into it, but it still rests on the floor
	velocity.x = 0.0
	velocity.z = 0.0
	_swing = -1.0
	_clear_ring()
	fell.emit(self)
	get_tree().create_timer(CRUMBLE_DELAY, false).timeout.connect(_crumble)
	if _traits.has("bursts") and not _burst_done:   # a fallen burster goes off a moment later
		await get_tree().create_timer(0.45, false).timeout
		burst()
	if hostile:   # it stays down, and the bones are cleared away after a while
		await get_tree().create_timer(3.0, false).timeout
		queue_free()
		return
	await get_tree().create_timer(respawn_delay, false).timeout
	_respawn()


func _respawn() -> void:
	global_position = _spawn_position
	velocity = Vector3.ZERO
	_health_left = health
	_down = false
	_stagger = 0.0
	visual.visible = true
	status.clear()
	collision_layer = 1
	add_to_group("creature")
	anim.play("Idle", 0.2)


## A hit jolts the body back from the mage and it settles again (looks only: the
## skeleton itself does not move).
func _jolt() -> void:
	var target := get_tree().get_first_node_in_group("player") as Node3D
	if target == null or _traits.get("heavy", false):
		return
	var away := global_position - target.global_position
	away.y = 0.0
	if away.length() < 0.01:
		return
	if _knock != null:
		_knock.kill()
	visual.position = _visual_home + global_basis.inverse() * (away.normalized() * KNOCK_DISTANCE)
	_knock = create_tween()
	_knock.tween_property(visual, "position", _visual_home, KNOCK_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Fallen: the body comes apart into bones that scatter and sink (bone_burst.gd).
func _crumble() -> void:
	if not _down or not is_inside_tree():
		return
	visual.visible = false
	var bones := BONE_BURST.new()
	bones.tint = _traits["tint"]
	bones.size = scale.x
	var prop := _headgear()
	if prop != null:   # the brute's helmet, the hexer's hat, the stalker's hood
		bones.prop_mesh = prop.mesh
		bones.prop_material = prop.get_active_material(0)
		bones.prop_start = prop.global_transform
	Elements.place(get_parent(), bones, global_position)


## The part of this kind's model worn on the head, or null for a plain skeleton.
func _headgear() -> MeshInstance3D:
	for part in visual.find_children("*", "MeshInstance3D", true, false):
		if PROPS.any(func(word): return String(part.name).ends_with("_" + word)):
			return part
	return null


## A number that floats up from the skeleton and fades: how much that hit took.
func _show_damage(amount: int) -> void:
	var number := Label3D.new()
	number.text = str(amount) if amount > 0 else "blocked" if amount == 0 else "immune"
	number.font_size = 96
	number.pixel_size = (0.005 + 0.0015 * mini(amount, 4)) if amount > 0 else 0.004   # bigger hits, bigger numbers
	number.outline_size = 24
	number.modulate = Color(0.7, 0.72, 0.78) if amount <= 0 else Color(1.0, 0.9, 0.35) if amount < 3 else Color(1.0, 0.45, 0.25)
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	number.position = position + Vector3(randf_range(-0.3, 0.3), 1.9, randf_range(-0.3, 0.3))
	get_parent().add_child(number)
	var tween := number.create_tween().set_parallel()
	tween.tween_property(number, "position:y", number.position.y + 1.1, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(number, "modulate:a", 0.0, 0.35).set_delay(0.45)
	tween.tween_property(number, "outline_modulate:a", 0.0, 0.35).set_delay(0.45)
	tween.chain().tween_callback(number.queue_free)


# --- Health ---------------------------------------------------------------------

## How much health is left, from 0 to 1. The HUD draws a bar over the skeleton from this.
func health_fraction() -> float:
	return clampf(float(_health_left) / health, 0.0, 1.0)


## Where the health bar goes: just over its head.
func bar_position() -> Vector3:
	return global_position + Vector3.UP * 1.85 * scale.y


## The colour of its health bar: its kind's colour, so the kinds can be told apart at a glance.
func bar_color() -> Color:
	var tint: Color = KINDS[kind]["tint"]
	return Color(0.88, 0.22, 0.2) if tint == Color.WHITE else Color(minf(tint.r, 1.0), minf(tint.g, 1.0), minf(tint.b, 1.0))
