class_name HudSlots
extends RefCounted
## The HUD's seal slots, bottom left, split out of ui/hud.gd (loop run 130): each slot's seal
## as it was drawn, its number and cost, the flare round the chosen one after a change, the
## gold glow when a seal is written into one, and the note beside them while a seal fragment
## is near. The HUD calls update() each frame and draw() when it draws, passing itself for
## fonts, text, boxes and the parts list; where the slots are is the HUD's (slot_box).

const SLOT_SWITCH_TIME := 0.35  ## seconds the newly chosen slot flares after 1 to 5 or the wheel
const SEALED_TIME := 0.9        ## seconds a slot glows gold, with two rings spreading, after a seal is written into it
const EMPTY_RING := 0.3   ## how solid the dashed circle in an empty slot is (a seal waiting to be drawn)
const SHORT := Color(0.98, 0.52, 0.45)   ## a slot's cost while there is not enough mana for it
const FRAGMENT_SWITCH := "walk in to take it, or 1 to 5 for another slot"   ## under a near fragment's line

var shown_slot := -1                    ## the slot chosen last frame
var switch_age := SLOT_SWITCH_TIME      ## seconds since the chosen slot changed
var sealed_age := SEALED_TIME           ## seconds since a seal was written into sealed_slot
var sealed_slot := 0


## Each frame: the flares age, and a change of slot starts one.
func update(active: int, delta: float) -> void:
	switch_age += delta
	sealed_age += delta
	if active != shown_slot:
		switch_age = 0.0 if shown_slot >= 0 else SLOT_SWITCH_TIME
		shown_slot = active


## A seal was just written into `slot`: it glows gold for a moment.
func seal_flare(slot: int) -> void:
	sealed_slot = slot
	sealed_age = 0.0


## The seal slots: each seal as it was drawn, its number, its cost (red while there is not
## enough mana, and the seal dimmed), and a flare round the chosen one just after a change.
func draw(hud: Control, book: Spellbook) -> void:
	for i in book.slots.size():
		var slot: Dictionary = book.slots[i]
		var active: bool = i == book.active
		var box: Rect2 = hud.slot_box(i)
		var short: bool = slot["tree"] != null and not book.unlimited and slot["cost"] > book.mana
		hud.draw_rect(box, Color(0.05, 0.06, 0.1, 0.75 if active else 0.45))
		if slot["marks"].is_empty():   # nothing drawn yet: a faint dashed circle where a seal will go
			SealArt.dashed_circle(hud, box.get_center() + Vector2(0, 3.0), hud.ICON * 0.3, Color(hud.MUTED, EMPTY_RING * (1.6 if active else 1.0)), 1.5)
		else:
			SealArt.draw(hud, slot["marks"], slot["reading"], box.position, hud.ICON / InkReader.CANVAS, 0.3 if short else 0.55, book.slots)
		hud.draw_rect(box, Color(1, 1, 1, 0.95 if active else 0.3), false, 2.0 if active else 1.0)
		hud._text(box.position + Vector2(5.0, 15.0), str(i + 1), hud.LABEL_SIZE - 1, hud.INK if active else hud.MUTED)
		if slot["tree"] != null:
			var cost := str(slot["cost"])
			var width: float = hud._font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, hud.LABEL_SIZE - 1).x
			hud._text(box.end - Vector2(width + 5.0, 5.0), cost, hud.LABEL_SIZE - 1, SHORT if short else hud.INK if active else hud.MUTED)
	if switch_age < SLOT_SWITCH_TIME:
		var t := switch_age / SLOT_SWITCH_TIME
		hud.draw_rect(hud.slot_box(book.active).grow(2.0 + 7.0 * t), Color(1.0, 0.95, 0.75, 1.0 - t), false, 2.5)
	if sealed_age < SEALED_TIME and sealed_slot < book.slots.size():   # a seal just written: its slot glows gold
		var t := sealed_age / SEALED_TIME
		var box: Rect2 = hud.slot_box(sealed_slot)
		hud.draw_rect(box, Color(Title.GOLD, 0.35 * (1.0 - t)))
		for ring in 2:
			var grow := (t * 1.4 - ring * 0.25)
			if grow > 0.0 and grow < 1.0:
				hud.draw_rect(box.grow(3.0 + 14.0 * grow), Color(Title.GOLD, 0.9 * (1.0 - grow)), false, 3.0 - grow * 2.0)
	hud._part("seal slots", hud.slot_box(0).merge(hud.slot_box(book.slots.size() - 1)))


## With a seal fragment near (wave runs): the chosen slot glows in its colour, and a line
## beside the slots (left middle at `beside`) says what that slot would become, and that
## 1 to 5 picks another (FRAGMENT_SWITCH), so taking it is a choice.
func draw_fragment_hint(hud: Control, book: Spellbook, chosen_box: Rect2, beside: Vector2) -> void:
	var piece := Fragment.nearest(hud.get_tree(), hud._player.global_position)
	if piece == null:
		return
	var colour: Color = Seal.COLORS[piece.essence]
	var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 160.0)
	hud.draw_rect(chosen_box.grow(4.0), Color(0, 0, 0, 0.55), false, 5.0)
	hud.draw_rect(chosen_box.grow(4.0), Color(colour, pulse), false, 3.0)
	var line := piece.preview(book)
	var width := maxf(hud._font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, hud.LABEL_SIZE).x, hud._font.get_string_size(FRAGMENT_SWITCH, HORIZONTAL_ALIGNMENT_LEFT, -1, hud.LABEL_SIZE - 1).x)
	hud._box(Rect2(beside + Vector2(0.0, -22.0), Vector2(width + hud.LABEL_PAD.x * 2.0, 44.0)))
	hud._part("fragment note", Rect2(beside + Vector2(0.0, -22.0), Vector2(width + hud.LABEL_PAD.x * 2.0, 44.0)))
	hud._text(beside + Vector2(hud.LABEL_PAD.x, -4.0), line, hud.LABEL_SIZE, colour.lightened(0.45))
	hud._text(beside + Vector2(hud.LABEL_PAD.x, 15.0), FRAGMENT_SWITCH, hud.LABEL_SIZE - 1, hud.MUTED)
