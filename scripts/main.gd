extends Control

## SON VAPUR — Boğaz'da Bir Hatıra Yolculuğu
## Main controller: title screen, intro, playable chart, story modal, lantern
## tuning, journal/help/pause overlays, endings, audio and persistence.

const BG_PATH := "res://assets/images/"
const AUDIO_PATH := "res://assets/audio/"
const GOLD := Color("#e4b86a")
const GOLD_SOFT := Color("#d4b07e")
const GOLD_DIM := Color("#907044")
const CREAM := Color("#f0e6d2")
const MUTED := Color("#9eb0c5")
const DIM := Color("#667b93")
const INK := Color("#081524")
const TEAL := Color("#78c8bf")
const ROSE := Color("#df9878")
const MAP_POS := Vector2(52, 50)
const MAP_SIZE := Vector2(820, 820)

const SFX_BASE := {
	"ui_click": -7.0, "ui_hover": -17.0, "ui_back": -9.0, "choose": -5.0,
	"arrive": -6.0, "water_hit": -9.0, "gull": -8.0, "gull_far": -13.0,
	"bell": -5.0, "horn": -5.0, "lantern": -5.0, "tune_hit": -2.5,
	"tune_miss": -4.0, "success": -4.5, "paper": -10.0, "deny": -9.0,
}

var mode: String = "TITLE"
var overlay_mode: String = ""
var _help_from_pause: bool = false
var _intro_index: int = 0

var _current_index: int = 0
var _stop: Dictionary = {}
var _pending_choice: int = -1
var _pending_tune_ok: bool = false
var _story_context: String = "lines"
var _story_lines: Array = []
var _story_line_index: int = 0
var _tune_locked: bool = false
var _tune_ok: bool = false
var _tune_in_progress: bool = false
var _last_near: bool = false
var _toast_time: float = 0.0
var _gull_timer: float = 6.0
var _rng := RandomNumberGenerator.new()
var _debug_events: Array = []
var _debug_lock: bool = false

# typewriter
var _typing_active: bool = false
var _typing_label: Label
var _typing_full: String = ""
var _typing_progress: float = 0.0
var _typing_speed: float = 46.0

# layers
var game_layer: Control
var title_layer: Control
var intro_layer: Control
var modal_layer: Control
var overlay_layer: Control
var ending_layer: Control
var modal_dim: ColorRect
var overlay_dim: ColorRect

# game layer widgets
var bg_rect: ColorRect
var map_rect: TextureRect
var map_frame: Panel
var board
var hud_panel: Panel
var hud_eyebrow: Label
var hud_chapter: Label
var hud_place: Label
var hud_theme: Label
var hud_hook: Label
var hud_goal: Label
var hud_lamps_caption: Label
var hud_lamps_box: HBoxContainer
var hud_lamps: Array = []
var hud_lamp_labels: Array = []
var hud_note: Label
var hud_item: Label
var hud_item_desc: Label
var hud_interact_btn: Button
var hud_save_status: Label
var toast_panel: Panel
var toast_label: Label

# title
var title_bg: TextureRect
var title_start_btn: Button
var title_continue_btn: Button
var title_how_btn: Button
var title_exit_btn: Button

# intro
var intro_bg: TextureRect
var intro_eyebrow: Label
var intro_title: Label
var intro_body: Label
var intro_page_label: Label
var intro_next_btn: Button

# story modal
var story_card: Panel
var story_chip: Label
var story_theme: Label
var story_speaker: Label
var story_text: Label
var story_hint: Label
var story_line_box: Control
var story_next_btn: Button
var story_choice_box: Control
var story_choice_prompt: Label
var story_choice_buttons: Array = []
var story_choice_hint: Label

# tune modal
var tune_card: Panel
var tune_eyebrow: Label
var tune_title: Label
var tune_desc: Label
var tune_gauge
var tune_btn: Button

# overlay cards
var help_card: Panel
var journal_card: Panel
var pause_card: Panel
var journal_rows: Array = []
var pause_sound_btn: Button

# ending
var ending_bg: TextureRect
var ending_eyebrow: Label
var ending_title: Label
var ending_subtitle: Label
var ending_paragraphs: Array = []
var ending_paragraphs_box: VBoxContainer
var ending_closing: Label
var ending_stats: Label
var ending_restart_btn: Button
var ending_menu_btn: Button

# audio
var music_player: AudioStreamPlayer
var sfx_players: Array = []
var sfx_next: int = 0
var sfx_streams: Dictionary = {}
var music_streams: Dictionary = {}
var current_music: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 310128
	_setup_audio()
	_build_game_layer()
	_build_modal_layer()
	_build_overlay_layer()
	_build_title_layer()
	_build_intro_layer()
	_build_ending_layer()
	# Keep the modal and overlay layers on top of every screen, including the
	# title and ending screens (help can be opened from the title as well).
	move_child(modal_layer, get_child_count() - 1)
	move_child(overlay_layer, get_child_count() - 1)
	_show_title()
	set_process(true)


# ===========================================================================
# Helpers
# ===========================================================================

func _full(c: Control) -> void:
	c.position = Vector2.ZERO
	c.size = Vector2(1440, 900)


func _paint_overlay(c: ColorRect, params: Dictionary) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/title_overlay.gdshader")
	for key in params.keys():
		mat.set_shader_parameter(String(key), params[key])
	c.material = mat


func _wire_hover(b: Button) -> void:
	b.mouse_entered.connect(func() -> void: _play_sfx("ui_hover"))


func _wire(b: Button) -> void:
	_wire_hover(b)


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _heading(text: String, color: Color = GOLD, font_size: int = 13) -> Label:
	return UiFactory.label(text, UiFactory.FONT_SEMIBOLD, font_size, color)


# ===========================================================================
# Audio
# ===========================================================================

func _setup_audio() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -12.0
	music_player.bus = "Master"
	add_child(music_player)
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		sfx_players.append(p)
	_apply_sound_setting()


func _apply_sound_setting() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, not GameState.sound_on)


func _load_audio_stream(stream_name: String, loop: bool) -> AudioStream:
	var cache_key := stream_name + ("_loop" if loop else "")
	if sfx_streams.has(cache_key):
		return sfx_streams[cache_key]
	var stream: AudioStream = load(AUDIO_PATH + stream_name + ".wav")
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream
		if loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * wav.mix_rate))
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	sfx_streams[cache_key] = stream
	return stream


func _play_music(track: String, force: bool = false) -> void:
	if current_music == track and music_player.playing and not force:
		return
	current_music = track
	var file := "bosphorus_nocturne" if track == "nocturne" else "sabaha_karsi_finale"
	var stream: AudioStream = music_streams.get(track)
	if stream == null:
		stream = _load_audio_stream(file, true)
		music_streams[track] = stream
	music_player.stop()
	music_player.stream = stream
	music_player.volume_db = -30.0
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(round(stream.get_length() * stream.mix_rate))
	music_player.play()
	var t := create_tween()
	t.tween_property(music_player, "volume_db", -11.5, 1.4)


func _play_sfx(sfx_name: String, extra_db: float = 0.0, pitch: float = 1.0) -> void:
	if not GameState.sound_on:
		return
	var stream: AudioStream = _load_audio_stream(sfx_name, false)
	if stream == null:
		return
	var chosen: AudioStreamPlayer = null
	for p in sfx_players:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		chosen = sfx_players[sfx_next % sfx_players.size()]
		sfx_next += 1
	chosen.stream = stream
	chosen.volume_db = float(SFX_BASE.get(sfx_name, -6.0)) + extra_db
	chosen.pitch_scale = pitch
	chosen.play()


func _toggle_sound() -> void:
	GameState.sound_on = not GameState.sound_on
	_apply_sound_setting()
	if pause_sound_btn != null:
		pause_sound_btn.text = "Ses: Açık" if GameState.sound_on else "Ses: Kapalı"
	if GameState.sound_on:
		_play_sfx("ui_click")
	if mode == "TITLE":
		music_player.volume_db = -11.5


# ===========================================================================
# Game layer / main chart and HUD
# ===========================================================================

