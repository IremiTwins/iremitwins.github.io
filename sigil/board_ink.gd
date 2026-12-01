class_name BoardInk
extends RefCounted
## Ink mode on the board (freehand marks), split out of sigil/inscription.gd as BoardMouse is
## for pieces mode: a left drag draws a stroke that is read into a mark, a right click erases
## the mark nearest it, a stamp button puts its mark in or takes it out, and 1 to 5 chain
## another slot's seal. The board calls these with itself as `board`; how a stroke is read
## is InkReader's rule.


## A mouse button in ink mode: a stamp button, a stroke starting or ending, or an erase.
static func mouse(board: Control, event: InputEventMouseButton) -> void:
	var stamp: String = board._stamp_at(event.position)
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and stamp != "":
		toggle_stamp(board, stamp)
		return
	var p: Vector2 = BoardLayout.to_canvas(board, event.position)
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and BoardLayout.on_canvas(p):
			board._drawing = true
			board._stroke = [p]
		elif not event.pressed and board._drawing:
			board._drawing = false
			finish_stroke(board)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		erase_at(board, p)


## The mouse moved to `pointer` (canvas units): a stroke being drawn follows it.
static func follow(board: Control, pointer: Vector2) -> void:
	if board._drawing and pointer.distance_to(board._stroke[board._stroke.size() - 1]) >= 1.5:
		board._stroke.append(pointer)
		board.queue_redraw()


## Reads the stroke that was just drawn and adds it to the drawing.
static func finish_stroke(board: Control) -> void:
	var mark := InkReader.classify(board._stroke)
	board._settling = board._stroke.duplicate()
	board._settle_time = 0.7
	board._stroke = []
	if mark.is_empty():
		board.queue_redraw()
		return
	add_mark(board, mark)


## Chains another slot's seal into this one, where the mouse is.
static func stamp_token(board: Control, slot: int) -> void:
	if slot == board._slot:
		board._status = "A seal cannot hold itself. Chain one of the other slots."
		board.queue_redraw()
		return
	var at: Vector2 = board._pointer
	if not BoardLayout.on_canvas(at):
		at = Vector2(InkReader.CANVAS / 2.0, InkReader.CANVAS * 0.68)
	add_mark(board, InkReader.token(slot, at))


static func add_mark(board: Control, mark: Dictionary) -> void:
	board._remember()
	board._marks.append(mark)
	board._reread()
	# Say what the mark became, in terms of what it now means in the seal.
	board._status = SealPieces.ink_note(board._reading["roles"][mark["id"]], mark, board._reading["recipe"])


## Erases the mark nearest to `p` (canvas units), if one is close enough.
static func erase_at(board: Control, p: Vector2) -> void:
	var best := InkMarks.nearest_mark(board._marks, p)
	if best < 0:
		board._status = "Nothing to erase there. Right-click right on a mark."
		board.queue_redraw()
		return
	board._remember()
	board._marks.remove_at(best)
	board._status = "Erased."
	board._reread()


## A stamp button puts its mark into the drawing, or takes it out again.
static func toggle_stamp(board: Control, trait_name: String) -> void:
	if board._refuse_unknown(trait_name):
		return
	board._remember()
	var had: int = board._marks.size()
	board._marks = InkMarks.toggle_stamp(board._marks, board._reading["ring"], trait_name)
	var title: String = Seal.TRAITS[trait_name]["title"]
	board._status = ("%s: %s" % [title, Seal.TRAITS[trait_name]["text"]]) if board._marks.size() > had else "%s taken out." % title
	Sound.ui(board, "ui_click", -4.0)
	board._reread()
