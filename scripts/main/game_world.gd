extends Node3D

const CAM_OFFSET := Vector3(0.0, 18.5, 13.5)

var _world_info: Dictionary = {}
var _fountain: Node3D
var _player: PlayerController
var _camera: Camera3D
var _hud: GameHUD
var _quest_dlg: QuestDialog
var _forge_dlg: ForgeDialog
var _inv_dlg: InventoryDialog
var _menu_dlg: MenuDialog

func _ready() -> void:
	add_to_group("game_world_controller")
	_setup_lighting()
	_world_info = OpenWorldBuilder.build_world(self)
	_fountain = _world_info.get("fountain")

	_spawn_npcs()
	_spawn_player()
	_spawn_camera()
	_spawn_spawner()
	_setup_ui()

	if "--capture-preview" in OS.get_cmdline_user_args():
		_run_capture_preview()

func _setup_lighting() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.56, 0.92)
	sky_mat.sky_horizon_color = Color(0.76, 0.88, 0.98)
	sky_mat.ground_bottom_color = Color(0.26, 0.42, 0.25)
	sky_mat.ground_horizon_color = Color(0.55, 0.72, 0.55)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.74, 0.84, 0.96)
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.35
	env.glow_intensity = 0.38
	env.glow_bloom = 0.05
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 65.0
	sun.rotation_degrees = Vector3(-52.0, -34.0, 0.0)
	add_child(sun)

func _spawn_npcs() -> void:
	var positions: Dictionary = _world_info.get("npc_positions", {})
	for role in positions.keys():
		var npc := HubNPC.new()
		npc.setup(role, positions[role])
		add_child(npc)

func _spawn_player() -> void:
	_player = PlayerController.new()
	_player.position = Vector3(0.0, 0.0, 10.5)
	var positions: Dictionary = _world_info.get("npc_positions", {})
	_player.hub_npc_pos = positions.get("quest_commander", Vector3(0.0, 0.0, -9.5))
	add_child(_player)

func _spawn_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 42.0
	_camera.near = 0.5
	_camera.far = 160.0
	_camera.current = true
	add_child(_camera)
	_camera.global_position = _player.global_position + CAM_OFFSET
	_camera.look_at(_player.global_position + Vector3(0, 0.8, 0), Vector3.UP)

func _spawn_spawner() -> void:
	var spawner := ZoneSpawner.new()
	add_child(spawner)

func _setup_ui() -> void:
	_hud = GameHUD.new()
	add_child(_hud)
	_hud.set_player(_player)
	_hud.interact_requested.connect(_on_hud_interact)
	_hud.open_quests_requested.connect(_open_quest_dialog)
	_hud.open_inventory_requested.connect(_open_inventory_dialog)
	_hud.open_menu_requested.connect(_open_menu_dialog)
	_hud.recall_hub_requested.connect(_recall_to_hub)

	var modal_layer := CanvasLayer.new()
	modal_layer.layer = 10
	add_child(modal_layer)

	_quest_dlg = QuestDialog.new()
	modal_layer.add_child(_quest_dlg)

	_forge_dlg = ForgeDialog.new()
	modal_layer.add_child(_forge_dlg)

	_inv_dlg = InventoryDialog.new()
	modal_layer.add_child(_inv_dlg)

	_menu_dlg = MenuDialog.new()
	_menu_dlg.recall_hub_requested.connect(_recall_to_hub)
	_menu_dlg.check_ota_requested.connect(func():
		get_tree().change_scene_to_file("res://scenes/boot/ota_loader.tscn")
	)
	modal_layer.add_child(_menu_dlg)