func _build_game_layer() -> void:
	game_layer = Control.new()
	_full(game_layer)
	game_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(game_layer)

	bg_rect = ColorRect.new()
	_full(bg_rect)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_mat := ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/bg_soft.gdshader")
	bg_rect.material = bg_mat
	game_layer.add_child(bg_rect)

	map_frame = UiFactory.panel(Color("#071523"), Color(0.89, 0.72, 0.42, 0.55), 2, 18, 0.0, 0.0, true)
	map_frame.position = Vector2(MAP_POS.x - 8, MAP_POS.y - 8)
	map_frame.size = MAP_SIZE + Vector2(16, 16)
	map_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_layer.add_child(map_frame)

	map_rect = TextureRect.new()
	map_rect.texture = load(BG_PATH + "map_plan.png")
	map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	map_rect.position = MAP_POS
	map_rect.size = MAP_SIZE
	map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var map_mat := ShaderMaterial.new()
	map_mat.shader = load("res://shaders/map_water.gdshader")
	map_rect.material = map_mat
	game_layer.add_child(map_rect)

	board = preload("res://scripts/map_board.gd").new()
	board.position = MAP_POS
	board.size = MAP_SIZE
	board.setup(StoryData.STOPS, StoryData.START_PX, 0, GameState.done_flags())
	game_layer.add_child(board)
	board.dock_arrived.connect(_on_board_dock_arrived)
	board.water_target_reached.connect(_on_board_water_target_reached)
	board.ferry_denied.connect(_on_board_ferry_denied)
	board.navigation_started.connect(_on_board_navigation_started)

	_build_hud_panel()

	# top bar (over the map frame's quiet upper margin)
	var logo := UiFactory.label("SON VAPUR", UiFactory.FONT_DISPLAY, 24, GOLD, true)
	logo.position = Vector2(48, 6)
	logo.size = Vector2(190, 34)
	game_layer.add_child(logo)
	var logo_sub := UiFactory.label("BOĞAZ'DA BİR HATIRA YOLCULUĞU", UiFactory.FONT_SEMIBOLD, 11, Color(MUTED, 0.86))
	logo_sub.position = Vector2(220, 17)
	logo_sub.size = Vector2(330, 20)
	game_layer.add_child(logo_sub)

	var btn_journal := UiFactory.button("Hatıra Defteri  [Tab]", "ghost", 14, Vector2(176, 34))
	btn_journal.position = Vector2(1110, 5)
	btn_journal.size = Vector2(176, 34)
	btn_journal.pressed.connect(func() -> void: _play_sfx("ui_click"); _open_journal())
	_wire_hover(btn_journal)
	game_layer.add_child(btn_journal)
	var btn_pause := UiFactory.button("Duraklat  [Esc]", "ghost", 14, Vector2(130, 34))
	btn_pause.position = Vector2(1292, 5)
	btn_pause.size = Vector2(128, 34)
	btn_pause.pressed.connect(func() -> void: _play_sfx("ui_click"); _open_pause())
	_wire_hover(btn_pause)
	game_layer.add_child(btn_pause)

	toast_panel = UiFactory.panel(Color(0.035, 0.075, 0.12, 0.94), Color(GOLD, 0.55), 1, 16, 16, 6, true)
	toast_panel.position = Vector2(247, 62)
	toast_panel.size = Vector2(410, 40)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	game_layer.add_child(toast_panel)
	toast_label = UiFactory.label("", UiFactory.FONT_MEDIUM, 16, CREAM)
	toast_label.position = Vector2(0, 6)
	toast_label.size = Vector2(410, 28)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	toast_panel.add_child(toast_label)


func _build_hud_panel() -> void:
	hud_panel = UiFactory.panel(Color(0.031, 0.075, 0.122, 0.95), Color(GOLD, 0.32), 1, 18, 0.0, 0.0, true)
	hud_panel.position = Vector2(898, 42)
	hud_panel.size = Vector2(494, 842)
	hud_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	game_layer.add_child(hud_panel)

	var v := UiFactory.vbox(7)
	v.position = Vector2(26, 20)
	v.size = Vector2(442, 802)
	hud_panel.add_child(v)

	hud_eyebrow = UiFactory.label("BÖLÜM I / V", UiFactory.FONT_SEMIBOLD, 14, GOLD)
	v.add_child(hud_eyebrow)
	hud_chapter = UiFactory.wrapped_label("Susam ve Martı", UiFactory.FONT_DISPLAY, 35, CREAM, 442.0, 2)
	hud_chapter.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(hud_chapter)
	hud_place = UiFactory.label("EMİNÖNÜ  ·  SİMİTÇİ TEZGÂHI", UiFactory.FONT_SEMIBOLD, 13, MUTED)
	v.add_child(hud_place)
	var sep1 := UiFactory.separator(Color(GOLD, 0.26), 1)
	v.add_child(sep1)
	hud_theme = UiFactory.label("TEMA  ·  PAYLAŞMAK", UiFactory.FONT_SEMIBOLD, 12, Color(GOLD_SOFT, 0.9))
	v.add_child(hud_theme)
	hud_hook = UiFactory.wrapped_label("", UiFactory.FONT_SERIF, 23, Color(CREAM, 0.94), 442.0, 5)
	v.add_child(hud_hook)
	v.add_child(_spacer(2))
	v.add_child(_heading("GÖREV", GOLD_SOFT, 12))
	hud_goal = UiFactory.wrapped_label("", UiFactory.FONT_BODY, 18, Color(CREAM, 0.95), 442.0, 4)
	v.add_child(hud_goal)
	v.add_child(_spacer(2))

	var cap_row := UiFactory.hbox(8)
	hud_lamps_caption = _heading("FENERLER", GOLD_SOFT, 12)
	cap_row.add_child(hud_lamps_caption)
	var cap_spacer := Control.new()
	cap_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_row.add_child(cap_spacer)
	v.add_child(cap_row)

	hud_lamps_box = UiFactory.hbox(10)
	for i in range(StoryData.STOPS.size()):
		var lamp := Panel.new()
		lamp.custom_minimum_size = Vector2(38, 34)
		lamp.size = Vector2(38, 34)
		lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ll := UiFactory.label(StoryData.roman_for(i), UiFactory.FONT_SEMIBOLD, 13, DIM)
		ll.position = Vector2.ZERO
		ll.size = Vector2(38, 34)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ll.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lamp.add_child(ll)
		hud_lamps_box.add_child(lamp)
		hud_lamps.append(lamp)
		hud_lamp_labels.append(ll)
	v.add_child(hud_lamps_box)

	v.add_child(_spacer(4))
	var sep2 := UiFactory.separator(Color(GOLD, 0.22), 1)
	v.add_child(sep2)
	v.add_child(_heading("HATIRA DEFTERİ", GOLD_SOFT, 12))
	var note_cap := UiFactory.label("SON NOTUN", UiFactory.FONT_SEMIBOLD, 11, Color(DIM, 0.9))
	v.add_child(note_cap)
	hud_note = UiFactory.wrapped_label("", UiFactory.FONT_SERIF_ITALIC, 24, Color("#efd9ae"), 442.0, 4)
	v.add_child(hud_note)
	hud_item = UiFactory.wrapped_label("", UiFactory.FONT_SEMIBOLD, 16, Color(CREAM, 0.96), 442.0, 2)
	hud_item.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(hud_item)
	hud_item_desc = UiFactory.wrapped_label("", UiFactory.FONT_BODY, 15, MUTED, 442.0, 3)
	v.add_child(hud_item_desc)

	var expander := Control.new()
	expander.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(expander)

	var hint := UiFactory.wrapped_label("WASD / oklar: dümen  ·  suya tıkla: rota  ·  E: yanaş", UiFactory.FONT_MEDIUM, 13, Color(DIM, 0.95), 442.0, 2)
	v.add_child(hint)
	hud_interact_btn = UiFactory.button("Altın rotayı takip et", "primary", 20, Vector2(0, 48))
	hud_interact_btn.pressed.connect(_on_interact_button_pressed)
	_wire_hover(hud_interact_btn)
	v.add_child(hud_interact_btn)
	hud_save_status = UiFactory.label("●  Otomatik kayıt açık", UiFactory.FONT_MEDIUM, 12, Color(DIM, 0.95))
	v.add_child(hud_save_status)


func _goal_for(index: int) -> String:
	var stop := StoryData.stop(index)
	if index == 4:
		return "Kız Kulesi iskelesine yanaş; son feneri ayarla ve Poyraz'ın geleceğine karar ver."
	return "Altın çizgiyi izle: %s iskelesine yanaş. Hatırayı dinle, notunu düş ve feneri yak." % String(stop["place"]).capitalize()


