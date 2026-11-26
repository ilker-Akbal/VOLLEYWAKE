extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(2)
		return
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null:
		quit(1)
		return
	output.store_line("Godot Engine " + Engine.get_version_info().string)
	output.store_line(Engine.get_license_text())
	for component: Dictionary in Engine.get_copyright_info():
		output.store_line("\n" + component.name)
		for part: Dictionary in component.parts:
			output.store_line("Files: " + ", ".join(part.files))
			output.store_line("Copyright: " + "; ".join(part.copyright))
			output.store_line("License: " + part.license)
	var licenses := Engine.get_license_info()
	for key: String in licenses.keys():
		output.store_line("\n" + key + "\n" + str(licenses[key]))
	output.close()
	quit(0)
