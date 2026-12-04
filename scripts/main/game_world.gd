extends Node3D

const EXPECTED_GAME_VERSION_INT := 6
const CAM_OFFSET := Vector3(0.0, 12.6, 11.2)
const TalentsDialogScript = preload("res://scripts/ui/talents_dialog.gd")
const WaveArenaManagerScript = preload("res://scripts/world/wave_arena_manager.gd")
const BiomeAtmosphereScript = preload("res://scripts/world/biome_atmosphere.gd")

var _world_info: Dictionary = {}
var _fountain: Node3D
var _player: PlayerController
var _camera: Camera3D
var _hud: GameHUD
var _quest_dlg: QuestDialog
var _forge_dlg: ForgeDialog
var _inv_dlg: InventoryDialog
var _talents_dlg: TalentsDialogScript
var _menu_dlg: MenuDialog
var _wave_mgr: WaveArenaManagerScript
var _world_env: WorldEnvironment
var _sun_light: DirectionalLight3D
var _biome_atmo: BiomeAtmosphereScript
var _preview_cam_lock: bool = false

func _enter_tree() -> void:
	_sync_ota_autoloads()

func _sync_ota_autoloads() -> void:
	var root := get_tree().root
	var gd := root.get_node_or_null("GameData")
	var gs := root.get_node_or_null("GameState")
	var sfx := root.get_node_or_null("SoundFX")
	if gd == null or gs == null or sfx == null:
		return
	var needs_sync := int(gd.get("GAME_VERSION_INT")) < EXPECTED_GAME_VERSION_INT \
		or not ("auto_fire_enabled" in gs) \
		or not ("music_enabled" in gs) \
		or not ("best_wave" in gs) \
		or not ("talents" in gs) \
		or not gs.has_method("upgrade_talent") \
		or not gs.has_method("is_vault_unlocked") \
		or not gs.has_method("record_wave_cleared") \
		or not sfx.has_method("set_music_state")
	if not needs_sync:
		return
	var s_gd := _load_fresh_script("res://scripts/autoload/game_data.gd")
	if s_gd != null:
		gd.set_script(s_gd)
	var s_gs := _load_fresh_script("res://scripts/autoload/game_state.gd")
	if s_gs != null:
		gs.set_script(s_gs)
		gs.call("_ready")
	var s_sfx := _load_fresh_script("res://scripts/autoload/sound_fx.gd")
	if s_sfx != null:
		for ch in sfx.get_children():
			sfx.remove_child(ch)
			ch.queue_free()
		sfx.set_script(s_sfx)
		sfx.call("_ready")

static func _load_fresh_script(gd_path: String) -> Script:
	var gdc_path := gd_path.replace(".gd", ".gdc")
	if FileAccess.file_exists(gdc_path):
		var s_bin := ResourceLoader.load(gdc_path, "", ResourceLoader.CACHE_MODE_IGNORE) as Script
		if s_bin != null:
			return s_bin
	if FileAccess.file_exists(gd_path):
		var src := FileAccess.get_file_as_string(gd_path)
		if not src.is_empty():
			var scr := GDScript.new()
			scr.source_code = src
			if scr.reload() == OK:
				return scr
	return null

func _ready() -> void:
	add_to_group("game_world_controller")
	_setup_lighting()
	_world_info = OpenWorldBuilder.build_world(self)
	_fountain = _world_info.get("fountain")

	_spawn_npcs()
	_spawn_player()
	_spawn_camera()
	_spawn_spawner()
	_spawn_biome_atmosphere()
	_setup_ui()

	if "--capture-preview" in OS.get_cmdline_user_args():
		_run_capture_preview()

func _setup_lighting() -> void:
	var we := WorldEnvironment.new()
	_world_env = we
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.54, 0.90)
	sky_mat.sky_horizon_color = Color(0.84, 0.88, 0.92)
	sky_mat.ground_bottom_color = Color(0.25, 0.40, 0.22)
	sky_mat.ground_horizon_color = Color(0.62, 0.72, 0.56)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	_sun_light = sun
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 0.65
	sun.shadow_opacity = 0.72
	sun.directional_shadow_max_distance = 58.0
	sun.rotation_degrees = Vector3(-50.0, -34.0, 0.0)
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
	_player.hub_npc_pos = positions.get("quest_commander", Vector3(0.0, 0.0, -8.8))
	add_child(_player)

