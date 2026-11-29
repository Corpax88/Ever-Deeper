class_name MoleCompanion
extends Node2D

const Worms = preload("res://scripts/companion/earthworms.gd")
const Separation = preload("res://scripts/companion/follow_separation.gd")
const Skills = preload("res://scripts/companion/mole_skills.gd")
const WALK: Texture2D = preload("res://assets/companion/walk.png")
const PICKUP: Texture2D = preload("res://assets/companion/pickup.png")
const SHAKE: Texture2D = preload("res://assets/companion/shake.png")
var separation := Separation.new()
var observed_hero := Vector2(INF, INF)
var hero_before_step := Vector2.ZERO
var observed_velocity := Vector2.ZERO
var observation_active := false
var follow_step_ran := false
var separation_ticks := 0
var trapped_ticks := 0

var world: Node2D
var hero: Node2D
var sprite: Sprite2D
var earthshaker_fx: Node2D
var lamp: HeadlampBeam
var mode: String = "follow"
var facing: Vector2 = Vector2.DOWN
var destination: Vector2 = Vector2.ZERO
var task_point: Vector2 = Vector2.ZERO
var work_task: Dictionary = {}
var work_clock: float = 0.0
var work_hits: int = 0
var auto_work_clock: float = 1.0
var worm_patch: Node2D
var eating_worm: Node2D
var resume_work: Dictionary = {}
var autonomous_enabled: bool = true
var loot_id: String = ""
var action: String = "idle"
var animation_clock: float = 0.0
var action_clock: float = 0.0
var think_clock: float = 0.0
var shake_cooldown: float = 0.0
var assist_cooldown: float = 0.0
var earthshaker_direction := Vector2i.ZERO
var earthshaker_dug: int = 0
var was_active: bool = false
var route: Array[Vector2] = []
var route_goal: Vector2 = Vector2(INF,INF)
var moving: bool = false
var marker: Sprite2D
var marker_time: float = 0.0
var collected_total: int = 0
var dug_total: int = 0
var feeling: String = "Right beside you"
var feedback: String = ""
var feedback_time: float = 0.0
var bubble: Label
var hold_time: float = 0.0
var sniff_clock: float = 3.0
var last_sniff: Vector2 = Vector2(INF,INF)
var guide_kind: String = ""
var guide_point: Vector2 = Vector2(INF,INF)
var guide_time: float = 0.0
var idle_clock: float = 0.0
var assist_action: bool = false
var failed_loot: Dictionary = {}
var automatic_task: bool = false
var auto_feedback_cooldown: float = 0.0
var echo_clock: float = 5.0
var last_echo_origin: Vector2 = Vector2(INF,INF)
var path_cooldown: float = 0.0
var path_searches: int = 0
const HELP_RADIUS: float = 600.0
const THINK_INTERVAL: float = 0.30
const EARTHSHAKER_LENGTH: int = 7
const EARTHSHAKER_RECHARGE: float = 8.0
const EARTHSHAKER_WINDUP: float = 0.18
const EARTHSHAKER_SPEED: float = 720.0
const EARTHSHAKER_ROLL_RATE: float = 5.5
const EARTHSHAKER_BODY_HEIGHT: float = -33.0
# Outline of the forward paw in the right-facing shake frame, in atlas pixels.
const EARTHSHAKER_PAW := [
	Vector2(952,376), Vector2(977,376), Vector2(992,381), Vector2(1011,393),
	Vector2(1017,404), Vector2(1010,415), Vector2(1004,423), Vector2(994,420),
	Vector2(975,419), Vector2(958,415), Vector2(950,400),
]


func _ready() -> void:
	world = get_parent()
	hero = world.get("player")
	z_index = 9
	sprite = Sprite2D.new()
	sprite.texture = WALK
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.scale = Vector2.ONE * (74.0/256.0)
	sprite.offset = Vector2(0,-114)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(sprite)
	earthshaker_fx=Node2D.new()
	earthshaker_fx.z_index=1
	earthshaker_fx.hide()
	earthshaker_fx.draw.connect(_draw_earthshaker_effect)
	add_child(earthshaker_fx)
	lamp = HeadlampBeam.new()
	lamp.name = "PremiumHeadlamp"
	lamp.position = Vector2(0,-59)
	lamp.base_energy = 0.72
	add_child(lamp)
	lamp.configure(Color("ffe0a0"),facing,0.0,220.0)
	lamp.beam_light.energy = 0.72
	# The hub has no light occluders. Its two empty shadow passes have no
	# visual contribution; retain both original native light textures and colors.
	if world.scene_file_path == "res://scenes/hub/hub_world.tscn":
		for light in lamp.get_children():
			if light is PointLight2D: light.shadow_enabled = false
	marker = Sprite2D.new()
	marker.texture = preload("res://assets/ui/hud-guide-v1.png")
	marker.scale = Vector2.ONE * (30.0/float(marker.texture.get_width()))
	marker.z_index = 11
	marker.visible = false
	world.add_child.call_deferred(marker)
	bubble = Label.new()
	bubble.position = Vector2(-90,-130)
	bubble.z_index=30
	bubble.size = Vector2(180,28)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_theme_font_size_override("font_size",15)
	bubble.add_theme_color_override("font_color",Color("fff0c5"))
	bubble.add_theme_color_override("font_outline_color",Color("422d25"))
	bubble.add_theme_constant_override("outline_size",5)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble)
	if world.has_method("companion_work_target"):
		worm_patch = Worms.new()
		worm_patch.mole = self
		world.add_child.call_deferred(worm_patch)
	visible = false

