extends Node3D

func _ready():
	var ps = find_child("PlayerStart", true, false)
	if ps:
		ps.hide()
	var dm = find_child("DahlMarker", true, false)
	if dm:
		dm.hide()
