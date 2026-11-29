extends Node

const Skills = preload("res://scripts/companion/mole_skills.gd")
var worm_power_remaining: float = 0.0
var ui_root: Control
var main: Node
var journal: CompanionJournal
var activity: Label
var button: TextureButton
var dig_together: TextureButton
var dig_together_countdown: Label
var dig_together_touch := -1
var dig_together_touch_origin := Vector2.ZERO
var touch_start: Vector2 = Vector2(INF,INF)
var touch_index: int = -1
var gesture_dragged: bool = false
var last_world_identity: String=""
var last_touch_msec: int=-10000
var web_cancel_callback: JavaScriptObject
var web_canceled_touches: Dictionary={}

func _ready() -> void:
	main=get_parent()
	ui_root=Control.new()
	ui_root.name="CompanionUI"
	ui_root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui_root.z_index=4095
	main.get_node("HUD").add_child(ui_root)
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button=TextureButton.new()
	button.name="CompanionPortrait"
	button.texture_normal=preload("res://assets/companion/mole-hud.png")
	button.ignore_texture_size=true
	button.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.tooltip_text="Mining companion · automatic help and skills"
	button.pressed.connect(open_skills)
	ui_root.add_child(button)
	_build_dig_together_button()
	journal=preload("res://scripts/companion/companion_journal.gd").new()
	journal.name="CompanionJournal"
	journal.owner_ui=self
	ui_root.add_child(journal)
	journal.closed.connect(main._on_commerce_closed)
	journal.command_requested.connect(_command_skill)
	activity=Label.new()
	activity.mouse_filter=Control.MOUSE_FILTER_IGNORE
	activity.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	activity.add_theme_font_size_override("font_size",16)
	activity.add_theme_color_override("font_color",Color("fff0c5"))
	activity.add_theme_color_override("font_outline_color",Color("38261e"))
	activity.add_theme_constant_override("outline_size",5)
	ui_root.add_child(activity)
	# Empty ground belongs to the movement pad; let the regular GUI reserve buttons.
	main.movement_pad.gui_input.connect(_on_world_gui_input)
	# Web maps touchcancel to an ordinary release. Keep the browser's cancellation.
	if OS.has_feature("web"):
		web_cancel_callback=JavaScriptBridge.create_callback(_on_web_touch_cancel)
		JavaScriptBridge.get_interface("window").addEventListener("touchcancel",web_cancel_callback,true)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _build_dig_together_button() -> void:
	dig_together = TextureButton.new()
	dig_together.name = "DigTogether"
	dig_together.texture_normal = Skills.DIG_TOGETHER_ICON
	dig_together.ignore_texture_size = true
	dig_together.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	dig_together.tooltip_text = "Dig Together"
	dig_together.focus_mode = Control.FOCUS_NONE
	dig_together.hide()
	dig_together.pressed.connect(_activate_dig_together)
	dig_together.gui_input.connect(_on_dig_together_gui_input)
	ui_root.add_child(dig_together)
	dig_together_countdown = Label.new()
	dig_together_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dig_together_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dig_together_countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dig_together_countdown.add_theme_color_override("font_color", Color("fff0c5"))
	dig_together_countdown.add_theme_color_override("font_outline_color", Color("231a24"))
	dig_together_countdown.add_theme_constant_override("outline_size", 7)
	dig_together.add_child(dig_together_countdown)
	dig_together_countdown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _on_dig_together_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		dig_together.accept_event()
		if event.pressed and not event.canceled and not dig_together.disabled and dig_together_touch < 0:
			dig_together_touch = event.index
			dig_together_touch_origin = event.position
		elif not event.pressed and event.index == dig_together_touch:
			dig_together_touch = -1
			var canceled: bool = web_canceled_touches.erase(event.index) or event.canceled
			if not canceled and Rect2(Vector2.ZERO, dig_together.size).has_point(event.position):
				_activate_dig_together()
	elif event is InputEventScreenDrag and event.index == dig_together_touch:
		dig_together.accept_event()
		if event.position.distance_to(dig_together_touch_origin) >= 16.0:
			dig_together_touch = -1
	elif event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		dig_together.accept_event()


