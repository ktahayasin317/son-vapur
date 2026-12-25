extends Control

## The playable Bosphorus chart. Draws route guidance, beacon pins, the Poyraz
## ferry token, wake and drifting dust; handles free steering, click-to-sail
## and a small AStarGrid2D water router. The map texture itself is a sibling
## TextureRect behind this overlay (see main.gd).

signal dock_arrived(index: int)
signal water_target_reached
signal ferry_denied(reason: String)
signal navigation_started

const PLAN_SIZE := 1800.0
const GRID_N := 96
const SPEED := 132.0
const ACCEL := 380.0
const FRICTION := 280.0
const BOAT_RADIUS := 12.0
const ARRIVE_EPS := 8.0
const GUIDE_REFRESH := 0.4

const C_GOLD := Color("#e4b86a")
const C_CREAM := Color("#f0e6d2")
const C_MUTED := Color("#9eb0c5")
const C_DIM := Color("#667b93")
const C_ACCENT := Color("#e4b25e")

var _mask_img: Image
var _astar: AStarGrid2D
var _stop_data: Array = []
var _completed: Array = []
var _active_index: int = 0

var _ferry_pos := Vector2(739.7, 1055.5)
var _ferry_vel := Vector2.ZERO
var _ferry_angle := 2.2
var _input_enabled := false
var _autopilot := false
var _path := PackedVector2Array()
var _path_index: int = 0
var _path_stop: int = -1
var _guide := PackedVector2Array()

var _mouse_target_valid := false
var _mouse_target := Vector2.ZERO

var _trail: Array[Vector2] = []
var _trail_timer := 0.0
var _guide_timer := 0.0
var _time := 0.0
var _deny_cooldown := 0.0
var _motes: Array = []

var _pill_active: StyleBoxFlat
var _pill_locked: StyleBoxFlat
var _pill_done: StyleBoxFlat
var _prompt_style: StyleBoxFlat
var _font_ui: Font
var _font_display: Font
var _font_serif: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	_font_ui = UiFactory.FONT_SEMIBOLD
	_font_display = UiFactory.FONT_DISPLAY
	_font_serif = UiFactory.FONT_SERIF_ITALIC
	_pill_active = UiFactory.stylebox(Color(0.035, 0.075, 0.12, 0.92), Color(C_GOLD, 0.85), 1, 11, 12, 4, true)
	_pill_locked = UiFactory.stylebox(Color(0.03, 0.055, 0.09, 0.70), Color(0.45, 0.52, 0.62, 0.28), 1, 11, 12, 4, false)
	_pill_done = UiFactory.stylebox(Color(0.03, 0.06, 0.095, 0.78), Color(0.76, 0.62, 0.38, 0.45), 1, 11, 12, 4, false)
	_prompt_style = UiFactory.stylebox(Color(0.03, 0.07, 0.11, 0.95), Color(C_GOLD, 0.95), 1, 14, 14, 7, true)
	_load_water_assets()
	_build_motes()
	set_process(true)


func _load_water_assets() -> void:
	var tex: Texture2D = load("res://assets/images/water_mask.png")
	if tex == null:
		push_error("water_mask.png missing")
		return
	_mask_img = tex.get_image()
	if _mask_img.is_compressed():
		_mask_img.decompress()
	if _mask_img.get_format() != Image.FORMAT_L8:
		_mask_img.convert(Image.FORMAT_L8)
	_build_astar()


func _build_astar() -> void:
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, GRID_N, GRID_N)
	_astar.cell_size = Vector2(1, 1)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	var offsets: Array[Vector2] = []
	for k in range(8):
		var a := TAU * float(k) / 8.0
		offsets.append(Vector2(cos(a), sin(a)) * 24.0)
	for gy in range(GRID_N):
		for gx in range(GRID_N):
			var c := Vector2((float(gx) + 0.5) * PLAN_SIZE / GRID_N, (float(gy) + 0.5) * PLAN_SIZE / GRID_N)
			var ok := _is_water_plan(c)
			if ok:
				for off in offsets:
					if not _is_water_plan(c + off):
						ok = false
						break
			if not ok:
				_astar.set_point_solid(Vector2i(gx, gy), true)


func _build_motes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41028
	for i in range(26):
		_motes.append({
			"x": rng.randf_range(0.04, 0.96),
			"y": rng.randf_range(0.04, 0.96),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.025, 0.07),
			"radius": rng.randf_range(0.8, 2.0),
			"warm": rng.randf() < 0.66,
		})


