class_name AdUXLog
extends RefCounted

var file: FileAccess
var started := 0

func open(directory: String = "user://ad-ux") -> bool:
	if file != null: return true
	if DirAccess.make_dir_recursive_absolute(directory) != OK: return false
	file = FileAccess.open(directory.path_join("adtest-%s.csv" % Crypto.new().generate_random_bytes(8).hex_encode()),FileAccess.WRITE)
	if file == null: return false
	started = Time.get_ticks_msec()
	file.store_csv_line(PackedStringArray(["elapsed_ms","event","value"]))
	event("ad_ux_start")
	return true

func event(name: String, value: int = 0) -> void:
	if file == null: return
	file.store_csv_line(PackedStringArray([str(Time.get_ticks_msec()-started),name,str(value)]))
	file.flush()

func close() -> void:
	if file != null:
		event("ad_ux_end")
		file.close()
		file = null