func _physics_process(delta: float) -> void:
	follow_step_ran = false
	var may_supplement := action not in ["pickup", "shake", "tunnel"]
	var active_now: bool = is_instance_valid(hero) and world.is_visible_in_tree() and bool(hero.get("control_enabled")) and action != "tunnel" and (world.has_method("_surface_collides") or bool(world.get("active")))
	if is_instance_valid(hero):
		var now: Vector2 = hero.global_position
		var continuous: bool = observation_active and is_finite(observed_hero.x) and observed_hero.distance_to(now) <= maxf(32.0, delta * 1000.0)
		hero_before_step = observed_hero if active_now and continuous else now
		observed_velocity = (now - hero_before_step) / delta if delta > 0.0 else Vector2.ZERO
		observed_hero = now
	observation_active = active_now
	if not active_now:
		separation.reset()
	_update_companion_actions(delta)
	# The base owner deliberately skips _move inside its 50 px stop radius.
	# Yielding must still run there, after its normal task-selection priority.
	if active_now and may_supplement and mode == "follow" and action in ["idle", "walk"] and not follow_step_ran:
		moving = false
		_move(delta)
		action = "walk" if moving else "idle"
		_draw_pose()

func _update_companion_actions(delta: float) -> void:
	var live: bool = is_instance_valid(hero) and world.is_visible_in_tree() and (world.has_method("_surface_collides") or bool(world.get("active")))
	visible = live
	if not live:
		was_active = false
		if is_instance_valid(marker): marker.visible=false
		return
	if not was_active or global_position.distance_to(hero.global_position)>1000.0:
		_spawn_beside_hero()
	was_active = true
	if world.has_method("actor_draw_depth"):
		z_index = world.actor_draw_depth(position)
	if failed_loot.size()>80: failed_loot.clear()
	if action == "tunnel":
		action_clock += delta
		animation_clock += delta
		bubble.visible = true
		bubble.text = "I'll dig us home!"
		_draw_pose()
		return
	if not bool(hero.get("control_enabled")):
		_draw_pose()
		return
	auto_work_clock = maxf(0.0,auto_work_clock-delta)
	if is_instance_valid(worm_patch): worm_patch.tick(delta)
	if mode == "worm" and not is_instance_valid(eating_worm): recall()
	if action == "eat":
		action_clock += delta
		if action_clock >= 0.65:
			if is_instance_valid(eating_worm):
				worm_patch.eat(eating_worm)
				_react("Worm power! 20 seconds",2.2)
			var previous: Dictionary = resume_work.duplicate()
			recall()
			if not previous.is_empty(): _command_work(previous)
		_draw_pose()
		return
	if action not in ["pickup","shake"] and mode in ["follow","work"] and _try_worm():
		pass
	auto_feedback_cooldown = maxf(0.0,auto_feedback_cooldown-delta)
	path_cooldown = maxf(0.0,path_cooldown-delta)
	sniff_clock = maxf(0.0,sniff_clock-delta)
	echo_clock = maxf(0.0,echo_clock-delta)
	# Autonomous errands belong to the player's current work, never an old dig site.
	if _automatic_task_expired(): recall()
	feedback_time = maxf(0.0,feedback_time-delta)
	bubble.visible = feedback_time>0.0
	bubble.text = feedback
	bubble.position.y = -130.0 - sin(minf(feedback_time,1.0)*PI)*5.0
	guide_time = maxf(0.0,guide_time-delta)
	if guide_time<=0.0: guide_kind=""
	hold_time += delta if mode=="hold" else 0.0
	idle_clock += delta if action=="idle" else 0.0
	if mode != "earthshaker":
		shake_cooldown = maxf(0.0,shake_cooldown-delta)
	assist_cooldown = maxf(0.0,assist_cooldown-delta)
	marker_time = maxf(0.0,marker_time-delta)
	if is_instance_valid(marker): marker.visible = marker_time>0.0
	animation_clock += delta
	if mode == "earthshaker":
		_update_earthshaker(delta)
		_draw_pose()
		return
	if mode == "earthshaker_return":
		_update_earthshaker_return(delta)
		_draw_pose()
		return
	if mode == "work" and not _work_valid():
		recall()
	if action == "work":
		_update_work(delta)
		_draw_pose()
		return
	if action in ["pickup","shake"]:
		_update_action(delta)
		_draw_pose()
		return
	think_clock -= delta
	if think_clock<=0.0:
		think_clock=THINK_INTERVAL
		_think()
	if action in ["pickup","shake","earthshaker"]:
		_draw_pose()
		return
	moving = false
	var stop_radius: float = 50.0 if mode=="follow" else 0.5 if mode=="dig" and not assist_action else 9.0
	if global_position.distance_to(destination)>stop_radius:
		_move(delta)
	elif mode=="worm":
		action="eat"
		action_clock=0.0
	elif mode=="fetch":
		action="pickup"
		action_clock=0.0
	elif mode=="dig":
		_begin_shake()
	elif mode=="work":
		action="work"
		action_clock=0.0
	elif mode in ["command","scout","homeward"]:
		if automatic_task:
			recall()
		else:
			mode="hold"
			hold_time=0.0
			_react("Here we are!",2.0)
	if action not in ["pickup","shake","work","eat","earthshaker"]:
		action = "walk" if moving else "idle"
	_draw_pose()

