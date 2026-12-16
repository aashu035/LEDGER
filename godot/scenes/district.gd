extends Node3D

const MemoryEcho = preload("res://scenes/memory_echo.gd")
const MemoryWeather = preload("res://scenes/memory_weather.gd")


func _ready() -> void:
	var ps := find_child("PlayerStart", true, false)
	if ps:
		ps.hide()
	var dm := find_child("DahlMarker", true, false)
	if dm:
		dm.hide()
	_build_memory_echoes()
	_build_memory_weather()


func _build_memory_echoes() -> void:
	# Locations follow the district's existing South Gate -> Exchange ->
	# Assessor Hall route. They sit on open public ground, clear of Dahl.
	_create_echo(
		"echo_south_gate",
		"The Last Toll",
		Vector3(7.0, 0.1, 68.0),
		PackedStringArray([
			"A woman places both hands on the gate clerk's counter. 'Take the memory of my first home. Leave me the road back.'",
			"The clerk refuses. 'A road is not a memory.' She answers: 'Then why can I no longer find it?'",
			"A child walks through the gate holding her hand. The woman knows the child's name, but not why she is crying."
		])
	)
	_create_echo(
		"echo_memory_exchange",
		"The Auction of Rain",
		Vector3(-55.0, 0.1, 15.0),
		PackedStringArray([
			"An auctioneer presents a glass capsule: 'The first rain after the Scarcity. A memory of relief. Rare. Untouched.'",
			"A wealthy buyer raises one finger. A debtor in the public queue whispers, 'That was my mother's rain.'",
			"The hammer falls. The buyer asks whether the memory comes with the sound of her mother's laugh. The auctioneer says, 'That is a separate lot.'"
		])
	)
	_create_echo(
		"echo_assessor_hall",
		"The First Witness",
		Vector3(-9.0, 0.1, -51.0),
		PackedStringArray([
			"An old archivist dictates the first rule: 'Record what is given. Never decide what a person can afford to forget.'",
			"A younger clerk asks, 'And if the record itself is wrong?' The archivist says, 'Then the record must remember that it was wrong.'",
			"The dictation ends. A second voice, almost identical, adds: 'Remove that sentence before the Founders arrive.'"
		])
	)
	_create_echo(
		"echo_unwritten",
		"The Unwritten",
		Vector3(96.0, 0.1, -36.0),
		PackedStringArray([
			"An assessor kneels beside a blank ledger page. 'The memory is complete. The owner field is empty.'",
			"A voice answers from the page: 'You keep asking who remembers me. Ask who remembers writing me.'",
			"The page turns by itself. On the back: 'NOT LOST. NOT SOLD. NOT YET RECORDED.'"
		]),
		true,
		false
	)


func _create_echo(echo_id: String, title: String, location: Vector3, fragments: PackedStringArray, locked: bool = false, archive_counted: bool = true) -> void:
	var echo := MemoryEcho.new()
	echo.name = echo_id
	echo.call("configure", echo_id, title, fragments, locked, archive_counted)
	echo.position = location
	add_child(echo)


func _build_memory_weather() -> void:
	var weather := MemoryWeather.new()
	weather.name = "MemoryWeather"
	add_child(weather)
