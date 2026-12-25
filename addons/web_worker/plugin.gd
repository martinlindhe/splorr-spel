@tool
extends EditorPlugin

const WorkerExport := preload("worker_export.gd")

var _export := WorkerExport.new()


func _enter_tree() -> void:
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
