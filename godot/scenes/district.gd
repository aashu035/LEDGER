extends Node3D

func _ready():
	if LedgerService.is_demo():
		get_tree().change_scene_to_file.call_deferred("res://shift/after_hours.tscn")
		return
	var ps = find_child("PlayerStart", true, false)
	if ps:
		ps.hide()
	var dm = find_child("DahlMarker", true, false)
	if dm:
		dm.hide()
