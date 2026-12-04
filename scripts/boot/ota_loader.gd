extends Control

const VERSION_URL := "https://raw.githubusercontent.com/amreamre1994-oss/clash-of-keeps/main/ota/version.json"
const PATCH_PATH := "user://ota_patch.pck"
const META_PATH := "user://ota_meta.json"
const GAME_SCENE := "res://scenes/main/game_world.tscn"

var _status_lbl: Label
var _progress_bar: ProgressBar
var _skip_btn: Button
var _http: HTTPRequest
var _phase: String = "idle"
var _remote_info: Dictionary = {}
var _transitioned: bool = false

static func validate_pck_header(bytes: PackedByteArray) -> bool:
	if bytes.size() < 16:
		return false
	return bytes[0] == 0x47 and bytes[1] == 0x44 and bytes[2] == 0x50 and bytes[3] == 0x43 # "GDPC"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_splash_ui()
	_mount_cached_patch_if_any()
	_start_ota_check()

func _build_splash_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.08, 0.14)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 340)
	panel.add_theme_stylebox_override("panel", UIThemeHelper.panel_style(Color(0.08, 0.12, 0.20, 0.96), Color(0.22, 0.86, 1.0), 20, 3))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	vb.add_child(UIThemeHelper.make_lbl("مدينة الآليين — Mecha Haven", 32, Color(0.32, 0.92, 1.0), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UIThemeHelper.make_lbl("الإصدار %s • محرك Godot 4.4.1" % GameData.GAME_VERSION_LABEL, 17, Color(0.85, 0.90, 0.98), HORIZONTAL_ALIGNMENT_CENTER))

	_status_lbl = UIThemeHelper.make_lbl("جارٍ فحص التحديثات التلقائية (OTA)...", 18, Color(1.0, 0.86, 0.28), HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_status_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(440, 18)
	_progress_bar.max_value = 100.0
	_progress_bar.value = 15.0
	UIThemeHelper.style_progress_bar(_progress_bar, Color(0.24, 0.86, 1.0))
	vb.add_child(_progress_bar)

	_skip_btn = UIThemeHelper.make_btn("تخطي واللعب الآن ▶", Color(0.14, 0.56, 0.30), Color(0.38, 1.0, 0.58), Vector2(240, 48), 19)
	_skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skip_btn.pressed.connect(_enter_game)
	vb.add_child(_skip_btn)

func _mount_cached_patch_if_any() -> void:
	if FileAccess.file_exists(PATCH_PATH):
		var f := FileAccess.open(PATCH_PATH, FileAccess.READ)
		if f:
			var hdr := f.get_buffer(16)
			f.close()
			if validate_pck_header(hdr):
				if ProjectSettings.load_resource_pack(PATCH_PATH, true):
					_sync_ota_autoloads()

func _get_local_ota_version() -> int:
	var v := int(GameData.get("GAME_VERSION_INT"))
	if FileAccess.file_exists(META_PATH):
		var f := FileAccess.open(META_PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				v = max(v, int(parsed.get("version", v)))
	return v

func _start_ota_check() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 4.5
	add_child(_http)
	_http.request_completed.connect(_on_http_completed)
	_phase = "manifest"
	var err := _http.request(VERSION_URL)
	if err != OK:
		_finish_without_update("وضع عدم الاتصال — تشغيل النسخة المثبتة")

func _process(_delta: float) -> void:
	if _transitioned or _phase != "pck" or not is_instance_valid(_http) or not is_instance_valid(_progress_bar):
		return
	var total := _http.get_body_size()
	var downloaded := _http.get_downloaded_bytes()
	if total > 0:
		var ratio := clampf(float(downloaded) / float(total), 0.0, 1.0)
		_progress_bar.value = 35.0 + ratio * 60.0

func _on_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _transitioned:
		return
	if _phase == "manifest":
		if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
			_finish_without_update("النسخة المحلية جاهزة للعب!")
			return
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if typeof(parsed) != TYPE_DICTIONARY:
			_finish_without_update("النسخة المحلية جاهزة للعب!")
			return
		_remote_info = parsed
		var remote_ver := int(parsed.get("version", 1))
		var pck_url := str(parsed.get("pck_url", "")).strip_edges()
		if remote_ver > _get_local_ota_version() and not pck_url.is_empty():
			_status_lbl.text = "يتوفر تحديث جديد (%s)... جارٍ التنزيل" % str(parsed.get("label", str(remote_ver)))
			_progress_bar.value = 35.0
			_phase = "pck"
			_http.timeout = 60.0
			var err := _http.request(pck_url)
			if err != OK:
				_finish_without_update("تعذر تنزيل التحديث — تشغيل النسخة الحالية")
		else:
			_progress_bar.value = 100.0
			_finish_without_update("لعبتك محدّثة لأحدث إصدار!")
	elif _phase == "pck":
		if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not validate_pck_header(body):
			_finish_without_update("فشل التحقق من حزمة التحديث — تشغيل النسخة الحالية")
			return
		var tmp_path := PATCH_PATH + ".tmp"
		var f := FileAccess.open(tmp_path, FileAccess.WRITE)
		if not f:
			_finish_without_update("تعذر حفظ التحديث — تشغيل النسخة الحالية")
			return
		f.store_buffer(body)
		f.close()
		var abs_tmp := ProjectSettings.globalize_path(tmp_path)
		var abs_dst := ProjectSettings.globalize_path(PATCH_PATH)
		DirAccess.rename_absolute(abs_tmp, abs_dst)
		var mf := FileAccess.open(META_PATH, FileAccess.WRITE)
		if mf:
			mf.store_string(JSON.stringify(_remote_info))
			mf.close()
		if ProjectSettings.load_resource_pack(PATCH_PATH, true):
			_sync_ota_autoloads()
		_progress_bar.value = 100.0
		_status_lbl.text = "تم تثبيت التحديث بنجاح! جارٍ التشغيل..."
		await get_tree().create_timer(0.45).timeout
		_enter_game()

func _sync_ota_autoloads() -> void:
	var root := get_tree().root
	var gd := root.get_node_or_null("GameData")
	var gs := root.get_node_or_null("GameState")
	var sfx := root.get_node_or_null("SoundFX")
	if gd == null or gs == null or sfx == null:
		return
	var s_gd := _load_fresh_script("res://scripts/autoload/game_data.gd")
	if s_gd != null and gd.get_script() != s_gd:
		gd.set_script(s_gd)
	var s_gs := _load_fresh_script("res://scripts/autoload/game_state.gd")
	if s_gs != null and gs.get_script() != s_gs:
		gs.set_script(s_gs)
		gs.call("_ready")
	var s_sfx := _load_fresh_script("res://scripts/autoload/sound_fx.gd")
	if s_sfx != null and sfx.get_script() != s_sfx:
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

func _finish_without_update(msg: String) -> void:
	if _transitioned:
		return
	_progress_bar.value = 100.0
	_status_lbl.text = msg
	await get_tree().create_timer(0.35).timeout
	_enter_game()

func _enter_game() -> void:
	if _transitioned:
		return
	_transitioned = true
	get_tree().change_scene_to_file(GAME_SCENE)
