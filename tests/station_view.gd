extends SceneTree
# Use a clean HOME and --stream-terrain --phone. Optional KADAVU_SHOTS folder.
var g
var errors=0
var folder=OS.get_environment("KADAVU_SHOTS")
func _initialize():run.call_deferred()
func check(ok,what):
 if not ok:
  errors+=1
  printerr("FAIL ",what)
 else:print("PASS ",what)

func shot(label):
 if folder=="" or DisplayServer.get_name()=="headless":return
 g.hud.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/"+label+".png")

func go(p):
 g.leave_vehicle(p)
 g.hero.root.position=p
 g.hero.root.show()
 g.update_camera(1.)
 g.update_prompt()
 g.update_goal()

func press(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 g._unhandled_input(e)

func run():
 root.disable_3d=true
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await process_frame
 g.test=true
 g.arrival.cancel(g)
 g.day=1
 g.mins=940.
 g.update_sky()
 await physics_frame
 root.disable_3d=false
 var s=g.incidents
 var p=s.station
 go(p.WALK)
 if g.stream_terrain:await g.survey.stream(g)
 var space=g.get_world_3d().direct_space_state
 var point=PhysicsPointQueryParameters3D.new()
 point.collision_mask=32|1
 var blocked=0
 var jump=0.
 var count=0
 for angle in [PI,0.,PI*.43,-PI*.43]:
  for slope in [.42,.02]:
   var prev=Vector3.ZERO
   for j in 202:
    var q=p.BASE+Vector3(.23,0.,-8.1+.04*j)
    g.actor.position=p._floor(g,q)
    g.pos=g.actor.position
    g.yaw=angle
    g.pitch=slope
    g.hero.root.position=g.pos
    g.hero.root.show()
    g.update_camera(1. if j==0 else .016)
    point.position=g.cam.position
    if not point.position.is_finite() or not space.intersect_point(point,1).is_empty():blocked+=1
    if j and angle in [PI,0.]:jump=maxf(jump,prev.distance_to(point.position))
    prev=point.position
    count+=1
 print(count," station lens samples, obstructed ",blocked," peak motion ",jump)
 check(blocked==0 and jump<.17,"station approach, eaves and interior")
 g.yaw=PI
 g.pitch=.04
 go(g.bazaar.sites.watches.point+Vector3(.36,0.,-.16))
 g.hero.root.rotation.y=g.yaw
 g.bazaar.tick(g)
 g.update_prompt()
 g.left=0.
 await shot("shop")
 g.yaw=.03
 g.pitch=.19
 go(p._floor(g,Vector3(-86.,0.,-9.4)))
 s.restore({"cases":[{"kind":"Pedestrian","x":-86.,"z":-9.4,"fee":16,"left":true}]})
 for i in 95:
  g.game_time+=1./30.
  s.tick(g,1./30.)
 g.yaw=PI
 g.pitch=.13
 go(p._floor(g,Vector3(-86.,0.,-9.4)))
 g.hero.root.rotation.y=g.yaw
 g.left=0.
 check(g.hud.atlas.nearby(s.alert()),"near patrol on live mini-map")
 await shot("compact")
 press(KEY_M)
 check(g.show_map,"M opens full map")
 await shot("map")
 press(KEY_M)
 check(not g.show_map,"M closes full map")
 g.yaw=0.
 g.pitch=.48
 s.warrant.arrest(g,s)
 s.custody_time=6.08
 s.cinematic(g,.04)
 g.update_prompt()
 g.update_goal()
 check(g.cam.position.z<g.pos.z and -g.cam.basis.z.z>.9 and g.hero.root.visible,"release facing the desk")
 await shot("release")
 g.left=0.
 g.yaw=PI-.42
 g.pitch=.09
 go(p._floor(g,Vector3(-85.68,.0,-2.49)))
 check(g.view_dist<.10 and not g.hero.root.visible,"eye height at police doorway")
 await shot("inside")
 g.yaw=0.
 g.pitch=.34
 g.hero.root.show()
 go(p._floor(g,Vector3(-86.,0.,-4.08)))
 check(g.cam.position.z< -2.42,"exit camera remains outside station")
 await shot("exit")
 print("Station and map checks ",errors," failures.")
 quit(1 if errors else 0)
