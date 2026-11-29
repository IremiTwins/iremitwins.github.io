class_name RimLight
extends RefCounted
## A rim of light round the characters' edges, so the mage and the skeletons stand out from
## the trees and grass behind them. It is the standard material's own rim term (no second
## light and no extra pass, which the browser renderer would pay for per object), switched
## on in the models' shared materials, once; tinted copies made after it keep it.

const RIM := 0.55        ## how strong the rim is (0 = none, 1 = a bright outline)
const RIM_TINT := 0.35   ## its colour: 0 = the light's (warm sun), 1 = the model's own


## Switches the rim on in every standard material under `root` (shared, so once is enough).
static func apply(root: Node) -> void:
	if RIM <= 0.0:
		return
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface)
			if material is StandardMaterial3D and not material.rim_enabled and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				material.rim_enabled = true
				material.rim = RIM
				material.rim_tint = RIM_TINT
