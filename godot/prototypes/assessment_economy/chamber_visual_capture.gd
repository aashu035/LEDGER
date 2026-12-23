extends SceneTree
## Non-headless visual capture for CI artifact review.
## The camera remains at the playable first-person spawn position.

const OUTPUT_PATH := "res://assessment_chamber_capture.png"


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var packed := load("res://assessment_chamber_3d.tscn") as PackedScene
	if packed == null:
		printerr("VISUAL_CAPTURE_FAIL: chamber scene could not be loaded")
		quit(1)
		return

	var chamber := packed.instantiate() as Node3D
	if chamber == null:
		printerr("VISUAL_CAPTURE_FAIL: chamber root is not Node3D")
		quit(1)
		return

	root.add_child(chamber)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await process_frame
	await process_frame
	await create_timer(1.25).timeout
	RenderingServer.force_draw(false)
	await process_frame

	var image := root.get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		printerr("VISUAL_CAPTURE_FAIL: viewport returned an empty image")
		quit(1)
		return
	if image.get_width() < 800 or image.get_height() < 450:
		printerr("VISUAL_CAPTURE_FAIL: unexpected capture dimensions %s" % str(image.get_size()))
		quit(1)
		return

	var lit_samples := 0
	for y in range(0, image.get_height(), 12):
		for x in range(0, image.get_width(), 12):
			if image.get_pixel(x, y).get_luminance() > 0.055:
				lit_samples += 1
	if lit_samples < 320:
		printerr("VISUAL_CAPTURE_FAIL: rendered frame appears blank (%d lit samples)" % lit_samples)
		quit(1)
		return

	var save_error := image.save_png(OUTPUT_PATH)
	if save_error != OK:
		printerr("VISUAL_CAPTURE_FAIL: PNG save returned %s" % error_string(save_error))
		quit(1)
		return

	print("VISUAL_CAPTURE_OK: %s %dx%d lit_samples=%d" % [
		ProjectSettings.globalize_path(OUTPUT_PATH),
		image.get_width(),
		image.get_height(),
		lit_samples
	])
	quit(0)