func _refresh_hud() -> void:
	var idx: int = clampi(GameState.current_stop, 0, StoryData.STOPS.size() - 1)
	var stop := StoryData.stop(idx)
	hud_eyebrow.text = "BÖLÜM %s / V  ·  %s" % [String(stop["chapter"]), String(stop["theme"]).to_upper()]
	hud_chapter.text = String(stop["title"])
	hud_place.text = "%s  ·  %s" % [String(stop["place"]), String(stop["subtitle"]).to_upper()]
	hud_theme.text = "SES  ·  %s" % String(stop["voice"])
	hud_hook.text = String(stop["hook"])
	hud_goal.text = _goal_for(idx)
	for i in range(hud_lamps.size()):
		var lamp: Panel = hud_lamps[i]
		var lab: Label = hud_lamp_labels[i]
		var done: bool = GameState.is_done(i)
		if done:
			lamp.add_theme_stylebox_override("panel", UiFactory.stylebox(Color("#d9a559"), Color("#f1cd8b"), 1, 10, 0, 0))
			lab.add_theme_color_override("font_color", INK)
		elif i == idx:
			var accent := Color(String(stop["accent"]))
			lamp.add_theme_stylebox_override("panel", UiFactory.stylebox(Color(accent, 0.20), accent, 2, 10, 0, 0))
			lab.add_theme_color_override("font_color", Color("#fff1d4"))
		else:
			lamp.add_theme_stylebox_override("panel", UiFactory.stylebox(Color(0.07, 0.11, 0.17, 0.8), Color(0.4, 0.47, 0.56, 0.45), 1, 10, 0, 0))
			lab.add_theme_color_override("font_color", Color(DIM, 0.9))
	if idx > 0 and GameState.is_done(idx - 1):
		var prev := StoryData.stop(idx - 1)
		hud_note.text = "“%s”" % String(prev["after_note"])
		hud_item.text = "✦  " + String(prev["item"])
		hud_item_desc.text = String(prev["item_desc"])
	else:
		hud_note.text = "“Henüz bir not düşmedin. İlk fener Eminönü'nde seni bekliyor.”"
		hud_item.text = "✦  Henüz hatıra yok"
		hud_item_desc.text = "Her fenerde bir eşya ve bir cümle kazanacaksın."
	hud_save_status.text = "●  Otomatik kayıt açık  ·  %s" % ("Poyraz Kız Kulesi'nde" if idx == 4 else "Poyraz yolda")
	_last_near = not board.is_near_active_dock()
	_update_play_prompt(true)


func _update_play_prompt(force: bool = false) -> void:
	if board == null or hud_interact_btn == null:
		return
	var can_play: bool = mode == "PLAY" and overlay_mode == "" and not modal_layer.visible
	var near: bool = can_play and board.is_near_active_dock()
	if not force and near == _last_near:
		return
	_last_near = near
	hud_interact_btn.disabled = not near
	hud_interact_btn.text = "İskeleye Yanaş  [E]" if near else "Altın rotayı takip et"


func _show_toast(text: String, seconds: float = 2.8) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	toast_panel.modulate.a = 1.0
	toast_panel.visible = true
	_toast_time = seconds


# ===========================================================================
# Story modal / tuning
# ===========================================================================

func _build_modal_layer() -> void:
	modal_layer = Control.new()
	_full(modal_layer)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_layer.visible = false
	add_child(modal_layer)
	modal_dim = ColorRect.new()
	_full(modal_dim)
	modal_dim.color = Color(0.012, 0.030, 0.055, 0.78)
	modal_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_layer.add_child(modal_dim)

	# --- story / choice card ---
	story_card = UiFactory.panel(Color(0.035, 0.075, 0.120, 0.985), Color(GOLD, 0.55), 1, 20, 0.0, 0.0, true)
	story_card.position = Vector2(290, 140)
	story_card.size = Vector2(860, 620)
	modal_layer.add_child(story_card)

	story_chip = UiFactory.label("BÖLÜM I  ·  EMİNÖNÜ", UiFactory.FONT_SEMIBOLD, 14, GOLD)
	story_chip.position = Vector2(48, 34)
	story_chip.size = Vector2(480, 24)
	story_card.add_child(story_chip)
	story_theme = UiFactory.label("TEMA  ·  PAYLAŞMAK", UiFactory.FONT_SEMIBOLD, 12, Color(MUTED, 0.85))
	story_theme.position = Vector2(582, 36)
	story_theme.size = Vector2(230, 22)
	story_theme.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	story_card.add_child(story_theme)
	var s_line := UiFactory.separator(Color(GOLD, 0.26), 1)
	s_line.position = Vector2(48, 66)
	s_line.size = Vector2(764, 1)
	story_card.add_child(s_line)

	story_line_box = Control.new()
	story_line_box.position = Vector2.ZERO
	story_line_box.size = Vector2(860, 620)
	story_line_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_card.add_child(story_line_box)
	var quote_mark := UiFactory.label("“", UiFactory.FONT_SERIF, 142, Color(GOLD, 0.11))
	quote_mark.position = Vector2(708, 52)
	quote_mark.size = Vector2(120, 140)
	story_line_box.add_child(quote_mark)
	story_speaker = UiFactory.label("", UiFactory.FONT_SERIF_SEMIBOLD, 28, Color("#f2d49a"))
	story_speaker.position = Vector2(48, 88)
	story_speaker.size = Vector2(764, 40)
	story_line_box.add_child(story_speaker)
	story_text = UiFactory.wrapped_label("", UiFactory.FONT_SERIF, 30, Color(CREAM, 0.98), 764.0, 9)
	story_text.position = Vector2(48, 150)
	story_text.size = Vector2(764, 320)
	story_line_box.add_child(story_text)
	story_hint = UiFactory.label("Boşluk / Enter ile devam et", UiFactory.FONT_MEDIUM, 15, Color(DIM, 0.95))
	story_hint.position = Vector2(48, 566)
	story_hint.size = Vector2(350, 24)
	story_line_box.add_child(story_hint)
	story_next_btn = UiFactory.button("Devam  ›", "primary", 19, Vector2(156, 46))
	story_next_btn.position = Vector2(656, 540)
	story_next_btn.size = Vector2(156, 46)
	story_next_btn.pressed.connect(_on_story_next_pressed)
	_wire_hover(story_next_btn)
	story_line_box.add_child(story_next_btn)

	story_choice_box = Control.new()
	story_choice_box.position = Vector2.ZERO
	story_choice_box.size = Vector2(860, 620)
	story_choice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	story_choice_box.visible = false
	story_card.add_child(story_choice_box)
	var choice_quote := UiFactory.label("“", UiFactory.FONT_SERIF, 142, Color(GOLD, 0.11))
	choice_quote.position = Vector2(708, 52)
	choice_quote.size = Vector2(120, 140)
	story_choice_box.add_child(choice_quote)
	story_choice_prompt = UiFactory.wrapped_label("", UiFactory.FONT_SERIF_SEMIBOLD, 33, CREAM, 764.0, 6)
	story_choice_prompt.position = Vector2(48, 104)
	story_choice_prompt.size = Vector2(764, 100)
	story_choice_box.add_child(story_choice_prompt)
	for i in range(2):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.position = Vector2(48, 236 + i * 122)
		b.size = Vector2(764, 102)
		b.custom_minimum_size = Vector2(764, 102)
		b.add_theme_stylebox_override("normal", UiFactory.stylebox(Color("#10263f"), Color("#4a5a70"), 1, 14, 22, 14, false))
		b.add_theme_stylebox_override("hover", UiFactory.stylebox(Color("#173653"), GOLD, 1, 14, 22, 14, false))
		b.add_theme_stylebox_override("pressed", UiFactory.stylebox(Color("#0c2137"), GOLD_SOFT, 1, 14, 22, 14, false))
		b.add_theme_stylebox_override("focus", UiFactory.stylebox(Color.TRANSPARENT, Color.TRANSPARENT, 0, 14, 0, 0, false))
		var tag := UiFactory.label("A  ·  ŞİİRSEL NOT", UiFactory.FONT_SEMIBOLD, 12, GOLD_SOFT)
		tag.position = Vector2(24, 15)
		tag.size = Vector2(700, 20)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tag)
		var lab := UiFactory.label("", UiFactory.FONT_SERIF, 27, CREAM)
		lab.position = Vector2(24, 39)
		lab.size = Vector2(716, 42)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.add_child(lab)
		b.pressed.connect(_on_choice_button_pressed.bind(i))
		b.mouse_entered.connect(func() -> void: _play_sfx("ui_hover"))
		story_choice_box.add_child(b)
		story_choice_buttons.append({"button": b, "tag": tag, "label": lab})
	story_choice_hint = UiFactory.label("1 / 2 veya A / D tuşlarıyla seç", UiFactory.FONT_MEDIUM, 15, Color(DIM, 0.95))
	story_choice_hint.position = Vector2(48, 566)
	story_choice_hint.size = Vector2(500, 24)
	story_choice_box.add_child(story_choice_hint)

	# --- tuning card ---
	tune_card = UiFactory.panel(Color(0.035, 0.075, 0.120, 0.985), Color(GOLD, 0.58), 1, 20, 0.0, 0.0, true)
	tune_card.position = Vector2(350, 190)
	tune_card.size = Vector2(740, 520)
	tune_card.visible = false
	modal_layer.add_child(tune_card)
	tune_eyebrow = UiFactory.label("FENER AYARI  ·  SON RİTÜEL", UiFactory.FONT_SEMIBOLD, 14, GOLD)
	tune_eyebrow.position = Vector2(50, 32)
	tune_eyebrow.size = Vector2(620, 22)
	tune_card.add_child(tune_eyebrow)
	tune_title = UiFactory.label("Feneri Ayarla", UiFactory.FONT_DISPLAY, 39, CREAM)
	tune_title.position = Vector2(48, 60)
	tune_title.size = Vector2(650, 54)
	tune_card.add_child(tune_title)
	tune_desc = UiFactory.wrapped_label("İbre altın bölgeye geldiğinde Boşluk'a bas ya da düğmeye dokun. Tam ayar feneri berrak yakar; kısık ayar da seni hedefine götürür.", UiFactory.FONT_BODY, 18, MUTED, 644.0, 4)
	tune_desc.position = Vector2(50, 122)
	tune_desc.size = Vector2(644, 64)
	tune_card.add_child(tune_desc)
	tune_gauge = preload("res://scripts/lantern_gauge.gd").new()
	tune_gauge.position = Vector2(60, 208)
	tune_gauge.size = Vector2(620, 210)
	tune_card.add_child(tune_gauge)
	tune_btn = UiFactory.button("Ayarı Kilitle  [Boşluk]", "primary", 20, Vector2(310, 52))
	tune_btn.position = Vector2(215, 442)
	tune_btn.size = Vector2(310, 52)
	tune_btn.pressed.connect(_on_tune_button_pressed)
	_wire_hover(tune_btn)
	tune_card.add_child(tune_btn)


