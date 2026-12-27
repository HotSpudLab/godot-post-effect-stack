@tool
extends EditorPlugin

const WebExporter := preload("res://addons/post_effect_stack/web_export/exporter.gd")
const WEB_SCRIPTS := [
	"res://addons/post_effect_stack/post_effect.gd",
	"res://addons/post_effect_stack/post_effect_runner.gd",
	"res://addons/post_effect_stack/effect_stack_runner.gd",
	"res://addons/post_effect_stack/effect_dispatch.gd",
	"res://effects/post_effect_stack/bloom/bloom.gd",
	"res://effects/post_effect_stack/color_grading/color_grading.gd",
]

var _inspector: EditorInspectorPlugin
var _web_export: WebExporter

func _enter_tree() -> void:
	_inspector = preload("res://addons/post_effect_stack/stack_inspector.gd").new()
	_inspector.resource_requested.connect(_edit_resource)
	add_inspector_plugin(_inspector)
	# Kits bundle Core and BasicAdjust; the other bundled effects are optional.
	var mapping := {}
	for path in WEB_SCRIPTS:
		if FileAccess.file_exists(path):
			mapping[path] = "res://addons/post_effect_stack/web_export/" + path.get_file() + ".txt"
	_web_export = WebExporter.new(mapping, true, "PESCore")
	if _web_export.is_registered():
		add_export_plugin(_web_export)

func _exit_tree() -> void:
	if _web_export and _web_export.is_registered():
		remove_export_plugin(_web_export)
		_web_export.unregister()
	_web_export = null
	remove_inspector_plugin(_inspector)
	_inspector = null

func _edit_resource(resource: Resource) -> void:
	get_editor_interface().edit_resource(resource)
