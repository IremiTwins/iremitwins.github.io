class_name Title
extends RefCounted
## The title screen: the game's name, the mage standing in the forest behind it,
## and a card with a picture for each way to play. The overlay (ui/overlay.gd)
## shows it and takes the pick; this file only lays it out, draws it and frames
## the scene behind it.

const NAME := "Little Big Wizard"
const TAGLINE := "Spells are seals you draw. Stack them as big as you dare."
const FOOTER := "1 or 2, or click.     C: %s.     F1 brings this menu back."   ## %s: who C changes to
const HERO_KEY := KEY_C
## What the footer says C does, for each hero you are playing now.
const HERO_SWITCH := {"mage": "play as the Knight", "knight": "play as the Mage"}


## The footer, with what C would change to.
static func footer() -> String:
	return FOOTER % HERO_SWITCH[Settings.hero]
const CARDS := [
	{"id": "waves", "title": "Waves", "picture": preload("res://ui/menu/waves.jpg"),
		"text": "Skeletons attack in waves. Clear one, pick a scroll or a boon. How far can you get?"},
	{"id": "sandbox", "title": "Sandbox", "picture": preload("res://ui/menu/sandbox.jpg"),
		"text": "Nothing fights back and every word is unlocked. Lessons and skeletons to try seals on."},
]

# Layout, in the 1280x720 canvas (the site's 960x540 frame shows it at 0.75).
const LEFT := 64.0             ## left edge of the name and the cards
const NAME_Y := 128.0          ## baseline of the name
const NAME_SIZE := 64
const TAGLINE_SIZE := 20
const TAGLINE_GAP := 40.0     ## from the name's baseline down to the tagline's (clear of the name's descenders)
const CARD_TOP := 200.0
const CARD_WIDTH := 300.0
const CARD_GAP := 24.0
const PICTURE_HEIGHT := 169.0  ## 16:9 over the card's width
const CARD_HEIGHT := 320.0
const TITLE_SIZE := 26
const TEXT_SIZE := 17
const FOOTER_SIZE := 17
const HOVER_LIFT := 6.0        ## how far a card rises under the mouse
const BEST_FORMAT := "best: wave %d"   ## on the Waves card, right of its name, once a run has been played
const BLENDS_FORMAT := "blends: %d of %d"   ## under it: the blends ever cast in wave runs
const BEST_SIZE := 15

# Colours.
const INK := Color(0.95, 0.95, 0.97)
const MUTED := Color(0.78, 0.8, 0.86)
const GOLD := Color(1.0, 0.82, 0.4)
const EDGE := Color(0.55, 0.75, 1.0, 0.7)
const CARD := Color(0.07, 0.08, 0.13, 0.92)
const SHADE := Color(0.02, 0.03, 0.06)
const SHADE_LEFT := 0.86       ## how dark the left side is (behind the words)
const SHADE_RIGHT := 0.0       ## and the right side (the mage)
const SHADE_FADE := 220.0      ## pixels over which the shade fades out, right of the cards

# The camera behind the menu: in front of the mage, a little to the side, looking
# back at them, aimed to their left so they stand in the right half of the screen.
const CAM_DISTANCE := 3.6      ## metres in front of the mage
const CAM_HEIGHT := 1.35       ## metres above their feet
const CAM_SIDE := 1.4          ## metres to the mage's right, for a three-quarter view
const CAM_AIM_SHIFT := 1.45    ## metres to the left of the mage the camera aims at
const CAM_AIM_HEIGHT := 1.05
const CAM_FOV := 52.0
const KEY_LIGHT := 0.9         ## a soft warm light from the camera's side, so the mage's face reads (0 = none)
const KEY_LIGHT_COLOR := Color(1.0, 0.9, 0.75)
## Grass this close to the title camera (metres, along the ground) is hidden while the menu
## is up, so no blade stands in front of the lens. Picking a mode reloads the level.
const CLEAR_NEAR := 3.2


static func card(i: int) -> Rect2:
	return Rect2(LEFT + i * (CARD_WIDTH + CARD_GAP), CARD_TOP, CARD_WIDTH, CARD_HEIGHT)


static func footer_y() -> float:
	return CARD_TOP + CARD_HEIGHT + 44.0


## Where a card's text goes, and how tall it comes out (tests check it fits the card).
static func text_rect(i: int) -> Rect2:
	var box := card(i)
	var top := box.position.y + PICTURE_HEIGHT + 64.0
	return Rect2(box.position.x + 18.0, top, box.size.x - 36.0, box.end.y - top - 10.0)


static func text_height(font: Font, text: String) -> float:
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, CARD_WIDTH - 36.0, TEXT_SIZE).y