func _begin_stop(index: int) -> void:
	_current_index = index
	_stop = StoryData.stop(index)
	_pending_choice = -1
	_pending_tune_ok = false
	_tune_locked = false
	_story_context = "lines"
	_story_lines = _stop["lines"].duplicate()
	_story_line_index = 0
	story_line_box.visible = true
	story_choice_box.visible = false
	tune_card.visible = false
	story_card.visible = true
	modal_layer.visible = true
	modal_layer.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(modal_layer, "modulate:a", 1.0, 0.22)
	board.set_input_enabled(false)
	mode = "STORY"
	_show_story_line(0)
	_play_sfx("paper", -2.0)


func _show_story_line(i: int) -> void:
	_story_line_index = i
	var line: Dictionary = _story_lines[i]
	story_line_box.visible = true
	story_choice_box.visible = false
	story_chip.text = "BÖLÜM %s  ·  %s" % [String(_stop["chapter"]), String(_stop["place"])]
	story_theme.text = "TEMA  ·  %s" % String(_stop["theme"]).to_upper()
	story_speaker.text = String(line["who"])
	_begin_typewriter(story_text, String(line["text"]), 48.0)
	story_hint.text = "Boşluk / Enter ile devam et"
	story_next_btn.text = "Devam  ›"


func _on_story_next_pressed() -> void:
	_play_sfx("ui_click")
	_handle_continue_press()


func _handle_continue_press() -> void:
	if mode == "STORY":
		_advance_story()


func _advance_story() -> void:
	if mode != "STORY":
		return
	if _typing_active:
		_finish_typing()
		return
	if _story_context == "lines":
		_story_line_index += 1
		if _story_line_index < _story_lines.size():
			_show_story_line(_story_line_index)
		else:
			if _current_index >= 4:
				_open_tune()
			else:
				_open_choice()
	elif _story_context == "response":
		_open_tune()
	elif _story_context == "final_response":
		_show_ending()


func _set_choice_view(prompt: String, choices: Array, hint: String, prefix_tags: Array) -> void:
	story_line_box.visible = false
	story_choice_box.visible = true
	story_choice_prompt.text = prompt
	story_choice_hint.text = hint
	for i in range(2):
		var row: Dictionary = story_choice_buttons[i]
		var c: Dictionary = choices[i]
		row["tag"].text = "%s  ·  %s" % [String(prefix_tags[i]), String(c["tag"]).to_upper()]
		row["label"].text = String(c["label"])


func _open_choice() -> void:
	if _current_index >= 4:
		_open_tune()
		return
	mode = "CHOICE"
	_set_choice_view(String(_stop["choice_prompt"]), _stop["choices"], "1 / 2 veya A / D tuşlarıyla seç", ["A", "B"])
	_play_sfx("paper", 1.0)


func _on_choice_button_pressed(index: int) -> void:
	_choose_option(index)


func _choose_option(index: int) -> void:
	if index < 0 or index > 1:
		return
	if mode == "CHOICE":
		_play_sfx("choose")
		var c: Dictionary = _stop["choices"][index]
		_pending_choice = index
		_story_context = "response"
		_story_lines = [{"who": String(c["speaker"]), "text": String(c["response"])}]
		_story_line_index = 0
		mode = "STORY"
		_show_story_line(0)
	elif mode == "FINALE":
		_play_sfx("choose")
		var c2: Dictionary = _stop["choices"][index]
		_pending_choice = index
		GameState.record_stop(4, index, _pending_tune_ok)
		_story_context = "final_response"
		_story_lines = [{"who": String(c2["speaker"]), "text": String(c2["response"])}]
		_story_line_index = 0
		mode = "STORY"
		_show_story_line(0)


func _open_tune() -> void:
	mode = "TUNE"
	_story_line_box_cleanup()
	story_card.visible = false
	tune_card.visible = true
	tune_eyebrow.text = "FENER AYARI  ·  %s" % String(_stop["place"])
	tune_title.text = "Son Fener: Poyraz'ın Düdüğü" if _current_index == 4 else "Feneri Ayarla"
	tune_desc.text = "İbre altın bölgeye geldiğinde Boşluk'a bas ya da düğmeye dokun. Tam ayar feneri berrak yakar; kısık ayar da seni hedefine götürür."
	tune_btn.disabled = false
	tune_btn.text = "Ayarı Kilitle  [Boşluk]"
	_tune_locked = false
	_tune_ok = false
	_tune_in_progress = false
	tune_gauge.start()
	_play_sfx("lantern", -1.0)


func _story_line_box_cleanup() -> void:
	_finish_typing()


func _on_tune_button_pressed() -> void:
	_play_sfx("ui_click")
	_try_tune()


func _try_tune() -> void:
	if mode != "TUNE" or _tune_locked:
		return
	_tune_locked = true
	_tune_ok = tune_gauge.try_lock()
	_tune_in_progress = true
	tune_btn.disabled = true
	tune_btn.text = "Tam ayar!" if _tune_ok else "Kısık ayar"
	_play_sfx("tune_hit" if _tune_ok else "tune_miss")
	await get_tree().create_timer(1.35).timeout
	if mode == "TUNE":
		_finish_tuning(_tune_ok)


func _finish_tuning(ok: bool) -> void:
	if mode != "TUNE":
		return
	_tune_in_progress = false
	if _current_index < 4:
		GameState.record_stop(_current_index, _pending_choice, ok)
		GameState.save_game(board.get_ferry_plan_pos())
		modal_layer.visible = false
		mode = "PLAY"
		board.set_active(GameState.current_stop, GameState.done_flags())
		board.set_input_enabled(true)
		_refresh_hud()
		_update_play_prompt(true)
		_play_sfx("bell", -2.0, 1.08)
		_play_sfx("success", -5.0)
		_show_toast(String(_stop["arrival_line"]), 4.4)
	else:
		_pending_tune_ok = ok
		_open_finale_choice()


func _open_finale_choice() -> void:
	mode = "FINALE"
	story_card.visible = true
	tune_card.visible = false
	story_chip.text = "BÖLÜM V  ·  KIZ KULESİ"
	story_theme.text = "TEMA  ·  DEVRETMEK"
	story_line_box.visible = false
	story_choice_box.visible = true
	story_choice_prompt.text = String(_stop["choice_prompt"])
	story_choice_hint.text = "Son kararın. 1 / 2 veya A / D tuşlarıyla seç."
	for i in range(2):
		var row: Dictionary = story_choice_buttons[i]
		var c: Dictionary = _stop["choices"][i]
		row["tag"].text = "%s  ·  %s" % [["A", "B"][i], String(c["tag"]).to_upper()]
		row["label"].text = String(c["label"])
	_play_sfx("paper", 0.5)


# ===========================================================================
# Overlays: help, journal, pause
# ===========================================================================

