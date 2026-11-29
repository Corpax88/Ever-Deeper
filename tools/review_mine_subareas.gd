extends SceneTree

var game: Node
var output := OS.get_environment("SUBAREA_OUTPUT")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func capture(name: String) -> void:
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(name + ".png")) == OK, name + " screenshot")

func check(passed: bool, description: String) -> void:
	if not passed: failures.append(description)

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
	for mine_id in ["mossMine", "moonMine", "emberMine", "starMine"]:
		state.unlock_world(String(game.WORLD_BY_MINE[mine_id]))
		check(game._dev_jump_mine(mine_id, 1), mine_id + " entry")
		var mine: Node = game.mine_world
		check(not mine.has_method("_draw_route_markers_and_labels"), mine_id + " world plaques removed")
		var labels := Array(mine.mine.labels)
		for label in labels:
			var name := String(label[0]).to_lower().capitalize()
			var anchor := Vector2(label[1], label[2])
			check(mine.subarea_name_at(anchor) == name, name + " anchor lookup")
			mine.restore_position(anchor)
			await create_timer(0.15).timeout
			var snapshot: Dictionary = game.minimap_overlay.debug_snapshot()
			check(snapshot.subarea == name, name + " live map caption at " + str(mine.player.global_position))
			if mine_id == "emberMine" or label == labels[2]:
				await capture(name.to_snake_case())
		var far_cell_found := false
		for y in range(48, int(mine.world_size.y), 48):
			if far_cell_found: break
			for x in range(48, int(mine.world_size.x), 48):
				var point := Vector2(x, y)
				if not mine._player_collides(point) and mine.subarea_name_at(point).is_empty():
					mine.restore_position(point)
					await create_timer(0.15).timeout
					check(game.minimap_overlay.debug_snapshot().subarea == "", mine_id + " outside named areas")
					far_cell_found = true
					if mine_id == "emberMine": await capture("ember-unnamed")
					break
		check(far_cell_found, mine_id + " unnamed test position")
	check(game._dev_jump_mine("emberMine", 2), "enter depth")
	await create_timer(0.15).timeout
	check(game.minimap_overlay.debug_snapshot().phase == "depth" and game.minimap_overlay.debug_snapshot().subarea == "", "depth clears caption")
	await capture("ember-depth")
	game._dev_jump_surface()
	await create_timer(0.15).timeout
	check(game.minimap_overlay.debug_snapshot().phase == "surface" and game.minimap_overlay.debug_snapshot().subarea == "", "surface clears caption")
	await capture("surface")
	print("viewport ", root.size, " failures ", failures)
	if failures.is_empty(): print("SUBAREA_REVIEW_OK")
	quit(0 if failures.is_empty() else 1)