func _activate_dig_together() -> void:
	var mole := active_mole()
	if dig_together.is_visible_in_tree() and not dig_together.disabled and mole != null:
		mole.shake_nearby()
		_update_dig_together(mole)


func _update_dig_together(mole: MoleCompanion) -> void:
	var shown: bool = button.visible and main.mine_button.is_visible_in_tree() \
		and not main.tunnel_home_in_progress and mole != null and Skills.has_skill("shake") \
		and (main.developer_menu == null or not main.developer_menu.is_open()) \
		and String(main.phase) in ["mine", "depth", "endless"]
	var hud: PremiumHud = main.premium_hud
	hud.set_dig_together_layout(shown, shown and is_instance_valid(main.laser_button) and main.laser_button.visible)
	dig_together.visible = shown
	if not shown:
		dig_together_touch = -1
		return
	var rect: Rect2 = hud.dig_together_rect
	dig_together.position = rect.position
	if dig_together.size != rect.size:
		dig_together.size = rect.size
		dig_together_countdown.add_theme_font_size_override("font_size", roundi(rect.size.y * 0.39))
	var remaining := ceili(mole.shake_cooldown)
	var busy := mole.dig_together_in_progress()
	dig_together.disabled = busy or remaining > 0
	dig_together.self_modulate = Color(0.44, 0.44, 0.48, 0.85) if dig_together.disabled else Color.WHITE
	var caption := str(remaining) if remaining > 0 else "…" if busy else ""
	if dig_together_countdown.text != caption:
		dig_together_countdown.text = caption


func _exit_tree() -> void:
	if is_instance_valid(ui_root): ui_root.queue_free()

func reset_for_new_run() -> void:
	worm_power_remaining=0.0
	touch_start=Vector2(INF,INF)
	touch_index=-1
	gesture_dragged=false
	last_world_identity=""
	last_touch_msec=-10000
	web_canceled_touches.clear()
	activity.text=""
	for phase in ["surface","mine","depth","hub","deepheart","endless"]:
		var world: Node=main.get(phase+"_world")
		if not is_instance_valid(world): continue
		var mole: Node=world.get_node_or_null("MoleCompanion")
		if mole!=null: mole.reset_for_new_run()

func _layout() -> void:
	var size: Vector2=get_viewport().get_visible_rect().size
	var layout: Dictionary = main.premium_hud.layout_snapshot(size)
	var mobile: bool = bool(layout.iphone)
	var portrait: Rect2 = layout.companion
	button.position = portrait.position
	button.size = portrait.size
	activity.position = Vector2(portrait.position.x, portrait.end.y + 2)
	activity.size=Vector2(230 if mobile else 150,72)
	activity.add_theme_font_size_override("font_size",16 if mobile else 12)

func _process(_delta: float) -> void:
	if not bool(main.game_started): worm_power_remaining=0.0
	var worker: MoleCompanion=active_mole()
	if worker!=null and is_instance_valid(worker.hero) and bool(worker.hero.get("control_enabled")) and worker.world.is_visible_in_tree():
		worm_power_remaining=maxf(0.0,worm_power_remaining-_delta)
	# Crossing a seam in The Deep keeps the same companion and current command.
	var identity: String=String(main.phase)+":"+String(main.current_mine_id)
	if identity!=last_world_identity:
		dig_together_touch = -1
		last_world_identity=identity
		touch_index=-1
		touch_start=Vector2(INF,INF)
		var mole: MoleCompanion=active_mole()
		if mole!=null: mole.call_deferred("_spawn_beside_hero")
	button.visible=bool(main.game_started) and not bool(main.menu_open) and not bool(main.inventory_open) and not bool(main.conclusion_overlay.visible) and not main.call("_shop_panel_is_open") and not bool(main.orientation_guard_active)

	activity.visible=button.visible
	var active: MoleCompanion=worker
	_update_dig_together(active)
	if active!=null and activity.visible:
		var next_text: String=active.direction_hint()
		if next_text.is_empty():
			next_text=active.status_text()
			if next_text == "Right beside you": next_text=""
		if activity.text!=next_text: activity.text=next_text