## Sets the scene behind the menu: a camera on the mage, the HUD out of the way,
## and the mage breathing while the world is paused.
static func stage(tree: SceneTree) -> void:
	var hud := tree.get_first_node_in_group("hud")
	if hud != null:
		hud.get_parent().visible = false
	var player := tree.get_first_node_in_group("player") as Node3D
	if player == null or not player.has_node("Visual"):
		return
	# The menu comes up on the level's first frame, before the mage has dropped onto the
	# ground: set them down on it, standing at rest.
	var ground = Elements.ground_below(player, player.global_position + Vector3.UP * 2.0)
	if ground != null:
		player.global_position = ground
	var visual: Node3D = player.get_node("Visual")
	var facing := -visual.global_basis.z
	facing.y = 0.0
	facing = facing.normalized() if facing.length() > 0.01 else Vector3.FORWARD
	var right := facing.cross(Vector3.UP)
	var feet := player.global_position
	var cam := Camera3D.new()
	cam.name = "TitleCamera"
	cam.fov = CAM_FOV
	player.get_parent().add_child(cam)
	cam.global_position = feet + facing * CAM_DISTANCE + Vector3.UP * CAM_HEIGHT - right * CAM_SIDE
	var look := (feet - cam.global_position)
	look.y = 0.0
	var cam_right := look.normalized().cross(Vector3.UP)
	cam.look_at(feet + Vector3.UP * CAM_AIM_HEIGHT - cam_right * CAM_AIM_SHIFT)
	cam.make_current()
	clear_near(tree, cam.global_position)
	if KEY_LIGHT > 0.0:
		var light := OmniLight3D.new()
		light.name = "TitleLight"
		light.light_color = KEY_LIGHT_COLOR
		light.light_energy = KEY_LIGHT
		light.omni_range = CAM_DISTANCE * 2.2
		light.shadow_enabled = false
		player.get_parent().add_child(light)
		light.global_position = cam.global_position + Vector3.UP * 0.8 + cam.global_basis.x * 0.6
	var anim = player.get("anim")
	if anim is AnimationPlayer:
		anim.process_mode = Node.PROCESS_MODE_ALWAYS
		anim.speed_scale = 1.0
		anim.play("Idle", 0.0)


## Hides the grass within CLEAR_NEAR of `point` (shrinks those copies to nothing).
## Returns how many were hidden.
static func clear_near(tree: SceneTree, point: Vector3) -> int:
	var hidden := 0
	for node in tree.root.find_children("Grass*", "MultiMeshInstance3D", true, false):
		var many: MultiMesh = node.multimesh
		for i in many.instance_count:
			var place: Transform3D = node.global_transform * many.get_instance_transform(i)
			if Vector2(place.origin.x - point.x, place.origin.z - point.z).length() < CLEAR_NEAR:
				many.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), many.get_instance_transform(i).origin))
				hidden += 1
	return hidden


## Where text drawn with its baseline at `at` lies, for the parts list.
static func text_box(at: Vector2, text: String, font_size: int) -> Rect2:
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return Rect2(at.x, at.y - font_size * 0.95, width, font_size * 1.25)


