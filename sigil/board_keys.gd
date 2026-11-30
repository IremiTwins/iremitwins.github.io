class_name BoardKeys
extends RefCounted
## The seal board's keys (sigil/inscription.gd passes each key press here): Enter or Q
## seals, Esc or Backspace cancels, Z undoes, Tab switches pieces and ink, E loads an
## example, X clears, 1 to 5 chain a slot, - = and 0 set the mana. Split out of
## inscription.gd (loop run 135).


static func press(board: Control, key: int) -> void:
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_Q]:
		# A lesson starts from an empty board. Sealing it still empty would wipe the slot, so that is a cancel.
		board._close(true)
	elif key in [KEY_ESCAPE, KEY_BACKSPACE]:   # Backspace too: in some browsers Esc also ends full screen
		board._close(false)
	elif key == KEY_Z:
		board._undo()
	elif key == KEY_TAB:
		board._switch_mode()
	elif key == KEY_E:
		board._load_example()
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
