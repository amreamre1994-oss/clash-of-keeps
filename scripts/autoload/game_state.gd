extends Node

signal stats_changed
signal quest_updated
signal weapon_changed
signal inventory_changed
signal level_up(new_level: int)
signal toast_message(text: String, color: Color)

const SAVE_PATH := "user://mecha_haven_save.json"
const VAULT_REQUIRED_BOSSES := ["boss_sentinel", "boss_stalker", "boss_overlord"]

var level: int = 1
var xp: int = 0
var max_hp: float = 120.0
var hp: float = 120.0
var scrap: int = 50
var materials: Dictionary = {}
var owned_weapons: Dictionary = {"plasma_pistol": 1}
var equipped_weapon_id: String = "plasma_pistol"
var active_quest_id: String = "q1_scouts"
var quest_progress: Dictionary = {"kill:scout_bot": 0}
var completed_quests: Array = []
var defeated_bosses: Array = []
var total_kills: int = 0
var sfx_enabled: bool = true
var music_enabled: bool = true
var auto_fire_enabled: bool = false
var best_wave: int = 0
var talents: Dictionary = {}
var talent_points: int = 0

func _ready() -> void:
	load_game()

func get_vault_seal_count() -> int:
	var c := 0
	for bid in VAULT_REQUIRED_BOSSES:
		if bid in defeated_bosses:
			c += 1
	return c

func is_vault_unlocked() -> bool:
	return get_vault_seal_count() >= VAULT_REQUIRED_BOSSES.size()

func get_missing_vault_boss_names() -> Array[String]:
	var names: Array[String] = []
	var labels := {
		"boss_sentinel": "الحارس الحديدي",
		"boss_stalker": "مخلب البلازما",
		"boss_overlord": "الإمبراطور X-9"
	}
	for bid in VAULT_REQUIRED_BOSSES:
		if not (bid in defeated_bosses):
			names.append(labels.get(bid, bid))
	return names

func get_xp_to_next() -> int:
	return GameData.xp_required_for_level(level)

func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var leveled := false
	while xp >= get_xp_to_next():
		xp -= get_xp_to_next()
		level += 1
		talent_points += 1
		max_hp = get_computed_max_hp()
		hp = max_hp
		leveled = true
		level_up.emit(level)
		toast_message.emit("ارتقيت إلى المستوى %d! +1 نقطة تطوير" % level, Color(1.0, 0.85, 0.2))
	if leveled:
		SoundFX.play("level_up")
	stats_changed.emit()
	save_game()

func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev := hp
	hp = min(max_hp, hp + amount)
	if hp > prev + 0.05:
		stats_changed.emit()

func take_damage(amount: float) -> bool:
	hp = max(0.0, hp - amount)
	stats_changed.emit()
	return hp <= 0.0

func restore_full_hp() -> void:
	hp = max_hp
	stats_changed.emit()

func add_scrap(amount: int) -> void:
	if amount <= 0:
		return
	scrap += amount
	stats_changed.emit()

func add_material(material_id: String, count: int = 1) -> void:
	if material_id.is_empty() or count <= 0:
		return
	materials[material_id] = int(materials.get(material_id, 0)) + count
	var prog_key := "collect:%s" % material_id
	if active_quest_id != "":
		var q: Dictionary = GameData.QUESTS.get(active_quest_id, {})
		for obj in q.get("objectives", []):
			if obj["type"] == "collect" and obj["target"] == material_id:
				var cur := int(quest_progress.get(prog_key, 0))
				quest_progress[prog_key] = min(int(obj["count"]), cur + count)
	inventory_changed.emit()
	quest_updated.emit()
	save_game()

