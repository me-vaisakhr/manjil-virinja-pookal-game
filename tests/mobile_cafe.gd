extends SceneTree
func _initialize():go.call_deferred()
func go():
 Engine.physics_ticks_per_second=30
 Engine.max_physics_steps_per_frame=2
 var g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 l.phone=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 load("res://cafe_checks.gd").new().run(g)
 load("res://chaya_checks.gd").run(g)
 quit()