func _spawn_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 38.0
	_camera.near = 0.5
	_camera.far = 160.0
	_camera.current = true
	add_child(_camera)
	_camera.global_position = _player.global_position + CAM_OFFSET
	_camera.look_at(_player.global_position + Vector3(0, 0.8, 0), Vector3.UP)

func _spawn_spawner() -> void:
	var spawner := ZoneSpawner.new()
	add_child(spawner)
	_wave_mgr = WaveArenaManagerScript.new()
	add_child(_wave_mgr)

func _spawn_biome_atmosphere() -> void:
	_biome_atmo = BiomeAtmosphereScript.new()
	_biome_atmo.name = "BiomeAtmosphere"
	_biome_atmo.setup(_world_env, _sun_light, _player)
	add_child(_biome_atmo)
	if is_instance_valid(_wave_mgr):
		_wave_mgr.wave_state_changed.connect(func(active: bool, _w: int, remaining: int, _best: int):
			if active and remaining > 0 and is_instance_valid(_biome_atmo):
				_biome_atmo.trigger_wave_pulse()
		)

func _setup_ui() -> void:
	_hud = GameHUD.new()
	add_child(_hud)
	_hud.set_player(_player)
	_hud.interact_requested.connect(_on_hud_interact)
	_hud.open_quests_requested.connect(_open_quest_dialog)
	_hud.open_inventory_requested.connect(_open_inventory_dialog)
	_hud.open_talents_requested.connect(_open_talents_dialog)
	_hud.open_menu_requested.connect(_open_menu_dialog)
	_hud.recall_hub_requested.connect(_recall_to_hub)
	if is_instance_valid(_wave_mgr) and _hud.has_method("update_wave_banner"):
		_wave_mgr.wave_state_changed.connect(_hud.update_wave_banner)

	var modal_layer := CanvasLayer.new()
	modal_layer.layer = 10
	add_child(modal_layer)

	_quest_dlg = QuestDialog.new()
	modal_layer.add_child(_quest_dlg)

	_forge_dlg = ForgeDialog.new()
	modal_layer.add_child(_forge_dlg)

	_inv_dlg = InventoryDialog.new()
	_inv_dlg.open_talents_requested.connect(_open_talents_dialog)
	modal_layer.add_child(_inv_dlg)

	_talents_dlg = TalentsDialogScript.new()
	modal_layer.add_child(_talents_dlg)

	_menu_dlg = MenuDialog.new()
	_menu_dlg.recall_hub_requested.connect(_recall_to_hub)
	_menu_dlg.enter_wave_arena_requested.connect(_enter_wave_arena)
	_menu_dlg.enter_vault_requested.connect(_enter_ancient_vault)
	_menu_dlg.check_ota_requested.connect(func():
		get_tree().change_scene_to_file("res://scenes/boot/ota_loader.tscn")
	)
	modal_layer.add_child(_menu_dlg)

func _process(delta: float) -> void:
	if is_instance_valid(_fountain):
		var crys := _fountain.get_node_or_null("FloatingCrystal")
		if crys:
			crys.rotation.y += delta * 1.4

	if not _preview_cam_lock and is_instance_valid(_player) and is_instance_valid(_camera):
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

	if is_instance_valid(_player) and SoundFX.has_method("set_music_state"):
		var boss_up := is_instance_valid(_hud) and is_instance_valid(_hud._boss_panel) and _hud._boss_panel.visible
		var wave_up := is_instance_valid(_wave_mgr) and _wave_mgr.wave_active
		if boss_up or wave_up or _player.current_zone == "ancient_vault":
			SoundFX.set_music_state("boss")
		elif _player.current_zone == "hub":
			SoundFX.set_music_state("hub")
		else:
			SoundFX.set_music_state("combat")

	var any_open := _quest_dlg.visible or _forge_dlg.visible or _inv_dlg.visible or _talents_dlg.visible or _menu_dlg.visible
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
	_talents_dlg.close_dialog()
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

