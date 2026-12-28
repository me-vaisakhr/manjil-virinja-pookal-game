extends SceneTree
# Use the village's own soil, render settings, rigs and shared contact batch.
var checks=0
var errors=0

func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.arrival.active=false
 g.muted=true
 g.mode="foot"
 g.atmosphere.set_compact(true)
 g.sun.shadow_enabled=false
 var batch=g.contact_light
 var render=batch.animals
 var place=Vector3(4.75,g.surface_height(4.75,10.66),10.66)
 var dog=g.village_dog.rig
 for r in g.fauna.herd:r.root.hide()
 for b in g.wildlife.village.flock:b.body.hide()
 for b in g.egret_flock:b.body.hide()
 dog.root.show()
 dog.root.position=place
 g.canine.position=place
 dog.pose(g,0.,12.,0.,"stand",0.,0.,false)
 g.cam.position=place+Vector3(0.,.8,-2.)
 g.cam.look_at(place+Vector3.UP*.4)
 batch.update(g)
 check(batch.budget==64 and render.contact_count==5,"one body and four grounded paw shadows on compact")
 check(render.materials.size()==3,"shared materials")
 var paw=dog.legs[0].paw
 paw.position.y+=.5
 batch.update(g)
 check(render.contact_count==4,"raised paw releases shadow")
 paw.position.y-=.5
 dog.root.hide()
 var b=g.wildlife.village.flock[0]
 b.body.show()
 b.wire=false
 b.flight=0.
 b.body.position=place+Vector3.UP*b.feet
 batch.update(g)
 check(render.contact_count==1,"small grounded bird receives one mark")
 check(b.torso.material_override==render.materials[1],"feathers get their own shader")
 b.wire=true
 batch.update(g)
 check(render.contact_count==0,"no mark beneath perched bird")
 b.wire=false
 b.flight=1.
 batch.update(g)
 check(render.contact_count==0,"no mark beneath flying bird")
 g.weather_amount=.66
 g.atmosphere.cloud=.88
 g.atmosphere.daylight=.22
 g.cam.position=place+Vector3(0.,2.,-120.)
 g.cam.look_at(place)
 dog.root.show()
 batch.update(g)
 check(render.contact_count==0,"no marks far from camera")
 check(render.birds.far_count==1 and b.a9_bird.proxy.material_override==render.materials[1],"distant bird retains the same material")
 check(render.mammals.is_far(dog.root) and render.mammals.entries[dog.root].proxy.material_override==render.materials[0],"distant dog retains the same material")
 for mat in render.materials:
  check(is_equal_approx(mat.get_shader_parameter("wetness"),.66) and is_equal_approx(mat.get_shader_parameter("daylight"),.22) and is_equal_approx(mat.get_shader_parameter("overcast"),.88),"shared weather response")
 g.cam.position=place+Vector3(0.,.8,-2.)
 g.cam.look_at(place)
 batch.update(g)
 check(render.birds.far_count==0 and not render.mammals.is_far(dog.root),"smooth return to full detail")
 var added=MeshInstance3D.new()
 added.mesh=BoxMesh.new()
 var custom=StandardMaterial3D.new()
 custom.vertex_color_use_as_albedo=true
 added.material_override=custom
 var actor=Node3D.new()
 actor.add_child(added)
 render._coat(actor,0)
 check(added.material_override==custom,"preserves authored materials")
 actor.free()
 print("A9 lighting ",checks-errors," passed, ",errors," failed")
 quit(int(errors>0))
