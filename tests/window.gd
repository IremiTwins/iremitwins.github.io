extends RefCounted
## Shared by the layout tests (run 176): headless, the test window starts at 100x100, which the
## stretch makes a 1280x1280 canvas, and the first size it is given does not take. Sizing it once
## and then to the size wanted (as tests/test_screens.gd always did) makes the tests measure the
## game's real 1280x720 canvas.
##   const TestWindow := preload("res://tests/window.gd")
##   await TestWindow.size_to(self, Vector2i(1280, 720))


static func size_to(tree: SceneTree, size: Vector2i) -> void:
	tree.root.size = Vector2i(1280, 720)
	for i in 2:
		await tree.process_frame
	tree.root.size = size
	for i in 2:
		await tree.process_frame
