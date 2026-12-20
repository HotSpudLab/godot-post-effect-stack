@tool
extends EditorExportPlugin

# Each enabled editor plugin owns its registration and releases it on exit.
static var _owners: Dictionary = {}
static var _registered_paths: Dictionary = {}

var _mapping: Dictionary
var _sanitize: bool
var _id: String
var _registered := false


func _init(mapping: Dictionary, sanitize: bool, id: String) -> void:
	if id.is_empty() or _owners.has(id):
		push_error("Post Effect Stack: duplicate or empty Web exporter ID: " + id)
		return
	for path in mapping:
		if not path is String or not mapping[path] is String:
			push_error("Post Effect Stack: Web replacement paths must be strings")
			return
		var replacement: String = mapping[path]
		if not path.begins_with("res://") or not path.ends_with(".gd") or not replacement.begins_with("res://") or not FileAccess.file_exists(path) or not FileAccess.file_exists(replacement):
			push_error("Post Effect Stack: missing or invalid Web replacement for " + path)
			return
		if _registered_paths.has(path):
			push_error("Post Effect Stack: duplicate Web replacement for " + path)
			return
	_id = id
	_mapping = mapping.duplicate()
	_sanitize = sanitize
	_owners[id] = true
	for path in _mapping:
		_registered_paths[path] = _mapping[path]
	_registered = true


func is_registered() -> bool:
	return _registered


func unregister() -> void:
	if not _registered:
		return
	for path in _mapping:
		_registered_paths.erase(path)
	_owners.erase(_id)
	_registered = false


func _get_name() -> String:
	# Run before the built-in GDScript token exporter.
	return "AA" + _id


func _targets_web(features: PackedStringArray) -> bool:
	var version := Engine.get_version_info()
	return _registered and "web" in features and version.major == 4 and version.minor == 8


func _export_file(path: String, _type: String, features: PackedStringArray) -> void:
	if not _targets_web(features) or not _mapping.has(path):
		return
	var bytes := FileAccess.get_file_as_bytes(_mapping[path])
	if bytes.is_empty():
		push_error("Post Effect Stack: cannot read Web replacement for " + path)
		return
	# Keep the global class cache, serialized script paths and typed arrays aligned.
	add_file(path, bytes, false)
	skip()


func _begin_customize_resources(_platform: EditorExportPlatform, features: PackedStringArray) -> bool:
	return _sanitize and _targets_web(features)


func _begin_customize_scenes(_platform: EditorExportPlatform, features: PackedStringArray) -> bool:
	return _sanitize and _targets_web(features)


func _get_customization_configuration_hash() -> int:
	# Editing the exporter, native script, or any registered replacement must
	# invalidate the shared resource customization cache.
	var paths := _registered_paths.keys()
	paths.sort()
	var inputs: Array = [Engine.get_version_info().hex, FileAccess.get_sha256(get_script().resource_path)]
	for path in paths:
		var replacement: String = _registered_paths[path]
		inputs.append([path, FileAccess.get_sha256(path), replacement, FileAccess.get_sha256(replacement)])
	return hash(inputs)


func _customize_scene(_scene: Node, _path: String) -> Node:
	# Godot walks the scene's embedded Resources when customization is enabled.
	return null


func _customize_resource(resource: Resource, _path: String) -> Resource:
	if resource is PostEffect and resource.shader_file != null:
		# Export a data copy. In particular, never modify the cached editor Resource.
		var copy := resource.duplicate(false) as PostEffect
		if copy == null:
			push_error("Post Effect Stack: cannot duplicate Web effect " + resource.resource_path)
			return null
		copy.shader_file = null
		return copy
	return null