func reset_for_new_run() -> void:
	# World nodes are reused across expeditions. Rejoin the newly placed hero
	# on the next active tick rather than carrying work into a different seed.
	recall()
	was_active=false
	autonomous_enabled=true
	facing=Vector2.DOWN
	task_point=Vector2.ZERO
	action_clock=0.0
	animation_clock=0.0
	think_clock=0.0
	shake_cooldown=0.0
	assist_cooldown=0.0
	auto_work_clock=1.0
	work_hits=0
	collected_total=0
	dug_total=0
	path_searches=0
	separation_ticks=0
	trapped_ticks=0
	failed_loot.clear()
	auto_feedback_cooldown=0.0
	path_cooldown=0.0
	sniff_clock=3.0
	echo_clock=5.0
	last_sniff=Vector2(INF,INF)
	last_echo_origin=Vector2(INF,INF)
	guide_kind=""
	guide_point=Vector2(INF,INF)
	guide_time=0.0
	marker_time=0.0
	feeling="Right beside you"
	feedback=""
	feedback_time=0.0
	hold_time=0.0
	idle_clock=0.0
	moving=false
	observed_hero=Vector2(INF,INF)
	hero_before_step=Vector2.ZERO
	observed_velocity=Vector2.ZERO
	observation_active=false
	follow_step_ran=false
	separation.reset()
	if is_instance_valid(marker): marker.visible=false
	if is_instance_valid(bubble): bubble.visible=false
	if is_instance_valid(worm_patch): worm_patch.reset_for_new_run()

func _spawn_beside_hero() -> void:
	global_position = hero.global_position
	for offset in [Vector2(-46,28),Vector2(46,28),Vector2(0,48),Vector2(0,-48),Vector2.ZERO]:
		if not _blocked(hero.global_position+offset):
			global_position=hero.global_position+offset
			break
	failed_loot.clear()
	last_sniff=Vector2(INF,INF)
	last_echo_origin=Vector2(INF,INF)
	sniff_clock=3.0
	echo_clock=5.0
	auto_feedback_cooldown=0.0
	path_cooldown=0.0
	guide_time=0.0
	guide_kind=""
	recall()
	observed_hero = hero.global_position
	hero_before_step = observed_hero
	observed_velocity = Vector2.ZERO
	separation.reset()

func recall() -> void:
	resume_work.clear()
	eating_worm=null
	work_task.clear()
	work_clock = 0.0
	mode="follow"
	action="idle"
	loot_id=""
	assist_action=false
	automatic_task=false
	earthshaker_direction=Vector2i.ZERO
	earthshaker_dug=0
	destination=hero.global_position if is_instance_valid(hero) else global_position
	route.clear()
	route_goal=Vector2(INF,INF)


func begin_tunnel_home() -> void:
	_spawn_beside_hero()
	was_active = true
	action = "tunnel"
	action_clock = 0.0
	_react("I'll dig us home!", 1.2)


func rebase_world(offset: Vector2) -> void:
	# Every remembered destination shares the world's floating local origin.
	if is_instance_valid(worm_patch): worm_patch.rebase(offset)
	global_position += offset
	destination += offset
	if mode in ["work","worm"]: recall()
	task_point += offset
	if is_finite(route_goal.x): route_goal += offset
	if is_finite(guide_point.x): guide_point += offset
	if is_finite(last_sniff.x): last_sniff += offset
	if is_finite(last_echo_origin.x): last_echo_origin += offset
	for index in range(route.size()): route[index] += offset
	if is_instance_valid(marker): marker.global_position += offset
	if is_finite(observed_hero.x):
		observed_hero += offset
	hero_before_step += offset

func command(point: Vector2, use_shake: bool = false) -> bool:
	if _earthshaker_busy(): return false
	if not use_shake and world.has_method("companion_work_target"):
		var task: Dictionary = world.companion_work_target(point)
		if not task.is_empty(): return _command_work(task)
	if point.distance_to(hero.global_position)>680.0:
		_react("A little closer?",2.2)
		return false
	if _blocked(point):
		if not Skills.has_skill("shake") or shake_cooldown>0.0 or not world.has_method("companion_can_dig") or not world.call("companion_can_dig",point):
			_react("Learning to dig!" if not Skills.has_skill("shake") else "Resting paws: %ds" % ceili(shake_cooldown) if shake_cooldown>0.0 else "Upgrade your tool for this rock",2.4)
			return false
		var cell: Vector2i = world.call("_world_to_cell",point)
		var landing := _earthshaker_landing(cell)
		if not is_finite(landing.x):
			_react("Need an open path",2.0)
			return false
		destination=landing
		task_point=world.call("_cell_center",cell)
		var landing_cell: Vector2i = world.call("_world_to_cell",landing)
		earthshaker_direction=cell-landing_cell
		mode="dig"
	else:
		destination=point
		mode="command"
	action="idle"
	loot_id=""
	assist_action=false
	automatic_task=false
	route.clear()
	route_goal=Vector2(INF,INF)
	_ping(point)
	_react("Digging time!" if mode=="dig" else "On my way!",1.8)
	return true

func _think() -> void:
	var range_value: float = 440.0 if Skills.has_skill("long_beam") else 220.0
	if lamp.base_beam_length != range_value: lamp.configure(Color("ffe0a0"),facing,0.0,range_value)
	if mode=="hold" and (hold_time>6.0 or hero.global_position.distance_to(global_position)>300.0): recall()
	# A deliberate command keeps priority until it finishes. Routine help then resumes.
	if mode not in ["follow","fetch"]: return
	if _try_auto_dig(): return
	if mode=="fetch":
		var found: bool = false
		for drop in _loot():
			if String(drop.id)==loot_id:
				destination=Vector2(drop.position)
				found=true
				break
		if not found: recall()
	if mode=="follow":
		destination=hero.global_position
		var best: float = 440.0 if Skills.has_skill("ore_nose") else 280.0
		for drop in _loot():
			var distance: float = global_position.distance_to(Vector2(drop.position))
			if Vector2(drop.position).distance_to(hero.global_position)<=HELP_RADIUS and int(failed_loot.get(String(drop.id),0))<Time.get_ticks_msec() and distance<best and float(drop.get("age",1.0))>0.15 and not _blocked(Vector2(drop.position)):
				best=distance
				loot_id=String(drop.id)
				destination=Vector2(drop.position)
				mode="fetch"
				automatic_task=true
	if mode=="follow" and _try_auto_work(): return
	if mode=="follow": _auto_scout()

