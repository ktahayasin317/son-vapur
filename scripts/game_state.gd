extends Node

## Persistent journey state for Son Vapur (autoload "GameState").

signal state_changed

const SAVE_PATH := "user://son_vapur_save.json"
const SAVE_VERSION := 1

var started: bool = false
var completed: bool = false
var current_stop: int = 0
var choices: Array[int] = [-1, -1, -1, -1, -1]
var tune_hits: Array[bool] = [false, false, false, false, false]
var sound_on: bool = true
var ending_id: String = ""


func new_game() -> void:
	started = true
	completed = false
	current_stop = 0
	choices = [-1, -1, -1, -1, -1]
	tune_hits = [false, false, false, false, false]
	ending_id = ""
	delete_save()
	emit_signal("state_changed")


func is_done(index: int) -> bool:
	return index >= 0 and index < choices.size() and choices[index] >= 0


func done_flags() -> Array:
	var flags: Array = []
	for i in range(StoryData.STOPS.size()):
		flags.append(is_done(i))
	return flags


func collected_count() -> int:
	var n := 0
	for c in choices:
		if c >= 0:
			n += 1
	return n


func poetic_count() -> int:
	# Only chapters I–IV carry the lyrical/plain note choice; the final chapter
	# is the decision about the lantern itself.
	var n := 0
	for i in range(4):
		if choices[i] == 0:
			n += 1
	return n


func tune_hit_count() -> int:
	var n := 0
	for hit in tune_hits:
		if hit:
			n += 1
	return n


func record_stop(index: int, choice: int, tune_hit: bool) -> void:
	if index < 0 or index >= choices.size():
		return
	choices[index] = choice
	tune_hits[index] = tune_hit
	if index < choices.size() - 1:
		current_stop = index + 1
	emit_signal("state_changed")


func save_game(ferry_plan_pos: Vector2 = Vector2(-1, -1)) -> bool:
	if not started or completed:
		return false
	var data := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"current_stop": current_stop,
		"choices": choices,
		"tune_hits": tune_hits,
		"sound_on": sound_on,
		"ferry_x": ferry_plan_pos.x,
		"ferry_y": ferry_plan_pos.y,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func has_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var parsed = _read_save()
	return parsed is Dictionary and int(parsed.get("version", 0)) == SAVE_VERSION


func load_game() -> Dictionary:
	var parsed = _read_save()
	if not parsed is Dictionary or int(parsed.get("version", 0)) != SAVE_VERSION:
		return {}
	started = true
	completed = false
	current_stop = clampi(int(parsed.get("current_stop", 0)), 0, StoryData.STOPS.size() - 1)
	ending_id = ""
	for i in range(choices.size()):
		choices[i] = -1
		tune_hits[i] = false
	var loaded_choices = parsed.get("choices", [])
	if loaded_choices is Array:
		for i in range(min(loaded_choices.size(), choices.size())):
			choices[i] = int(loaded_choices[i])
	var loaded_hits = parsed.get("tune_hits", [])
	if loaded_hits is Array:
		for i in range(min(loaded_hits.size(), tune_hits.size())):
			tune_hits[i] = bool(loaded_hits[i])
	sound_on = bool(parsed.get("sound_on", true))
	# Repair a partially inconsistent save gracefully.
	for i in range(StoryData.STOPS.size()):
		if not is_done(i):
			current_stop = i
			break
	var pos := Vector2(float(parsed.get("ferry_x", -1)), float(parsed.get("ferry_y", -1)))
	emit_signal("state_changed")
	return {"ferry": pos, "current_stop": current_stop}


func finish_game(ending: String) -> void:
	ending_id = ending
	completed = true
	started = false
	delete_save()
	emit_signal("state_changed")


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _read_save():
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return null
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	return parsed
