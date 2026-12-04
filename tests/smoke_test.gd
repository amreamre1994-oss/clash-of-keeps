extends SceneTree

var _failed: bool = false

func _fail(msg: String) -> void:
	printerr("SMOKE TEST FAILED: ", msg)
	_failed = true
	quit(1)

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	print("=== Starting Mecha Haven Smoke Tests ===")

	var game_state: Node = root.get_node_or_null("GameState")
	var game_data: Node = root.get_node_or_null("GameData")
	if game_state == null or game_data == null:
		_fail("Autoloads GameState/GameData not present on root in --script mode")

	# 1. Reset clean state into isolated test state
	var test_save := "user://smoke_test_save.json"
	game_state.reset_save(test_save)
	if game_state.level != 1 or game_state.active_quest_id != "q1_scouts":
		_fail("Initial GameState mismatch")

	# 2. Instantiate GameWorld scene
	var packed := load("res://scenes/main/game_world.tscn") as PackedScene
	if packed == null:
		_fail("Could not load game_world.tscn")
	var world := packed.instantiate()
	root.add_child(world)

	await process_frame
	await process_frame

	# Verify Hub NPCs, Player, Spawner, HUD
	var npcs := get_nodes_in_group("hub_npcs")
	if npcs.size() != 3:
		_fail("Expected 3 Hub NPCs, found %d" % npcs.size())
	var player := get_first_node_in_group("player") as Node3D
	if player == null:
		_fail("Player not instantiated")
	var enemies := get_nodes_in_group("enemies")
	if enemies.size() < 15:
		_fail("Expected >= 15 enemies spawned across zones, found %d" % enemies.size())

	# Verify zone lookup
	if game_data.get_zone_at_position(Vector3.ZERO) != "hub":
		_fail("Origin should be hub zone")
	if game_data.get_zone_at_position(Vector3(60, 0, 0)) != "solar_meadow":
		_fail("(60,0,0) should be solar_meadow")
	if game_data.get_zone_at_position(Vector3(0, 0, -60)) != "crystal_canyon":
		_fail("(0,0,-60) should be crystal_canyon")
	if game_data.get_zone_at_position(Vector3(-60, 0, 0)) != "crimson_reactor":
		_fail("(-60,0,0) should be crimson_reactor")

	# 3. Test Quest 1 progression -> turn in -> level up
	for i in 10:
		game_state.record_enemy_kill("scout_bot")
	if not game_state.is_quest_ready_to_turn_in():
		_fail("Quest 1 should be ready to turn in after 10 scout_bot kills")
	var old_scrap: int = game_state.scrap
	if not game_state.turn_in_active_quest():
		_fail("Failed to turn in Quest 1")
	if game_state.level < 2:
		_fail("Turning in Quest 1 (110 XP) should reach Level 2, got %d" % game_state.level)
	if game_state.scrap <= old_scrap:
		_fail("Scrap did not increase after quest turn-in")

	# 4. Test Boss 1 death drops sentinel_gear + satisfies Quest 3 + unlocks Laser Rifle
	game_state.accept_quest("q2_drones")
	for i in 8:
		game_state.record_enemy_kill("hover_drone")
	game_state.add_material("energy_cell", 5)
	if not game_state.turn_in_active_quest():
		_fail("Failed to turn in Quest 2")

	if not game_state.accept_quest("q3_boss_sentinel"):
		_fail("Failed to accept Boss Sentinel quest")

	var boss_sentinel: Node3D = null
	for e in get_nodes_in_group("enemies"):
		if e.get("enemy_id") == "boss_sentinel":
			boss_sentinel = e as Node3D
			break
	if boss_sentinel == null:
		_fail("boss_sentinel not found in world")
	var bs_anim := boss_sentinel.get("_anim") as AnimationPlayer
	if bs_anim == null or bs_anim.get_animation_list().size() == 0:
		_fail("Boss Atlas-09 model/animations failed to load")

	var boss_pos := boss_sentinel.global_position
	boss_sentinel.take_damage(9999.0, player)
	await process_frame

	var found_relic_pickup: Node3D = null
	for p in get_nodes_in_group("pickups"):
		if p.get("material_id") == "sentinel_gear":
			found_relic_pickup = p as Node3D
			break
	if found_relic_pickup == null:
		_fail("Killing boss_sentinel did not spawn sentinel_gear LootPickup near %s" % str(boss_pos))

	found_relic_pickup.collect()
	await process_frame

	if int(game_state.materials.get("sentinel_gear", 0)) < 1:
		_fail("Collecting sentinel_gear pickup did not increment materials")
	if not game_state.is_quest_ready_to_turn_in():
		_fail("Quest 3 should be ready after killing boss_sentinel & looting sentinel_gear")
	if not game_state.turn_in_active_quest():
		_fail("Failed to turn in Quest 3")

	# Forge unlock & upgrade laser_rifle
	game_state.add_scrap(500)
	if not game_state.can_unlock_weapon("laser_rifle"):
		_fail("Should be able to unlock laser_rifle with sentinel_gear + scrap")
	if not game_state.unlock_weapon("laser_rifle"):
		_fail("Failed to unlock laser_rifle")
	if game_state.equipped_weapon_id != "laser_rifle":
		_fail("Newly unlocked laser_rifle should be equipped")
	if not game_state.upgrade_weapon("laser_rifle"):
		_fail("Failed to upgrade laser_rifle to Lv2")
	if int(game_state.owned_weapons["laser_rifle"]) != 2:
		_fail("laser_rifle level should be 2")

	# 5. Save & Load round-trip
	game_state.save_game(test_save)
	var expected_lvl: int = game_state.level
	var expected_scrap: int = game_state.scrap
	game_state.level = 1
	game_state.scrap = 0
	game_state.owned_weapons = {"plasma_pistol": 1}
	game_state.load_game(test_save)
	if game_state.level != expected_lvl or game_state.scrap != expected_scrap or int(game_state.owned_weapons.get("laser_rifle", 0)) != 2:
		_fail("Save/Load JSON round-trip mismatch")

	# 6. OTA PCK header validation
	var ota_script = load("res://scripts/boot/ota_loader.gd")
	var valid_hdr := PackedByteArray([0x47, 0x44, 0x50, 0x43, 1, 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0])
	var bad_hdr := "<!DOCTYPE html>".to_utf8_buffer()
	if not ota_script.validate_pck_header(valid_hdr):
		_fail("Valid GDPC header rejected")
	if ota_script.validate_pck_header(bad_hdr):
		_fail("Invalid HTML header accepted as PCK")
	if ota_script.validate_pck_header(PackedByteArray()):
		_fail("Empty byte array accepted as PCK")

	# 7. Seraph-03 Hero & Pure Auto-Aim verification
	var hero_meshes: Array = player.get("_hero_meshes")
	var anim := player.get("_anim") as AnimationPlayer
	if hero_meshes == null or hero_meshes.is_empty():
		_fail("Player _hero_meshes empty (Seraph-03 missing)")
	if anim == null or not anim.has_animation("Sentinel") or not anim.has_animation("Run"):
		_fail("Seraph-03 animations Sentinel/Run missing")

	var test_enemy: Node3D = null
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not bool(e.get("is_dead")):
			test_enemy = e as Node3D
			break
	if test_enemy == null:
		_fail("No living enemy found for auto-aim test")
	player.global_position = test_enemy.global_position + Vector3(-4.0, 0.0, 0.0)
	player.current_zone = game_data.get_zone_at_position(player.global_position)
	var nearest := player.call("_find_nearest_enemy", 24.0) as Node3D
	if nearest == null:
		_fail("_find_nearest_enemy returned null near test_enemy")
	var expected_dir := nearest.global_position - player.global_position
	expected_dir.y = 0.0
	expected_dir = expected_dir.normalized()
	# Pass deliberately opposite manual aim vector to verify pure auto-aim overrides manual input
	player.call("set_aim_input", true, Vector2(-expected_dir.x, -expected_dir.z))
	await physics_frame
	await physics_frame
	var actual_dir: Vector3 = player.get("_facing_dir")
	if actual_dir.dot(expected_dir) < 0.95:
		_fail("Auto-aim did not lock onto nearest enemy (dot=%.3f, expected=%s, actual=%s)" % [actual_dir.dot(expected_dir), str(expected_dir), str(actual_dir)])
	player.call("set_aim_input", false, Vector2.ZERO)

	# 8. Pillars 1, 4 & 5: Wave Arena, New Models, Barrels, Chests, Music & Auto-Fire Persistence
	if game_data.get_zone_at_position(Vector3(0.0, 0.0, 58.0)) != "wave_arena":
		_fail("Wave Arena coordinate (0,0,58) did not resolve to wave_arena")
	if get_nodes_in_group("hub_npcs").size() != 3:
		_fail("Expected exactly 3 hub_npcs, got %d" % get_nodes_in_group("hub_npcs").size())

	var commander_ok := false
	for npc in get_nodes_in_group("hub_npcs"):
		if str(npc.get("npc_role")) == "quest_commander":
			var cmd_anim := npc.get("_anim") as AnimationPlayer
			commander_ok = cmd_anim != null and cmd_anim.get_animation_list().size() > 0
	if not commander_ok:
		_fail("Commander Vanguard-07 model/animations failed to load")

	var boss_ronin_ok := false
	var boss_titan_ok := false
	for e in get_nodes_in_group("enemies"):
		var ba := e.get("_anim") as AnimationPlayer
		if ba != null and ba.get_animation_list().size() > 0:
			if str(e.get("enemy_id")) == "boss_stalker":
				boss_ronin_ok = true
			elif str(e.get("enemy_id")) == "boss_overlord":
				boss_titan_ok = true
	if not boss_ronin_ok or not boss_titan_ok:
		_fail("Boss Ronin-04 or Titan-06 model/animations failed to load")

	var barrels := get_nodes_in_group("destructibles")
	if barrels.size() < 15:
		_fail("Expected 15 EnergyBarrels, got %d" % barrels.size())
	var first_barrel := barrels[0]
	first_barrel.call("take_damage", 50.0, player, true)
	if not bool(first_barrel.get("_exploded")):
		_fail("EnergyBarrel did not explode on take_damage")
	first_barrel.call("take_damage", 50.0, player, false)

	var chests := get_nodes_in_group("chests")
	if chests.size() < 6:
		_fail("Expected 6 TreasureChests, got %d" % chests.size())
	var scrap_before: int = int(game_state.scrap)
	chests[0].call("_open_chest")
	if int(game_state.scrap) <= scrap_before:
		_fail("Opening TreasureChest did not award scrap")

	var sfx := root.get_node_or_null("SoundFX")
	if sfx == null:
		_fail("SoundFX autoload missing")
	sfx.call("set_music_state", "hub")
	sfx.call("set_music_state", "combat")
	sfx.call("set_music_state", "boss")
	if str(sfx.get("_current_music_state")) != "boss":
		_fail("SoundFX music state failed to switch to boss")
	sfx.call("play", "crit", -5.0)
	sfx.call("play", "wave_clear", -5.0)

	player.global_position = Vector3(0.0, 0.0, 58.0)
	player.current_zone = "wave_arena"
	var wave_mgr := get_first_node_in_group("wave_arena_manager")
	if wave_mgr == null:
		_fail("WaveArenaManager node missing")
	wave_mgr.call("start_wave_run")
	await process_frame
	await process_frame
	if not bool(wave_mgr.get("wave_active")) or int(wave_mgr.get("current_wave")) != 1:
		_fail("WaveArenaManager did not stay on wave 1 across frames (wave=%s)" % str(wave_mgr.get("current_wave")))
	if int(wave_mgr.call("get_remaining_count")) < 4:
		_fail("Wave 1 did not spawn expected enemies")
	for bot in get_nodes_in_group("enemies"):
		if is_instance_valid(bot) and bool(bot.get("wave_mode")):
			bot.call("take_damage", 9999.0, player, true)
	await process_frame
	if int(game_state.best_wave) < 1:
		_fail("Clearing Wave 1 did not increment GameState.best_wave")
	wave_mgr.call("end_wave_run", "")
	if bool(wave_mgr.get("wave_active")):
		_fail("WaveArenaManager failed to stop cleanly on end_wave_run")

	game_state.music_enabled = false
	game_state.auto_fire_enabled = true
	game_state.record_wave_cleared(4)
	game_state.save_game(test_save)
	game_state.music_enabled = true
	game_state.auto_fire_enabled = false
	game_state.best_wave = 0
	game_state.load_game(test_save)
	if game_state.music_enabled or not game_state.auto_fire_enabled or game_state.best_wave != 4:
		_fail("Failed round-trip persistence for music_enabled/auto_fire_enabled/best_wave")

	# 9. Core Upgrades / Talents Tree verification
	var prev_tpts: int = int(game_state.talent_points)
	game_state.add_xp(1000)
	if int(game_state.talent_points) <= prev_tpts:
		_fail("Level-up did not grant talent_points")

	var free_pts_before: int = int(game_state.talent_points)
	var free_scrap_before: int = int(game_state.scrap)
	if not game_state.upgrade_talent("crit_core"):
		_fail("Failed upgrading crit_core using free talent point")
	if int(game_state.talent_points) != free_pts_before - 1 or int(game_state.scrap) != free_scrap_before:
		_fail("Free talent point upgrade did not decrement talent_points or spent scrap unexpectedly")
	if int(game_state.get_talent_rank("crit_core")) != 1 or float(game_state.get_crit_chance()) < 0.219 or float(game_state.get_crit_multiplier()) < 1.84:
		_fail("crit_core rank 1 bonuses mismatch")

	game_state.talent_points = 0
	game_state.add_scrap(2000)
	for tid in ["armor_plating", "thruster_boost", "loot_magnet", "nova_reactor", "fire_overclock"]:
		if not game_state.upgrade_talent(tid):
			_fail("Failed upgrading talent %s with scrap" % tid)

	var base_max_hp: float = float(game_data.max_hp_for_level(int(game_state.level)))
	if float(game_state.get_computed_max_hp()) < base_max_hp + 24.5 or float(game_state.get_combat_hp_regen()) < 1.49:
		_fail("armor_plating max HP or combat regen mismatch")
	if float(game_state.get_move_speed_multiplier()) < 1.05 or float(game_state.get_dash_cooldown_multiplier()) > 0.91:
		_fail("thruster_boost speed or dash cooldown mismatch")
	if float(game_state.get_magnet_bonus_radius()) < 2.1 or float(game_state.get_scrap_bonus_multiplier()) < 1.07:
		_fail("loot_magnet radius or scrap multiplier mismatch")
	if float(game_state.get_nova_charge_multiplier()) < 1.17 or float(game_state.get_nova_damage_multiplier()) < 1.14:
		_fail("nova_reactor charge or damage multiplier mismatch")
	if float(game_state.get_fire_rate_multiplier()) < 1.06 or float(game_state.get_talent_damage_multiplier()) < 1.04:
		_fail("fire_overclock fire rate or damage multiplier mismatch")

	var cur_w_id: String = str(game_state.equipped_weapon_id)
	var cur_w_lvl: int = int(game_state.owned_weapons.get(cur_w_id, 1))
	var unscaled_ws: Dictionary = game_data.weapon_stats(cur_w_id, cur_w_lvl, int(game_state.level))
	var scaled_ws: Dictionary = game_state.get_current_weapon_stats()
	if float(scaled_ws["cooldown"]) >= float(unscaled_ws["cooldown"]) or float(scaled_ws["damage"]) <= float(unscaled_ws["damage"]):
		_fail("Weapon stats did not reflect fire_overclock talent bonuses")

	game_state.talent_points = 3
	game_state.save_game(test_save)
	game_state.talents = {}
	game_state.talent_points = 0
	game_state.load_game(test_save)
	if int(game_state.get_talent_rank("crit_core")) != 1 or int(game_state.talent_points) != 3:
		_fail("Failed round-trip persistence for talents/talent_points")

	world.call("_open_talents_dialog")
	var tdlg: Control = world.get("_talents_dlg") as Control
	if tdlg == null or not tdlg.visible:
		_fail("TalentsDialog failed to open")
	world.call("_close_all_dialogs")
	if tdlg.visible:
		_fail("TalentsDialog failed to close")

	# 10. Visual Upgrades 1+2+3 (Aether-02 Forge, BiomeAtmosphere, Player VFX, Enemy Crit Hit-Flash)
	var forge_npc: Node = null
	for n in world.get_tree().get_nodes_in_group("hub_npcs"):
		if str(n.get("npc_role")) == "weapon_forge":
			forge_npc = n
			break
	if forge_npc == null:
		_fail("weapon_forge HubNPC not found")
	else:
		if forge_npc.find_child("HoloWeapon", true, false) == null:
			_fail("weapon_forge HoloWeapon pedestal missing")
		var fanim: AnimationPlayer = forge_npc.get("_anim") as AnimationPlayer
		if fanim == null or not ("Sentinel" in fanim.get_animation_list()):
			_fail("weapon_forge Aether-02 Sentinel animation missing")

	var biome_atmo: Node = world.get("_biome_atmo") as Node
	if biome_atmo == null:
		_fail("BiomeAtmosphere missing from GameWorld")
	else:
		for zid in ["hub", "solar_meadow", "crystal_canyon", "crimson_reactor", "wave_arena"]:
			biome_atmo.call("apply_zone_immediate", zid)
		biome_atmo.call("trigger_wave_pulse")

	var aim_core: Node = player.get("_aim_core") as Node
	var wg_l: Node = player.get("_wing_glow_l") as Node
	var wg_r: Node = player.get("_wing_glow_r") as Node
	if aim_core == null or wg_l == null or wg_r == null:
		_fail("Player combat VFX nodes (_aim_core / wing glows) missing")

	var bot_script: GDScript = load("res://scripts/entities/enemy.gd") as GDScript
	var dummy_bot: Node3D = bot_script.new() as Node3D
	dummy_bot.call("setup", "scout_bot", Vector3(48.0, 0.0, 6.0))
	world.add_child(dummy_bot)
	await process_frame
	dummy_bot.call("take_damage", 25.0, player, true)
	await process_frame
	dummy_bot.queue_free()

	# 11. Interactive Biome Hazards, Ancient Vault, Boss Archon-Omega & Aegis Prism
	var hazards: Array = get_nodes_in_group("biome_hazards")
	if hazards.size() < 14:
		_fail("Expected >= 14 BiomeHazards across zones, found %d" % hazards.size())
	var htypes: Dictionary = {}
	for h in hazards:
		htypes[str(h.get("hazard_type"))] = true
	for req_ht in ["solar_heal_pad", "crystal_nova_spire", "reactor_lava_vent"]:
		if not htypes.has(req_ht):
			_fail("Missing BiomeHazard type %s" % req_ht)

	var vportals: Array = get_nodes_in_group("vault_portals")
	if vportals.size() != 2:
		_fail("Expected 2 VaultPortals (Hub + Return), found %d" % vportals.size())

	if game_data.get_zone_at_position(Vector3(64.0, 0.0, -64.0)) != "ancient_vault":
		_fail("(64, 0, -64) should map to ancient_vault zone")
	if biome_atmo != null:
		biome_atmo.call("apply_zone_immediate", "ancient_vault")

	if int(game_state.call("get_vault_seal_count")) != 1 or bool(game_state.call("is_vault_unlocked")):
		_fail("Ancient Vault should have 1/3 seals (from boss_sentinel in Step 4) and remain locked")

	game_state.record_enemy_kill("boss_stalker")
	game_state.record_enemy_kill("boss_overlord")
	if int(game_state.call("get_vault_seal_count")) != 3 or not bool(game_state.call("is_vault_unlocked")):
		_fail("Ancient Vault should unlock after defeating the 3 bosses")

	game_state.save_game(test_save)
	game_state.defeated_bosses = []
	game_state.load_game(test_save)
	if not bool(game_state.call("is_vault_unlocked")):
		_fail("Vault unlock state failed to persist across save/load")

	var found_archon: bool = false
	for en in get_nodes_in_group("enemies"):
		if str(en.get("enemy_id")) == "boss_archon":
			found_archon = true
			break
	if not found_archon:
		_fail("boss_archon secret boss not spawned in world")

	game_state.add_material("archon_sigil", 1)
	game_state.add_scrap(2000)
	if not game_state.unlock_weapon("aegis_prism"):
		_fail("Failed to craft aegis_prism with archon_sigil + scrap")
	game_state.equip_weapon("aegis_prism")
	var aegis_stats: Dictionary = game_state.get_current_weapon_stats()
	if not bool(aegis_stats.get("pierce", false)) or float(aegis_stats.get("aoe_radius", 0.0)) <= 0.0:
		_fail("aegis_prism weapon stats missing pierce or AoE explosion")

	world.call("_open_menu_dialog")
	var mdlg: Control = world.get("_menu_dlg") as Control
	var vbtn: Button = mdlg.get("_vault_btn") as Button
	if vbtn == null or vbtn.disabled:
		_fail("MenuDialog _vault_btn should be enabled once Vault is unlocked")
	world.call("_close_all_dialogs")

	# Clean test save file & world tree
	if FileAccess.file_exists(test_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))
	game_state.reset_save()
	world.queue_free()
	await process_frame

	if _failed:
		quit(1)
	else:
		print("ALL SMOKE TESTS PASSED")
		quit(0)