func _build_overlay_layer() -> void:
	overlay_layer = Control.new()
	_full(overlay_layer)
	overlay_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.visible = false
	add_child(overlay_layer)
	overlay_dim = ColorRect.new()
	_full(overlay_dim)
	overlay_dim.color = Color(0.012, 0.028, 0.052, 0.84)
	overlay_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(overlay_dim)

	# --- HELP ---
	help_card = UiFactory.panel(Color(0.035, 0.075, 0.120, 0.985), Color(GOLD, 0.5), 1, 20, 0.0, 0.0, true)
	help_card.position = Vector2(200, 86)
	help_card.size = Vector2(1040, 728)
	help_card.visible = false
	overlay_layer.add_child(help_card)
	var hb := _heading("YOLCU REHBERİ", GOLD, 14)
	hb.position = Vector2(48, 34)
	hb.size = Vector2(400, 24)
	help_card.add_child(hb)
	var ht := UiFactory.label("Nasıl Oynanır?", UiFactory.FONT_DISPLAY, 46, CREAM)
	ht.position = Vector2(46, 60)
	ht.size = Vector2(700, 62)
	help_card.add_child(ht)
	var hl := UiFactory.separator(Color(GOLD, 0.26), 1)
	hl.position = Vector2(48, 136)
	hl.size = Vector2(944, 1)
	help_card.add_child(hl)

	var help_text := (
		"[color=#e4b86a][b]YOLCULUK[/b][/color]\n"
		+ "31 Aralık gecesi, deden Kaptan Nuri'nin bıraktığı beş feneri yakmak için Poyraz'ın dümenine geçiyorsun. Altın noktalı çizgi seni sıradaki iskeleye götürür.\n\n"
		+ "[color=#e4b86a][b]BİR FENER NASIL YANAR?[/b][/color]\n"
		+ "1. İskeleye yanaş ve [color=#f0e6d2][b]E[/b][/color] ile hatırayı dinle.\n"
		+ "2. Defterin için iki nottan birini seç.\n"
		+ "3. Fener ayarında ibre altın bölgedeyken [color=#f0e6d2][b]Boşluk[/b][/color]'a bas.\n"
		+ "Fener yandığında ilerleme otomatik kaydedilir. Dört hatırayı da dinledikten sonra Kız Kulesi'ndeki son kararını verirsin.\n\n"
		+ "[color=#e4b86a][b]FİNALLER[/b][/color]\n"
		+ "Son feneri yakmayı seçebilir ya da onu söndürebilirsin. İlk dört bölümdeki şiirsel notların, sabaha karşı açılan en aydınlık sonun anahtarıdır.\n\n"
		+ "[color=#8fa5bd][i]İpucu: Haritadaki parlayan fenere tıklarsan Poyraz iskeleye otomatik yanaşır. Ama dümeni kendi eline almak da pek keyiflidir.[/i][/color]"
	)
	var hrt := UiFactory.rich_text(help_text, UiFactory.FONT_BODY, 20, Color(CREAM, 0.96), 584.0)
	hrt.position = Vector2(48, 158)
	hrt.size = Vector2(584, 500)
	help_card.add_child(hrt)

	var kr := _heading("KONTROLLER", GOLD, 13)
	kr.position = Vector2(676, 158)
	kr.size = Vector2(300, 22)
	help_card.add_child(kr)
	for i in range(StoryData.KEYS.size()):
		var key: String = StoryData.KEYS[i][0]
		var desc: String = StoryData.KEYS[i][1]
		var kp := UiFactory.panel(Color("#0f2a43"), Color(GOLD, 0.32), 1, 9, 10, 5)
		kp.position = Vector2(676, 192 + i * 64)
		kp.size = Vector2(230, 34)
		kp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kl := UiFactory.label(key, UiFactory.FONT_SEMIBOLD, 15, Color("#f4ddb1"))
		kl.position = Vector2(8, 5)
		kl.size = Vector2(214, 24)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kp.add_child(kl)
		help_card.add_child(kp)
		var dl := UiFactory.wrapped_label(desc, UiFactory.FONT_BODY, 17, Color(MUTED, 0.95), 310.0, 2)
		dl.position = Vector2(678, 229 + i * 64)
		dl.size = Vector2(310, 24)
		help_card.add_child(dl)
	var help_close := UiFactory.button("Anladım", "primary", 19, Vector2(176, 48))
	help_close.position = Vector2(818, 654)
	help_close.size = Vector2(174, 48)
	help_close.pressed.connect(func() -> void: _play_sfx("ui_click"); _close_overlay())
	_wire_hover(help_close)
	help_card.add_child(help_close)

	# --- JOURNAL ---
	journal_card = UiFactory.panel(Color(0.035, 0.075, 0.120, 0.985), Color(GOLD, 0.5), 1, 20, 0.0, 0.0, true)
	journal_card.position = Vector2(180, 74)
	journal_card.size = Vector2(1080, 752)
	journal_card.visible = false
	overlay_layer.add_child(journal_card)
	var jb := _heading("HATIRA DEFTERİ  ·  POYRAZ'IN YOLCULUĞU", GOLD, 14)
	jb.position = Vector2(46, 32)
	jb.size = Vector2(650, 24)
	journal_card.add_child(jb)
	var jt := UiFactory.label("Beş Fener, Beş Cümle", UiFactory.FONT_DISPLAY, 44, CREAM)
	jt.position = Vector2(44, 58)
	jt.size = Vector2(800, 58)
	journal_card.add_child(jt)
	var jl := UiFactory.separator(Color(GOLD, 0.26), 1)
	jl.position = Vector2(46, 128)
	jl.size = Vector2(988, 1)
	journal_card.add_child(jl)
	for i in range(StoryData.STOPS.size()):
		var row := Panel.new()
		row.position = Vector2(46, 144 + i * 108)
		row.size = Vector2(988, 98)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		journal_card.add_child(row)
		var num := UiFactory.label(StoryData.roman_for(i), UiFactory.FONT_DISPLAY, 30, GOLD)
		num.position = Vector2(18, 26)
		num.size = Vector2(48, 44)
		row.add_child(num)
		var place := UiFactory.label("", UiFactory.FONT_SEMIBOLD, 12, GOLD_SOFT)
		place.position = Vector2(72, 14)
		place.size = Vector2(270, 20)
		row.add_child(place)
		var title := UiFactory.label("", UiFactory.FONT_SERIF_SEMIBOLD, 25, CREAM)
		title.position = Vector2(72, 36)
		title.size = Vector2(350, 36)
		row.add_child(title)
		var note := UiFactory.label("", UiFactory.FONT_SERIF_ITALIC, 21, Color("#ecd2a0"))
		note.position = Vector2(422, 14)
		note.size = Vector2(544, 34)
		note.clip_text = true
		row.add_child(note)
		var item := UiFactory.label("", UiFactory.FONT_BODY, 15, MUTED)
		item.position = Vector2(422, 52)
		item.size = Vector2(544, 24)
		item.clip_text = true
		row.add_child(item)
		journal_rows.append({"panel": row, "place": place, "title": title, "note": note, "item": item})
	var jclose := UiFactory.button("Kapat  [Tab]", "secondary", 18, Vector2(170, 46))
	jclose.position = Vector2(864, 686)
	jclose.size = Vector2(170, 46)
	jclose.pressed.connect(func() -> void: _play_sfx("ui_back"); _close_overlay())
	_wire_hover(jclose)
	journal_card.add_child(jclose)

	# --- PAUSE ---
	pause_card = UiFactory.panel(Color(0.035, 0.075, 0.120, 0.985), Color(GOLD, 0.5), 1, 20, 0.0, 0.0, true)
	pause_card.position = Vector2(464, 152)
	pause_card.size = Vector2(512, 596)
	pause_card.visible = false
	overlay_layer.add_child(pause_card)
	var pe := _heading("POYRAZ  ·  31 ARALIK", GOLD, 13)
	pe.position = Vector2(42, 32)
	pe.size = Vector2(400, 22)
	pause_card.add_child(pe)
	var pt := UiFactory.label("Mola", UiFactory.FONT_DISPLAY, 52, CREAM)
	pt.position = Vector2(40, 58)
	pt.size = Vector2(420, 64)
	pause_card.add_child(pt)
	var ps := UiFactory.label("Düdüğü susturduk; şehir arkanda bekliyor.", UiFactory.FONT_SERIF_ITALIC, 24, Color("#dfc99e"))
	ps.position = Vector2(42, 128)
	ps.size = Vector2(430, 34)
	pause_card.add_child(ps)
	var pl := UiFactory.separator(Color(GOLD, 0.26), 1)
	pl.position = Vector2(42, 178)
	pl.size = Vector2(428, 1)
	pause_card.add_child(pl)
	var pv := UiFactory.vbox(12)
	pv.position = Vector2(42, 200)
	pv.size = Vector2(428, 350)
	pause_card.add_child(pv)
	var b_resume := UiFactory.button("Devam Et", "primary", 20, Vector2(428, 52))
	b_resume.pressed.connect(func() -> void: _play_sfx("ui_click"); _close_overlay())
	_wire_hover(b_resume)
	pv.add_child(b_resume)
	pause_sound_btn = UiFactory.button("Ses: Açık", "secondary", 19, Vector2(428, 48))
	pause_sound_btn.pressed.connect(func() -> void: _play_sfx("ui_click"); _toggle_sound())
	_wire_hover(pause_sound_btn)
	pv.add_child(pause_sound_btn)
	var b_how := UiFactory.button("Nasıl Oynanır?", "secondary", 19, Vector2(428, 48))
	b_how.pressed.connect(func() -> void: _play_sfx("ui_click"); _open_help_from_pause())
	_wire_hover(b_how)
	pv.add_child(b_how)
	var b_menu := UiFactory.button("Ana Menüye Dön", "secondary", 19, Vector2(428, 48))
	b_menu.pressed.connect(func() -> void: _play_sfx("ui_back"); _on_pause_menu())
	_wire_hover(b_menu)
	pv.add_child(b_menu)
	var b_quit := UiFactory.button("Oyundan Çık", "ghost", 18, Vector2(428, 42))
	b_quit.pressed.connect(func() -> void: get_tree().quit())
	_wire_hover(b_quit)
	pv.add_child(b_quit)