func record_enemy_kill(enemy_id: String) -> void:
	total_kills += 1
	var einfo: Dictionary = GameData.ENEMIES.get(enemy_id, {})
	if bool(einfo.get("is_boss", false)):
		var was_unlocked := is_vault_unlocked()
		if not (enemy_id in defeated_bosses):
			defeated_bosses.append(enemy_id)
		if not was_unlocked and is_vault_unlocked():
			SoundFX.play("level_up")
			toast_message.emit("تم فك أختام الخزنة القديمة! البوابة الذهبية مفتوحة شمال شرق المدينة!", Color(1.0, 0.86, 0.22))
		elif enemy_id == "boss_archon":
			toast_message.emit("انتصار أسطوري! اصنع «منشور الإيجيس الخالد» عند الحداد طارق!", Color(1.0, 0.88, 0.24))
	if active_quest_id != "":
		var q: Dictionary = GameData.QUESTS.get(active_quest_id, {})
		var changed := false
		for obj in q.get("objectives", []):
			if obj["type"] == "kill" and (obj["target"] == enemy_id or obj["target"] == "any"):
				var key := "kill:%s" % obj["target"]
				var cur := int(quest_progress.get(key, 0))
				if cur < int(obj["count"]):
					quest_progress[key] = cur + 1
					changed = true
		if changed:
			quest_updated.emit()
			if is_quest_ready_to_turn_in():
				toast_message.emit("اكتملت المهمة! عد إلى القائد راشد في المدينة", Color(0.3, 1.0, 0.55))
	stats_changed.emit()
	save_game()

func get_objective_progress(quest_id: String, obj: Dictionary) -> int:
	var key := "%s:%s" % [obj["type"], obj["target"]]
	var prog := int(quest_progress.get(key, 0))
	if obj["type"] == "collect" and quest_id == active_quest_id:
		var inv_count := int(materials.get(obj["target"], 0))
		prog = max(prog, inv_count)
	return min(int(obj["count"]), prog)

func is_quest_ready_to_turn_in(quest_id: String = "") -> bool:
	var qid := quest_id if not quest_id.is_empty() else active_quest_id
	if qid.is_empty() or not GameData.QUESTS.has(qid):
		return false
	var q: Dictionary = GameData.QUESTS[qid]
	for obj in q.get("objectives", []):
		if get_objective_progress(qid, obj) < int(obj["count"]):
			return false
	return true

func can_accept_quest(quest_id: String) -> bool:
	if not GameData.QUESTS.has(quest_id):
		return false
	var q: Dictionary = GameData.QUESTS[quest_id]
	if not bool(q.get("repeatable", false)) and completed_quests.has(quest_id):
		return false
	if level < int(q.get("min_level", 1)):
		return false
	var prereq: String = str(q.get("prereq", ""))
	if not prereq.is_empty() and not completed_quests.has(prereq):
		return false
	return active_quest_id != quest_id

func get_available_quests() -> Array:
	var out: Array = []
	for qid in GameData.QUEST_ORDER:
		if can_accept_quest(qid):
			out.append(qid)
	return out

func accept_quest(quest_id: String) -> bool:
	if not GameData.QUESTS.has(quest_id):
		return false
	if active_quest_id == quest_id:
		return false
	active_quest_id = quest_id
	quest_progress = {}
	var q: Dictionary = GameData.QUESTS[quest_id]
	for obj in q.get("objectives", []):
		var key := "%s:%s" % [obj["type"], obj["target"]]
		if obj["type"] == "collect":
			var inv_count := int(materials.get(obj["target"], 0))
			quest_progress[key] = min(int(obj["count"]), inv_count)
		else:
			quest_progress[key] = 0
	quest_updated.emit()
	toast_message.emit("مهمة جديدة: %s" % q["title_ar"], Color(0.3, 0.88, 1.0))
	SoundFX.play("quest_accept")
	save_game()
	return true

