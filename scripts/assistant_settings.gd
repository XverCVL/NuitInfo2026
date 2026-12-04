extends Node

signal alerts_changed(enabled: bool)

const SAVE_PATH := "user://assistant.cfg"

var alerts_enabled: bool = true:
	set(value):
		if value == alerts_enabled:
			return
		alerts_enabled = value
		_save()
		alerts_changed.emit(alerts_enabled)

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		alerts_enabled = bool(cfg.get_value("assistant", "alerts_enabled", true))

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("assistant", "alerts_enabled", alerts_enabled)
	cfg.save(SAVE_PATH)
