extends Area3D
## A ward: a circle inscribed on the ground that waits. When a creature walks
## into it, it reports the intruder and spends a charge. After three charges
## (or `lifetime` seconds) it fades.
##
## Like the bolt, the ward does nothing by itself. The spell caster runs the
## spell's "when something enters" part each time it hears `triggered`.

signal triggered(intruder: Node3D)

const COLOR := Color(0.65, 0.55, 0.95)

var radius := 3.0        ## metres; set before adding the ward to the scene
var caster: Node         ## the mage who drew it; never counts as an intruder
var charges := 3
var lifetime := 60.0     ## seconds

var _seen: Array = []    ## creatures that already tripped this ward
var _beads: Array = []   ## one small light per remaining charge


func _ready() -> void:
	# Collision: a flat cylinder standing on the ground.
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.4
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 1.2
	add_child(collider)

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(COLOR.r, COLOR.g, COLOR.b, 0.95)

	# A faint filled disc so the watched area is easy to see on any floor.
	var fill_material: StandardMaterial3D = material.duplicate()
	fill_material.albedo_color = Color(COLOR.r, COLOR.g, COLOR.b, 0.16)
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.material = fill_material
	var disc_node := MeshInstance3D.new()
	disc_node.mesh = disc
	disc_node.position.y = 0.03
	disc_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc_node)

	# The drawn circle: two thin rings lying on the ground.
	for ring_radius in [radius, radius * 0.86]:
		var ring := TorusMesh.new()
		ring.inner_radius = ring_radius - 0.06
		ring.outer_radius = ring_radius + 0.06
		ring.rings = 64
		ring.ring_segments = 6
		ring.material = material
		var ring_node := MeshInstance3D.new()
		ring_node.mesh = ring
		ring_node.position.y = 0.06
		ring_node.scale.y = 0.3
		ring_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring_node)

	# One bead per charge, floating on the rim.
	for i in charges:
		var bead_mesh := SphereMesh.new()
		bead_mesh.radius = 0.13
		bead_mesh.height = 0.26
		bead_mesh.material = material
		var bead := MeshInstance3D.new()
		bead.mesh = bead_mesh
		var angle := TAU * i / charges
		bead.position = Vector3(cos(angle) * radius, 0.35, sin(angle) * radius)
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bead)
		_beads.append(bead)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	rotation.y += delta * 0.4  # slow turn so it reads as active
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if charges <= 0 or body == caster or body in _seen or not body.is_in_group("creature"):
		return
	_seen.append(body)
	charges -= 1
	_beads[charges].queue_free()
	triggered.emit(body)
	if charges <= 0:
		queue_free()
