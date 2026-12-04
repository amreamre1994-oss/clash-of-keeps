class_name InventoryDialog
extends Control

var _stats_box: VBoxContainer
var _mats_grid: GridContainer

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
	panel.custom_minimum_size = Vector2(760, 480)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.07, 0.10, 0.16, 0.97), Color(0.45, 0.90, 0.65), 18, 3))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 46)
	vbox.add_child(header)
	var close_btn := UIThemeHelper.make_btn("إغلاق ✕", Color(0.55, 0.16, 0.18), Color(1.0, 0.35, 0.35), Vector2(110, 42), 18)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_dialog)
	header.add_child(close_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(sp)
	header.add_child(UIThemeHelper.make_lbl("الحقيبة وإحصائيات البطل", 25, Color(0.45, 1.0, 0.70)))

	_stats_box = VBoxContainer.new()
	_stats_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_stats_box)

	vbox.add_child(HSeparator.new())
	vbox.add_child(UIThemeHelper.make_lbl("الغنائم ومواد التصنيع النادرة (تُستخدم في مصنع الأسلحة):", 19, Color(1.0, 0.84, 0.28)))

	_mats_grid = GridContainer.new()
	_mats_grid.columns = 2
	_mats_grid.add_theme_constant_override("h_separation", 12)
	_mats_grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(_mats_grid)

func open_dialog() -> void:
	refresh()
	visible = true

func close_dialog() -> void:
	visible = false

func refresh() -> void:
	for ch in _stats_box.get_children():
		ch.queue_free()
	for ch in _mats_grid.get_children():
		ch.queue_free()

	var bonus_pct := int(round((GameData.hero_damage_multiplier(GameState.level) - 1.0) * 100.0))
	var wstats := GameState.get_current_weapon_stats()
	_stats_box.add_child(UIThemeHelper.make_lbl(
		"المستوى: %d  •  الخبرة: %d / %d  •  الصحة القصوى: %d" % [GameState.level, GameState.xp, GameState.get_xp_to_next(), int(GameState.max_hp)],
		19, Color.WHITE
	))
	_stats_box.add_child(UIThemeHelper.make_lbl(
		"الخردة: %d  •  قوة الهجوم الإضافية: +%d%%  •  الروبوتات المدمّرة: %d" % [GameState.scrap, bonus_pct, GameState.total_kills],
		18, Color(0.65, 0.92, 1.0)
	))
	_stats_box.add_child(UIThemeHelper.make_lbl(
		"السلاح المجهّز: %s (مستوى %d — ضرر %d)" % [wstats["name_ar"], int(wstats["weapon_level"]), int(wstats["damage"])],
		18, Color(1.0, 0.78, 0.30)
	))

	for mid in GameData.MATERIAL_ORDER:
		var m: Dictionary = GameData.MATERIALS[mid]
		var cnt := int(GameState.materials.get(mid, 0))
		var mcol: Color = m["color"]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(350, 74)
		card.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.10, 0.14, 0.22, 0.95), mcol if cnt > 0 else Color(0.28, 0.32, 0.42), 12, 2))
		_mats_grid.add_child(card)

		var vb := VBoxContainer.new()
		card.add_child(vb)
		var relic_tag := " [غنيمة زعيم]" if bool(m["is_relic"]) else ""
		vb.add_child(UIThemeHelper.make_lbl("%s%s  —  الكمية: %d" % [m["name_ar"], relic_tag, cnt], 17, mcol.lightened(0.25)))
		vb.add_child(UIThemeHelper.make_lbl(m["desc_ar"], 14, Color(0.80, 0.85, 0.94), HORIZONTAL_ALIGNMENT_RIGHT, true))
