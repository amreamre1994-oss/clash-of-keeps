class_name MenuDialog
extends Control

signal recall_hub_requested
signal check_ota_requested

var _sfx_btn: Button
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
	panel.custom_minimum_size = Vector2(480, 440)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.07, 0.10, 0.16, 0.97), Color(0.32, 0.82, 1.0), 18, 3))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	vbox.add_child(UIThemeHelper.make_lbl("قائمة اللعبة والإعدادات", 26, Color(0.32, 0.92, 1.0), HORIZONTAL_ALIGNMENT_CENTER))
	vbox.add_child(UIThemeHelper.make_lbl("مدينة الآليين — الإصدار %s (Godot 4.4.1)" % GameData.GAME_VERSION_LABEL, 15, Color(0.75, 0.84, 0.95), HORIZONTAL_ALIGNMENT_CENTER))

	var resume_btn := UIThemeHelper.make_btn("استئناف اللعب", Color(0.14, 0.56, 0.30), Color(0.35, 1.0, 0.55), Vector2(400, 48), 19)
	resume_btn.pressed.connect(close_dialog)
	vbox.add_child(resume_btn)

	var hub_btn := UIThemeHelper.make_btn("الانتقال السريع إلى مدينة الآليين", Color(0.16, 0.45, 0.78), Color(0.35, 0.88, 1.0), Vector2(400, 46), 18)
	hub_btn.pressed.connect(func():
		close_dialog()
		recall_hub_requested.emit()
	)
	vbox.add_child(hub_btn)

	_sfx_btn = UIThemeHelper.make_btn("المؤثرات الصوتية: مفعّلة", Color(0.24, 0.32, 0.46), Color(0.55, 0.72, 0.95), Vector2(400, 46), 18)
	_sfx_btn.pressed.connect(func():
		GameState.sfx_enabled = not GameState.sfx_enabled
		GameState.save_game()
		_refresh_sfx_label()
	)
	vbox.add_child(_sfx_btn)

	var save_btn := UIThemeHelper.make_btn("حفظ التقدم الآن", Color(0.24, 0.42, 0.56), Color(0.45, 0.88, 0.95), Vector2(400, 46), 18)
	save_btn.pressed.connect(func():
		GameState.save_game()
		GameState.toast_message.emit("تم حفظ تقدمك بنجاح!", Color(0.35, 1.0, 0.55))
	)
	vbox.add_child(save_btn)

	var ota_btn := UIThemeHelper.make_btn("فحص التحديثات التلقائية (OTA .pck)", Color(0.36, 0.28, 0.62), Color(0.75, 0.52, 1.0), Vector2(400, 46), 18)
	ota_btn.pressed.connect(func():
		close_dialog()
		check_ota_requested.emit()
	)
	vbox.add_child(ota_btn)

	_reset_btn = UIThemeHelper.make_btn("إعادة ضبط الحفظ من البداية", Color(0.52, 0.16, 0.18), Color(1.0, 0.36, 0.36), Vector2(400, 44), 17)
	_reset_btn.pressed.connect(_on_reset_pressed)
	vbox.add_child(_reset_btn)

func open_dialog() -> void:
	_confirm_reset = false
	_reset_btn.text = "إعادة ضبط الحفظ من البداية"
	_refresh_sfx_label()
	visible = true

func close_dialog() -> void:
	visible = false

func _refresh_sfx_label() -> void:
	_sfx_btn.text = "المؤثرات الصوتية: مفعّلة 🔊" if GameState.sfx_enabled else "المؤثرات الصوتية: صامت 🔇"

func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "اضغط مجدداً لتأكيد مسح التقدم!"
	else:
		GameState.reset_save()
		close_dialog()
		recall_hub_requested.emit()
		GameState.toast_message.emit("تم بدء مغامرة جديدة من المستوى 1", Color(0.35, 0.90, 1.0))
