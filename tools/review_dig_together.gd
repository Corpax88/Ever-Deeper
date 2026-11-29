extends SceneTree

const FIRST := Vector2i(15,15)
const STEP := 1.0/60.0
var game: Node
var world: Node
var state: Node
var mole: Node
var failures: Array[String] = []
var checks := 0
var output := OS.get_environment("DIG_TOGETHER_OUTPUT")


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)


func advance(ticks: int) -> void:
	for frame in ticks:
		mole._physics_process(STEP)


func capture(name: String) -> void:
	if output.is_empty() or DisplayServer.get_name() == "headless":
		return
	world.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and image.save_png(output.path_join(name+".png")) == OK, name+" capture")


func fixture() -> void:
	world.mine.barriers = []
	for y in range(FIRST.y-9,FIRST.y+10):
		for x in range(FIRST.x-9,FIRST.x+10):
			world._erase_block(Vector2i(x,y))
	world.drops.clear()
	for step in 8:
		var cell := FIRST+Vector2i.RIGHT*step
		for offset in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN]:
			world._set_block(cell+offset,world._make_block("stone",40,0,"terrain"))
	world._rebuild_role_counts()
	world.player.global_position = world._cell_center(FIRST-Vector2i.RIGHT)
	world.player.set_facing(Vector2.RIGHT)
	world.player.control_enabled = true
	mole.reset_for_new_run()
	mole._spawn_beside_hero()
	mole.global_position = world.player.global_position
	mole.was_active = true


func touch(point: Vector2, pressed: bool, canceled := false, finger := 1) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func check_shortcut() -> void:
	fixture()
	var interface := game.get_node("CompanionInterface")
	var button: TextureButton = interface.dig_together
	var journal: Control = interface.journal
	state.overhaul_progress = {"skills":{"big_paws":1},"companion_xp":25}
	state.gold = 140
	await process_frame
	await process_frame
	check(not button.visible, "Shortcut hidden before learning")
	interface.open_skills()
	journal.select_tab("skills")
	await process_frame
	var preview := journal.find_child("DigTogetherPreview", true, false) as TextureRect
	var learn := journal.find_child("Learn_shake", true, false) as Button
	check(not button.visible and preview.texture == button.texture_normal and not learn.disabled,
		"Paw skills uses the same icon before learning")
	journal.scroll.ensure_control_visible(learn.get_parent().get_parent().get_parent())
	await capture("01-learn-preview")
	learn.pressed.emit()
	check(state.overhaul_progress.skills.has("shake"), "Learning through the journal unlocks Dig Together")
	journal.close_journal()
	await process_frame
	await process_frame
	# The Starfall-like goal layout uses two material requirements in one row.
	var goal := {
		"title":"Starforge Pickaxe", "hud_action":"Mine · Starfall",
		"requirements":[{"id":"starfall_ore","name":"Starfall","owned":46,"required":200},
			{"id":"starfall_crystal","name":"Crystal","owned":15,"required":200}],
	}
	game.premium_hud.set_progression_goal(goal)
	await process_frame
	game.premium_hud.progression_goal_panel.present(goal)
	var bounds := button.get_global_rect()
	var mine_bounds: Rect2 = game.mine_button.get_global_rect()
	var goal_bounds: Rect2 = game.premium_hud.progression_goal_panel.get_global_rect()
	check(button.visible and not button.disabled, "Shortcut ready after learning")
	check(bounds.end.y <= mine_bounds.position.y and is_equal_approx(bounds.get_center().x, mine_bounds.get_center().x),
		"Shortcut is directly above Mine")
	check(not bounds.intersects(goal_bounds), "Shortcut clears goal text")
	check(not bounds.intersects(game.premium_hud.bag_button.get_global_rect()), "Shortcut clears Bag")
	check((root.get_screen_transform() * bounds.size - root.get_screen_transform().origin).x >= 44.0,
		"Icon touch area is at least 44 pixels wide")
	await capture("02-shortcut-ready")
	var point := root.get_screen_transform() * bounds.get_center()
	touch(point, true)
	touch(point, false, true)
	check(mole.mode != "dig", "Canceled touch leaves the ability ready")
	var steering_point := root.get_screen_transform() * Vector2(130, 540)
	touch(steering_point, true, false, 0)
	touch(point, true)
	touch(point, false)
	touch(steering_point, false, true, 0)
	check(mole.mode == "dig" and button.disabled, "Second finger can queue a dash once")
	for tick in 120:
		advance(1)
		if mole.dug_total == 4: break
	await capture("03-dig-together-dash")
	advance(30)
	await process_frame
	check(mole.dug_total == 7 and world.blocks.has(FIRST+Vector2i.RIGHT*7), "Tap digs seven tiles in one line")
	check(button.disabled and not interface.dig_together_countdown.text.is_empty(),
		"Dash triggers and cooldown stays on its button")
	await capture("04-shortcut-cooldown")
	var work_tile: Vector2 = mole.task_point
	touch(point, true)
	touch(point, false)
	check(mole.task_point == work_tile, "Cooldown taps do not retarget")
	advance(560)
	await process_frame
	await process_frame
	check(not button.disabled and interface.dig_together_countdown.text.is_empty(), "Shortcut becomes ready again (%s, %f)" % [mole.mode, mole.shake_cooldown])
	await capture("05-shortcut-recharged")
	game.premium_hud.set_dig_together_layout(true, true)
	check(game.premium_hud.dig_together_rect.end.x < mine_bounds.position.x, "Shortcut leaves room for laser above Mine")


func run() -> void:
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
	game = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(0.8).timeout
	game._start_new_game()
	await create_timer(0.25).timeout
	game.quick_tutorial.dismiss()
	state = root.get_node("RunState")
	if not game._dev_jump_mine("mossMine",1):
		push_error("Earthshaker fixture could not enter Mossvein.")
		quit(1)
		return
	# Let the companion UI finish its deferred relocation for the new mine.
	await process_frame
	await process_frame
	world = game.mine_world
	# Rendering awaits frames. Only the test's fixed physics ticks may drive mining.
	world.set_process(false)
	world.player.set_physics_process(false)
	mole = world.get_node("MoleCompanion")
	mole.set_physics_process(false)
	await check_shortcut()
	print("Dig Together checks: ",checks,"; failures: ",failures)
	if failures.is_empty():
		print("DIG_TOGETHER_REVIEW_OK")
	quit(0 if failures.is_empty() else 1)