func _open_talents_dialog() -> void:
	_close_all_dialogs()
	_talents_dlg.open_dialog()

func _open_menu_dialog() -> void:
	_close_all_dialogs()
	_menu_dlg.open_dialog()

func _recall_to_hub() -> void:
	if is_instance_valid(_wave_mgr) and _wave_mgr.wave_active:
		_wave_mgr.end_wave_run("")
	if is_instance_valid(_player):
		_player.respawn_to_hub()
		WorldEffects.spawn_nova_ring(self, _player.global_position, 3.2, Color(0.22, 0.88, 1.0))
		GameState.toast_message.emit("عدت إلى مدينة الآليين", Color(0.32, 0.90, 1.0))

func _enter_wave_arena() -> void:
	if is_instance_valid(_player):
		_player.global_position = Vector3(0.0, 0.0, 44.0)
		_player.velocity = Vector3.ZERO
		WorldEffects.spawn_nova_ring(self, _player.global_position, 3.6, Color(0.75, 0.32, 1.0))
		GameState.toast_message.emit("وصلت إلى بوابة حلبة الموجات اللانهائية!", Color(0.84, 0.52, 1.0))

func _enter_ancient_vault() -> void:
	if GameState.has_method("is_vault_unlocked") and not bool(GameState.call("is_vault_unlocked")):
		GameState.toast_message.emit("اهزم الزعماء الثلاثة لفتح الخزنة القديمة!", Color(1.0, 0.65, 0.24))
		return
	if is_instance_valid(_wave_mgr) and _wave_mgr.wave_active:
		_wave_mgr.end_wave_run("")
	if is_instance_valid(_player):
		get_tree().call_group("vault_portals", "set_teleport_cooldown", 2.0)
		_player.global_position = Vector3(53.5, 0.0, -53.5)
		_player.velocity = Vector3.ZERO
		WorldEffects.spawn_nova_ring(self, _player.global_position, 3.8, Color(1.0, 0.86, 0.22))
		SoundFX.play("level_up")
		GameState.toast_message.emit("دخلت الخزنة القديمة — استعد لمواجهة أركون-أوميغا!", Color(1.0, 0.86, 0.22))

func on_player_defeated() -> void:
	if is_instance_valid(_wave_mgr) and _wave_mgr.wave_active:
		_wave_mgr.end_wave_run("انتهت جولة الموجات عند الهزيمة")

