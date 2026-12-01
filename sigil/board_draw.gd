class_name BoardDraw
extends RefCounted
## Drawing the inscription board, split out of sigil/inscription.gd (run 165): the backdrop, the
## board's square with the seal and any stroke being drawn, the circle glowing while a piece is
## carried, the seal's card and the map beside it, the columns and the reading. The board
## calls draw() from its _draw(); what is where is the board's (sigil/board_layout.gd).


static func draw(board: Control) -> void:
	var side: float = BoardLayout.side(board)
	var layout: Vector2 = BoardLayout.layout_origin(board)
	var origin: Vector2 = BoardLayout.origin(board)
	var unit: float = side / InkReader.CANVAS
	var full_width: float = board.LEFT_WIDTH + board.GAP + side + board.GAP + board.RIGHT_WIDTH

	board.clipped.clear()
	board.draw_rect(Rect2(Vector2.ZERO, board.size), board.BACKDROP)
	BoardColumns.draw_header(board, layout, full_width)

	BoardColumns.draw_essences(board, layout)

	Look.panel(board, Rect2(origin, Vector2(side, side)))
	SealArt.draw(board, board._marks, board._reading, origin, unit, 1.0, board._book.slots)
	if board._stroke.size() >= 2:
		board.draw_polyline(PackedVector2Array(board._stroke.map(func(p): return BoardLayout.to_screen(board, p))), Color(board.INK, 0.8), 3.0, true)
	if board._settle_time > 0.0 and board._settling.size() >= 2:
		board.draw_polyline(PackedVector2Array(board._settling.map(func(p): return BoardLayout.to_screen(board, p))), Color(board.INK, 0.6 * board._settle_time / 0.7), 3.0, true)
	var hint: String = BoardColumns.empty_hint(board)
	if hint != "":
		board._text(origin + Vector2(side / 2.0 - board._font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2.0, side - 14.0), hint, 14, board.MUTED)
	if board._mode == "pieces" and not board._carry.is_empty():   # carrying a piece: the circle glows where to drop it
		var middle: Vector2 = BoardLayout.to_screen(board, board._seal_center())
		var reach: float = board.CIRCLE_RADIUS * unit
		var over: bool = BoardLayout.on_canvas(BoardLayout.to_canvas(board, board._mouse))   # let go anywhere on the board and it goes in
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 140.0)
		board.draw_arc(middle, reach, 0.0, TAU, 64, Color(Title.GOLD, (0.55 if over else 0.25) + 0.2 * pulse), 6.0 if over else 3.0, true)
		if over:
			board.draw_circle(middle, reach, Color(Title.GOLD, 0.06))
	if board._mode == "pieces" and not board._carry.is_empty():   # the piece in hand follows the mouse
		if board._carry["kind"] == "essence":
			SealArt.glyph(board, board._carry["value"], board._mouse, 30.0, Color(Seal.COLORS[board._carry["value"]], 0.8), 2.6)
		else:
			board.draw_circle(board._mouse, 7.0, Color(Seal.COLORS.get(board._carry["kind"], board.INK), 0.8))
	board._text(origin + Vector2(side / 2.0 - 60.0, 17.0), "up = where you look", board.SMALL, Color(board.MUTED, 0.7))

	var right: Vector2 = origin + Vector2(side + board.GAP, 0)
	SealCard.draw(board, Rect2(right, Vector2(board.RIGHT_WIDTH - board.MAP_WIDTH - board.GAP_CARD, board.MAP_HEIGHT)))
	SealMap.draw(board, board._font, Rect2(right + Vector2(board.RIGHT_WIDTH - board.MAP_WIDTH, 0), Vector2(board.MAP_WIDTH, board.MAP_HEIGHT)), board._reading["recipe"], board._slot, board._recipes())
	BoardColumns.draw_behaviours(board, right + Vector2(0, board.BEHAVIOURS_TOP))
	var place: Rect2 = BoardLayout.reading_place(board, layout, full_width)
	BoardColumns.draw_reading(board, place.position, place.size.x)