func _mining_held() -> bool:
	return world.get("external_mine_held")==true or Input.is_action_pressed("mine")

func _hero_mining_toward_task() -> bool:
	var offset: Vector2 = task_point-hero.global_position
	return _mining_held() and offset.length_squared()<=170.0*170.0 and Vector2(hero.get("facing_vector")).dot(offset)>0.0

func _automatic_task_expired() -> bool:
	if not automatic_task or mode=="earthshaker": return false
	if destination.distance_to(hero.global_position)>HELP_RADIUS or global_position.distance_to(hero.global_position)>HELP_RADIUS+80.0: return true
	if mode=="scout": return _mining_held()
	if mode=="dig":
		if not _mining_held(): return true
		# Retarget a wall the hero finished first, but preserve our own recovery frames.
		if action!="shake" or action_clock<0.44: return not bool(world.call("companion_can_dig",task_point))
	return false

func _try_auto_dig() -> bool:
	var earthshaker_ready: bool = Skills.has_skill("shake") and shake_cooldown<=0.0
	var assist: bool = Skills.has_skill("teamwork") and assist_cooldown<=0.0
	if not (earthshaker_ready or assist) or not _mining_held() or not world.has_method("companion_can_dig"): return false
	# Sample only the wall being faced. Do not scan or dig unrelated terrain.
	var aim: Vector2 = Vector2(hero.get("facing_vector")).normalized()
	for reach in [40.0,64.0,88.0]:
		var point: Vector2 = hero.global_position+aim*reach
		if not bool(world.call("companion_can_dig",point)): continue
		var cell: Vector2i = world.call("_world_to_cell",point)
		point=world.call("_cell_center",cell)
		var direction := Vector2i(signf(aim.x),0) if absf(aim.x)>absf(aim.y) else Vector2i(0,signf(aim.y))
		var landing: Vector2 = _earthshaker_landing(cell,direction) if earthshaker_ready else _reachable_floor(point)
		if not is_finite(landing.x) or landing.distance_to(hero.global_position)>160.0: continue
		mode="dig"
		automatic_task=true
		assist_action=not earthshaker_ready
		earthshaker_direction=direction
		task_point=point
		destination=landing
		loot_id=""
		route.clear()
		if global_position.distance_to(landing)<=(9.0 if assist_action else 0.5): _begin_shake()
		return true
	return false

func _reachable_floor(point: Vector2) -> Vector2:
	if not _blocked(point) and _segment_clear(global_position,point): return point
	var tile: float = 64.0 if world.has_method("_is_floor") else 48.0
	var best: Vector2 = Vector2(INF,INF)
	var distance: float = INF
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var candidate: Vector2 = point+offset*tile
		var score: float = global_position.distance_squared_to(candidate)
		if score<distance and not _blocked(candidate) and _segment_clear(global_position,candidate):
			best=candidate
			distance=score
	return best

func _auto_scout() -> void:
	# Ore Nose and Echo assist exploration without moving the player or changing worlds.
	if _mining_held(): return
	if Skills.has_skill("ore_nose") and sniff_clock<=0.0 and world.has_method("companion_ore_target"):
		sniff_clock=10.0
		var ore: Vector2 = world.call("companion_ore_target",hero.global_position)
		if is_finite(ore.x) and ore.distance_to(hero.global_position)<=HELP_RADIUS and (not is_finite(last_sniff.x) or ore.distance_to(last_sniff)>16.0):
			last_sniff=ore
			guide_kind="ore_nose"
			guide_point=ore
			guide_time=12.0
			_ping(ore)
			_react("Sniff sniff... ore!",2.4,true)
			var landing: Vector2 = _reachable_floor(ore)
			if is_finite(landing.x) and landing.distance_to(hero.global_position)<=HELP_RADIUS:
				destination=landing
				mode="scout"
				automatic_task=true
			return
	if not Skills.has_skill("echo") or echo_clock>0.0 or guide_time>0.0: return
	echo_clock=12.0
	if is_finite(last_echo_origin.x) and last_echo_origin.distance_to(hero.global_position)<160.0: return
	var passage: Vector2 = _scout_target("echo")
	if not is_finite(passage.x) or passage.distance_to(hero.global_position)<96.0: return
	last_echo_origin=hero.global_position
	guide_kind="echo"
	guide_point=passage
	guide_time=20.0
	_ping(passage)
	_react("A way deeper!",2.4,true)

func _loot() -> Array:
	return world.call("companion_loot_candidates") if world.has_method("companion_loot_candidates") else []

func _begin_shake() -> void:
	if (assist_cooldown if assist_action else shake_cooldown)>0.0:
		recall()
		return
	action_clock=0.0
	if assist_action:
		assist_cooldown=2.5
		action="shake"
		facing=(task_point-global_position).normalized()
		return
	mode="earthshaker"
	action="earthshaker"
	earthshaker_dug=0
	facing=Vector2(earthshaker_direction)
	_react("Earthshaker!",1.4,automatic_task)

func _earthshaker_busy() -> bool:
	return mode in ["earthshaker","earthshaker_return"]

func _earthshaker_landing(cell: Vector2i, direction: Vector2i = Vector2i.ZERO) -> Vector2:
	var best := Vector2(INF,INF)
	var distance := INF
	for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if direction != Vector2i.ZERO and offset != -direction: continue
		var landing: Vector2 = world.call("_cell_center",cell+offset)
		var score := global_position.distance_squared_to(landing)
		if score < distance and not _blocked(landing) and (direction == Vector2i.ZERO or _segment_clear(global_position,landing)):
			best=landing
			distance=score
	return best