func _run_capture_preview() -> void:
	_preview_cam_lock = true
	var out_dir := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/e42d034f-fa32-4a60-a909-806047bb8d78"
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.45).timeout

	# 1. Hub City Screenshot (Seraph-03 Hero 3/4 view, Commander Vanguard-07, Aether-02 Forge, Textured Fountain)
	_biome_atmo.apply_zone_immediate("hub")
	_player.global_position = Vector3(0.0, 0.0, 5.4)
	_player.set_aim_input(false, Vector2.ZERO)
	_player._facing_dir = Vector3(0.55, 0.0, 0.83).normalized()
	_player._mesh_rig.rotation.y = atan2(-0.55, -0.83)
	_camera.global_position = Vector3(0.0, 15.2, 21.8)
	_camera.look_at(Vector3(0.0, 0.9, -0.5), Vector3.UP)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_hud._toast_panel.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_hub.png")

	# 2. Solar Meadow Combat Screenshot (Seraph-03 firing, EnergyBarrel visible behind bots, Golden Crit! pop)
	_biome_atmo.apply_zone_immediate("solar_meadow")
	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Node3D
		if is_instance_valid(en) and not bool(en.get("is_boss")):
			var d := Vector2(en.global_position.x - 51.0, en.global_position.z).length()
			if d < 22.0:
				en.global_position += Vector3(0.0, 0.0, 36.0)

	_player.global_position = Vector3(47.2, 0.0, 1.0)
	_camera.global_position = Vector3(50.6, 10.6, 10.6)
	_camera.look_at(Vector3(51.2, 0.9, -0.3), Vector3.UP)
	var bot1 := EnemyBot.new()
	bot1.setup("scout_bot", Vector3(53.4, 0.0, 2.0))
	add_child(bot1)
	var bot2 := EnemyBot.new()
	bot2.setup("charger_bot", Vector3(54.8, 0.0, -2.4))
	add_child(bot2)
	await get_tree().physics_frame
	_player.set_aim_input(true, Vector2(1.0, 0.14).normalized())
	_player._fire_cd = 0.0
	await get_tree().physics_frame
	bot1.take_damage(18.0, _player, false)
	bot2.take_damage(32.0, _player, true)
	var d1 := _player.global_position - bot1.global_position
	bot1._mesh_root.rotation.y = atan2(-d1.x, -d1.z)
	var d2 := _player.global_position - bot2.global_position
	bot2._mesh_root.rotation.y = atan2(-d2.x, -d2.z)
	await get_tree().physics_frame
	WorldEffects.spawn_explosion(self, Vector3(52.5, 0.95, 1.6), Color(1.0, 0.45, 0.12), 0.95)
	await get_tree().process_frame
	_hud._toast_panel.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_combat.png")
	_player.set_aim_input(false, Vector2.ZERO)

	# 3. Atlas-09 Boss Arena Screenshot (Hero + Towering Textured Boss Atlas-09 centered cleanly below Boss HP bar)
	_biome_atmo.apply_zone_immediate("solar_meadow")
	_player.global_position = Vector3(69.2, 0.0, 2.8)
	_camera.global_position = Vector3(72.6, 12.6, 13.8)
	_camera.look_at(Vector3(73.2, 1.1, -0.8), Vector3.UP)
	_player.set_aim_input(true, Vector2(1.0, -0.41).normalized())
	_player._fire_cd = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	for node in get_tree().get_nodes_in_group("enemies"):
		var boss_n := node as Node3D
		if is_instance_valid(boss_n) and bool(boss_n.get("is_boss")) and str(boss_n.get("enemy_id")) == "boss_sentinel":
			var db := _player.global_position - boss_n.global_position
			boss_n._mesh_root.rotation.y = atan2(-db.x, -db.z)
	WorldEffects.spawn_explosion(self, Vector3(74.8, 1.4, 0.4), Color(1.0, 0.56, 0.14), 1.05)
	await get_tree().process_frame
	_hud._toast_panel.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_boss.png")
	_player.set_aim_input(false, Vector2.ZERO)

	# 4. Weapon Forge UI Screenshot
	_biome_atmo.apply_zone_immediate("hub")
	_player.global_position = Vector3(9.4, 0.0, 4.6)
	_camera.global_position = _player.global_position + CAM_OFFSET
	_camera.look_at(_player.global_position + Vector3(0, 0.8, 0), Vector3.UP)
	_open_forge_dialog()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_forge.png")

	# 5. South Endless Wave Arena Screenshot (Hero + Purple/Gold Rings + Active Wave 1 + HUD Wave Banner)
	_biome_atmo.apply_zone_immediate("wave_arena")
	_close_all_dialogs()
	_player.global_position = Vector3(0.0, 0.0, 58.0)
	_player.velocity = Vector3.ZERO
	_wave_mgr.start_wave_run()
	_camera.global_position = Vector3(0.0, 16.2, 76.0)
	_camera.look_at(Vector3(0.0, 0.8, 57.5), Vector3.UP)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for bot in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(bot) and bool(bot.get("wave_mode")):
			var dw := _player.global_position - (bot as Node3D).global_position
			bot._mesh_root.rotation.y = atan2(-dw.x, -dw.z)
	_player.set_aim_input(true, Vector2(0.8, -0.4).normalized())
	_player._fire_cd = 0.0
	await get_tree().physics_frame
	await get_tree().process_frame
	_hud._toast_panel.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_wave_arena.png")
	_player.set_aim_input(false, Vector2.ZERO)
	_wave_mgr.end_wave_run("")

	# 6. Hero Core Talents Tree UI Screenshot
	_biome_atmo.apply_zone_immediate("hub")
	var old_scrap: int = GameState.scrap
	var old_pts: int = GameState.talent_points
	var old_talents: Dictionary = GameState.talents.duplicate()
	GameState.scrap = 180
	GameState.talent_points = 1
	GameState.talents = {"crit_core": 2, "thruster_boost": 1, "armor_plating": 1}
	GameState.max_hp = GameState.get_computed_max_hp()
	GameState.stats_changed.emit()
	_open_talents_dialog()
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_talents.png")
	_close_all_dialogs()
	GameState.scrap = old_scrap
	GameState.talent_points = old_pts
	GameState.talents = old_talents
	GameState.max_hp = GameState.get_computed_max_hp()
	GameState.stats_changed.emit()

	# 7. Interactive Biome Hazards Screenshot (Crimson Reactor Erupting Lava Vent + Heavy Gunner)
	_biome_atmo.apply_zone_immediate("crimson_reactor")
	_player.global_position = Vector3(-49.5, 0.0, -9.5)
	_player.velocity = Vector3.ZERO
	_camera.global_position = Vector3(-47.5, 11.2, -0.5)
	_camera.look_at(Vector3(-52.8, 1.2, -13.5), Vector3.UP)
	for hz in get_tree().get_nodes_in_group("biome_hazards"):
		var hz_n := hz as Node3D
		if is_instance_valid(hz_n) and hz_n.global_position.distance_to(Vector3(-54.0, 0.0, -14.0)) < 3.0:
			hz_n.call("force_active_preview")
	var hg_bot := EnemyBot.new()
	hg_bot.setup("heavy_gunner", Vector3(-55.8, 0.0, -16.2))
	add_child(hg_bot)
	await get_tree().physics_frame
	var dhg := _player.global_position - hg_bot.global_position
	hg_bot._mesh_root.rotation.y = atan2(-dhg.x, -dhg.z)
	_player.set_aim_input(true, Vector2(-0.62, -0.78).normalized())
	_player._fire_cd = 0.0
	await get_tree().physics_frame
	await get_tree().process_frame
	_hud._toast_panel.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_biome_hazards.png")
	_player.set_aim_input(false, Vector2.ZERO)

	# 8. Ancient Vault & Secret Boss Archon-Omega + Aegis Prism Screenshot
	_biome_atmo.apply_zone_immediate("ancient_vault")
	var old_owned: Dictionary = GameState.owned_weapons.duplicate()
	var old_equipped: String = GameState.equipped_weapon_id
	var old_bosses: Array = GameState.defeated_bosses.duplicate()
	GameState.defeated_bosses = ["boss_sentinel", "boss_stalker", "boss_overlord"]
	GameState.owned_weapons["aegis_prism"] = 1
	GameState.equip_weapon("aegis_prism")
	GameState.stats_changed.emit()

	_player.global_position = Vector3(56.8, 0.0, -56.8)
	_player.velocity = Vector3.ZERO
	_camera.global_position = Vector3(52.2, 14.2, -43.0)
	_camera.look_at(Vector3(62.2, 1.1, -60.2), Vector3.UP)
	await get_tree().physics_frame
	for node in get_tree().get_nodes_in_group("enemies"):
		var arch := node as Node3D
		if is_instance_valid(arch) and str(arch.get("enemy_id")) == "boss_archon":
			var da := _player.global_position - arch.global_position
			arch._mesh_root.rotation.y = atan2(-da.x, -da.z)
			arch.call("take_damage", 65.0, _player, true)
	_player.set_aim_input(true, Vector2(0.707, -0.707))
	_player._fire_cd = 0.0
	await get_tree().physics_frame
	await get_tree().process_frame
	_hud._toast_panel.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir + "/preview_ancient_vault.png")
	_player.set_aim_input(false, Vector2.ZERO)

	GameState.owned_weapons = old_owned
	GameState.equip_weapon(old_equipped)
	GameState.defeated_bosses = old_bosses
	GameState.stats_changed.emit()

	get_tree().quit(0)
