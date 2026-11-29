extends SceneTree

const MINES := ["mossMine", "moonMine", "emberMine", "starMine"]

var game: Node
var state: Node
var failures: Array[String] = []
var chamber_count := 0
var output := OS.get_environment("CHAMBER_OUTPUT")


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)


func capture(name: String) -> void:
	await create_timer(0.3).timeout
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and image.save_png(output.path_join(name + ".png")) == OK, name + " screenshot")


func review_mine(mine_id: String, depth: int) -> void:
	var prefix := "%s-d%d" % [mine_id, depth]
	if not game._dev_jump_mine(mine_id, depth):
		check(false, prefix + " entry")
		return
	var world: Node = game.mine_world if depth == 1 else game.depth_world
	check(not world.has_method("_draw_cavern_label"), prefix + " no depth 1 chamber signs")
	check(not world.has_method("_draw_route_markers_and_labels"), prefix + " no floating area signs")
	check(not world.has_method("_draw_pocket_landmark_label"), prefix + " no depth 2 chamber signs")
	var caverns: Array = world.cavern_by_id.values() if depth == 1 else world.caverns
	check(not caverns.is_empty(), prefix + " has chambers")
	var samples: Dictionary = {}
	for cavern: Dictionary in caverns:
		var id := String(cavern.id)
		var reward: Dictionary = cavern.reward
		var reward_id := String(reward.id)
		var kind := String(reward.kind)
		check(not state.is_cavern_discovered(id), id + " hidden before discovery")
		if depth == 1:
			state.mark_cavern_discovered(id)
		else:
			world._discover_cavern_from_cell(int(cavern.boundary[0]))
			check(bool(cavern.discovered), id + " live chamber discovered")
		check(state.is_cavern_discovered(id), id + " discovery succeeds")
		check(not world._pocket_reward_is_claimed(reward_id), id + " ready before claim")
		var chamber_name := String(cavern.name)
		var burning_grotto := chamber_name in ["Burning Grotto", "Deep Burning Grotto"]
		var sample := not samples.has(kind) or burning_grotto
		var capture_prefix := prefix + "-" + chamber_name.to_snake_case()
		if sample:
			# Pause only this world's automatic proximity claims while capturing the ready state.
			world.set_process(false)
			var center := Vector2(float(cavern.x), float(cavern.y))
			world.restore_position(center + Vector2(0, -0.82 * float(cavern.ry)))
			check(world.player.global_position.distance_to(center) < 200.0, id + " player reaches chamber")
			world.queue_redraw()
			await capture(capture_prefix + "-ready")
		var plan: Dictionary
		if kind in ["crystal", "motherlode"]:
			plan = state.complete_pocket_deposit(reward_id)
		else:
			plan = world._claim_pocket_reward(id if depth == 1 else caverns.find(cavern))
		check(bool(plan.get("ok", false)), id + " reward succeeds")
		check(world._pocket_reward_is_claimed(reward_id), id + " depleted or recharging after claim")
		if sample:
			world.set_process(true)
			world.queue_redraw()
			await capture(capture_prefix + "-claimed")
			samples[kind] = true
		chamber_count += 1
	check(samples.has("shrine") and samples.has("cache"), prefix + " reward types covered")


func run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(0.8).timeout
	game._start_new_game()
	await create_timer(0.25).timeout
	game.quick_tutorial.dismiss()
	state = root.get_node("RunState")
	for mine_id: String in MINES:
		state.unlock_world(String(game.WORLD_BY_MINE[mine_id]))
		for depth: int in [1, 2]:
			await review_mine(mine_id, depth)
	print("viewport ", root.size, " chambers ", chamber_count, " failures ", failures)
	if failures.is_empty():
		print("CHAMBER_REVIEW_OK")
	quit(0 if failures.is_empty() else 1)
