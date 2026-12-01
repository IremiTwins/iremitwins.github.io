class_name BoardMouse
extends RefCounted
## Pieces mode on the board, split out of sigil/inscription.gd: what a click, a drag or a
## right click does (pick up a piece from a side column and drop it in, turn a line by
## dragging it, take a piece out), and which side-column piece is under the mouse. The
## board calls these with itself as `board`; what a piece may add is SealPieces' rule.


## Adds one piece to the seal. `at` is where it was dropped on the canvas (null if it was only clicked).
## What a piece may add is decided by SealPieces; this only checks scrolls and updates the board.
static func add_piece(board: Control, kind: String, value = null, at = null) -> void:
	if board._refuse_unknown(value if kind in ["essence", "stamp"] else kind):
		return
	var before: Dictionary = board._recipe.duplicate(true)
	var aim = board._angle_at(at) if kind == "arrow" and at != null and at.distance_to(board._seal_center()) > 40.0 else null
	board._status = SealPieces.add(board._recipe, kind, value, aim, board._slot)
	if board._recipe == before:
		Sound.ui(board, "ui_error", -8.0)
		board.queue_redraw()
		return
	Sound.ui(board, "ui_click", -4.0)
	board._history.append(board._marks.duplicate(true))
	board._relay()


## Takes one piece of a kind out of the seal (the last one added).
static func remove_piece(board: Control, kind: String, value = null, index := -1) -> void:
	if not SealPieces.remove(board._recipe, kind, value, index):
		board._status = "There is none of that in the seal."
		board.queue_redraw()
		return
	board._history.append(board._marks.duplicate(true))
	board._status = "Taken out."
	Sound.ui(board, "ui_click", -6.0, 0.75)
	board._relay()


## Pieces mode, right click on the circle: takes out the piece under the mouse.
static func remove_mark_at(board: Control, p: Vector2) -> void:
	var i := InkMarks.nearest_mark(board._marks, p)
	if i < 0:
		board._status = "Nothing to take out there. Right-click right on a piece."
		board.queue_redraw()
		return
	var piece := SealPieces.piece_of(board._marks, board._reading["roles"], i)
	if piece["kind"] == "ring":
		board._status = "The circle stays. X clears everything in it."
		board.queue_redraw()
	elif piece["kind"] == "":
		# Something drawn by hand that means nothing: tidying the seal drops it.
		board._history.append(board._marks.duplicate(true))
		board._status = "Taken out."
		board._relay()
	else:
		remove_piece(board, piece["kind"], piece["value"], piece["index"])


## Turns the line being dragged to follow the mouse.
static func turn_grabbed(board: Control, p: Vector2) -> void:
	var d: Vector2 = p - board._seal_center()
	if d.length() < 20.0:
		return
	var list: Array = board._recipe[board._grab["list"]]
	if board._grab["i"] >= list.size():
		return
	# A line out points at the mouse. A row runs past the centre, so its middle follows the mouse instead.
	var angle: float = board._angle_at(p) if board._grab["list"] == "arrows" else wrapf(snappedf(rad_to_deg(atan2(-d.y, -d.x)), board.AIM_STEP), -180.0, 180.0)
	if list[board._grab["i"]] != angle:
		list[board._grab["i"]] = angle
		board._relay()


## What is under the mouse in the side columns: {"kind", "value"} or {}.
static func palette_at(board: Control, screen: Vector2) -> Dictionary:
	if board._mode != "pieces":
		return {}
	var layout: Vector2 = BoardLayout.layout_origin(board)
	for i in Seal.ESSENCE_ORDER.size():
		if BoardColumns.essence_box(board, layout, i).has_point(screen):
			return {"kind": "essence", "value": Seal.ESSENCE_ORDER[i]}
	var right: Vector2 = BoardLayout.origin(board) + Vector2(BoardLayout.side(board) + board.GAP, board.BEHAVIOURS_TOP)
	if board._stamp_at(screen) != "":
		return {"kind": "stamp", "value": board._stamp_at(screen)}
	for i in BoardColumns.PIECES.size():
		if BoardColumns.PIECES[i][0] == "token":
			for slot in Spellbook.SLOT_COUNT:
				if BoardColumns.token_box(board, right, i, slot).has_point(screen):
					return {"kind": "token", "value": slot}
		elif BoardColumns.piece_box(board, right, i).has_point(screen):
			return {"kind": BoardColumns.PIECES[i][0], "value": null}
	return {}


## Pieces mode: a mouse button pressed or let go over the board.
static func pieces_mouse(board: Control, event: InputEventMouseButton) -> void:
	var p: Vector2 = BoardLayout.to_canvas(board, event.position)
	var under := palette_at(board, event.position)
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not under.is_empty():
			board._carry = under
		elif BoardLayout.on_canvas(p):
			board._grab = InkMarks.line_near(board._marks, board._reading["roles"], p)
			if not board._grab.is_empty():
				board._history.append(board._marks.duplicate(true))
				if board._recipe != board._reading["recipe"]:
					board._adopt_recipe()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		if not board._carry.is_empty():
			var piece: Dictionary = board._carry
			board._carry = {}
			# Let go over the circle, or without having left the piece: it goes in.
			if BoardLayout.on_canvas(p) or under == piece:
				add_piece(board, piece["kind"], piece["value"], p if BoardLayout.on_canvas(p) else null)
		board._grab = {}
		board.queue_redraw()
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if not under.is_empty():
			remove_piece(board, under["kind"], under["value"])
		elif BoardLayout.on_canvas(p):
			remove_mark_at(board, p)