func _update_earthshaker(delta: float) -> void:
	if action == "earthshaker":
		if automatic_task and not _hero_mining_toward_task():
			recall()
			return
		action_clock+=delta
		if action_clock < EARTHSHAKER_WINDUP: return
		action="earthshaker_dash"
		action_clock=0.0
		destination=global_position
	action_clock+=delta
	if global_position.is_equal_approx(destination) and not _open_earthshaker_tile():
		_finish_earthshaker()
		return
	var next := global_position.move_toward(destination,EARTHSHAKER_SPEED*delta)
	if not _segment_clear(global_position,next):
		_finish_earthshaker()
		return
	global_position=next

func _open_earthshaker_tile() -> bool:
	if earthshaker_dug >= EARTHSHAKER_LENGTH: return false
	if earthshaker_dug > 0:
		var cell: Vector2i = world.call("_world_to_cell",destination)
		task_point=world.call("_cell_center",cell+earthshaker_direction)
	if int(world.call("companion_dig",task_point,false)) == 0: return false
	earthshaker_dug+=1
	dug_total+=1
	shake_cooldown=EARTHSHAKER_RECHARGE
	destination=task_point
	AudioDirector.play_mining("stone",true,false,false)
	return true

func _earthshaker_roll() -> float:
	return action_clock*EARTHSHAKER_ROLL_RATE*TAU

func _draw_earthshaker_effect() -> void:
	if action != "earthshaker_dash": return
	var roll := _earthshaker_roll()
	earthshaker_fx.draw_set_transform(Vector2(0,EARTHSHAKER_BODY_HEIGHT),facing.angle())
	var spiral := PackedVector2Array()
	for index in range(21):
		var progress := float(index)/20.0
		var offset := sin(roll+progress*TAU*1.2)*lerpf(8.0,23.0,progress)
		spiral.append(Vector2(53.0-progress*124.0,offset))
	earthshaker_fx.draw_polyline(spiral,Color(0.56,0.27,0.10,0.65),4.0,true)
	earthshaker_fx.draw_polyline(spiral,Color(1.0,0.74,0.32,0.96),1.7,true)
	for index in range(5):
		var pulse := fposmod(action_clock*3.4+float(index)*0.21,1.0)
		var lift := sin(roll*0.5+float(index)*2.4)*lerpf(12.0,30.0,pulse)
		var origin := Vector2(-9.0-pulse*66.0,lift)
		var tint := Color(1.0,0.72,0.36,0.78*(1.0-pulse))
		earthshaker_fx.draw_line(origin,origin-Vector2(9.0+pulse*13.0,-lift*0.10),tint,2.0,true)
	var reach := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in EARTHSHAKER_PAW:
		reach.append(Vector2(17.0+(point.x-950.0)*0.57,sin(roll)*12.0+(point.y-400.0)*0.42))
		uv.append(point/SHAKE.get_size())
	earthshaker_fx.draw_polygon(reach,PackedColorArray([Color.WHITE]),uv,SHAKE)

func _finish_earthshaker() -> void:
	recall()
	mode="earthshaker_return"

func _update_earthshaker_return(delta: float) -> void:
	if global_position.distance_to(hero.global_position) <= Separation.COMFORT+4.0:
		recall()
		return
	moving=false
	_move(delta)
	action="walk" if moving else "idle"

func dig_together_in_progress() -> bool:
	return _earthshaker_busy() or (mode == "dig" and not assist_action)


func shake_nearby() -> bool:
	if not Skills.has_skill("shake") or shake_cooldown>0.0 or dig_together_in_progress(): return false
	var best: Vector2=Vector2(INF,INF)
	var distance: float=INF
	for y in range(-3,4):
		for x in range(-3,4):
			var point: Vector2=hero.global_position+Vector2(x,y)*40.0
			if world.has_method("companion_can_dig") and world.call("companion_can_dig",point) and is_finite(_earthshaker_landing(world.call("_world_to_cell",point)).x):
				var score: float=point.distance_to(hero.global_position)
				if score<distance: best=point; distance=score
	if not is_finite(best.x):
		_react("Tap an ordinary wall",2.4)
		return false
	return command(best,true)

func _update_action(delta: float) -> void:
	var previous: float = action_clock
	action_clock += delta
	if action=="pickup" and previous<0.50 and action_clock>=0.50:
		var radius: float = 100.0 if Skills.has_skill("big_paws") else 32.0
		var collected: int = int(world.call("companion_collect_loot",global_position,radius)) if world.has_method("companion_collect_loot") else 0
		collected_total += collected
		Skills.earn(collected)
		if collected>0: _react("Got %d! +%d paws" % [collected,collected],2.2,true)
		elif not loot_id.is_empty(): failed_loot[loot_id]=Time.get_ticks_msec()+10000
	if action=="shake" and (mode=="dig" or assist_action) and previous<0.44 and action_clock>=0.44:
		if automatic_task and not _hero_mining_toward_task():
			recall()
			return
		var count: int = int(world.call("companion_dig",task_point,false)) if world.has_method("companion_dig") else 0
		dug_total+=count
		if count>0:
			_react("Teamwork!",2.2,automatic_task)
			AudioDirector.play_mining("stone",true,false,false)
	if action_clock>=(0.72 if action=="pickup" else 0.84): recall()