func turn_in_active_quest() -> bool:
	if not is_quest_ready_to_turn_in():
		return false
	var qid := active_quest_id
	var q: Dictionary = GameData.QUESTS[qid]
	if not bool(q.get("repeatable", false)) and not completed_quests.has(qid):
		completed_quests.append(qid)
	var reward_xp := int(q.get("reward_xp", 0))
	var reward_scrap := int(q.get("reward_scrap", 0))
	active_quest_id = ""
	quest_progress = {}
	add_scrap(reward_scrap)
	add_xp(reward_xp)
	SoundFX.play("quest_complete")
	toast_message.emit("تم تسليم المهمة! +%d خردة +%d خبرة" % [reward_scrap, reward_xp], Color(0.35, 1.0, 0.55))
	# Auto-suggest/track availability
	quest_updated.emit()
	save_game()
	return true

func get_quest_target_position(hub_npc_pos: Vector3) -> Dictionary:
	if active_quest_id.is_empty() or not GameData.QUESTS.has(active_quest_id):
		return {"active": false, "pos": hub_npc_pos, "ready": false}
	if is_quest_ready_to_turn_in():
		return {"active": true, "pos": hub_npc_pos, "ready": true}
	var q: Dictionary = GameData.QUESTS[active_quest_id]
	return {"active": true, "pos": q["target_pos"], "ready": false}

func has_materials(req: Dictionary) -> bool:
	for mat_id in req.keys():
		if int(materials.get(mat_id, 0)) < int(req[mat_id]):
			return false
	return true

func consume_materials(req: Dictionary) -> void:
	for mat_id in req.keys():
		var left: int = maxi(0, int(materials.get(mat_id, 0)) - int(req[mat_id]))
		materials[mat_id] = left
	inventory_changed.emit()

func can_unlock_weapon(weapon_id: String) -> bool:
	if owned_weapons.has(weapon_id) or not GameData.WEAPONS.has(weapon_id):
		return false
	var w: Dictionary = GameData.WEAPONS[weapon_id]
	if scrap < int(w["unlock_scrap"]):
		return false
	return has_materials(w["unlock_materials"])

func unlock_weapon(weapon_id: String) -> bool:
	if not can_unlock_weapon(weapon_id):
		return false
	var w: Dictionary = GameData.WEAPONS[weapon_id]
	scrap -= int(w["unlock_scrap"])
	consume_materials(w["unlock_materials"])
	owned_weapons[weapon_id] = 1
	equipped_weapon_id = weapon_id
	SoundFX.play("quest_complete")
	toast_message.emit("تم فتح سلاح: %s!" % w["name_ar"], Color(1.0, 0.85, 0.2))
	stats_changed.emit()
	weapon_changed.emit()
	save_game()
	return true

func can_upgrade_weapon(weapon_id: String) -> bool:
	if not owned_weapons.has(weapon_id):
		return false
	var cur_lvl := int(owned_weapons[weapon_id])
	var w: Dictionary = GameData.WEAPONS[weapon_id]
	if cur_lvl >= int(w["max_level"]):
		return false
	var cost := GameData.weapon_upgrade_cost(weapon_id, cur_lvl)
	return scrap >= cost

func upgrade_weapon(weapon_id: String) -> bool:
	if not can_upgrade_weapon(weapon_id):
		return false
	var cur_lvl := int(owned_weapons[weapon_id])
	var cost := GameData.weapon_upgrade_cost(weapon_id, cur_lvl)
	scrap -= cost
	owned_weapons[weapon_id] = cur_lvl + 1
	var w: Dictionary = GameData.WEAPONS[weapon_id]
	SoundFX.play("level_up")
	toast_message.emit("تم تطوير %s إلى المستوى %d" % [w["name_ar"], cur_lvl + 1], Color(0.35, 0.92, 1.0))
	stats_changed.emit()
	weapon_changed.emit()
	save_game()
	return true

func equip_weapon(weapon_id: String) -> bool:
	if not owned_weapons.has(weapon_id):
		return false
	equipped_weapon_id = weapon_id
	SoundFX.play("ui_click")
	weapon_changed.emit()
	save_game()
	return true

