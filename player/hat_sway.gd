class_name HatSway
extends Node3D
## The mage's hat sways a little as the mage runs (run 253): it leans back with speed, its
## tip swinging side to side with each stride, and springs upright again on stopping. The
## model's hat has no bone of its own (it is skinned to the head), so the hat is taken off
## the skin and hung from the head on a pivot at its brim, and this turns the pivot. The
## Knight has no hat, so it gets none of this.

const LEAN := 7.0            ## degrees the hat leans back at full running speed
const FLUTTER := 3.5         ## degrees its tip swings side to side at full running speed
const FLUTTER_RATE := 9.0    ## how fast it swings (radians a second: about the stride's beat)
const SPRING := 10.0         ## how quickly the sway follows the speed (higher: stiffer)
const BRIM_UP := 0.14        ## the pivot: this far above the hat's lowest point, metres in the model (its brim)
const HAT := "Mage_Hat"      ## the hat's mesh in the KayKit mage
const HEAD := "head"         ## the bone it is skinned to

var mage: CharacterBody3D
var pivot: Node3D            ## the hat hangs from this, at its brim, on the head
var lean := 0.0              ## degrees back, now (tests read it)
var flutter := 0.0           ## degrees to the side, now
var _clock := 0.0


## Hangs the hat of `mage`'s model from its head on a pivot. Returns null (nothing changed)
## if the model has no such hat.
static func attach(mage: CharacterBody3D, model: Node) -> HatSway:
	var hat := model.find_child(HAT, true, false) as MeshInstance3D
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if hat == null or skeleton == null or hat.skin == null or skeleton.find_bone(HEAD) < 0:
		return null
	var bind := Transform3D.IDENTITY
	for i in hat.skin.get_bind_count():
		if hat.skin.get_bind_name(i) == HEAD:
			bind = hat.skin.get_bind_pose(i)
	var box := hat.mesh.get_aabb()
	var brim := bind * Vector3(box.get_center().x, box.position.y + BRIM_UP, box.get_center().z)
	var on_head := BoneAttachment3D.new()
	on_head.name = "HatOnHead"
	on_head.bone_name = HEAD
	skeleton.add_child(on_head)
	var sway := HatSway.new()
	sway.name = "HatSway"
	sway.mage = mage
	sway.pivot = Node3D.new()
	sway.pivot.name = "HatPivot"
	sway.pivot.position = brim
	on_head.add_child(sway.pivot)
	hat.skin = null                 # no longer bent by the skeleton: it rides the pivot instead
	hat.skeleton = NodePath("")
	hat.reparent(sway.pivot, false)
	hat.transform = Transform3D(Basis.IDENTITY, -brim) * bind   # where the skin put it at rest
	on_head.add_child(sway)
	return sway


func _physics_process(delta: float) -> void:
	if mage == null or not is_instance_valid(mage):
		return
	var flat := Vector3(mage.velocity.x, 0.0, mage.velocity.z)
	var speed: float = clampf(flat.length() / maxf(mage.run_speed, 0.1), 0.0, 1.0)
	_clock += delta * FLUTTER_RATE * speed
	var follow := 1.0 - exp(-SPRING * delta)
	lean = lerpf(lean, LEAN * speed, follow)
	flutter = lerpf(flutter, FLUTTER * speed * sin(_clock), follow)
	# The turn is about the mage's own right (leaning back: the model faces its -z) and forward (side to side) axes,
	# taken into the head's space, so it reads the same whichever way the head is turned.
	var body: Basis = mage.visual.global_basis.orthonormalized() if mage.get("visual") != null else mage.global_basis.orthonormalized()
	var to_head: Basis = pivot.get_parent().global_basis.orthonormalized().inverse()
	var right: Vector3 = (to_head * body.x).normalized()
	var ahead: Vector3 = (to_head * body.z).normalized()
	pivot.basis = Basis(right, deg_to_rad(lean)) * Basis(ahead, deg_to_rad(flutter))