func _draw_pose() -> void:
	var dashing := action == "earthshaker_dash"
	earthshaker_fx.visible=dashing
	if dashing:
		var roll := _earthshaker_roll()
		sprite.texture=SHAKE
		sprite.frame=7
		sprite.offset=Vector2.ZERO
		sprite.position=Vector2(0,EARTHSHAKER_BODY_HEIGHT)+facing*4.0
		sprite.rotation=facing.angle()+sin(roll)*0.12
		sprite.scale=Vector2(1.19,0.36+0.64*absf(cos(roll)))*(74.0/256.0)
		sprite.flip_v=cos(roll)<0.0
		lamp.position=sprite.position+facing*23.0
		lamp.set_direction(facing)
		earthshaker_fx.queue_redraw()
		return
	sprite.offset=Vector2(0,-114)
	sprite.flip_v=false
	var row: int = 1 if absf(facing.x)>absf(facing.y) and facing.x>0 else 3 if absf(facing.x)>absf(facing.y) else 0 if facing.y>=0 else 2
	var frame: int = 0
	sprite.texture=WALK
	if action=="walk": frame=int(animation_clock*(13.0 if mode=="earthshaker_return" else 8.0))%4
	elif action=="earthshaker":
		sprite.texture=SHAKE
		frame=mini(3,int(action_clock*4.0/EARTHSHAKER_WINDUP))
	elif action in ["pickup","eat"]:
		sprite.texture=PICKUP
		frame=mini(3,int(action_clock/0.18))
	elif action in ["shake", "tunnel", "work"]:
		sprite.texture=SHAKE
		frame=int(action_clock/0.21)%4 if action in ["tunnel","work"] else mini(3,int(action_clock/0.21))
	sprite.frame=row*4+frame
	# Small whole-body gestures layer over the existing authored directional frames.
	var breath: float=sin(animation_clock*2.6)*0.016 if action=="idle" else 0.0
	var happy: float=maxf(0.0,sin(feedback_time*9.0))*2.0 if feedback_time>0.0 else 0.0
	sprite.scale=Vector2(1.0-breath*0.4,1.0+breath)*(74.0/256.0)
	sprite.position.y=-happy
	sprite.rotation=sin(animation_clock*2.0)*0.035 if action=="idle" and fmod(idle_clock,9.0)>6.5 else 0.0
	# Helmet light follows the lamp in each real directional frame.
	lamp.position=Vector2(10 if row==1 else -10 if row==3 else 0,-56 if row!=2 else -61)
	if action=="pickup" and frame in [1,2]: lamp.position.y+=16.0
	lamp.set_direction(facing)

func _blocked(point: Vector2) -> bool:
	var bounds: Vector2=hero.get("world_size")
	if point.x<24.0 or point.y<24.0 or point.x>bounds.x-24.0 or point.y>bounds.y-24.0: return true
	if world.has_method("companion_collision_at"): return bool(world.call("companion_collision_at",point))
	if world.has_method("collision_at"): return bool(world.call("collision_at",point))
	if world.has_method("_surface_collides"): return bool(world.call("_surface_collides",point))
	if world.has_method("_player_collides"): return bool(world.call("_player_collides",point))
	if world.has_method("_resolve_motion"):
		var resolved: Vector2 = world.call("_resolve_motion",point,Vector2.ZERO)
		return resolved.distance_to(point)>0.5
	return false

func _segment_clear(a: Vector2,b: Vector2) -> bool:
	var steps: int = maxi(1,ceili(a.distance_to(b)/12.0))
	for i in range(1,steps+1):
		if _blocked(a.lerp(b,float(i)/float(steps))): return false
	return true

func _nearby_floor(point: Vector2) -> Vector2:
	var best: Vector2 = Vector2(INF,INF)
	var score: float = INF
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var candidate: Vector2 = point+offset*48.0
		if not _blocked(candidate) and candidate.distance_to(global_position)<score:
			best=candidate
			score=candidate.distance_to(global_position)
	return best

func _move(delta: float) -> void:
	if mode not in ["follow","earthshaker_return"]:
		_move_task(delta)
		return
	follow_step_ran = true
	separation_ticks += 1
	destination = hero.global_position
	var distance_to_hero := global_position.distance_to(hero.global_position)
	var next: Vector2 = destination
	var have_route := distance_to_hero > Separation.COMFORT
	if have_route and not _segment_clear(global_position, destination):
		if route.is_empty() or route_goal.distance_to(destination) > 30.0:
			if path_cooldown <= 0.0:
				path_cooldown = 0.9
				route = _path_to(destination)
				route_goal = destination
			else:
				have_route = false
		while not route.is_empty() and global_position.distance_to(route[0]) < 0.5:
			route.pop_front()
		if route.is_empty():
			have_route = false
		else:
			next = route[0]
	else:
		route.clear()
	var speed: float = 280.0 * (1.60 if Skills.has_skill("trailrunner") else 1.0)
	if mode == "earthshaker_return":
		# Approach at a speed the follower's lookahead can safely brake from.
		speed = clampf((distance_to_hero-Separation.COMFORT)/Separation.LOOKAHEAD,65.0,580.0)
	elif distance_to_hero > 240.0:
		speed = maxf(speed, 580.0)
	var preferred := Vector2.ZERO
	if have_route:
		preferred = (next - global_position).limit_length(speed * delta)
		if next.is_equal_approx(destination):
			preferred = preferred.limit_length(maxf(0.0, distance_to_hero - Separation.COMFORT))
	var step: Vector2 = separation.choose(global_position, hero_before_step, hero.global_position,
		observed_velocity, preferred, speed, delta, _segment_clear)
	if separation.trapped:
		trapped_ticks += 1
	if step.length_squared() > 0.01:
		global_position += step
		facing = step.normalized()
		moving = true
		if world.has_method("actor_draw_depth"):
			z_index = world.actor_draw_depth(position)