func get_current_weapon_stats() -> Dictionary:
	var wlvl := int(owned_weapons.get(equipped_weapon_id, 1))
	var stats := GameData.weapon_stats(equipped_weapon_id, wlvl, level)
	stats["damage"] = round(float(stats["damage"]) * get_talent_damage_multiplier())
	stats["cooldown"] = maxf(0.10, float(stats["cooldown"]) / get_fire_rate_multiplier())
	return stats

func get_talent_rank(talent_id: String) -> int:
	return maxi(0, int(talents.get(talent_id, 0)))

func get_total_talent_ranks() -> int:
	var total := 0
	for tid in GameData.TALENT_ORDER:
		total += get_talent_rank(tid)
	return total

func can_upgrade_talent(talent_id: String) -> bool:
	if not GameData.TALENTS.has(talent_id):
		return false
	var t: Dictionary = GameData.TALENTS[talent_id]
	var cur := get_talent_rank(talent_id)
	if cur >= int(t["max_rank"]):
		return false
	if talent_points > 0:
		return true
	return scrap >= GameData.talent_scrap_cost(talent_id, cur)

func upgrade_talent(talent_id: String) -> bool:
	if not can_upgrade_talent(talent_id):
		return false
	var cur := get_talent_rank(talent_id)
	if talent_points > 0:
		talent_points -= 1
	else:
		scrap -= GameData.talent_scrap_cost(talent_id, cur)
	talents[talent_id] = cur + 1
	max_hp = get_computed_max_hp()
	if talent_id == "armor_plating":
		hp = minf(max_hp, hp + 25.0)
	else:
		hp = minf(max_hp, hp)
	SoundFX.play("level_up")
	var tname: String = GameData.TALENTS[talent_id]["name_ar"]
	toast_message.emit("تم تطوير %s إلى المستوى %d!" % [tname, cur + 1], GameData.TALENTS[talent_id]["color"])
	stats_changed.emit()
	weapon_changed.emit()
	inventory_changed.emit()
	save_game()
	return true

func get_computed_max_hp() -> float:
	return GameData.max_hp_for_level(level) + float(get_talent_rank("armor_plating")) * 25.0

func get_combat_hp_regen() -> float:
	return float(get_talent_rank("armor_plating")) * 1.5

func get_crit_chance() -> float:
	return minf(0.65, 0.18 + float(get_talent_rank("crit_core")) * 0.04)

func get_crit_multiplier() -> float:
	return 1.75 + float(get_talent_rank("crit_core")) * 0.10

func get_move_speed_multiplier() -> float:
	return 1.0 + float(get_talent_rank("thruster_boost")) * 0.06

func get_dash_cooldown_multiplier() -> float:
	return maxf(0.45, 1.0 - float(get_talent_rank("thruster_boost")) * 0.10)

func get_magnet_bonus_radius() -> float:
	return float(get_talent_rank("loot_magnet")) * 2.2

func get_scrap_bonus_multiplier() -> float:
	return 1.0 + float(get_talent_rank("loot_magnet")) * 0.08

func get_nova_charge_multiplier() -> float:
	return 1.0 + float(get_talent_rank("nova_reactor")) * 0.18

func get_nova_damage_multiplier() -> float:
	return 1.0 + float(get_talent_rank("nova_reactor")) * 0.15

func get_nova_bonus_radius() -> float:
	return float(get_talent_rank("nova_reactor")) * 0.8

func get_fire_rate_multiplier() -> float:
	return 1.0 + float(get_talent_rank("fire_overclock")) * 0.07

func get_talent_damage_multiplier() -> float:
	return 1.0 + float(get_talent_rank("fire_overclock")) * 0.05

func record_wave_cleared(wave_num: int) -> void:
	if wave_num > best_wave:
		best_wave = wave_num
		stats_changed.emit()
		save_game()

