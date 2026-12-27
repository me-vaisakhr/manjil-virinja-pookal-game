extends SceneTree

var checks=0
var errors=0

func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",label)

func key(g,code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 g.cinema.handle(g,e)
 g.cinema.tick(g,1./60.)

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.muted=true
 g.arrival.active=false
 g.mode="foot"
 g.actor.position=Vector3(4.9,g.surface_height(4.9,10.7),10.7)
 g.pos=g.actor.position
 g.cam.position=g.actor.position+Vector3(0,2.1,4.)
 g.cam.look_at(g.actor.position+Vector3.UP*1.13)
 var c=g.cinema
 var f=c.focus
 var old=g.cam.global_transform
 var old_fov=g.cam.fov
 var start=g.mins
 var screen=g.distance_lod
 for r in g.fauna.herd:r.root.hide()
 for b in g.wildlife.village.flock:b.body.hide()
 var dog=g.village_dog.rig
 dog.root.hide()
 check(f.panel==null,"no depth pass during ordinary play")
 check(c.begin(g),"Director starts")
 if "phone" in screen:screen.phone=false
 g.atmosphere.set_compact(false)
 key(g,KEY_F)
 check(f.notice!="" and f.panel==null and f.target.is_empty(),"empty view has a hint without a depth pass")
 var cat=g.fauna.herd[0]
 cat.root.position=g.pos+Vector3(0.,0.,-2.)
 cat.root.show()
 dog.root.position=g.pos+Vector3(0.,0.,-3.5)
 dog.root.show()
 check(f.nearest(g).get("node")==cat.root,"nearer cat selected")
 var bird=g.wildlife.village.flock[0].body
 bird.position=g.pos+Vector3(0.,.17,-1.25)
 bird.show()
 check(f.nearest(g).get("node")==bird,"nearer bird selected")
 bird.hide()
 cat.root.hide()
 check(f.nearest(g).get("node")==dog.root,"hidden animals skipped")
 g.atmosphere.set_compact(true)
 key(g,KEY_F)
 check(f.panel==null and f.target.is_empty(),"compact leaves camera unchanged")
 g.atmosphere.set_compact(false)
 if "phone" in screen:
  screen.phone=true
  key(g,KEY_F)
  check(f.panel==null and f.target.is_empty(),"phone has no extra pass")
  screen.phone=false
 var anchor=c.pivot
 var before=c.radius
 g.cam.position+=Vector3.BACK*70.
 dog.form.detail(g.cam,dog.root)
 check(not dog.form.near,"dog entered the distant head level")
 g.cam.global_transform=old
 key(g,KEY_F)
 check(dog.form.near,"paused zoom restores the detailed head")
 check(f.target.get("node")==dog.root and c.pivot.distance_to(dog.spine.global_position)<.3,"dog portrait framed")
 check(is_instance_valid(f.panel) and f.panel.visible,"lens mounted")
 if is_instance_valid(f.panel):
  check(f.material.get_shader_parameter("sharp_until")>c.actual_radius,"near plane preserves the animal")
  var old_panel=f.panel
  key(g,KEY_H)
  check(not f.label.visible and f.panel==old_panel,"guide can hide without a new pass")
  key(g,KEY_H)
 key(g,KEY_F)
 check(f.panel==null and c.pivot==anchor and is_equal_approx(c.radius,before),"second press restores previous orbit")
 cat.root.show()
 key(g,KEY_F)
 check(f.target.get("node")==cat.root and is_instance_valid(f.panel),"cat portrait")
 g.atmosphere.set_compact(true)
 c.tick(g,1./60.)
 check(f.panel==null and c.pivot==anchor,"automatic fallback tears down focus")
 g.atmosphere.set_compact(false)
 key(g,KEY_F)
 c.finish(g)
 check(f.panel==null and f.target.is_empty() and not c.layer.visible,"no leftover lens")
 check(g.cam.global_transform.is_equal_approx(old) and is_equal_approx(g.cam.fov,old_fov),"game camera restored")
 check(g.mins==start,"village time preserved")
 print("A9 focus ",checks-errors," passed, ",errors," failed")
 quit(int(errors>0))