func _refresh_journal() -> void:
	for i in range(journal_rows.size()):
		var row: Dictionary = journal_rows[i]
		var stop := StoryData.stop(i)
		var done: bool = GameState.is_done(i)
		var accent := Color(String(stop["accent"]))
		var panel: Panel = row["panel"]
		if done:
			panel.add_theme_stylebox_override("panel", UiFactory.stylebox(Color(0.047, 0.118, 0.185, 0.96), Color(accent, 0.52), 1, 14, 0, 0))
			row["place"].text = "%s  ·  %s" % [String(stop["place"]), String(stop["voice"]).to_upper()]
			row["title"].text = String(stop["item"])
			var choice_index: int = GameState.choices[i]
			if i < 4:
				row["note"].text = "“%s”" % String(stop["choices"][choice_index]["label"])
				var tune_word := "tam ayar" if GameState.tune_hits[i] else "kısık ayar"
				row["item"].text = "%s  ·  %s" % [String(stop["theme"]), tune_word]
			else:
				row["note"].text = "“%s”" % ("Fener sabaha kadar yanacak." if choice_index == 0 else "Poyraz limanda dinlenecek.")
				row["item"].text = "Son karar  ·  %s" % String(stop["subtitle"])
		else:
			panel.add_theme_stylebox_override("panel", UiFactory.stylebox(Color(0.035, 0.065, 0.10, 0.82), Color(0.36, 0.43, 0.53, 0.34), 1, 14, 0, 0))
			row["place"].text = "%s  ·  %s" % [String(stop["place"]), String(stop["subtitle"]).to_upper()]
			row["title"].text = "Henüz yazılmadı"
			row["note"].text = "“Bu fener karanlıkta bekliyor.”"
			row["item"].text = "Sıradaki duraklardan biri."


func _open_overlay(overlay_name: String) -> void:
	overlay_mode = overlay_name
	overlay_layer.visible = true
	help_card.visible = overlay_name == "help"
	journal_card.visible = overlay_name == "journal"
	pause_card.visible = overlay_name == "pause"
	if overlay_name == "journal":
		_refresh_journal()
	elif overlay_name == "pause":
		pause_sound_btn.text = "Ses: Açık" if GameState.sound_on else "Ses: Kapalı"
	overlay_layer.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(overlay_layer, "modulate:a", 1.0, 0.16)
	if mode == "PLAY":
		board.set_input_enabled(false)
	_update_play_prompt(true)


func _open_pause() -> void:
	if mode != "PLAY" or overlay_mode != "":
		return
	_help_from_pause = false
	_open_overlay("pause")


func _open_journal() -> void:
	if mode != "PLAY" or overlay_mode != "":
		return
	_play_sfx("paper", -2.0)
	_open_overlay("journal")


func _open_help_from_pause() -> void:
	_help_from_pause = true
	_open_overlay("help")


func _close_overlay() -> void:
	if overlay_mode == "":
		return
	if overlay_mode == "help" and _help_from_pause:
		_help_from_pause = false
		_open_overlay("pause")
		return
	overlay_layer.visible = false
	overlay_mode = ""
	_play_sfx("ui_back")
	if mode == "PLAY":
		board.set_input_enabled(true)
	_update_play_prompt(true)


func _on_pause_menu() -> void:
	overlay_layer.visible = false
	overlay_mode = ""
	if mode == "PLAY":
		GameState.save_game(board.get_ferry_plan_pos())
	_return_to_title()


# ===========================================================================
# Title layer
# ===========================================================================