func save_game(path: String = SAVE_PATH) -> void:
	var data := {
		"level": level,
		"xp": xp,
		"hp": hp,
		"scrap": scrap,
		"materials": materials,
		"owned_weapons": owned_weapons,
		"equipped_weapon_id": equipped_weapon_id,
		"active_quest_id": active_quest_id,
		"quest_progress": quest_progress,
		"completed_quests": completed_quests,
		"defeated_bosses": defeated_bosses,
		"total_kills": total_kills,
		"sfx_enabled": sfx_enabled,
		"music_enabled": music_enabled,
		"auto_fire_enabled": auto_fire_enabled,
		"best_wave": best_wave,
		"talents": talents,
		"talent_points": talent_points
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

func load_game(path: String = SAVE_PATH) -> void:
	if not FileAccess.file_exists(path):
		max_hp = get_computed_max_hp()
		hp = max_hp
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	level = max(1, int(parsed.get("level", 1)))
	xp = max(0, int(parsed.get("xp", 0)))
	scrap = max(0, int(parsed.get("scrap", 50)))
	materials = parsed.get("materials", {}).duplicate()
	var loaded_weapons: Dictionary = parsed.get("owned_weapons", {"plasma_pistol": 1})
	owned_weapons = {}
	for k in loaded_weapons.keys():
		owned_weapons[k] = int(loaded_weapons[k])
	if not owned_weapons.has("plasma_pistol"):
		owned_weapons["plasma_pistol"] = 1
	equipped_weapon_id = str(parsed.get("equipped_weapon_id", "plasma_pistol"))
	if not owned_weapons.has(equipped_weapon_id):
		equipped_weapon_id = "plasma_pistol"
	active_quest_id = str(parsed.get("active_quest_id", ""))
	quest_progress = parsed.get("quest_progress", {}).duplicate()
	completed_quests = parsed.get("completed_quests", []).duplicate()
	defeated_bosses = parsed.get("defeated_bosses", []).duplicate()
	var legacy_boss_map := {
		"boss_sentinel": ["q3_boss_sentinel", "sentinel_gear"],
		"boss_stalker": ["q6_boss_stalker", "plasma_core"],
		"boss_overlord": ["q8_boss_overlord", "overlord_heart"]
	}
	for bid in legacy_boss_map.keys():
		if not (bid in defeated_bosses):
			var info: Array = legacy_boss_map[bid]
			if (info[0] in completed_quests) or int(materials.get(info[1], 0)) > 0:
				defeated_bosses.append(bid)
	total_kills = int(parsed.get("total_kills", 0))
	sfx_enabled = bool(parsed.get("sfx_enabled", true))
	music_enabled = bool(parsed.get("music_enabled", true))
	auto_fire_enabled = bool(parsed.get("auto_fire_enabled", false))
	best_wave = maxi(0, int(parsed.get("best_wave", 0)))
	if parsed.has("talents") and typeof(parsed["talents"]) == TYPE_DICTIONARY:
		talents = {}
		for tk in parsed["talents"].keys():
			talents[tk] = maxi(0, int(parsed["talents"][tk]))
	else:
		talents = {}
	if parsed.has("talent_points"):
		talent_points = maxi(0, int(parsed.get("talent_points", 0)))
	elif not parsed.has("talents"):
		talent_points = maxi(0, level - 1)
	else:
		talent_points = 0
	max_hp = get_computed_max_hp()
	hp = clamp(float(parsed.get("hp", max_hp)), 1.0, max_hp)

func reset_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	level = 1
	xp = 0
	talents = {}
	talent_points = 0
	max_hp = get_computed_max_hp()
	hp = max_hp
	scrap = 50
	materials = {}
	owned_weapons = {"plasma_pistol": 1}
	equipped_weapon_id = "plasma_pistol"
	active_quest_id = "q1_scouts"
	quest_progress = {"kill:scout_bot": 0}
	completed_quests = []
	defeated_bosses = []
	total_kills = 0
	sfx_enabled = true
	music_enabled = true
	auto_fire_enabled = false
	best_wave = 0
	stats_changed.emit()
	weapon_changed.emit()
	inventory_changed.emit()
	quest_updated.emit()
	save_game(path)
