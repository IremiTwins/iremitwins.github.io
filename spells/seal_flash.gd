extends Sprite3D
## The seal, glowing in the air for a moment as its spell is cast.
## Purely for show: it ties what was drawn to what happens.
##
## The ink is drawn into a small off-screen picture (a SubViewport), and
## that picture is shown on this sprite.

const PICTURE_SIZE := 256

var marks: Array = []          ## the seal's ink; set before adding to the scene
var reading: Dictionary = {}   ## what InkReader.read(marks) returned
var slots: Array = []          ## the spellbook's slots, so chained seals show inside it


func _ready() -> void:
	var picture := SubViewport.new()
	picture.size = Vector2i(PICTURE_SIZE, PICTURE_SIZE)
	picture.transparent_bg = true
	picture.disable_3d = true
	picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(picture)
	var canvas := Control.new()
	canvas.draw.connect(func(): SealArt.draw(canvas, marks, reading, Vector2.ZERO, PICTURE_SIZE / InkReader.CANVAS, 2.6, slots))
	picture.add_child(canvas)

	texture = picture.get_texture()
	pixel_size = 2.2 / PICTURE_SIZE   # the whole canvas is 2.2 m across
	shaded = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Grow a little and fade out.
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector3.ONE * 1.15, 0.7).from(Vector3.ONE * 0.7)
	tween.tween_property(self, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
