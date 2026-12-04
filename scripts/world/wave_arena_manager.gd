class_name WaveArenaManager
extends Node3D

signal wave_state_changed(active: bool, wave_num: int, remaining: int, best_wave: int)

const ARENA_CENTER := Vector3(0.0, 0.0, 58.0)

var wave_active: bool = false
var current_wave: int = 0
var _wave_enemies: Array[EnemyBot] = []
var _next_wave_timer: float = -1.0

func _ready() -> void:
	add_to_group("wave_arena_manager")

func start_wave_run() -> void:
	if wave_active:
		return
	wave_active = true
	current_wave = 0
	_next_wave_timer = -1.0
	_spawn_next_wave()

func end_wave_run(reason_toast: String = "") -> void:
	if not wave_active and _wave_enemies.is_empty():
		return
	wave_active = false
	current_wave = 0
	_next_wave_timer = -1.0
	for bot in _wave_enemies:
		if is_instance_valid(bot):
			bot.queue_free()
	_wave_enemies.clear()
	wave_state_changed.emit(false, 0, 0, int(GameState.get("best_wave")))
	if not reason_toast.is_empty():
		GameState.toast_message.emit(reason_toast, Color(0.98, 0.65, 0.30))

func get_remaining_count() -> int:
	var alive := 0
	for bot in _wave_enemies:
		if is_instance_valid(bot) and not bot.is_dead:
			alive += 1
	return alive

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(player):
		return

	var dist := Vector2(player.global_position.x - ARENA_CENTER.x, player.global_position.z - ARENA_CENTER.z).length()

	if not wave_active:
		if dist <= 15.5:
			start_wave_run()
		return

	if dist > 25.0:
		end_wave_run("غادرت حلبة الموجات")
		return

	if _next_wave_timer > 0.0:
		_next_wave_timer -= delta
		if _next_wave_timer <= 0.0:
			_next_wave_timer = -1.0
			_spawn_next_wave()

func _spawn_next_wave() -> void:
	if not wave_active:
		return
	current_wave += 1
	for b in _wave_enemies:
		if is_instance_valid(b):
			b.queue_free()
	_wave_enemies.clear()

	var regular_count := clampi(3 + current_wave, 4, 10)
	var is_boss_wave := (current_wave % 3 == 0)
	var hp_mult := 1.0 + float(current_wave - 1) * 0.22
	var pool := ["scout_bot", "hover_drone", "charger_bot", "sniper_bot", "heavy_gunner", "core_guard"]

	for i in regular_count:
		var ang := float(i) / float(regular_count) * TAU + randf_range(-0.12, 0.12)
		var r := randf_range(11.5, 14.0)
		var pos := ARENA_CENTER + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		var max_idx := mini(pool.size() - 1, 1 + current_wave / 2)
		var eid: String = pool[randi_range(0, max_idx)]
		_spawn_wave_bot(eid, pos, hp_mult)

	if is_boss_wave:
		var bosses := ["boss_sentinel", "boss_stalker", "boss_overlord"]
		var b_id: String = bosses[((current_wave / 3) - 1) % bosses.size()]
		var boss_pos := ARENA_CENTER + Vector3(0.0, 0.0, 12.5)
		_spawn_wave_bot(b_id, boss_pos, hp_mult * 0.78)

	var total := get_remaining_count()
	wave_state_changed.emit(true, current_wave, total, int(GameState.get("best_wave")))
	if is_boss_wave:
		GameState.toast_message.emit("الموجة %d — موجة الزعيم!" % current_wave, Color(1.0, 0.40, 0.28))
	else:
		GameState.toast_message.emit("بدأت الموجة %d!" % current_wave, Color(0.82, 0.48, 1.0))

func _spawn_wave_bot(enemy_id: String, pos: Vector3, hp_mult: float) -> void:
	var bot := EnemyBot.new()
	bot.setup(enemy_id, pos)
	bot.wave_mode = true
	bot.aggro_range = 42.0
	bot.max_hp = roundf(bot.max_hp * hp_mult)
	bot.hp = bot.max_hp
	bot.defeated.connect(_on_wave_bot_defeated)
	get_parent().add_child(bot)
	_wave_enemies.append(bot)

func _on_wave_bot_defeated(_eid: String, _is_boss: bool, _anchor: Vector3) -> void:
	if not wave_active:
		return
	var rem := get_remaining_count()
	wave_state_changed.emit(true, current_wave, rem, int(GameState.get("best_wave")))
	if rem <= 0:
		_on_wave_cleared()

func _on_wave_cleared() -> void:
	var cleared := current_wave
	var reward_scrap := 35 + cleared * 20
	GameState.add_scrap(reward_scrap)
	GameState.heal(GameState.max_hp * 0.25)
	if cleared % 2 == 0:
		GameState.add_material("plasma_core" if cleared >= 4 else "energy_cell", 1)
	if GameState.has_method("record_wave_cleared"):
		GameState.record_wave_cleared(cleared)
	SoundFX.play("wave_clear", -5.0)
	if is_instance_valid(get_parent()):
		WorldEffects.spawn_nova_ring(get_parent(), ARENA_CENTER, 12.0, Color(0.75, 0.36, 1.0))
	GameState.toast_message.emit("نجحت الموجة %d! +%d خردة" % [cleared, reward_scrap], Color(0.38, 1.0, 0.56))
	wave_state_changed.emit(true, current_wave, 0, int(GameState.get("best_wave")))
	_next_wave_timer = 2.8
