@tool
extends EditorExportPlugin
## Puts web/worker.js into the web version, over the service worker that Godot writes.

const WORKER := "res://web/worker.js"

var _target := ""


func _get_name() -> String:
	return "web_worker"


func _export_begin(features: PackedStringArray, _is_debug: bool, path: String, _flags: int) -> void:
	_target = ""
	if "web" in features and path.get_extension() == "html":
		_target = path if path.is_absolute_path() else "res://" + path
		_target = _target.get_basename() + ".service.worker.js"


## Called when all files of the web version are written.
func _export_end() -> void:
	if _target == "":
		return
	var file := FileAccess.open(_target, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % _target)
		return
	file.store_buffer(FileAccess.get_file_as_bytes(WORKER))
	file.close()
