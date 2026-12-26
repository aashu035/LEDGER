extends SceneTree
## Graphical exit smoke test. Run with --audio-driver Dummy --verbose.
## Inspect the full shutdown log for leaked AudioStreamPlaybackWAV instances.

func _initialize():
	run.call_deferred()

func press(code: int):
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = down
		root.push_input(key)

func run():
	var args := OS.get_cmdline_user_args()
	if not args.has("--after-hours") or not args.has("--ledger-test") or DisplayServer.get_name() == "headless":
		quit(2)
		return
	change_scene_to_file("res://shift/field_trial.tscn")
	await scene_changed
	await create_timer(0.9).timeout
	if args.has("--window-close"):
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:
		press(KEY_ESCAPE)
		if not paused:
			quit(1)
			return
		await create_timer(0.3).timeout
		press(KEY_Q)
	print("Exit requested")
	await create_timer(1.5).timeout
	push_error("Vault did not quit")
	quit(1)
