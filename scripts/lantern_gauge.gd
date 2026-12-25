extends Control

## Small timing ritual: stop the swinging needle inside the golden arc to tune
## the lantern. A miss still lights the lantern; it only changes the finesse.

var _active := false
var _locked := false
var _success := false
var _needle := 0.22
var _direction := 1.0
var _speed := 0.82
var _result_time := 0.0
var _zone_center := 0.50
var _zone_half := 0.11
var _font: Font
var _font_small: Font


func _ready() -> void:
	custom_minimum_size = Vector2(620, 210)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = UiFactory.FONT_SEMIBOLD
	_font_small = UiFactory.FONT_MEDIUM
	set_process(true)


func start() -> void:
	_active = true
	_locked = false
	_success = false
	_needle = 0.20
	_direction = 1.0
	_speed = 0.82
	_result_time = 0.0
	queue_redraw()


func stop_idle() -> void:
	_active = false
	_locked = false
	queue_redraw()


func try_lock() -> bool:
	if _locked:
		return _success
	if not _active:
		return false
	_locked = true
	_active = false
	_success = absf(_needle - _zone_center) <= _zone_half
	_result_time = 0.0
	queue_redraw()
	return _success


func is_locked() -> bool:
	return _locked


func was_success() -> bool:
	return _success


func _process(delta: float) -> void:
	if _active and not _locked:
		_needle += _direction * _speed * delta
		if _needle >= 1.0:
			_needle = 1.0
			_direction = -1.0
			_speed = minf(_speed + 0.055, 1.55)
		elif _needle <= 0.0:
			_needle = 0.0
			_direction = 1.0
			_speed = minf(_speed + 0.055, 1.55)
		queue_redraw()
	elif _locked:
		_result_time += delta
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var center := Vector2(w * 0.5, h * 0.70)
	var radius := minf(w * 0.385, h * 0.58)
	var a0 := PI * 1.06
	var a1 := PI * 1.94
	var base_col := Color(0.73, 0.79, 0.88, 0.20)
	var zone_col := Color("#f2c678")
	var needle_col := Color("#fff2ce")
	if _locked:
		zone_col = Color("#9bd8b1") if _success else Color("#d68b72")
		needle_col = zone_col

	# backing arc / groove
	draw_arc(center, radius, a0, a1, 96, Color(0.02, 0.05, 0.09, 0.80), 22.0, true)
	draw_arc(center, radius, a0, a1, 96, base_col, 4.0, true)

	# ticks
	for k in range(0, 11):
		var t := float(k) / 10.0
		var ang := lerpf(a0, a1, t)
		var tick_dir := Vector2(cos(ang), sin(ang))
		var r_in := radius + (17.0 if k % 5 == 0 else 11.0)
		var tick_col := Color(0.80, 0.82, 0.85, 0.50 if k % 5 == 0 else 0.26)
		draw_line(center + tick_dir * r_in, center + tick_dir * (radius + 27.0), tick_col, 2.0 if k % 5 == 0 else 1.4, true)

	# golden sweet-spot arc
	var t0 := _zone_center - _zone_half
	var t1 := _zone_center + _zone_half
	draw_arc(center, radius, lerpf(a0, a1, t0), lerpf(a0, a1, t1), 32, zone_col, 12.0, true)
	draw_arc(center, radius, lerpf(a0, a1, t0), lerpf(a0, a1, t1), 32, Color(1.0, 0.94, 0.80, 0.40), 2.0, true)

	# needle
	var a := lerpf(a0, a1, _needle)
	var dir := Vector2(cos(a), sin(a))
	var tip := center + dir * (radius + 12.0)
	draw_line(center, tip, needle_col, 3.2, true)
	draw_circle(tip, 13.0, Color(needle_col, 0.10))
	draw_circle(tip, 7.5, Color(needle_col, 0.30))
	draw_circle(tip, 4.2, needle_col)
	draw_circle(center, 13.0, Color(0.04, 0.085, 0.14, 1.0))
	draw_arc(center, 13.0, 0.0, TAU, 32, Color(needle_col, 0.50), 1.7, true)
	draw_circle(center, 4.2, needle_col)

	# labels
	var small := 14
	var top_text := "TAM AYAR"
	var top_col := Color(zone_col, 0.95)
	if _locked:
		top_text = "TAM AYAR!" if _success else "KISIK AYAR"
	draw_string(_font, Vector2(center.x - 55.0, center.y - radius - 28.0), top_text, HORIZONTAL_ALIGNMENT_LEFT, -1, small, top_col)
	draw_string(_font_small, Vector2(center.x - radius - 32.0, center.y + 38.0), "KISIK", HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(0.65, 0.72, 0.82, 0.7))
	draw_string(_font_small, Vector2(center.x + radius - 16.0, center.y + 38.0), "BERRAK", HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(0.65, 0.72, 0.82, 0.7))

	# result caption
	if _locked:
		var msg := "Fener berrak yandı." if _success else "Fener yine de yolunu bulur."
		var col := Color("#bde4c4") if _success else Color("#e8b59c")
		var fs := 19
		var ts := _font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(_font, Vector2(center.x - ts.x * 0.5, h - 8.0), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
