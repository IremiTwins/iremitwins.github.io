class_name BoardKeys
extends RefCounted
## The seal board's keys (sigil/inscription.gd passes each key press here): Enter or Q
## seals, Esc or Backspace cancels, Z undoes, Tab switches pieces and ink, E loads an
## example, X clears, 1 to 5 chain a slot, - = and 0 set the mana. Split out of
## inscription.gd (loop run 135); undoing, switching and loading an example are here too (run 275).


static func press(board: Control, key: int) -> void:
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_Q]:
		# A lesson starts from an empty board. Sealing it still empty would wipe the slot, so that is a cancel.
		board._close(true)
	elif key in [KEY_ESCAPE, KEY_BACKSPACE]:   # Backspace too: in some browsers Esc also ends full screen
		board._close(false)
	elif key == KEY_Z:
		undo(board)
	elif key == KEY_TAB:
		switch_mode(board)
	elif key == KEY_E:
		load_example(board)
	elif key == KEY_X:
		board._remember()
		board._marks.clear()
		board._status = "Cleared."
		board._reread()
		if board._mode == "pieces":
			board._adopt_recipe()
			board._relay()
	elif key >= KEY_1 and key < KEY_1 + Spellbook.SLOT_COUNT:
		if board._mode == "pieces":
			BoardMouse.add_piece(board, "token", key - KEY_1)
		else:
			BoardInk.stamp_token(board, key - KEY_1)
	elif key in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_EQUAL, KEY_KP_ADD]:
		board._book.step_mana_max(1 if key in [KEY_EQUAL, KEY_KP_ADD] else -1)
		board.queue_redraw()
	elif key == KEY_0:
		board._book.toggle_unlimited()
		board.queue_redraw()


## Z: back to the marks before the last change.
static func undo(board: Control) -> void:
	if board._history.is_empty():
		board._status = "Nothing to undo."
	else:
		board._marks = board._history.pop_back()
		board._status = "Undone."
	board._reread()
	if board._mode == "pieces":
		board._adopt_recipe()


## Tab: the other way of working. The seal on the board is kept.
static func switch_mode(board: Control) -> void:
	board._mode = "ink" if board._mode == "pieces" else "pieces"
	board._book.set_note("board", board._mode)
	board._carry = {}
	board._grab = {}
	if board._mode == "pieces":
		board._adopt_recipe()
		if board._marks.is_empty():
			board._relay()
		board._status = "Pieces: click or drag them onto the circle. Tab goes back to drawing by hand."
	else:
		board._status = "Ink: draw every mark by hand. Tab goes back to pieces."
	board.queue_redraw()


## E: loads the next example seal onto the board (sandbox only). Z brings back what was there.
static func load_example(board: Control) -> void:
	if board._book.in_run():
		board._status = "The examples are for the sandbox."
		board.queue_redraw()
		return
	board._example = (board._example + 1) % Seal.EXAMPLES.size()
	var example: Dictionary = Seal.EXAMPLES[board._example]
	board._history.append(board._marks.duplicate(true))
	board._marks = InkWriter.ink_for(Seal.recipe(example["seal"].duplicate(true)))
	board._reread()
	board._adopt_recipe()
	board._example_recipe = board._reading["recipe"]
	board._status = "Example %d of %d, %s. %s  (E: next   Z: back to yours)" % [board._example + 1, Seal.EXAMPLES.size(), example["name"], example["note"]]
	Sound.ui(board, "ui_click", -4.0)
