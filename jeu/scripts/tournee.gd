extends RefCounted
## Championnat : douze courses en quatre etapes, de plus en plus dures. Un boss ferme chaque etape : le detruire suffit pour gagner son vehicule.
## La progression est dans la sauvegarde : tournee (courses gagnees), gagnes (vehicules de boss), tournees (championnats finis, chacun rend le suivant plus dur).
const ETAPES := ["LA FOIRE", "LA VILLE", "LA DERNIÈRE TOURNÉE", "LA CUISINE"]
## n : adversaires (sans le boss) ; envie : ardeur a attaquer ; dur : resistance des adversaires, plus faible quand personne d'autre que le joueur ne les abime ; force : mal qu'ils font ; kit : evolutions en plus ; haine : preference pour le joueur ; clan : ils ne se battent pas entre eux
const COURSES := [
	{"nom": "TOUR DE CHAUFFE", "txt": "Trois adversaires un peu rouillés. De quoi se faire la main.", "circuit": 0, "amb": "", "n": 3, "envie": 0.7, "dur": 0.75, "force": 0.75, "kit": -2, "prime": 3000},
	{"nom": "PURÉE DE POIS", "txt": "On n'y voit pas à trente mètres. Eux non plus.", "circuit": 0, "amb": "puree", "n": 4, "envie": 0.85, "dur": 0.85, "force": 0.85, "kit": -1, "prime": 4000},
	{"nom": "LE RAMASSAGE", "txt": "Le bus prend son élan et te fonce dessus. Détruis-le, il est à toi.", "circuit": 0, "amb": "soufre", "n": 2, "envie": 1.0, "dur": 0.55, "force": 0.9, "kit": -1, "clan": true, "boss": "bus", "prime": 8000},
	{"nom": "HEURE DE POINTE", "txt": "Cinq adversaires, et tout le monde sur les trottoirs.", "circuit": 1, "amb": "", "n": 5, "envie": 1.0, "dur": 1.0, "force": 0.95, "kit": 0, "foule": 1.35, "prime": 6000},
	{"nom": "PANNE DE COURANT", "txt": "Plus un néon dans la ville. Il reste tes phares.", "circuit": 1, "amb": "panne", "n": 5, "envie": 1.1, "dur": 1.05, "force": 1.0, "kit": 1, "prime": 7000},
	{"nom": "JOUR DES POUBELLES", "txt": "L'éboueur lance des sacs piégés. Détruis-le, il est à toi.", "circuit": 1, "amb": "acide", "n": 3, "envie": 1.1, "dur": 0.6, "force": 1.0, "kit": 1, "clan": true, "boss": "eboueur", "prime": 14000},
	{"nom": "LUNE DE SANG", "txt": "Cette nuit, ils ont tous choisi la même proie : toi.", "circuit": 0, "amb": "sang", "n": 5, "envie": 1.3, "dur": 1.0, "force": 1.0, "kit": 1, "haine": 30.0, "prime": 10000},
	{"nom": "DÉLUGE", "txt": "L'orage est sur la ville. La route glisse, la foudre éclaire.", "circuit": 1, "amb": "deluge", "n": 5, "envie": 1.25, "dur": 1.2, "force": 1.1, "kit": 2, "prime": 12000},
	{"nom": "LE DERNIER DÉPANNAGE", "txt": "Il t'accroche avec son câble et répare sa propre tôle. Détruis-le, il est à toi.", "circuit": 0, "amb": "aube", "n": 3, "envie": 1.2, "dur": 0.7, "force": 1.1, "kit": 2, "clan": true, "boss": "depanneur", "prime": 30000},
	{"nom": "COUP DE FEU", "txt": "Toute la brigade est sur le plan de travail, et le chef aussi.", "circuit": 2, "amb": "", "n": 5, "envie": 1.25, "dur": 1.15, "force": 1.1, "kit": 2, "foule": 1.35, "prime": 16000},
	{"nom": "CHAMBRE FROIDE", "txt": "Le frigo est resté ouvert. Toute la cuisine a gelé, et ça glisse.", "circuit": 2, "amb": "givre", "n": 5, "envie": 1.3, "dur": 1.2, "force": 1.15, "kit": 2, "prime": 18000},
	{"nom": "BAIN DE FRITURE", "txt": "La Friteuse arrose la route d'huile bouillante. Détruis-la, elle est à toi.", "circuit": 2, "amb": "brule", "n": 3, "envie": 1.25, "dur": 0.75, "force": 1.15, "kit": 3, "clan": true, "boss": "friteuse", "prime": 45000}]