## Draws the title screen. `parts` gets [name, Rect2] for each thing drawn and `clipped` any
## text too big for its place (the overlay passes its own lists; tests/test_screens.gd reads them).
static func draw(c: CanvasItem, size: Vector2, mouse: Vector2, parts := [], clipped := []) -> void:
	draw_backdrop(c, size, parts)
	var font := ThemeDB.fallback_font
	# The cards.
	for i in CARDS.size():
		var entry: Dictionary = CARDS[i]
		var box := card(i)
		var hover := box.has_point(mouse)
		var lift := Vector2(0, -HOVER_LIFT if hover else 0.0)
		box.position += lift
		c.draw_rect(Rect2(box.position + Vector2(0, 8), box.size), Color(0, 0, 0, 0.35))   # shadow
		c.draw_rect(box, CARD)
		parts.append([entry["title"] + " card", box])
		var picture: Texture2D = entry["picture"]
		var pic := Rect2(box.position, Vector2(box.size.x, PICTURE_HEIGHT))
		parts.append([entry["title"] + " picture", pic])
		if picture != null:
			c.draw_texture_rect(picture, pic, false, Color.WHITE if hover else Color(0.86, 0.86, 0.86))
		c.draw_line(pic.position + Vector2(0, pic.size.y), pic.end, GOLD if hover else EDGE, 2.0)
		# The key to press, in a disc on the picture's corner.
		var disc := pic.position + Vector2(24, 24)
		c.draw_circle(disc, 15.0, Color(SHADE, 0.85))
		c.draw_arc(disc, 15.0, 0.0, TAU, 32, GOLD, 2.0, true)
		var digit := str(i + 1)
		var dw := font.get_string_size(digit, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		c.draw_string(font, disc + Vector2(-dw / 2.0, 6.5), digit, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
		c.draw_string(font, Vector2(box.position.x + 18.0, pic.end.y + 40.0), entry["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, GOLD if hover else INK)
		parts.append([entry["title"] + " title", text_box(Vector2(box.position.x + 18.0, pic.end.y + 40.0), entry["title"], TITLE_SIZE)])
		if i == 0 and Records.best() > 0:   # the Waves card: the furthest wave ever reached
			var record := BEST_FORMAT % Records.best()
			var rw := font.get_string_size(record, HORIZONTAL_ALIGNMENT_LEFT, -1, BEST_SIZE).x
			c.draw_string(font, Vector2(box.end.x - 18.0 - rw, pic.end.y + 30.0), record, HORIZONTAL_ALIGNMENT_LEFT, -1, BEST_SIZE, GOLD)
			parts.append(["best wave", text_box(Vector2(box.end.x - 18.0 - rw, pic.end.y + 30.0), record, BEST_SIZE)])
			var found := BLENDS_FORMAT % [Records.blends.size(), Elements.BLENDS.size()]
			var fw := font.get_string_size(found, HORIZONTAL_ALIGNMENT_LEFT, -1, BEST_SIZE - 2).x
			c.draw_string(font, Vector2(box.end.x - 18.0 - fw, pic.end.y + 47.0), found, HORIZONTAL_ALIGNMENT_LEFT, -1, BEST_SIZE - 2, MUTED)
			parts.append(["blends found", text_box(Vector2(box.end.x - 18.0 - fw, pic.end.y + 47.0), found, BEST_SIZE - 2)])
		var text := text_rect(i)
		c.draw_multiline_string(font, text.position + lift + Vector2(0, TEXT_SIZE), entry["text"], HORIZONTAL_ALIGNMENT_LEFT, text.size.x, TEXT_SIZE, -1, MUTED)
		var tall := text_height(font, entry["text"])
		parts.append([entry["title"] + " text", Rect2(text.position + lift, Vector2(text.size.x, tall))])
		if tall > text.size.y:
			clipped.append(entry["title"] + " text")
		c.draw_rect(box, GOLD if hover else EDGE, false, 3.0 if hover else 1.5)
	c.draw_string(font, Vector2(LEFT + 2.0, footer_y()), footer(), HORIZONTAL_ALIGNMENT_LEFT, -1, FOOTER_SIZE, MUTED)
	parts.append(["footer", text_box(Vector2(LEFT + 2.0, footer_y()), footer(), FOOTER_SIZE)])
	Settings.draw_button(c, mouse, parts)
	Grimoire.draw_button(c, mouse, parts)


## The shade over the left and the name: everything but the cards (the settings panel
## is drawn over this too).
static func draw_backdrop(c: CanvasItem, size: Vector2, parts := []) -> void:
	var font := ThemeDB.fallback_font
	# Shade the left, where the words are, and leave the mage in the light.
	var mid := LEFT * 2.0 + CARD_WIDTH * 2.0 + CARD_GAP
	var dark := Color(SHADE, SHADE_LEFT)
	var half := Color(SHADE, SHADE_LEFT * 0.65)
	var clear := Color(SHADE, SHADE_RIGHT)
	var fade := minf(mid + SHADE_FADE, size.x)
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(mid, 0), Vector2(mid, size.y), Vector2(0, size.y)]), PackedColorArray([dark, half, half, dark]))
	c.draw_polygon(PackedVector2Array([Vector2(mid, 0), Vector2(fade, 0), Vector2(fade, size.y), Vector2(mid, size.y)]), PackedColorArray([half, clear, clear, half]))
	if fade < size.x:
		c.draw_rect(Rect2(fade, 0, size.x - fade, size.y), clear)
	# The name.
	c.draw_string_outline(font, Vector2(LEFT, NAME_Y), NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, 12, Color(0.12, 0.06, 0.02, 0.9))
	c.draw_string(font, Vector2(LEFT, NAME_Y), NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, GOLD)
	c.draw_string(font, Vector2(LEFT + 2.0, NAME_Y + TAGLINE_GAP), TAGLINE, HORIZONTAL_ALIGNMENT_LEFT, -1, TAGLINE_SIZE, MUTED)
	parts.append(["name", text_box(Vector2(LEFT, NAME_Y), NAME, NAME_SIZE)])
	parts.append(["tagline", text_box(Vector2(LEFT + 2.0, NAME_Y + TAGLINE_GAP), TAGLINE, TAGLINE_SIZE)])
