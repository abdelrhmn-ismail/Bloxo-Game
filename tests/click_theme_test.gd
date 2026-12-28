extends Node
## Verifies the single jewel theme is active, removed themes fall back to
## "gems", and Settings no longer exposes a theme switcher button.
##   godot --headless --path . res://tests/click_theme_test.tscn

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	var backup := SaveData.theme
	var daily_backup := SaveData.last_daily_date
	SaveData.last_daily_date = Time.get_date_string_from_system()
	var errors := 0

	# Legacy saved themes must fall back cleanly to "gems".
	for legacy in ["neon", "candy", "nature", ""]:
		Palette.apply(legacy)
		if Palette.theme_id != "gems":
			printerr("FAIL: legacy theme '%s' applied as '%s'" % [legacy, Palette.theme_id])
			errors += 1

	var main: Node = load("res://scenes/main.tscn").instantiate()
	tree.root.add_child(main)
	main.show_menu()
	main.current.open_settings()
	await tree.process_frame
	if _find_theme_button(main.current) != null:
		printerr("FAIL: theme button should not appear in Settings")
		errors += 1

	main.queue_free()
	SaveData.last_daily_date = daily_backup
	Palette.set_theme(backup)
	print("single theme test: %s" % ("OK" if errors == 0 else "%d FAILED" % errors))
	tree.quit(1 if errors > 0 else 0)


func _find_theme_button(node: Node) -> Button:
	if node is Button and node.text.begins_with(Lang.t("THEME").to_upper()):
		return node
	for c in node.get_children():
		var b := _find_theme_button(c)
		if b:
			return b
	return null