func _process(delta: float) -> void:
	if is_instance_valid(_fountain):
		var crys := _fountain.get_node_or_null("FloatingCrystal")
		if crys:
			crys.rotation.y += delta * 1.4

	if is_instance_valid(_player) and is_instance_valid(_camera):
		var target_pos := _player.global_position + CAM_OFFSET
		_camera.global_position = _camera.global_position.lerp(target_pos, min(1.0, delta * 7.5))
		var shake_off := Vector3.ZERO
		if _player.camera_shake > 0.01:
			shake_off = Vector3(
				randf_range(-1.0, 1.0),
				randf_range(-0.6, 0.6),
				randf_range(-1.0, 1.0)
			) * _player.camera_shake
		_camera.global_position += shake_off
		_camera.look_at(_player.global_position + Vector3(0, 0.8, 0), Vector3.UP)

	var any_open := _quest_dlg.visible or _forge_dlg.visible or _inv_dlg.visible or _menu_dlg.visible
	_hud.modal_open = any_open

func _on_hud_interact() -> void:
	if is_instance_valid(_player) and is_instance_valid(_player.nearest_npc):
		interact_with_npc(_player.nearest_npc)

func interact_with_npc(npc: HubNPC) -> void:
	if not is_instance_valid(npc):
		return
	SoundFX.play("ui_click", -6.0)
	match npc.npc_role:
		"quest_commander":
			_open_quest_dialog()
		"weapon_forge":
			_open_forge_dialog()
		"med_bay":
			GameState.restore_full_hp()
			SoundFX.play("heal", -5.0)
			WorldEffects.spawn_nova_ring(self, _player.global_position, 3.5, Color(0.28, 1.0, 0.55))
			GameState.toast_message.emit("تم شحن طاقة الدرع بالكامل!", Color(0.32, 1.0, 0.55))

func _close_all_dialogs() -> void:
	_quest_dlg.close_dialog()
	_forge_dlg.close_dialog()
	_inv_dlg.close_dialog()
	_menu_dlg.close_dialog()

func _open_quest_dialog() -> void:
	_close_all_dialogs()
	_quest_dlg.open_dialog()

func _open_forge_dialog() -> void:
	_close_all_dialogs()
	_forge_dlg.open_dialog()

func _open_inventory_dialog() -> void:
	_close_all_dialogs()
	_inv_dlg.open_dialog()

func _open_menu_dialog() -> void:
	_close_all_dialogs()
	_menu_dlg.open_dialog()

func _recall_to_hub() -> void:
	if is_instance_valid(_player):
		_player.respawn_to_hub()
		WorldEffects.spawn_nova_ring(self, _player.global_position, 3.2, Color(0.22, 0.88, 1.0))
		GameState.toast_message.emit("عدت إلى مدينة الآليين", Color(0.32, 0.90, 1.0))

func _run_capture_preview() -> void:
	var out_dir := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/e42d034f-fa32-4a60-a909-806047bb8d78"
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout

	# 1. Hub City Screenshot
	_player.global_position = Vector3(0.0, 0.0, 9.5)
	_camera.global_position = Vector3(0.0, 17.5, 19.5)
	_camera.look_at(Vector3(0.0, 0.8, 1.5), Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_hub.png")

	# 2. Solar Meadow Combat Screenshot with Robot, Laser Fire, Explosion & Hollow Nova Ring
	_player.global_position = Vector3(47.0, 0.0, 0.0)
	_camera.global_position = _player.global_position + CAM_OFFSET
	_camera.look_at(_player.global_position + Vector3(2.0, 0.8, 0.0), Vector3.UP)
	var demo_bot := EnemyBot.new()
	demo_bot.setup("scout_bot", Vector3(54.5, 0.0, -1.5))
	add_child(demo_bot)
	_player.set_aim_input(true, Vector2(1.0, -0.2).normalized())
	WorldEffects.spawn_explosion(self, Vector3(54.0, 0.9, -1.5), Color(1.0, 0.55, 0.15), 1.35)
	WorldEffects.spawn_nova_ring(self, _player.global_position, 6.0, Color(0.22, 0.90, 1.0))
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_combat.png")
	_player.set_aim_input(false, Vector2.ZERO)

	# 3. Weapon Forge UI Screenshot
	_player.global_position = Vector3(11.0, 0.0, 8.2)
	_camera.global_position = _player.global_position + CAM_OFFSET
	_camera.look_at(_player.global_position + Vector3(0, 0.8, 0), Vector3.UP)
	_open_forge_dialog()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_forge.png")

	get_tree().quit(0)