func _build_title_layer() -> void:
	title_layer = Control.new()
	_full(title_layer)
	title_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(title_layer)
	title_bg = UiFactory.textured(BG_PATH + "title_bg.jpg")
	_full(title_bg)
	title_layer.add_child(title_bg)
	var scrim := ColorRect.new()
	_full(scrim)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint_overlay(scrim, {"left_alpha": 0.96, "bottom_alpha": 0.52, "top_alpha": 0.26, "vignette_alpha": 0.38, "left_reach": 0.67})
	title_layer.add_child(scrim)

	var icon := TextureRect.new()
	icon.texture = load(BG_PATH + "icon.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(92, 58)
	icon.size = Vector2(46, 46)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_layer.add_child(icon)
	var over := UiFactory.label("BOSPHORUS ATLAS   ·   BİR HATIRA OYUNU", UiFactory.FONT_SEMIBOLD, 16, GOLD)
	over.position = Vector2(150, 70)
	over.size = Vector2(640, 26)
	title_layer.add_child(over)

	var title := UiFactory.label("SON VAPUR", UiFactory.FONT_DISPLAY, 134, Color("#ebc27c"), true)
	title.position = Vector2(84, 112)
	title.size = Vector2(830, 160)
	title_layer.add_child(title)
	var sub := UiFactory.label("Boğaz'da Bir Hatıra Yolculuğu", UiFactory.FONT_SERIF_ITALIC, 39, Color("#f2e5cb"), true)
	sub.position = Vector2(93, 262)
	sub.size = Vector2(740, 54)
	title_layer.add_child(sub)
	var line := ColorRect.new()
	line.color = Color(GOLD, 0.9)
	line.position = Vector2(96, 330)
	line.size = Vector2(210, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_layer.add_child(line)
	var tag := UiFactory.wrapped_label("31 Aralık. Son sefer. Kaptan Nuri'nin bıraktığı beş ışığı toplamak için Poyraz'ın dümenine geç.", UiFactory.FONT_BODY, 22, Color("#d6d7cf", 0.95), 580.0, 6)
	tag.position = Vector2(94, 354)
	tag.size = Vector2(580, 96)
	title_layer.add_child(tag)

	var vb := UiFactory.vbox(12)
	vb.position = Vector2(94, 484)
	vb.size = Vector2(370, 280)
	title_layer.add_child(vb)
	title_start_btn = UiFactory.button("Yolculuğa Başla  ›", "primary", 23, Vector2(370, 62))
	title_start_btn.pressed.connect(_on_title_start_pressed)
	_wire_hover(title_start_btn)
	vb.add_child(title_start_btn)
	title_continue_btn = UiFactory.button("Devam Et", "secondary", 20, Vector2(370, 54))
	title_continue_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_continue_btn.pressed.connect(_on_title_continue_pressed)
	_wire_hover(title_continue_btn)
	vb.add_child(title_continue_btn)
	title_how_btn = UiFactory.button("Nasıl Oynanır?", "secondary", 19, Vector2(370, 50))
	title_how_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_how_btn.pressed.connect(func() -> void: _play_sfx("ui_click"); _help_from_pause = false; _open_overlay("help"))
	_wire_hover(title_how_btn)
	vb.add_child(title_how_btn)
	title_exit_btn = UiFactory.button("Çıkış", "ghost", 18, Vector2(370, 44))
	title_exit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_exit_btn.pressed.connect(func() -> void: get_tree().quit())
	_wire_hover(title_exit_btn)
	vb.add_child(title_exit_btn)

	var foot_l := UiFactory.label("v1.0  ·  Bosphorus Atlas evreninde özgün bir anlatı oyunu", UiFactory.FONT_MEDIUM, 14, Color("#8596aa", 0.9), true)
	foot_l.position = Vector2(94, 846)
	foot_l.size = Vector2(700, 24)
	title_layer.add_child(foot_l)
	var foot_r := UiFactory.label("Müzik ve sesler bu oyun için sentezlendi   ·   Harita: OpenStreetMap / ODbL", UiFactory.FONT_MEDIUM, 13, Color("#8596aa", 0.85), true)
	foot_r.position = Vector2(760, 847)
	foot_r.size = Vector2(620, 24)
	foot_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_layer.add_child(foot_r)


func _refresh_title() -> void:
	var has := GameState.has_save()
	title_continue_btn.disabled = not has
	title_continue_btn.text = "Devam Et  ·  Kayıtlı Yolculuk" if has else "Devam Et  ·  Henüz kayıt yok"


func _on_title_start_pressed() -> void:
	_play_sfx("ui_click")
	_start_new_game()


func _on_title_continue_pressed() -> void:
	_play_sfx("ui_click")
	_continue_game()


func _show_title() -> void:
	title_layer.visible = true
	game_layer.visible = false
	intro_layer.visible = false
	ending_layer.visible = false
	modal_layer.visible = false
	overlay_layer.visible = false
	overlay_mode = ""
	mode = "TITLE"
	if board != null:
		board.set_input_enabled(false)
	_refresh_title()
	_play_music("nocturne")


func _return_to_title() -> void:
	modal_layer.visible = false
	overlay_layer.visible = false
	overlay_mode = ""
	_show_title()


# ===========================================================================
# Intro layer
# ===========================================================================

func _build_intro_layer() -> void:
	intro_layer = Control.new()
	_full(intro_layer)
	intro_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	intro_layer.visible = false
	add_child(intro_layer)
	intro_bg = UiFactory.textured(BG_PATH + "historic.jpg")
	_full(intro_bg)
	intro_layer.add_child(intro_bg)
	var scrim := ColorRect.new()
	_full(scrim)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint_overlay(scrim, {"left_alpha": 0.95, "bottom_alpha": 0.68, "top_alpha": 0.20, "vignette_alpha": 0.32, "left_reach": 0.73})
	intro_layer.add_child(scrim)

	intro_eyebrow = UiFactory.label("31 ARALIK  ·  GÜN BATIMI", UiFactory.FONT_SEMIBOLD, 16, GOLD)
	intro_eyebrow.position = Vector2(96, 210)
	intro_eyebrow.size = Vector2(760, 26)
	intro_layer.add_child(intro_eyebrow)
	intro_title = UiFactory.label("Son Sefer", UiFactory.FONT_DISPLAY, 84, Color("#f3e5ca"), true)
	intro_title.position = Vector2(90, 240)
	intro_title.size = Vector2(840, 104)
	intro_layer.add_child(intro_title)
	var iline := ColorRect.new()
	iline.color = Color(GOLD, 0.9)
	iline.position = Vector2(96, 358)
	iline.size = Vector2(190, 2)
	iline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_layer.add_child(iline)
	intro_body = UiFactory.wrapped_label("", UiFactory.FONT_SERIF, 31, Color("#f1e8d8"), 840.0, 10)
	intro_body.position = Vector2(94, 390)
	intro_body.size = Vector2(840, 350)
	intro_layer.add_child(intro_body)
	intro_page_label = UiFactory.label("01 / 04", UiFactory.FONT_SEMIBOLD, 15, Color(GOLD_SOFT, 0.9))
	intro_page_label.position = Vector2(96, 838)
	intro_page_label.size = Vector2(200, 24)
	intro_layer.add_child(intro_page_label)
	var ihint := UiFactory.label("Boşluk / Enter", UiFactory.FONT_MEDIUM, 14, Color("#d3c3a7", 0.7))
	ihint.position = Vector2(996, 842)
	ihint.size = Vector2(170, 22)
	ihint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	intro_layer.add_child(ihint)
	intro_next_btn = UiFactory.button("Devam  ›", "primary", 21, Vector2(196, 56))
	intro_next_btn.position = Vector2(1172, 808)
	intro_next_btn.size = Vector2(196, 56)
	intro_next_btn.pressed.connect(_on_intro_next_pressed)
	_wire_hover(intro_next_btn)
	intro_layer.add_child(intro_next_btn)


func _set_intro_page(i: int) -> void:
	_intro_index = clampi(i, 0, StoryData.INTRO_PAGES.size() - 1)
	var page: Dictionary = StoryData.INTRO_PAGES[_intro_index]
	intro_bg.texture = load(BG_PATH + String(page["bg"]))
	intro_eyebrow.text = String(page["eyebrow"])
	intro_title.text = String(page["title"])
	intro_page_label.text = "%02d / %02d" % [_intro_index + 1, StoryData.INTRO_PAGES.size()]
	intro_next_btn.text = "Poyraz'a Bin  ›" if _intro_index == StoryData.INTRO_PAGES.size() - 1 else "Devam  ›"
	_begin_typewriter(intro_body, String(page["lines"]), 44.0)
	_play_sfx("paper", -2.0)


func _on_intro_next_pressed() -> void:
	_play_sfx("ui_click")
	_advance_intro()


func _advance_intro() -> void:
	if mode != "INTRO":
		return
	if _typing_active:
		_finish_typing()
		return
	if _intro_index < StoryData.INTRO_PAGES.size() - 1:
		_set_intro_page(_intro_index + 1)
	else:
		_enter_play_from_intro()


func _start_new_game() -> void:
	GameState.new_game()
	title_layer.visible = false
	ending_layer.visible = false
	game_layer.visible = false
	intro_layer.visible = true
	modal_layer.visible = false
	overlay_layer.visible = false
	overlay_mode = ""
	board.setup(StoryData.STOPS, StoryData.START_PX, 0, GameState.done_flags())
	board.set_input_enabled(false)
	_refresh_hud()
	mode = "INTRO"
	_play_music("nocturne")
	_set_intro_page(0)


func _enter_play_from_intro() -> void:
	_finish_typing()
	intro_layer.visible = false
	game_layer.visible = true
	title_layer.visible = false
	mode = "PLAY"
	board.set_input_enabled(true)
	_last_near = not board.is_near_active_dock()
	_update_play_prompt(true)
	_refresh_hud()
	_update_play_prompt(true)
	_play_sfx("arrive", -3.0)
	_show_toast("Poyraz hazır. İlk fener Eminönü'nde; E ile iskeleye yanaş.", 3.6)


func _continue_game() -> void:
	if not GameState.has_save():
		_play_sfx("deny")
		return
	var loaded: Dictionary = GameState.load_game()
	if loaded.is_empty():
		_play_sfx("deny")
		return
	var pos: Vector2 = loaded.get("ferry", Vector2(-1, -1))
	var active_dock := Vector2(StoryData.stop(GameState.current_stop)["dock_px"][0], StoryData.stop(GameState.current_stop)["dock_px"][1])
	if pos.x < 0.0 or not board._can_occupy(pos):
		pos = active_dock
	title_layer.visible = false
	ending_layer.visible = false
	intro_layer.visible = false
	modal_layer.visible = false
	overlay_layer.visible = false
	overlay_mode = ""
	game_layer.visible = true
	board.setup(StoryData.STOPS, [pos.x, pos.y], GameState.current_stop, GameState.done_flags())
	board.set_input_enabled(true)
	mode = "PLAY"
	_refresh_hud()
	_last_near = not board.is_near_active_dock()
	_update_play_prompt(true)
	_play_music("nocturne")
	_play_sfx("bell", -5.0, 0.96)
	_show_toast("Kaldığın yerden: %s" % String(StoryData.stop(GameState.current_stop)["place"]), 3.2)


# ===========================================================================
# Ending layer
# ===========================================================================

func _build_ending_layer() -> void:
	ending_layer = Control.new()
	_full(ending_layer)
	ending_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	ending_layer.visible = false
	add_child(ending_layer)
	ending_bg = UiFactory.textured(BG_PATH + "title_bg.jpg")
	_full(ending_bg)
	ending_layer.add_child(ending_bg)
	var scrim := ColorRect.new()
	_full(scrim)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint_overlay(scrim, {"left_alpha": 0.95, "bottom_alpha": 0.60, "top_alpha": 0.22, "vignette_alpha": 0.36, "left_reach": 0.74})
	ending_layer.add_child(scrim)

	ending_eyebrow = UiFactory.label("FİNAL  ·  IŞIK YANIYOR", UiFactory.FONT_SEMIBOLD, 16, GOLD)
	ending_eyebrow.position = Vector2(92, 70)
	ending_eyebrow.size = Vector2(800, 26)
	ending_layer.add_child(ending_eyebrow)
	ending_title = UiFactory.label("Yeni Kaptan", UiFactory.FONT_DISPLAY, 86, Color("#f4e3c5"), true)
	ending_title.position = Vector2(86, 94)
	ending_title.size = Vector2(980, 112)
	ending_layer.add_child(ending_title)
	ending_subtitle = UiFactory.label("", UiFactory.FONT_SERIF_ITALIC, 34, Color("#ebc27c"), true)
	ending_subtitle.position = Vector2(92, 210)
	ending_subtitle.size = Vector2(980, 48)
	ending_layer.add_child(ending_subtitle)
	var eline := ColorRect.new()
	eline.color = Color(GOLD, 0.9)
	eline.position = Vector2(96, 274)
	eline.size = Vector2(230, 2)
	eline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ending_layer.add_child(eline)
	ending_paragraphs_box = UiFactory.vbox(8)
	ending_paragraphs_box.position = Vector2(94, 300)
	ending_paragraphs_box.size = Vector2(980, 0)
	ending_paragraphs_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ending_layer.add_child(ending_paragraphs_box)
	for i in range(3):
		var p := UiFactory.wrapped_label("", UiFactory.FONT_SERIF, 24, Color("#f0e7d8"), 980.0, 4)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ending_paragraphs_box.add_child(p)
		ending_paragraphs.append(p)
	ending_closing = UiFactory.label("", UiFactory.FONT_SERIF_SEMIBOLD, 28, Color("#f1d29c"), true)
	ending_closing.position = Vector2(94, 682)
	ending_closing.size = Vector2(980, 42)
	ending_layer.add_child(ending_closing)
	ending_stats = UiFactory.label("", UiFactory.FONT_SEMIBOLD, 15, Color("#d3c3a7", 0.88))
	ending_stats.position = Vector2(96, 736)
	ending_stats.size = Vector2(860, 26)
	ending_layer.add_child(ending_stats)

	ending_restart_btn = UiFactory.button("Yeniden Başla  ›", "primary", 21, Vector2(240, 56))
	ending_restart_btn.position = Vector2(94, 790)
	ending_restart_btn.size = Vector2(240, 56)
	ending_restart_btn.pressed.connect(_on_ending_restart_pressed)
	_wire_hover(ending_restart_btn)
	ending_layer.add_child(ending_restart_btn)
	ending_menu_btn = UiFactory.button("Ana Menü", "secondary", 20, Vector2(200, 56))
	ending_menu_btn.position = Vector2(350, 790)
	ending_menu_btn.size = Vector2(200, 56)
	ending_menu_btn.pressed.connect(_on_ending_menu_pressed)
	_wire_hover(ending_menu_btn)
	ending_layer.add_child(ending_menu_btn)
	var efoot := UiFactory.label("BOSPHORUS ATLAS  ·  SON VAPUR  ·  TEŞEKKÜRLER", UiFactory.FONT_MEDIUM, 13, Color("#8da0b6", 0.85))
	efoot.position = Vector2(96, 862)
	efoot.size = Vector2(800, 24)
	ending_layer.add_child(efoot)


func _show_ending() -> void:
	var poetic: int = GameState.poetic_count()
	var ending_id: String = StoryData.entry_ending(GameState.choices[4], poetic)
	var ending: Dictionary = StoryData.ENDINGS[ending_id]
	_finish_typing()
	GameState.finish_game(ending_id)
	modal_layer.visible = false
	overlay_layer.visible = false
	overlay_mode = ""
	game_layer.visible = false
	title_layer.visible = false
	intro_layer.visible = false
	ending_layer.visible = true
	mode = "ENDING"
	if board != null:
		board.set_input_enabled(false)
	ending_bg.texture = load(BG_PATH + String(ending["bg"]))
	ending_eyebrow.text = String(ending["eyebrow"])
	ending_title.text = String(ending["title"])
	ending_subtitle.text = String(ending["subtitle"])
	for i in range(3):
		ending_paragraphs[i].text = String(ending["paragraphs"][i])
	ending_closing.text = "“%s”" % String(ending["closing"])
	var master_line := "  ·  USTA FENERCİ" if GameState.tune_hit_count() == 5 else ""
	ending_stats.text = "HATIRALAR  %d / 5     ·     ŞİİRSEL NOT  %d / 4     ·     TAM AYAR  %d / 5%s" % [GameState.collected_count(), poetic, GameState.tune_hit_count(), master_line]
	ending_layer.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(ending_layer, "modulate:a", 1.0, 0.8)
	_play_music("finale", true)
	_play_sfx("horn", 0.0)
	_play_sfx("success", -4.0)


func _on_ending_restart_pressed() -> void:
	_play_sfx("ui_click")
	_start_new_game()


func _on_ending_menu_pressed() -> void:
	_play_sfx("ui_click")
	_return_to_title()


# ===========================================================================
# Map board callbacks & interaction
# ===========================================================================

func _on_board_dock_arrived(index: int) -> void:
	if mode != "PLAY" or index != GameState.current_stop or GameState.is_done(index):
		return
	board.set_input_enabled(false)
	await get_tree().create_timer(0.24).timeout
	if mode == "PLAY" and index == GameState.current_stop and not modal_layer.visible:
		_begin_stop(index)


func _on_board_water_target_reached() -> void:
	if mode == "PLAY":
		_play_sfx("water_hit", -4.0)
		_update_play_prompt(true)


func _on_board_ferry_denied(reason: String) -> void:
	if mode == "PLAY":
		_play_sfx("water_hit", -1.0)
		_show_toast(reason, 1.8)


func _on_board_navigation_started() -> void:
	_play_sfx("ui_click", -2.0)


func _on_interact_button_pressed() -> void:
	if mode != "PLAY" or overlay_mode != "":
		return
	_play_sfx("ui_click")
	_on_interact()


func _on_interact() -> void:
	if mode != "PLAY" or overlay_mode != "" or modal_layer.visible:
		return
	if not board.is_near_active_dock():
		_show_toast("Önce altın çizgiyi takip edip sıradaki iskeleye yanaş.", 2.4)
		_play_sfx("deny")
		return
	var idx: int = GameState.current_stop
	if GameState.is_done(idx):
		return
	_begin_stop(idx)


# ===========================================================================
# Typewriter, main loop, input
# ===========================================================================

func _begin_typewriter(lbl: Label, text: String, cps: float = 46.0) -> void:
	_typing_label = lbl
	_typing_full = text
	_typing_progress = 0.0
	_typing_speed = cps
	_typing_active = text.length() > 0
	lbl.text = text
	lbl.visible_characters = 0 if _typing_active else -1


func _finish_typing() -> void:
	if _typing_active and is_instance_valid(_typing_label):
		_typing_label.visible_characters = -1
	_typing_active = false


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.1)
	if _typing_active and is_instance_valid(_typing_label):
		_typing_progress += dt * _typing_speed
		var n := int(_typing_progress)
		if n >= _typing_full.length():
			_typing_label.visible_characters = -1
			_typing_active = false
		else:
			_typing_label.visible_characters = n
	if _toast_time > 0.0:
		_toast_time -= dt
		toast_panel.modulate.a = clampf(_toast_time / 0.35, 0.0, 1.0)
		if _toast_time <= 0.0:
			toast_panel.visible = false
	_gull_timer -= dt
	if _gull_timer <= 0.0:
		_gull_timer = _rng.randf_range(13.0, 24.0)
		if mode in ["TITLE", "INTRO", "PLAY"] and overlay_mode == "":
			_play_sfx("gull_far", _rng.randf_range(-2.0, 1.0), _rng.randf_range(0.9, 1.08))
	if mode == "PLAY" and overlay_mode == "" and not modal_layer.visible:
		_update_play_prompt(false)
	elif hud_interact_btn != null and not hud_interact_btn.disabled:
		_last_near = not board.is_near_active_dock() if board != null else true
		hud_interact_btn.disabled = true
		hud_interact_btn.text = "Altın rotayı takip et"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and _debug_events.size() < 80:
		_debug_events.append([event.keycode, event.pressed, event.echo, Time.get_ticks_msec()])
	if _debug_lock:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if k == KEY_M:
		_toggle_sound()
		get_viewport().set_input_as_handled()
		return
	if overlay_mode != "":
		if k == KEY_ESCAPE:
			_close_overlay()
			get_viewport().set_input_as_handled()
		elif (k == KEY_TAB or k == KEY_J) and overlay_mode == "journal":
			_close_overlay()
			get_viewport().set_input_as_handled()
		return
	match mode:
		"TITLE":
			if k == KEY_ENTER or k == KEY_SPACE:
				_start_new_game()
				get_viewport().set_input_as_handled()
			elif k == KEY_ESCAPE:
				get_tree().quit()
		"INTRO":
			if k == KEY_SPACE or k == KEY_ENTER:
				_advance_intro()
				get_viewport().set_input_as_handled()
		"PLAY":
			if k == KEY_E or k == KEY_SPACE or k == KEY_ENTER:
				_on_interact()
				get_viewport().set_input_as_handled()
			elif k == KEY_TAB or k == KEY_J:
				_open_journal()
				get_viewport().set_input_as_handled()
			elif k == KEY_ESCAPE:
				_open_pause()
				get_viewport().set_input_as_handled()
		"STORY":
			if k == KEY_SPACE or k == KEY_ENTER:
				_handle_continue_press()
				get_viewport().set_input_as_handled()
			elif k == KEY_ESCAPE:
				# Story moments are a single uninterrupted card; no pause here.
				pass
		"CHOICE", "FINALE":
			if k == KEY_1 or k == KEY_A:
				_choose_option(0)
				get_viewport().set_input_as_handled()
			elif k == KEY_2 or k == KEY_D or k == KEY_B:
				_choose_option(1)
				get_viewport().set_input_as_handled()
		"TUNE":
			if (k == KEY_SPACE or k == KEY_ENTER) and not _tune_locked:
				_play_sfx("ui_click")
				_try_tune()
				get_viewport().set_input_as_handled()
		"ENDING":
			pass
