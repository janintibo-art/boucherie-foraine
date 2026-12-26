## outil interne : textures non compressees, bien plus rapides sur le rendu logiciel
static func tex() -> void:
	for f in DirAccess.get_files_at("res://assets/tex"):
		if not f.ends_with(".png"): continue
		var i := Image.load_from_file(ProjectSettings.globalize_path("res://assets/tex/") + f); i.generate_mipmaps(f.ends_with("_n.png")); G._tex[f.get_basename()] = ImageTexture.create_from_image(i)