const KITS := {"bus": {"plaques": 1}, "eboueur": {"plaques": 2, "bloc": 1}, "depanneur": {"lames": 3, "bloc": 2}, "friteuse": {"plaques": 2, "bloc": 2}} ## evolutions montees sur les boss

## la course en cours, vide en course libre
static func course() -> Dictionary: return COURSES[G.course] if G.course >= 0 else {}
static func faites() -> int: return clampi(int(G.cfg.tournee), 0, COURSES.size())
static func ouverte(k: int) -> bool: return k <= faites() and k < COURSES.size()
static func a_moi(v: String) -> bool: return G.CARS.find(v) < G.BASE or v in G.cfg.gagnes
static func ou(v: String) -> int: ## la course ou l'on gagne ce vehicule
	for k in COURSES.size(): if COURSES[k].get("boss", "") == v: return k
	return -1
static func tour_k() -> float: return 1.0 + 0.20 * mini(int(G.cfg.tournees), 5)
static func gagne_vehicule(v: String) -> bool:
	if a_moi(v): return false
	G.cfg.gagnes.append(v); return true
## course gagnee : vrai si le championnat avance
static func gagnee() -> bool:
	if G.course != faites(): return false
	G.cfg.tournee = faites() + 1; if faites() == COURSES.size(): G.cfg.tournees += 1
	return true

# ------------------------------------------------------------------ ambiances
## ciel : teinte ; horizon : lueur au ras du sol ; brume : couleur et epaisseur ; vol : epaisseur de la brume eclairee ; amb : lumiere d'ambiance ; lune : couleur, force, direction ; courant : force des neons et des lampes
const AMB := {
	"puree": {"ciel": Color(0.55, 0.55, 0.62), "brume": Color(0.105, 0.095, 0.120), "ep": 0.030, "vol": 0.026, "amb": Color(0.33, 0.31, 0.42), "etoiles": 0.0},
	"soufre": {"ciel": Color(1.35, 1.75, 0.45), "horizon": Color(0.20, 0.17, 0.02), "brume": Color(0.150, 0.140, 0.026), "ep": 0.0085, "vol": 0.011, "amb": Color(0.40, 0.38, 0.17), "lune": Color(0.95, 0.90, 0.45), "disque": Color(1.5, 1.4, 0.5), "etoiles": 0.3},
	"panne": {"ciel": Color(0.30, 0.38, 0.55), "brume": Color(0.012, 0.016, 0.030), "ep": 0.0060, "vol": 0.008, "amb": Color(0.13, 0.17, 0.29), "lune": Color(0.50, 0.66, 1.0), "force": 0.85, "courant": 0.035},
	"acide": {"ciel": Color(0.45, 1.55, 0.50), "brume": Color(0.030, 0.120, 0.035), "ep": 0.0090, "vol": 0.016, "amb": Color(0.18, 0.38, 0.22), "lune": Color(0.55, 1.0, 0.55), "pluie": Color(0.35, 1.0, 0.25)},
	"sang": {"ciel": Color(1.7, 0.30, 0.30), "horizon": Color(0.17, 0.006, 0.006), "brume": Color(0.095, 0.008, 0.012), "ep": 0.0055, "vol": 0.010, "amb": Color(0.46, 0.15, 0.19), "lune": Color(1.0, 0.22, 0.16), "force": 1.25, "disque": Color(0.50, 0.018, 0.010), "taille": 3.2, "etoiles": 0.5},
	"deluge": {"ciel": Color(0.62, 0.70, 0.95), "brume": Color(0.060, 0.065, 0.120), "ep": 0.0125, "vol": 0.020, "amb": Color(0.20, 0.25, 0.42), "pluie": Color(0.62, 0.74, 0.95), "averse": 1.6, "orage": 0.28, "adherence": 0.86},
	"aube": {"ciel": Color(1.8, 1.6, 2.6), "horizon": Color(0.80, 0.24, 0.06), "brume": Color(0.22, 0.105, 0.075), "ep": 0.0042, "vol": 0.0085, "amb": Color(0.62, 0.50, 0.66), "lune": Color(1.0, 0.60, 0.32), "force": 1.7, "dir": Vector3(-0.62, 0.17, -0.77), "disque": Color(3.6, 1.7, 0.55), "taille": 2.0, "etoiles": 0.0},
	"givre": {"ciel": Color(0.35, 0.75, 1.5), "brume": Color(0.055, 0.080, 0.115), "ep": 0.0032, "vol": 0.0060, "amb": Color(0.30, 0.42, 0.62), "lune": Color(0.62, 0.82, 1.0), "force": 0.95, "courant": 0.45, "adherence": 0.78},
	"brule": {"ciel": Color(1.4, 0.75, 0.45), "brume": Color(0.105, 0.040, 0.016), "ep": 0.0022, "vol": 0.0036, "amb": Color(0.52, 0.34, 0.26), "lune": Color(1.0, 0.60, 0.34), "force": 1.05}}

