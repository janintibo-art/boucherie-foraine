class_name Prop
extends RigidBody3D
## Objet du decor : fige tant que rien ne le touche, puis soumis a la physique.
var kind := ""
var awake := false
var boom := false
var dead := false
var light: Light3D
var strings: Array = []
var by: Node            # voiture qui l'a envoye
var hot := 0.0          # temps pendant lequel il peut encore tuer
var fuse := -1.0
var world: World

func wake(v := Vector3.ZERO, who: Node = null) -> void:
	if who: by = who
	if awake or dead: return
	awake = true; hot = 4.0; add_to_group("projectile")
	freeze = false; sleeping = false
	contact_monitor = true; max_contacts_reported = 2
	if v != Vector3.ZERO: linear_velocity = v * 0.35
	world.forget(self)
	if light:
		var l := light; light = null
		var t := create_tween()
		for i in 4: t.tween_property(l, "light_energy", randf() * 2.0, 0.06)
		t.tween_property(l, "light_energy", 0.0, 0.1); t.tween_callback(l.queue_free)
		world.fx.sparks(global_position + global_basis.y * 4.2, Vector3.UP * 2.0, 26)
	for s in strings: if is_instance_valid(s): s.queue_free()
	strings.clear()

func _physics_process(dt: float) -> void:
	if not awake: return
	if hot > 0.0:
		hot -= dt; if hot <= 0.0: remove_from_group("projectile")
	if fuse > 0.0:
		fuse -= dt
		if fuse <= 0.0: explode()
	if global_position.y < -20.0: queue_free()

func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	for i in st.get_contact_count():
		var imp := st.get_contact_impulse(i).length()
		var o := st.get_contact_collider_object(i)
		if o is Prop and not o.awake and st.linear_velocity.length() > 2.5: o.wake.call_deferred(st.linear_velocity, by)
		if imp > mass * 3.0:
			if boom and imp > mass * 5.0 and fuse < 0.0: fuse = 0.02
			else: G.play("hit%d" % (randi() % 2) if kind != "caisse" and kind != "barriere" else ("wood" if kind == "caisse" else "hit1"), st.get_contact_collider_position(i), clampf(-14.0 + imp / mass, -16.0, -2.0), randf_range(0.85, 1.25), 0.09)

func explode() -> void:
	if dead: return
	dead = true
	world.explosion(global_position + Vector3.UP * 0.4, 9.0 if kind == "baril" else 7.5, 1.0, by)
	queue_free()
