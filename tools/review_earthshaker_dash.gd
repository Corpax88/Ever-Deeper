extends SceneTree

const FIRST := Vector2i(15,15)
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const STEP := 1.0/60.0
var game: Node
var world: Node
var state: Node
var mole: Node
var failures: Array[String] = []
var checks := 0
var output := OS.get_environment("EARTHSHAKER_OUTPUT")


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


func fixture(direction: Vector2i, limit: int = 8, obstacle: String = "") -> void:
	world.mine.barriers = []
	for y in range(FIRST.y-9,FIRST.y+10):
		for x in range(FIRST.x-9,FIRST.x+10):
			world._erase_block(Vector2i(x,y))
	world.drops.clear()
	var side := Vector2i(-direction.y,direction.x)
	for step in limit:
		var cell := FIRST+direction*step
		var kind := "bedrock" if obstacle == "bedrock" and step == 3 else "stone"
		var block: Dictionary = world._make_block(kind,40,0,"terrain")
		if obstacle == "tool" and step == 3:
			block.requires_tool = state.pickaxe_level+1
		world._set_block(cell,block)
		for offset in [-side,side]:
			world._set_block(cell+offset,world._make_block("stone",40,0,"terrain"))
	world._rebuild_role_counts()
	world.player.global_position = world._cell_center(FIRST-direction)
	world.player.set_facing(Vector2(direction))
	world.player.control_enabled = true
	world.external_mine_held = false
	state.overhaul_progress = {"skills":{"shake":1},"companion_xp":0}
	mole.reset_for_new_run()
	mole._spawn_beside_hero()
	mole.global_position = world.player.global_position
	mole.was_active = true


func check_tunnel(direction: Vector2i, manual: bool) -> void:
	fixture(direction)
	var label := str(direction)
	advance(40)
	check(mole.dug_total == 0,label+" stays idle before input")
	if manual:
		check(mole.shake_nearby(),label+" accepts Dig together")
	else:
		world.external_mine_held = true
	var saw_return := false
	var captured_windup := false
	var roll_facings: Dictionary = {}
	var windup_tick := -1
	var previous_action := ""
	var first_hit_tick := -1
	var last_hit_tick := -1
	var previous_hits := 0
	var hits_seen := 0
	for tick in 420:
		advance(1)
		if mole.action == "earthshaker":
			if previous_action != "earthshaker": windup_tick = tick
			if direction == Vector2i.RIGHT and not captured_windup and mole.action_clock > 0.12:
				captured_windup = true
				await capture("01-windup")
		previous_action = mole.action
		if mole.action == "earthshaker_dash":
			check(mole.earthshaker_fx.visible,label+" spiral visible during dash")
			roll_facings[mole.sprite.flip_v] = true
		if mole.dug_total != previous_hits:
			hits_seen += 1
			check(mole.dug_total == previous_hits+1,label+" digs one tile per hit")
			check(not world.blocks.has(FIRST+direction*previous_hits),label+" digs in order")
			previous_hits = mole.dug_total
			if previous_hits == 1:
				first_hit_tick = tick
				world.external_mine_held = false
			else:
				check(tick-last_hit_tick <= 6,label+" continues through the wall without pausing")
			last_hit_tick = tick
			if direction == Vector2i.RIGHT and previous_hits in [1,4,7]:
				await capture("02-hit-%d" % previous_hits)
		if mole.mode == "earthshaker_return":
			if not saw_return and direction == Vector2i.RIGHT:
				advance(20)
				await capture("03-running-back")
			saw_return = true
		if saw_return and mole.mode == "follow":
			break
	check(hits_seen == 7,label+" all seven hits")
	check(roll_facings.size() == 2,label+" rolls through both body orientations")
	check(not mole.earthshaker_fx.visible,label+" effect ends on return")
	check(windup_tick >= 0 and first_hit_tick-windup_tick <= 12,label+" short windup (%d ticks)" % (first_hit_tick-windup_tick))
	check(last_hit_tick-first_hit_tick <= 28,label+" seven impacts in under half a second")
	print("Earthshaker ",label,": ",roundi((last_hit_tick-first_hit_tick)*STEP*1000),"ms first to last hit")
	check(world.blocks.has(FIRST+direction*7),label+" eighth tile remains")
	var side := Vector2i(-direction.y,direction.x)
	for step in 7:
		check(world.blocks.has(FIRST+direction*step+side) and world.blocks.has(FIRST+direction*step-side),label+" one tile wide")
	check(saw_return and mole.global_position.distance_to(world.player.global_position) < 100.0,label+" runs back to hero")
	check(mole.shake_cooldown > 0 and not mole.shake_nearby(),label+" cooldown blocks immediate reuse")
	advance(490)
	check(is_zero_approx(mole.shake_cooldown),label+" recharges after eight seconds")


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
	for direction: Vector2i in DIRECTIONS:
		await check_tunnel(direction,direction == Vector2i.UP)
	for obstacle: String in ["bedrock","tool"]:
		fixture(Vector2i.RIGHT,8,obstacle)
		world.external_mine_held = true
		advance(245)
		check(mole.dug_total == 3 and world.blocks.has(FIRST+Vector2i(3,0)) and world.blocks.has(FIRST+Vector2i(4,0)),obstacle+" stops the line")
	fixture(Vector2i.RIGHT)
	world.external_mine_held = true
	for tick in 80:
		advance(1)
		if mole.action == "earthshaker": break
	check(mole.action == "earthshaker","automatic charge starts before release")
	world.external_mine_held = false
	advance(45)
	check(mole.dug_total == 0,"release before first impact cancels")
	fixture(Vector2i.RIGHT)
	state.overhaul_progress.skills={}
	world.external_mine_held = true
	advance(90)
	check(mole.dug_total == 0,"unlearned ability stays off")
	print("Earthshaker checks: ",checks,"; failures: ",failures)
	if failures.is_empty():
		print("EARTHSHAKER_REVIEW_OK")
	quit(0 if failures.is_empty() else 1)