static func amb() -> Dictionary: return AMB.get(course().get("amb", ""), {})
## appele apres la construction du decor, et a chaque changement de qualite
static func ambiance(w: World, tout := true) -> void:
	var a := amb(); var e := w.env
	if tout: _courant(w, a.get("courant", 1.0))
	if a.is_empty(): return
	e.fog_light_color = a.brume; e.fog_density = a.ep; e.ambient_light_color = a.amb; e.volumetric_fog_density = a.vol
	var g: float = maxf(a.brume.r, maxf(a.brume.g, a.brume.b)); e.volumetric_fog_albedo = Color(0.62, 0.62, 0.66).lerp(Color(a.brume.r, a.brume.g, a.brume.b) / g, 0.45); e.volumetric_fog_emission = a.brume * 0.16
	if not tout: return
	var m := e.sky.sky_material as ShaderMaterial; m.set_shader_parameter("teinte", Vector3(a.ciel.r, a.ciel.g, a.ciel.b))
	var h: Color = a.get("horizon", Color.BLACK); m.set_shader_parameter("horizon", Vector3(h.r, h.g, h.b))
	m.set_shader_parameter("etoiles", a.get("etoiles", 1.0)); m.set_shader_parameter("taille", a.get("taille", 1.0)); if a.has("disque"): m.set_shader_parameter("disque", Vector3(a.disque.r, a.disque.g, a.disque.b))
	if a.has("lune"): w.moon.light_color = a.lune
	if a.has("force"): w.moon.light_energy = a.force
	if a.has("dir"): var d: Vector3 = a.dir.normalized(); m.set_shader_parameter("moon", d); w.moon.look_at_from_position(d * 50.0, Vector3.ZERO)
	w.adherence = a.get("adherence", 1.0); w.lune_k = w.moon.light_energy
	if "gouttes" in w:
		for q: ShaderMaterial in w.gouttes: if a.has("pluie"): q.set_shader_parameter("couleur", Vector3(a.pluie.r, a.pluie.g, a.pluie.b)); q.set_shader_parameter("force", a.get("averse", 1.0))
		w.orage_k = a.get("orage", 1.0)

## coupure de courant : les neons, les enseignes, les fenetres et les lampes baissent ensemble. Les matieres sont gardees d'une course a l'autre, donc on remet aussi le courant.
static var _coupe := false
static func _courant(w: World, k: float) -> void:
	if k == 1.0 and not _coupe: return
	_coupe = k != 1.0; var vus := {}
	for l: Light3D in w.lights: if is_instance_valid(l): l.light_energy *= k * 2.0; l.visible = randf() < 0.4
	for n: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
		var L: Array = [n.material_override]; var me: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if me: for i in me.get_surface_count(): L.append(me.surface_get_material(i)); if n is MeshInstance3D: L.append(n.get_surface_override_material(i))
		for m in L: if m is ShaderMaterial and not vus.has(m): vus[m] = true; m.set_shader_parameter("courant", k)
