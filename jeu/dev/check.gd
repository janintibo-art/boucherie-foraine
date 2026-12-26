extends Node
func _ready() -> void:
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"): var s = load("res://scripts/" + f); print(f, " ", "OK" if s and s.can_instantiate() else "KO")
	for f in DirAccess.get_files_at("res://shaders"):
		if f.ends_with(".gdshader"): var s: Shader = load("res://shaders/" + f); if s.get_shader_uniform_list().is_empty(): print(f, " sans uniform ?")
	get_tree().quit()
