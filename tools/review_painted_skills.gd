extends SceneTree

var output := OS.get_environment("SKILLS_OUTPUT")

func _initialize() -> void:
	run.call_deferred()

func capture(name: String) -> bool:
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(output.path_join(name + ".png")) == OK

func run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	var game: Node = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(0.8).timeout
	game._start_new_game()
	await create_timer(0.25).timeout
	game.quick_tutorial.dismiss()
	if OS.get_environment("SKILLS_SURFACE_CHECK").is_empty():
		if not game._dev_jump_mine("mossMine", 1):
			push_error("Could not enter Mossvein for Skills review")
			quit(1)
			return
	game._open_miner_skills()
	var panel: Control = game.miner_skills_panel
	var painting: AtlasTexture = panel.portrait.texture
	var expected := OS.get_environment("SKILLS_PORTRAIT")
	var source_ok := painting.atlas.resource_path.ends_with(expected) and not expected.is_empty()
	var transparent := painting.atlas.get_image().get_pixel(0, 0).a == 0.0
	var first_view: bool = panel.visible and panel.portrait.is_visible_in_tree() and panel.rows.size() == 4
	var skills_capture: bool = await capture("skills")
	panel.nav[2].pressed.emit()
	var map_ok: bool = panel._map_active and not panel.portrait.is_visible_in_tree()
	panel.nav[1].pressed.emit()
	var back_ok: bool = panel.visible and not panel._map_active and panel.portrait.is_visible_in_tree()
	var return_capture: bool = await capture("return-to-skills")
	panel.close_button.pressed.emit()
	var closed: bool = not panel.visible and not game.menu_open
	print("viewport ", root.size, " texture ", painting.atlas.resource_path)
	print("checks ", [source_ok, transparent, first_view, skills_capture, map_ok, back_ok, return_capture, closed])
	var passed: bool = source_ok and transparent and first_view and skills_capture and map_ok and back_ok and return_capture and closed
	if passed:
		print("PAINTED_SKILLS_OK")
	quit(0 if passed else 1)