func setup(stops: Array, start_px: Array, active_index: int, completed_flags: Array) -> void:
	_stop_data = stops
	_active_index = active_index
	_completed = completed_flags.duplicate()
	_ferry_pos = Vector2(start_px[0], start_px[1])
	if _active_index >= 0 and _active_index < _stop_data.size():
		var dock := _vec(_stop_data[_active_index]["dock_px"])
		if _ferry_pos.distance_to(dock) > 1.0:
			_ferry_angle = (_ferry_pos.direction_to(dock)).angle()
	_ferry_vel = Vector2.ZERO
	_autopilot = false
	_path = PackedVector2Array()
	_path_index = 0
	_path_stop = -1
	_trail.clear()
	_rebuild_guide()
	queue_redraw()


func set_active(index: int, completed_flags: Array) -> void:
	_active_index = index
	_completed = completed_flags.duplicate()
	_mouse_target_valid = false
	_rebuild_guide()
	queue_redraw()


func reset_ferry(plan_pos: Vector2) -> void:
	_ferry_pos = plan_pos
	_ferry_vel = Vector2.ZERO
	_autopilot = false
	_path = PackedVector2Array()
	_path_index = 0
	_path_stop = -1
	_trail.clear()
	_mouse_target_valid = false
	_rebuild_guide()
	queue_redraw()


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled:
		_ferry_vel = Vector2.ZERO
	queue_redraw()


func get_ferry_plan_pos() -> Vector2:
	return _ferry_pos