func _move_task(delta: float) -> void:
	var next: Vector2 = destination
	if not _segment_clear(global_position,destination):
		if route.is_empty() or route_goal.distance_to(destination)>30.0:
			if path_cooldown>0.0: return
			path_cooldown=0.9
			route=_path_to(destination)
			route_goal=destination
		if route.is_empty():
			if mode!="follow":
				if mode=="fetch": failed_loot[loot_id]=Time.get_ticks_msec()+10000
				if not automatic_task: _react("Need an open path",2.0)
				recall()
			return
		while not route.is_empty() and global_position.distance_to(route[0])<0.5: route.pop_front()
		if route.is_empty(): return
		next=route[0]
	else: route.clear()
	if mode=="homeward" and global_position.distance_to(hero.global_position)>175.0:
		feeling="Waiting for you"
		return
	var speed: float = 280.0*(1.60 if Skills.has_skill("trailrunner") else 1.0)
	if mode=="follow" and global_position.distance_to(hero.global_position)>240.0: speed=maxf(speed,580.0)
	var offset: Vector2 = next-global_position
	var step: Vector2 = offset.limit_length(speed*delta)
	if not _segment_clear(global_position,global_position+step):
		route.clear()
		return
	if step.length_squared()>0.01:
		global_position+=step
		facing=offset.normalized()
		moving=true

func _path_to(point: Vector2) -> Array[Vector2]:
	path_searches+=1
	var collision_results: Dictionary = {}
	var tile: float = 64.0 if world.has_method("_is_floor") else 48.0
	var start: Vector2i = Vector2i((global_position/tile).floor())
	var goal: Vector2i = Vector2i((point/tile).floor())
	var frontier: Array[Vector2i] = [start]
	var came: Dictionary = {start:start}
	var cursor: int = 0
	var found: bool = false
	while cursor<frontier.size() and cursor<2600:
		var cell: Vector2i = frontier[cursor]
		cursor+=1
		if cell==goal:
			found=true
			break
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var candidate: Vector2i = cell+offset
			var center: Vector2 = (Vector2(candidate)+Vector2(0.5,0.5))*tile
			if came.has(candidate) or candidate.x<0 or candidate.y<0: continue
			if _path_point_blocked(center,collision_results): continue
			if not _path_segment_clear((Vector2(cell)+Vector2(0.5,0.5))*tile,center,collision_results): continue
			came[candidate]=cell
			frontier.append(candidate)
	var result: Array[Vector2] = []
	if not found: return result
	var cell: Vector2i = goal
	while cell!=start:
		result.push_front((Vector2(cell)+Vector2(0.5,0.5))*tile)
		cell=Vector2i(came[cell])
	var start_center: Vector2=(Vector2(start)+Vector2(0.5,0.5))*tile
	if global_position.distance_to(start_center)>0.5 and _path_segment_clear(global_position,start_center,collision_results): result.push_front(start_center)
	result.append(point)
	return result

func _scout_target(kind: String) -> Vector2:
	var point: Vector2 = Vector2(INF,INF)
	if kind=="ore_nose" and world.has_method("companion_ore_target"):
		point=world.call("companion_ore_target",global_position)
	elif kind in ["echo","homeward"]:
		if world.has_method("prepare_tunnel_home"):
			point=world.call("guide_target","up" if kind=="homeward" else "down")
		elif world.has_method("_is_floor"): point=world.get("up_shaft_position") if kind=="homeward" else world.get("down_shaft_position")
		elif world.has_method("_terrain_is_solid"): point=world.call("entry_spawn") if kind=="homeward" else world.get("depth_entrance")
		elif world.has_method("_entry_spawn"):
			point=world.call("_entry_spawn") if kind=="homeward" else world.get("depth_entrance")
		elif world.has_method("guide_target"): point=world.call("guide_target","hubEntrance")
	return point

func scout(kind: String) -> bool:
	if _earthshaker_busy() or not Skills.has_skill(kind): return false
	var point: Vector2 = _scout_target(kind)
	if not is_finite(point.x): return false
	automatic_task=false
	assist_action=false
	guide_kind=kind
	guide_point=point
	guide_time=20.0 if kind!="homeward" else 120.0
	_ping(point)
	_react("This way home!" if kind=="homeward" else "A way deeper!" if kind=="echo" else "I smell ore!",2.5)
	facing=(point-global_position).normalized()
	if kind=="echo":
		mode="hold"
		destination=global_position
		return true
	if _blocked(point): point=_nearby_floor(point)
	if not is_finite(point.x): return false
	destination=point
	mode="homeward" if kind=="homeward" else "scout"
	route.clear()
	route_goal=Vector2(INF,INF)
	return true

func _ping(point: Vector2) -> void:
	if not is_instance_valid(marker): return
	marker.global_position=point+Vector2(0,-25)
	marker_time=20.0
	marker.visible=true

func debug_snapshot() -> Dictionary:
	return {"mode":mode,"action":action,"position":global_position,"destination":destination,"collected":collected_total,"dug":dug_total,"frame":sprite.frame,"light":lamp.debug_snapshot(),"shake_cooldown":shake_cooldown,"automatic_task":automatic_task,"path_searches":path_searches,"work_hits":work_hits,"work_key":work_task.get("key",""),"worm":worm_patch.snapshot() if is_instance_valid(worm_patch) else {},"period":work_period() if world.has_method("companion_work_period") else 0.0}

func _react(message: String, duration: float=2.0, automatic: bool=false) -> void:
	if automatic:
		if auto_feedback_cooldown>0.0: return
		auto_feedback_cooldown=8.0
	feedback=message
	feedback_time=duration

func pet() -> void:
	_react("Happy little paws!",2.5)

func status_text() -> String:
	if mode == "earthshaker": return "Earthshaker!"
	if mode == "earthshaker_return": return "Running back to you"
	if _worm_boost() > 0.0: return "Worm power · %ds" % ceili(_worm_boost())
	if mode == "worm": return "Found a tasty worm!"
	if mode == "work": return "Mining for you" if action == "work" else "Off to mine"
	if action=="pickup": return "Scooping up ore"
	if action=="shake": return "Helping you dig!" if assist_action else "Earthshaker!"
	match mode:
		"fetch": return "Fetching loose ore"
		"dig": return "Off to dig"
		"command": return "On my way"
		"scout": return "Following my nose"
		"homeward": return "Waiting for you" if global_position.distance_to(hero.global_position)>175.0 else "Leading you home"
		"hold": return "Lighting this spot"
	return "Right beside you"

