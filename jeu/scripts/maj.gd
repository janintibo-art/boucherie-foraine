extends Node
## Mises a jour legeres : charge les fichiers maj_*.pck poses a cote du .exe, dans l'ordre, avant tout le reste du jeu.
## Ce script est le premier de la liste autoload et ne cite aucun autre script : ils seraient charges avant la mise a jour.
var faites := PackedStringArray()

func _init() -> void:
	if OS.has_feature("editor"): return
	var d := OS.get_executable_path().get_base_dir(); var l: Array = []
	for f in DirAccess.get_files_at(d): if f.begins_with("maj_") and f.ends_with(".pck"): l.append(f)
	l.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for f: String in l: if ProjectSettings.load_resource_pack(d.path_join(f)): faites.append(f); print("mise a jour chargee : ", f)