func active_mole() -> MoleCompanion:
	var world: Node=main.get(String(main.phase)+"_world")
	return world.get_node_or_null("MoleCompanion") if is_instance_valid(world) else null

func open_skills() -> void:
	main.call("_open_commerce",Skills.config(),"companion")

func _command_skill(skill: String) -> void:
	if not Skills.has_skill(skill): return
	var mole: MoleCompanion=active_mole()
	if mole==null: return
	journal.close_journal()
	match skill:
		"fetch":
			mole.recall()
			mole.call("_react","Right beside you!",2.0)
		"shake":
			mole.shake_nearby()
		"homeward":
			if String(main.phase) == "endless":
				if not main.request_tunnel_home(): mole.call("_react","Stay close, little miner",2.4)
			elif not mole.scout(skill): mole.call("_react","Already home, little miner",2.4)
		"ore_nose","echo":
			if not mole.scout(skill): mole.call("_react","Nothing reachable yet",2.4)

func _on_web_touch_cancel(arguments: Array) -> void:
	var changed: JavaScriptObject=arguments[0].changedTouches
	for index in range(int(changed.length)):
		web_canceled_touches[int(changed.item(index).identifier)]=true

func _ground_input_enabled() -> bool:
	return button.visible and not bool(main.tunnel_home_in_progress) and not main.call("_shop_panel_is_open") and not bool(main.menu_open) and not bool(main.inventory_open) and main.movement_pad.is_visible_in_tree() and (main.developer_menu==null or not main.developer_menu.is_open())

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		last_touch_msec=Time.get_ticks_msec()
	if not _ground_input_enabled():
		touch_index=-1
		touch_start=Vector2(INF,INF)
		web_canceled_touches.clear()
	elif event is InputEventScreenTouch and not event.pressed and event.index!=touch_index and event.index!=dig_together_touch:
		web_canceled_touches.erase(event.index)

func _on_world_gui_input(event: InputEvent) -> void:
	_unhandled_input(event)

func _unhandled_input(event: InputEvent) -> void:
	if not _ground_input_enabled(): return
	# Ignore the emulated mouse stream while a real finger owns the gesture.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and (touch_index>=0 or Time.get_ticks_msec()-last_touch_msec<750): return
	var point: Vector2
	var released: bool=false
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_index>=0: return
			touch_start=event.position
			touch_index=event.index
			gesture_dragged=false
			return
		var canceled: bool=event.canceled or web_canceled_touches.has(event.index)
		web_canceled_touches.erase(event.index)
		if event.index!=touch_index: return
		touch_index=-1
		point=event.position
		released=not canceled and not gesture_dragged and point.distance_to(touch_start)<16.0
	elif event is InputEventScreenDrag:
		if event.index==touch_index and event.position.distance_to(touch_start)>=16.0: gesture_dragged=true
		return
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			touch_start=event.position
			gesture_dragged=false
			return
		point=event.position
		released=not gesture_dragged and point.distance_to(touch_start)<16.0
	elif event is InputEventMouseMotion:
		if event.position.distance_to(touch_start)>=16.0: gesture_dragged=true
		return
	else: return
	touch_start=Vector2(INF,INF)
	if not released: return
	var mole: MoleCompanion=active_mole()
	if mole==null: return
	var world_point: Vector2=mole.world.get_canvas_transform().affine_inverse()*point
	# Do not consume the release: the joystick must also stop the hero.
	mole.command(world_point)