func direction_hint() -> String:
	if guide_time<=0.0 or not is_finite(guide_point.x): return ""
	var offset: Vector2=guide_point-hero.global_position
	var arrow: String="Right" if absf(offset.x)>absf(offset.y) and offset.x>0 else "Left" if absf(offset.x)>absf(offset.y) else "Down" if offset.y>0 else "Up"
	return ("Ore" if guide_kind=="ore_nose" else "Home" if guide_kind=="homeward" else "Passage")+" · "+arrow+" · "+str(roundi(offset.length()/48.0))+" steps"


# These results live only in the caller's synchronous path search.
# Movement/separation outside that search still use the original collision query.
func _path_point_blocked(point: Vector2, results: Dictionary) -> bool:
	if results.has(point): return bool(results[point])
	var blocked: bool = _blocked(point)
	results[point] = blocked
	return blocked

func _path_segment_clear(a: Vector2, b: Vector2, results: Dictionary) -> bool:
	var steps: int = maxi(1,ceili(a.distance_to(b)/12.0))
	for i in range(1,steps+1):
		if _path_point_blocked(a.lerp(b,float(i)/float(steps)),results): return false
	return true

func _command_work(task: Dictionary, automatic: bool = false) -> bool:
	var point: Vector2 = task.point
	if point.distance_to(hero.global_position)>HELP_RADIUS:
		_react("A little closer?",2.2)
		return false
	var landing: Vector2 = Vector2(INF,INF)
	var best: float = INF
	# Select a reachable adjacent stand point, never tunnel through a blocked route.
	for radius in [32.0,48.0,64.0,80.0]:
		for index in 16:
			var candidate: Vector2 = point+Vector2.from_angle(float(index)*TAU/16.0)*radius
			var score: float = global_position.distance_squared_to(candidate)
			if score>=best or _blocked(candidate) or not _work_line_clear(candidate,point): continue
			if not _segment_clear(global_position,candidate):
				if automatic or _path_to(candidate).is_empty(): continue
			if world.has_method("_clear_mining_line") and not world.call("_clear_mining_line",candidate,point,true): continue
			landing=candidate
			best=score
			if automatic: break
		if automatic and is_finite(landing.x): break
	if not is_finite(landing.x):
		if not automatic: _react("Need an open path",2.0)
		return false
	recall()
	work_task=task.duplicate()
	task_point=point
	destination=landing
	mode="work"
	automatic_task=automatic
	if not automatic:
		_ping(point)
		_react("I'll mine this for you!",2.2)
	return true

func _work_valid() -> bool:
	if work_task.is_empty() or task_point.distance_to(hero.global_position)>HELP_RADIUS: return false
	var current: Dictionary = world.companion_work_target(task_point)
	return current.get("key","") == work_task.get("key","")

func _update_work(delta: float) -> void:
	if not _work_valid():
		recall()
		return
	facing=(task_point-global_position).normalized()
	action_clock+=delta
	work_clock+=delta
	if work_clock < work_period(): return
	work_clock=0.0
	world.companion_work_hit(work_task)
	work_hits+=1
	if not _work_valid():
		recall()
		_react("All done!",2.0)

func _work_line_clear(from: Vector2, to: Vector2) -> bool:
	if world.has_method("_surface_collides"): return true
	var target: Vector2i = world._world_to_cell(to)
	var steps: int = maxi(1,ceili(from.distance_to(to)/8.0))
	for index in range(1,steps):
		var point: Vector2=from.lerp(to,float(index)/float(steps))
		if world._world_to_cell(point)==target: return true
		if world.has_method("_terrain_is_solid"):
			if world._terrain_is_solid(world._world_to_cell(point)): return false
		elif world.has_method("_is_floor"):
			if not world._is_floor(world._world_to_cell(point)): return false
		elif world.blocks.has(world._world_to_cell(point)): return false
	return true

func _worm_boost() -> float:
	return float(worm_patch.boost_remaining()) if is_instance_valid(worm_patch) else 0.0

func work_period() -> float:
	if _worm_boost() > 0.0: return float(world.companion_hero_period(work_task))
	return float(world.companion_work_period())

func _try_worm() -> bool:
	if not is_instance_valid(worm_patch) or _worm_boost()>0.0: return false
	var worm: Node2D = worm_patch.nearest(global_position)
	if not is_instance_valid(worm): return false
	resume_work = work_task.duplicate() if mode=="work" and not automatic_task else {}
	eating_worm=worm
	destination=worm.global_position
	mode="worm"
	action="idle"
	automatic_task=true
	route.clear()
	return true

func _try_auto_work() -> bool:
	if not autonomous_enabled or auto_work_clock>0.0 or not world.has_method("companion_work_target"): return false
	auto_work_clock=1.0
	var points: Array[Vector2] = []
	var tile: float = 64.0 if world.has_method("_is_floor") else 48.0
	var origin: Vector2=global_position
	# Bounded local scan, one per second. Prefer nearby exposed resources.
	for radius in [48.0,96.0,144.0,216.0,288.0]:
		for i in 12:
			var point: Vector2=origin+Vector2.from_angle(float(i)*TAU/12.0)*radius
			if not world.has_method("_surface_collides"): point=world._cell_center(world._world_to_cell(point))
			points.append(point)
	var seen: Dictionary = {}
	var attempts: int = 0
	for point in points:
		if point.distance_to(hero.global_position)>HELP_RADIUS: continue
		var task: Dictionary=world.companion_work_target(point)
		if task.is_empty() or seen.has(task.key): continue
		seen[task.key]=true
		attempts+=1
		if _command_work(task,true): return true
		if attempts>=6: break
	return false