func _vec(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


func _local_scale() -> float:
	return size.x / PLAN_SIZE


func _to_local(plan_pos: Vector2) -> Vector2:
	return plan_pos * _local_scale()


func _active_dock_px() -> Vector2:
	if _active_index < 0 or _active_index >= _stop_data.size():
		return Vector2.ZERO
	return _vec(_stop_data[_active_index]["dock_px"])


func _active_beacon_px() -> Vector2:
	if _active_index < 0 or _active_index >= _stop_data.size():
		return Vector2.ZERO
	return _vec(_stop_data[_active_index]["beacon_px"])


func is_near_active_dock() -> bool:
	if _active_index < 0 or _active_index >= _stop_data.size():
		return false
	if _active_index < _completed.size() and _completed[_active_index]:
		return false
	return _ferry_pos.distance_to(_active_dock_px()) <= StoryData.INTERACT_RADIUS_PX


func is_autopilot() -> bool:
	return _autopilot


func _is_water_plan(plan_pos: Vector2) -> bool:
	if _mask_img == null:
		return false
	if plan_pos.x < 0.0 or plan_pos.y < 0.0 or plan_pos.x >= PLAN_SIZE or plan_pos.y >= PLAN_SIZE:
		return false
	var mw := float(_mask_img.get_width())
	var mh := float(_mask_img.get_height())
	var mx := clampi(int(plan_pos.x / PLAN_SIZE * mw), 0, int(mw) - 1)
	var my := clampi(int(plan_pos.y / PLAN_SIZE * mh), 0, int(mh) - 1)
	return _mask_img.get_pixel(mx, my).r > 0.5


func _can_occupy(plan_pos: Vector2) -> bool:
	if not _is_water_plan(plan_pos):
		return false
	for k in range(8):
		var a := TAU * float(k) / 8.0
		if not _is_water_plan(plan_pos + Vector2(cos(a), sin(a)) * BOAT_RADIUS):
			return false
	return true


func _nearest_water_cell(plan_pos: Vector2) -> Vector2i:
	var gx := clampi(int(plan_pos.x / PLAN_SIZE * GRID_N), 0, GRID_N - 1)
	var gy := clampi(int(plan_pos.y / PLAN_SIZE * GRID_N), 0, GRID_N - 1)
	if not _astar.is_point_solid(Vector2i(gx, gy)):
		return Vector2i(gx, gy)
	var best := Vector2i(-1, -1)
	var best_d := 1e20
	for rad in range(1, 14):
		for yy in range(gy - rad, gy + rad + 1):
			for xx in range(gx - rad, gx + rad + 1):
				if xx < 0 or yy < 0 or xx >= GRID_N or yy >= GRID_N:
					continue
				if (xx == gx - rad or xx == gx + rad or yy == gy - rad or yy == gy + rad) and not _astar.is_point_solid(Vector2i(xx, yy)):
					var c := Vector2((xx + 0.5) * PLAN_SIZE / GRID_N, (yy + 0.5) * PLAN_SIZE / GRID_N)
					var d := c.distance_squared_to(plan_pos)
					if d < best_d:
						best_d = d
						best = Vector2i(xx, yy)
		if best.x >= 0:
			return best
	return best


func _compute_path(start: Vector2, goal: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _astar == null:
		return out
	var a := _nearest_water_cell(start)
	var b := _nearest_water_cell(goal)
	if a.x < 0 or b.x < 0:
		return out
	var ids = _astar.get_id_path(a, b)
	if ids == null or ids.is_empty():
		return out
	for id in ids:
		var c := Vector2((float(id.x) + 0.5) * PLAN_SIZE / GRID_N, (float(id.y) + 0.5) * PLAN_SIZE / GRID_N)
		if out.is_empty() or out[out.size() - 1].distance_to(c) > 2.0:
			out.append(c)
	if out.is_empty() or out[out.size() - 1].distance_to(goal) > 3.0:
		out.append(goal)
	return out


func _rebuild_guide() -> void:
	_guide = PackedVector2Array()
	if _active_index < 0 or _active_index >= _stop_data.size():
		return
	if _active_index < _completed.size() and _completed[_active_index]:
		return
	if _astar == null:
		return
	_guide = _compute_path(_ferry_pos, _active_dock_px())


func _set_autopilot(target: Vector2, stop_index: int = -1) -> void:
	if not _input_enabled:
		return
	var goal := target
	if stop_index >= 0:
		if stop_index >= _stop_data.size():
			return
		goal = _vec(_stop_data[stop_index]["dock_px"])
		if _ferry_pos.distance_to(goal) <= StoryData.INTERACT_RADIUS_PX:
			_ferry_vel = Vector2.ZERO
			_autopilot = false
			emit_signal("dock_arrived", stop_index)
			return
	elif not _is_water_plan(goal):
		_deny("Kara! Poyraz'ın suya ihtiyacı var.")
		return
	var raw := _compute_path(_ferry_pos, goal)
	if raw.is_empty():
		_deny("Buraya giden açık bir su yolu yok.")
		return
	var pts := PackedVector2Array()
	for p in raw:
		if pts.is_empty() and p.distance_to(_ferry_pos) < 9.0:
			continue
		if not pts.is_empty() and pts[pts.size() - 1].distance_to(p) < 3.0:
			continue
		pts.append(p)
	if pts.is_empty():
		pts.append(goal)
	_path = pts
	_path_index = 0
	_autopilot = true
	_path_stop = stop_index
	_mouse_target_valid = stop_index < 0
	_mouse_target = goal
	emit_signal("navigation_started")
	queue_redraw()


func _deny(reason: String) -> void:
	if _deny_cooldown > 0.0:
		return
	_deny_cooldown = 1.4
	emit_signal("ferry_denied", reason)


func _gui_input(event: InputEvent) -> void:
	if not _input_enabled:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var click_local: Vector2 = event.position
		var plan := click_local / _local_scale()
		# Clicking the active beacon, its label or its dock starts autopilot to that dock.
		if _active_index >= 0 and _active_index < _stop_data.size() and not _completed[_active_index]:
			var b_local := _to_local(_active_beacon_px())
			var d_local := _to_local(_active_dock_px())
			var label_rect := _label_rect(_active_index, true)
			if click_local.distance_to(b_local) < 34.0 or click_local.distance_to(d_local) < 34.0 or label_rect.has_point(click_local):
				_set_autopilot(Vector2.ZERO, _active_index)
				accept_event()
				return
		if _is_water_plan(plan):
			_set_autopilot(plan, -1)
		else:
			_deny("Kara! Poyraz'ın suya ihtiyacı var.")
		accept_event()


func _finish_autopilot() -> void:
	_ferry_vel = Vector2.ZERO
	_autopilot = false
	var stop_idx := _path_stop
	_path_stop = -1
	_path = PackedVector2Array()
	_path_index = 0
	if stop_idx >= 0:
		var goal := _vec(_stop_data[stop_idx]["dock_px"])
		if _can_occupy(goal):
			_ferry_pos = goal
		_mouse_target_valid = false
		emit_signal("dock_arrived", stop_idx)
	else:
		_mouse_target_valid = false
		emit_signal("water_target_reached")


func _process(delta: float) -> void:
	_time += delta
	_deny_cooldown = maxf(0.0, _deny_cooldown - delta)
	if _input_enabled and _mask_img != null:
		_step_ferry(delta)
		_guide_timer -= delta
		if _guide_timer <= 0.0:
			_guide_timer = GUIDE_REFRESH
			_rebuild_guide()
	else:
		_ferry_vel = _ferry_vel.move_toward(Vector2.ZERO, FRICTION * delta)
	_update_trail(delta)
	queue_redraw()


func _step_ferry(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if dir.length() > 0.01:
		if _autopilot:
			_autopilot = false
			_path_stop = -1
			_path = PackedVector2Array()
			_mouse_target_valid = false
		dir = dir.normalized()

	if _autopilot and _path.size() > 0:
		var target := _path[_path_index]
		var to_target := target - _ferry_pos
		if to_target.length() <= ARRIVE_EPS:
			_path_index += 1
			if _path_index >= _path.size():
				_finish_autopilot()
				return
			target = _path[_path_index]
			to_target = target - _ferry_pos
		dir = to_target.normalized()
		# Slow down gently when approaching the final dock.
		var spd := SPEED if not (_path_index == _path.size() - 1 and _path_stop >= 0 and to_target.length() < 42.0) else maxf(52.0, SPEED * 0.52)
		_ferry_vel = _ferry_vel.move_toward(dir * spd, ACCEL * delta)
	else:
		if dir.length() > 0.01:
			_ferry_vel = _ferry_vel.move_toward(dir * SPEED, ACCEL * delta)
		else:
			_ferry_vel = _ferry_vel.move_toward(Vector2.ZERO, FRICTION * delta)

	if _ferry_vel.length() > 4.0:
		_ferry_angle = lerp_angle(_ferry_angle, _ferry_vel.angle(), clampf(delta * 5.2, 0.0, 1.0))
	if _ferry_vel.length() < 1.0:
		return
	var next_pos := _ferry_pos + _ferry_vel * delta
	if _can_occupy(next_pos):
		_ferry_pos = next_pos
		return
	var x_only := Vector2(next_pos.x, _ferry_pos.y)
	var y_only := Vector2(_ferry_pos.x, next_pos.y)
	if _can_occupy(x_only):
		_ferry_pos = x_only
		_ferry_vel.y *= -0.15
	elif _can_occupy(y_only):
		_ferry_pos = y_only
		_ferry_vel.x *= -0.15
	else:
		_ferry_vel = Vector2.ZERO
		_autopilot = false
		_path_stop = -1
		_path = PackedVector2Array()
		_mouse_target_valid = false
		_deny("Sığlık! Poyraz'a biraz daha açık su gerek.")


func _update_trail(delta: float) -> void:
	_trail_timer -= delta
	if _trail_timer > 0.0:
		return
	_trail_timer = 0.055
	if _ferry_vel.length() > 22.0 and _input_enabled:
		_trail.append(_ferry_pos)
		if _trail.size() > 30:
			_trail.pop_front()
	elif not _trail.is_empty():
		_trail.pop_front()


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:
	if _stop_data.is_empty() or size.x <= 0.0:
		return
	_draw_motes()
	# Connector from each stop's landmark pin to its water dock.
	for i in range(_stop_data.size()):
		if i == _active_index and not _completed[i]:
			_draw_dock_link(i, true)
		elif _completed[i]:
			_draw_dock_link(i, false)
	# Water-side dock rings for the active stop.
	_draw_active_dock()
	# Route guidance and click target.
	if not _completed[_active_index] and _guide.size() > 1:
		_draw_dotted_route(_guide, Color(0.95, 0.79, 0.49, 0.82), 0.0, 18.0, 12.0, 2.0)
	if _autopilot and _mouse_target_valid:
		_draw_target_ring(_to_local(_mouse_target), Color(0.88, 0.95, 1.0, 0.9))
	# Pins and labels.
	for i in range(_stop_data.size()):
		_draw_beacon(i)
	for i in range(_stop_data.size()):
		_draw_label(i)
	# Wake and ferry.
	_draw_wake()
	_draw_ferry()
	if _autopilot and _mouse_target_valid:
		var p := _to_local(_mouse_target)
		draw_arc(p, 7.0 + 2.0 * sin(_time * 3.0), 0.0, TAU, 28, Color(0.9, 0.95, 1.0, 0.45), 1.4, true)
	if is_near_active_dock() and _input_enabled:
		_draw_dock_prompt()


func _draw_motes() -> void:
	for m in _motes:
		var px: float = float(m["x"]) * size.x + sin(_time * float(m["speed"]) * 5.0 + float(m["phase"])) * 22.0
		var py: float = float(m["y"]) * size.y + cos(_time * float(m["speed"]) * 3.8 + float(m["phase"])) * 18.0
		var pulse := 0.35 + 0.35 * sin(_time * 0.9 + float(m["phase"]))
		var col := Color(1.0, 0.82, 0.55, pulse * 0.42) if bool(m["warm"]) else Color(0.66, 0.86, 1.0, pulse * 0.28)
		draw_circle(Vector2(px, py), float(m["radius"]), col)


func _draw_dock_link(index: int, active: bool) -> void:
	if index < 0 or index >= _stop_data.size():
		return
	var stop: Dictionary = _stop_data[index]
	var b := _to_local(_vec(stop["beacon_px"]))
	var d := _to_local(_vec(stop["dock_px"]))
	var accent := Color(String(stop.get("accent", "#e4b25e")))
	var mid := (b + d) * 0.5 + Vector2(8.0, -10.0)
	var alpha := 0.72 if active else 0.24
	for k in range(11):
		var t := float(k) / 10.0
		var p := b.lerp(mid, t).lerp(mid.lerp(d, t), t)
		draw_circle(p, 1.3 if active else 1.0, Color(accent, alpha))


func _draw_active_dock() -> void:
	if _active_index < 0 or _active_index >= _stop_data.size() or _completed[_active_index]:
		return
	var stop: Dictionary = _stop_data[_active_index]
	var p := _to_local(_vec(stop["dock_px"]))
	var accent := Color(String(stop.get("accent", "#e4b25e")))
	var near := is_near_active_dock()
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	var r := 8.5 + 4.0 * pulse
	draw_arc(p, r, 0.0, TAU, 36, Color(accent, 0.30 + 0.25 * pulse), 1.6, true)
	draw_arc(p, 5.0, 0.0, TAU, 24, Color(accent, 0.85), 1.4, true)
	draw_circle(p, 2.2, Color(accent, 0.95))
	if near:
		draw_arc(p, 12.0 + 2.5 * pulse, 0.0, TAU, 36, Color(1.0, 0.9, 0.68, 0.8), 1.6, true)


func _draw_beacon(index: int) -> void:
	var stop: Dictionary = _stop_data[index]
	var p := _to_local(_vec(stop["beacon_px"]))
	var accent := Color(String(stop.get("accent", "#e4b25e")))
	var done: bool = index < _completed.size() and bool(_completed[index])
	var active: bool = index == _active_index and not done
	var pulse := 0.5 + 0.5 * sin(_time * 2.2 + float(index) * 1.3)
	if done:
		draw_circle(p, 12.0, Color(0.96, 0.72, 0.36, 0.10))
		draw_circle(p, 6.0, Color("#e8b76a"))
		draw_arc(p, 9.5, 0.0, TAU, 28, Color(0.94, 0.74, 0.42, 0.42), 1.2, true)
		draw_line(p + Vector2(-2.8, 0.2), p + Vector2(-0.6, 2.5), Color("#0c1a29"), 1.8, true)
		draw_line(p + Vector2(-0.6, 2.5), p + Vector2(3.2, -2.4), Color("#0c1a29"), 1.8, true)
	elif active:
		draw_circle(p, 31.0, Color(accent, 0.055 + 0.03 * pulse))
		draw_circle(p, 19.0, Color(accent, 0.11 + 0.05 * pulse))
		draw_arc(p, 13.0 + 4.0 * pulse, 0.0, TAU, 40, Color(accent, 0.35 + 0.25 * pulse), 1.8, true)
		# diamond lantern
		var dia := PackedVector2Array([p + Vector2(0, -11), p + Vector2(8.5, 0), p + Vector2(0, 11), p + Vector2(-8.5, 0)])
		draw_colored_polygon(dia, Color(accent, 0.95))
		draw_polyline(PackedVector2Array([dia[0], dia[1], dia[2], dia[3], dia[0]]), Color("#fff4d8"), 1.4, true)
		draw_circle(p, 3.4, Color("#fff2c4"))
		draw_circle(p, 1.7, Color("#ffffff"))
		# four small rays
		for k in range(4):
			var a := TAU * float(k) / 4.0 + _time * 0.4
			var v := Vector2(cos(a), sin(a))
			draw_line(p + v * 17.0, p + v * (21.0 + 3.0 * pulse), Color(accent, 0.55), 1.4, true)
	else:
		draw_circle(p, 6.0, Color(0.03, 0.07, 0.11, 0.72))
		draw_arc(p, 6.4, 0.0, TAU, 24, Color(0.62, 0.70, 0.80, 0.62), 1.3, true)
		draw_circle(p, 1.6, Color(0.72, 0.79, 0.87, 0.55))


func _label_rect(index: int, active: bool) -> Rect2:
	var stop: Dictionary = _stop_data[index]
	var beacon := _to_local(_vec(stop["beacon_px"]))
	var off_raw = stop.get("label_offset", [0.0, 24.0])
	var off := Vector2(float(off_raw[0]), float(off_raw[1]))
	var text := StoryData.roman_for(index) + "  ·  " + String(stop["place"])
	var fs := 14 if active else 12
	var ts := _font_ui.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var w := ts.x + 24.0
	var h := 26.0 if active else 22.0
	var c := beacon + off
	return Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h)


func _draw_label(index: int) -> void:
	var stop: Dictionary = _stop_data[index]
	var done: bool = index < _completed.size() and bool(_completed[index])
	var active: bool = index == _active_index and not done
	var rect := _label_rect(index, active)
	var fs := 14 if active else 12
	if active:
		draw_style_box(_pill_active, rect)
		var text := StoryData.roman_for(index) + "  ·  " + String(stop["place"])
		var ts := _font_ui.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(_font_ui, Vector2(rect.position.x + (rect.size.x - ts.x) * 0.5, rect.position.y + rect.size.y * 0.5 + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#f7e4bd"))
	elif done:
		draw_style_box(_pill_done, rect)
		var text := StoryData.roman_for(index) + "  ·  " + String(stop["place"])
		var ts := _font_ui.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(_font_ui, Vector2(rect.position.x + (rect.size.x - ts.x) * 0.5, rect.position.y + rect.size.y * 0.5 + 4.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.86, 0.80, 0.69, 0.82))
	else:
		draw_style_box(_pill_locked, rect)
		var text := StoryData.roman_for(index) + "  ·  " + String(stop["place"])
		var ts := _font_ui.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(_font_ui, Vector2(rect.position.x + (rect.size.x - ts.x) * 0.5, rect.position.y + rect.size.y * 0.5 + 4.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.72, 0.79, 0.88, 0.60))


func _draw_dotted_route(points_px: PackedVector2Array, color: Color, _unused: float, spacing: float, _unused2: float, dot_radius: float) -> void:
	if points_px.size() < 2:
		return
	var pts := PackedVector2Array()
	for p in points_px:
		pts.append(_to_local(p))
	var total := 0.0
	for i in range(pts.size() - 1):
		total += pts[i].distance_to(pts[i + 1])
	var step := 0.0
	while step < total:
		var pos := _sample_polyline(pts, step)
		var shimmer := 0.5 + 0.5 * sin(_time * 2.1 - step * 0.055)
		draw_circle(pos, dot_radius + 2.2, Color(color.r, color.g, color.b, color.a * 0.12))
		draw_circle(pos, dot_radius + (0.55 if shimmer > 0.72 else 0.0), Color(color.r, color.g, color.b, color.a * (0.55 + 0.4 * shimmer)))
		step += spacing
	var last := pts[pts.size() - 1]
	draw_circle(last, 3.0, Color(color.r, color.g, color.b, 0.8))


func _sample_polyline(pts: PackedVector2Array, dist: float) -> Vector2:
	var acc := 0.0
	for i in range(pts.size() - 1):
		var seg := pts[i].distance_to(pts[i + 1])
		if dist <= acc + seg:
			return pts[i].lerp(pts[i + 1], (dist - acc) / maxf(seg, 0.0001))
		acc += seg
	return pts[pts.size() - 1]


func _draw_target_ring(p: Vector2, color: Color) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 3.0)
	draw_arc(p, 9.0 + 2.0 * pulse, 0.0, TAU, 28, Color(color.r, color.g, color.b, 0.55), 1.5, true)
	draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), Color(color.r, color.g, color.b, 0.8), 1.2, true)
	draw_line(p + Vector2(0, -5), p + Vector2(0, 5), Color(color.r, color.g, color.b, 0.8), 1.2, true)


func _draw_wake() -> void:
	if _trail.size() < 2:
		return
	var pts := PackedVector2Array()
	for p in _trail:
		pts.append(_to_local(p))
	for i in range(pts.size() - 1):
		var t := float(i) / float(pts.size() - 1)
		var col := Color(0.74, 0.91, 0.95, 0.05 + 0.20 * t)
		draw_line(pts[i], pts[i + 1], col, 0.8 + 3.2 * t, true)
		if i > 0 and i % 2 == 0:
			draw_circle(pts[i], 1.0 + 1.8 * t, Color(0.85, 0.96, 0.98, 0.11 + 0.16 * t))


func _ellipse(center: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw_ferry() -> void:
	var base := _to_local(_ferry_pos)
	var bob := sin(_time * 1.8) * 1.15
	var p := base + Vector2(0, bob)
	var moving := _ferry_vel.length() > 20.0 or _autopilot
	# soft shadow
	draw_colored_polygon(_ellipse(p + Vector2(0, 5), 17.0, 11.0), Color(0, 0, 0, 0.28))
	draw_set_transform(p, _ferry_angle, Vector2.ONE)
	# hull
	var hull := PackedVector2Array([Vector2(-15, 0), Vector2(-10, -6.4), Vector2(8, -6.4), Vector2(17, 0), Vector2(8, 6.4), Vector2(-10, 6.4)])
	draw_colored_polygon(hull, Color("#f2e7d2"))
	draw_colored_polygon(PackedVector2Array([Vector2(-12.5, 1.0), Vector2(-8, 5.6), Vector2(8, 5.6), Vector2(14.5, 1.2), Vector2(10, 2.2), Vector2(-8, 2.2)]), Color("#173b59"))
	draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[4], hull[5], hull[0]]), Color("#0a1827"), 1.6, true)
	# deck and cabin
	draw_rect(Rect2(-8.5, -4.2, 14.5, 8.4), Color("#173b59"), true)
	draw_rect(Rect2(-6.2, -3.0, 10.2, 6.0), Color("#f4ecd9"), true)
	draw_rect(Rect2(-3.0, -2.2, 3.4, 4.4), Color("#d4a052"), true)
	draw_rect(Rect2(-4.0, -3.2, 4.4, 0.7), Color("#8f6031"), true)
	# warm cabin windows
	for i in range(3):
		draw_circle(Vector2(-4.9 + float(i) * 3.1, -1.7), 0.72, Color(1.0, 0.83, 0.55, 0.95))
	# bow lantern
	draw_circle(Vector2(10.8, 0), 12.5, Color(1.0, 0.72, 0.36, 0.065 + (0.03 if moving else 0.0)))
	draw_circle(Vector2(10.8, 0), 7.0, Color(1.0, 0.78, 0.42, 0.17))
	draw_circle(Vector2(10.8, 0), 3.2, Color(1.0, 0.88, 0.62, 0.95))
	draw_circle(Vector2(10.8, 0), 1.6, Color(1.0, 0.98, 0.9, 1.0))
	# mast and anchor dot at stern
	draw_line(Vector2(2.0, 0), Vector2(8.0, 0), Color("#d5aa64"), 1.2, true)
	draw_circle(Vector2(-12.0, 0), 1.3, Color("#e4b86a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_dock_prompt() -> void:
	var base := _to_local(_ferry_pos) + Vector2(0, -33.0 + sin(_time * 2.8) * 2.0)
	var text := "E  ·  İSKELEYE YANAŞ"
	var fs := 14
	var ts := _font_ui.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var w := ts.x + 28.0
	var h := 32.0
	var rect := Rect2(base.x - w * 0.5, base.y - h * 0.5, w, h)
	# keep the pill inside the board horizontally
	if rect.position.x < 8.0:
		rect.position.x = 8.0
	if rect.end.x > size.x - 8.0:
		rect.position.x = size.x - 8.0 - w
	draw_style_box(_prompt_style, rect)
	var pos := Vector2(rect.position.x + (w - ts.x) * 0.5, rect.position.y + h * 0.5 + 5.0)
	draw_string(_font_ui, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ffe8bd"))
