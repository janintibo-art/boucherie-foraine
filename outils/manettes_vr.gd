extends SceneTree
## fabrique res://openxr_action_map.tres : toutes les manettes VR courantes, sans les chemins refuses par les anciens pilotes
const L := "/user/hand/left"
const R := "/user/hand/right"
var A := {}
func act(n: String, t: int, nom: String) -> OpenXRAction:
	var a := OpenXRAction.new(); a.resource_name = n; a.localized_name = nom; a.set("action_type", t); a.toplevel_paths = PackedStringArray([L, R]); A[n] = a; return a
func prof(m: OpenXRActionMap, path: String, b: Array) -> void:
	var p := OpenXRInteractionProfile.new(); p.interaction_profile_path = path; var l := []
	for x in b + [["default_pose", "input/aim/pose"], ["aim_pose", "input/aim/pose"], ["grip_pose", "input/grip/pose"], ["haptic", "output/haptic"]]:
		var cotes: Array = [L, R] if x.size() < 3 else [L if x[2] == "g" else R]
		for c in cotes:
			var q := OpenXRIPBinding.new(); q.action = A[x[0]]; q.binding_path = c + "/" + x[1]; l.append(q)
	p.bindings = l; m.add_interaction_profile(p)
func _init() -> void:
	var F := OpenXRAction.OPENXR_ACTION_FLOAT; var B := OpenXRAction.OPENXR_ACTION_BOOL; var V := OpenXRAction.OPENXR_ACTION_VECTOR2; var P := OpenXRAction.OPENXR_ACTION_POSE; var H: int = 4
	var m := OpenXRActionMap.new(); var s := OpenXRActionSet.new(); s.resource_name = "godot"; s.localized_name = "Boucherie Foraine"; s.priority = 0
	for a in [["trigger", F, "Gâchette"], ["trigger_click", B, "Gâchette (clic)"], ["grip", F, "Poignée"], ["grip_click", B, "Poignée (clic)"], ["primary", V, "Stick"], ["primary_click", B, "Stick (clic)"], ["menu_button", B, "Menu"], ["ax_button", B, "Bouton A ou X"], ["by_button", B, "Bouton B ou Y"], ["default_pose", P, "Position"], ["aim_pose", P, "Visée"], ["grip_pose", P, "Main"], ["haptic", H, "Vibration"]]: s.add_action(act(a[0], a[1], a[2]))
	m.add_action_set(s)
	var tr := [["trigger", "input/trigger/value"], ["trigger_click", "input/trigger/value"]]
	var sq := [["grip", "input/squeeze/value"], ["grip_click", "input/squeeze/value"]]
	var sc := [["grip", "input/squeeze/click"], ["grip_click", "input/squeeze/click"]]
	var st := [["primary", "input/thumbstick"], ["primary_click", "input/thumbstick/click"]]
	var xy := [["ax_button", "input/x/click", "g"], ["by_button", "input/y/click", "g"], ["ax_button", "input/a/click", "d"], ["by_button", "input/b/click", "d"]]
	var mg := [["menu_button", "input/menu/click", "g"]]
	prof(m, "/interaction_profiles/khr/simple_controller", [["trigger", "input/select/click"], ["trigger_click", "input/select/click"], ["menu_button", "input/menu/click"]])
	prof(m, "/interaction_profiles/khr/generic_controller", tr + sq + st + [["ax_button", "input/primary/click"], ["by_button", "input/secondary/click"]])
	prof(m, "/interaction_profiles/oculus/touch_controller", tr + sq + st + xy + mg)
	prof(m, "/interaction_profiles/bytedance/pico4_controller", tr + sq + st + xy + mg)
	prof(m, "/interaction_profiles/bytedance/pico_neo3_controller", tr + sq + st + xy + mg)
	prof(m, "/interaction_profiles/valve/index_controller", tr + sq + st + [["ax_button", "input/a/click"], ["by_button", "input/b/click"], ["menu_button", "input/trackpad/force", "g"]])
	prof(m, "/interaction_profiles/htc/vive_controller", tr + sc + [["primary", "input/trackpad"], ["ax_button", "input/trackpad/click"], ["menu_button", "input/menu/click", "g"], ["by_button", "input/menu/click", "d"]])
	prof(m, "/interaction_profiles/microsoft/motion_controller", tr + sc + st + [["ax_button", "input/trackpad/click"], ["menu_button", "input/menu/click", "g"], ["by_button", "input/menu/click", "d"]])
	prof(m, "/interaction_profiles/samsung/odyssey_controller", tr + sc + st + [["ax_button", "input/trackpad/click"], ["menu_button", "input/menu/click", "g"], ["by_button", "input/menu/click", "d"]])
	prof(m, "/interaction_profiles/hp/mixed_reality_controller", tr + sq + st + xy + [["menu_button", "input/menu/click"]])
	prof(m, "/interaction_profiles/htc/vive_cosmos_controller", tr + sc + st + xy + mg)
	prof(m, "/interaction_profiles/htc/vive_focus3_controller", tr + sq + st + xy + mg)
	print("sauve ", ResourceSaver.save(m, "res://openxr_action_map.tres"), " profils ", m.get_interaction_profile_count()); quit()
