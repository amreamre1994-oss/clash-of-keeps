class_name ZoneSpawner
extends Node3D

const RESPAWN_REGULAR := 11.0
const RESPAWN_BOSS := 24.0

var _spawn_slots: Array[Dictionary] = []
var _pending_respawns: Array[Dictionary] = []

func _ready() -> void:
	_init_slots()
	for slot in _spawn_slots:
		_spawn_from_slot(slot)

func _init_slots() -> void:
	# Solar Meadow (Lv 1-2)
	for p in [
		Vector3(42, 0, -10), Vector3(44, 0, 10), Vector3(50, 0, -18),
		Vector3(52, 0, 18), Vector3(56, 0, 0)
	]:
		_spawn_slots.append({"enemy_id": "scout_bot", "pos": p, "is_boss": false})

	for p in [
		Vector3(60, 0, -24), Vector3(62, 0, 24), Vector3(68, 0, -14), Vector3(68, 0, 14)
	]:
		_spawn_slots.append({"enemy_id": "hover_drone", "pos": p, "is_boss": false})

	_spawn_slots.append({"enemy_id": "boss_sentinel", "pos": Vector3(76, 0, 0), "is_boss": true})

	# Crystal Canyon (Lv 3-4)
	for p in [
		Vector3(-14, 0, -45), Vector3(14, 0, -45), Vector3(-22, 0, -58), Vector3(22, 0, -58)
	]:
		_spawn_slots.append({"enemy_id": "sniper_bot", "pos": p, "is_boss": false})

	for p in [
		Vector3(-12, 0, -64), Vector3(12, 0, -64), Vector3(0, 0, -54)
	]:
		_spawn_slots.append({"enemy_id": "charger_bot", "pos": p, "is_boss": false})

	_spawn_slots.append({"enemy_id": "boss_stalker", "pos": Vector3(0, 0, -78), "is_boss": true})

	# Crimson Reactor (Lv 5-6)
	for p in [
		Vector3(-44, 0, -18), Vector3(-44, 0, 18), Vector3(-56, 0, -22), Vector3(-56, 0, 22)
	]:
		_spawn_slots.append({"enemy_id": "heavy_gunner", "pos": p, "is_boss": false})

	for p in [
		Vector3(-62, 0, -8), Vector3(-62, 0, 8)
	]:
		_spawn_slots.append({"enemy_id": "core_guard", "pos": p, "is_boss": false})

	_spawn_slots.append({"enemy_id": "boss_overlord", "pos": Vector3(-76, 0, 0), "is_boss": true})

	# Ancient Vault Secret Boss Chamber (Lv 7)
	_spawn_slots.append({"enemy_id": "boss_archon", "pos": Vector3(64, 0, -64), "is_boss": true})

func _spawn_from_slot(slot: Dictionary) -> void:
	var bot := EnemyBot.new()
	bot.setup(slot["enemy_id"], slot["pos"])
	bot.defeated.connect(_on_bot_defeated.bind(slot))
	get_parent().add_child(bot)

func _on_bot_defeated(_eid: String, is_boss: bool, _anchor: Vector3, slot: Dictionary) -> void:
	_pending_respawns.append({
		"slot": slot,
		"timer": RESPAWN_BOSS if is_boss else RESPAWN_REGULAR
	})

func _process(delta: float) -> void:
	if _pending_respawns.is_empty():
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	for i in range(_pending_respawns.size() - 1, -1, -1):
		var item: Dictionary = _pending_respawns[i]
		item["timer"] = float(item["timer"]) - delta
		if float(item["timer"]) <= 0.0:
			var slot: Dictionary = item["slot"]
			var too_close := false
			if player and player.global_position.distance_to(slot["pos"]) < 6.0:
				too_close = true
			if not too_close:
				_spawn_from_slot(slot)
				_pending_respawns.remove_at(i)
