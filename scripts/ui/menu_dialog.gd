class_name MenuDialog
extends Control

signal recall_hub_requested
signal enter_wave_arena_requested
signal enter_vault_requested
signal check_ota_requested

var _sfx_btn: Button
var _music_btn: Button
var _wave_btn: Button
var _vault_btn: Button
var _confirm_reset: bool = false
var _reset_btn: Button

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.08, 0.72)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(490, 565)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.07, 0.10, 0.16, 0.97), Color(0.32, 0.82, 1.0), 18, 3))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	vbox.add_child(UIThemeHelper.make_lbl("قائمة اللعبة والإعدادات", 25, Color(0.32, 0.92, 1.0), HORIZONTAL_ALIGNMENT_CENTER))
	vbox.add_child(UIThemeHelper.make_lbl("مدينة الآليين — الإصدار %s (Godot 4.4.1)" % GameData.GAME_VERSION_LABEL, 14, Color(0.75, 0.84, 0.95), HORIZONTAL_ALIGNMENT_CENTER))

	var resume_btn := UIThemeHelper.make_btn("استئناف اللعب", Color(0.14, 0.56, 0.30), Color(0.35, 1.0, 0.55), Vector2(410, 44), 18)
	resume_btn.pressed.connect(close_dialog)
	vbox.add_child(resume_btn)

	var hub_btn := UIThemeHelper.make_btn("الانتقال السريع إلى مدينة الآليين", Color(0.16, 0.45, 0.78), Color(0.35, 0.88, 1.0), Vector2(410, 42), 17)
	hub_btn.pressed.connect(func():
		close_dialog()
		recall_hub_requested.emit()
	)
	vbox.add_child(hub_btn)

	_wave_btn = UIThemeHelper.make_btn("حلبة الموجات اللانهائية (أفضل موجة: 0)", Color(0.42, 0.18, 0.62), Color(0.82, 0.45, 1.0), Vector2(410, 42), 17)
	_wave_btn.pressed.connect(func():
		close_dialog()
		enter_wave_arena_requested.emit()
	)
	vbox.add_child(_wave_btn)

	_vault_btn = UIThemeHelper.make_btn("الخزنة القديمة (أختام الزعماء: 0/3)", Color(0.45, 0.34, 0.12), Color(0.95, 0.76, 0.24), Vector2(410, 42), 17)
	_vault_btn.pressed.connect(func():
		close_dialog()
		enter_vault_requested.emit()
	)
	vbox.add_child(_vault_btn)

	_sfx_btn = UIThemeHelper.make_btn("المؤثرات الصوتية: مفعّلة", Color(0.24, 0.32, 0.46), Color(0.55, 0.72, 0.95), Vector2(410, 44), 18)
	_sfx_btn.pressed.connect(func():
		GameState.sfx_enabled = not GameState.sfx_enabled
		GameState.save_game()
		_refresh_audio_labels()
	)
	vbox.add_child(_sfx_btn)

	_music_btn = UIThemeHelper.make_btn("الموسيقى الخلفية: مفعّلة", Color(0.24, 0.32, 0.46), Color(0.55, 0.72, 0.95), Vector2(410, 44), 18)
	_music_btn.pressed.connect(func():
		var next_music := not bool(GameState.get("music_enabled"))
		if "music_enabled" in GameState:
			GameState.set("music_enabled", next_music)
			GameState.save_game()
		if SoundFX.has_method("refresh_music_enabled"):
			SoundFX.refresh_music_enabled()
		_refresh_audio_labels()
	)
	vbox.add_child(_music_btn)

	var save_btn := UIThemeHelper.make_btn("حفظ التقدم الآن", Color(0.24, 0.42, 0.56), Color(0.45, 0.88, 0.95), Vector2(410, 44), 18)
	save_btn.pressed.connect(func():
		GameState.save_game()
		GameState.toast_message.emit("تم حفظ تقدمك بنجاح!", Color(0.35, 1.0, 0.55))
	)
	vbox.add_child(save_btn)

	var ota_btn := UIThemeHelper.make_btn("فحص التحديثات التلقائية (OTA .pck)", Color(0.36, 0.28, 0.62), Color(0.75, 0.52, 1.0), Vector2(410, 44), 18)
	ota_btn.pressed.connect(func():
		close_dialog()
		check_ota_requested.emit()
	)
	vbox.add_child(ota_btn)

	_reset_btn = UIThemeHelper.make_btn("إعادة ضبط الحفظ من البداية", Color(0.52, 0.16, 0.18), Color(1.0, 0.36, 0.36), Vector2(410, 42), 17)
	_reset_btn.pressed.connect(_on_reset_pressed)
	vbox.add_child(_reset_btn)

func open_dialog() -> void:
	_confirm_reset = false
	_reset_btn.text = "إعادة ضبط الحفظ من البداية"
	_refresh_audio_labels()
	visible = true

func close_dialog() -> void:
	visible = false

func _refresh_audio_labels() -> void:
	_sfx_btn.text = "المؤثرات الصوتية: مفعّلة" if GameState.sfx_enabled else "المؤثرات الصوتية: صامت"
	var music_on := bool(GameState.get("music_enabled")) if ("music_enabled" in GameState) else true
	_music_btn.text = "الموسيقى الخلفية: مفعّلة" if music_on else "الموسيقى الخلفية: صامت"
	if is_instance_valid(_wave_btn):
		_wave_btn.text = "حلبة الموجات اللانهائية (أفضل موجة: %d)" % int(GameState.get("best_wave"))
	if is_instance_valid(_vault_btn):
		var unlocked := GameState.has_method("is_vault_unlocked") and bool(GameState.call("is_vault_unlocked"))
		var seals := int(GameState.call("get_vault_seal_count")) if GameState.has_method("get_vault_seal_count") else 0
		_vault_btn.disabled = not unlocked
		if unlocked:
			_vault_btn.text = "الدخول إلى الخزنة القديمة!"
		else:
			_vault_btn.text = "الخزنة القديمة (أختام الزعماء: %d/3)" % seals

func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "اضغط مجدداً لتأكيد مسح التقدم!"
	else:
		GameState.reset_save()
		if SoundFX.has_method("refresh_music_enabled"):
			SoundFX.refresh_music_enabled()
		close_dialog()
		recall_hub_requested.emit()
		GameState.toast_message.emit("تم بدء مغامرة جديدة من المستوى 1", Color(0.35, 0.90, 1.0))
