extends Node

func _ready():
	var scene := "res://shift/field_trial.tscn" if OS.has_feature("field_trial") else "res://shift/after_hours.tscn"
	get_tree().change_scene_to_file.call_deferred(scene)
