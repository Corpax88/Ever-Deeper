extends SceneTree

const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var game: Node
var output := OS.get_environment("BEDROCK_OUTPUT")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(name + ".png")) == OK, name + " capture")

func facing_wall(world: Node, depth: int, preferred: Vector2) -> Dictionary:
	var choices: Array[Dictionary] = []
	for row in range(world.rows):
		for column in range(world.cols):
			var cell := Vector2i(column, row)
			var bedrock: bool = String(world.blocks.get(cell, {}).get("kind", "")) == "bedrock" if depth == 1 else world._terrain_is_bedrock(cell)
			if not bedrock:
				continue
			for outward in DIRECTIONS:
				var neighbour: Vector2i = cell + outward
				if neighbour.x < 0 or neighbour.x >= world.cols or neighbour.y < 0 or neighbour.y >= world.rows:
					continue
				var position: Vector2 = world._cell_center(neighbour)
				if world._player_collides(position):
					continue
				choices.append({"position": position, "facing": -Vector2(outward), "cell": cell,
					"distance": position.distance_squared_to(preferred)})
	choices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	for item in choices:
		world.restore_position(item.position)
		world.player.set_facing(item.facing)
		if depth == 1:
			world.current_target = world._find_mine_target()
			if world.current_target.x < 0 and world.bedrock_target == item.cell:
				return item
		else:
			world._apply_target(world._find_mine_target())
			if world.current_target_kind == "terrain" and world.current_target_cell == item.cell:
				return item
	return {}

func verify_hold(world: Node, fixture: Dictionary, name: String, depth: int) -> void:
	var cell: Vector2i = fixture.cell
	var hp_before: int = int(world.blocks[cell].hp) if depth == 1 else int(world.terrain_hp[world._cell_index(cell)])
	await create_timer(0.26).timeout
	await capture(name + "-wall")
	var previous_label: Label = world.get_node_or_null("BedrockFeedback")
	check(previous_label == null or not previous_label.visible, name + " prompt stays off before mining")
	game._set_mine_held(true)
	for frame in 90:
		await process_frame
		if world.bedrock_feedback_sent:
			break
	var label: Label = world.get_node_or_null("BedrockFeedback")
	check(world.bedrock_feedback_sent and label != null and label.visible and label.text == "Unbreakable rock", name + " wall feedback")
	if label == null:
		game._set_mine_held(false)
		return
	await capture(name + "-hit")
	var first_feedback: Tween = label.get_meta("fade")
	await create_timer(1.6).timeout
	check(label.get_meta("fade") == first_feedback and not label.visible and not world.swing_active, name + " one clang and prompt per hold")
	game._set_mine_held(false)
	await process_frame
	await process_frame
	game._set_mine_held(true)
	for frame in 90:
		await process_frame
		if world.bedrock_feedback_sent:
			break
	check(label.get_meta("fade") != first_feedback and label.visible, name + " a fresh press plays again")
	game._set_mine_held(false)
	var hp_after: int = int(world.blocks[cell].hp) if depth == 1 else int(world.terrain_hp[world._cell_index(cell)])
	check(hp_after == hp_before, name + " bedrock hp is preserved")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(0.8).timeout
	game._start_new_game()
	await create_timer(0.25).timeout
	game.quick_tutorial.dismiss()
	var state := root.get_node("RunState")
	for mine in ["mossMine", "moonMine", "emberMine", "starMine"]:
		state.unlock_world(String(game.WORLD_BY_MINE[mine]))
		check(game._dev_jump_mine(mine, 1), mine + " enters")
		var world: Node = game.mine_world
		var desired := Vector2(900, 700) if mine == "emberMine" else Vector2(world.world_size) * 0.5
		var fixture := facing_wall(world, 1, desired)
		check(not fixture.is_empty(), mine + " natural permanent wall")
		if not fixture.is_empty():
			await verify_hold(world, fixture, mine, 1)
	# Depth 2 already has authored wall faces, but shares the blocked feedback.
	check(game._dev_jump_mine("emberMine", 2), "enter Emberdeep depth 2")
	var depth_world: Node = game.depth_world
	# Expose the existing world shell as if a passage had been dug to it.
	var passage: Vector2 = depth_world._cell_center(Vector2i(1, depth_world.rows / 2))
	depth_world._clear_circle(passage, 82.0)
	var d2 := facing_wall(depth_world, 2, passage)
	check(not d2.is_empty(), "exposed depth 2 world shell")
	if not d2.is_empty():
		await verify_hold(depth_world, d2, "ember-depth2", 2)
	print("viewport ", root.size, " failures ", failures)
	if failures.is_empty(): print("BEDROCK_REVIEW_OK")
	quit(0 if failures.is_empty() else 1)
