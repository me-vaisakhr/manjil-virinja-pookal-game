# Fixed 30 Hz action replay for Phase 9 and Phase 10 PCKs. Use --fixed-fps 30
# so CharacterBody3D.move_and_slide uses the same step as the paddle and pose.
extends SceneTree
const DT=1./30.
const LENGTH={"jump":108,"swim":96,"wake":116,"turn":126,"bow":78}
const STILLS={"jump":[29,44,47,50,53,57,61,69,78,94,107],"swim":[4,15,22,32,49,61,73,88],
 "wake":[0,15,28,44,59,76,88,102,115],"turn":[0,20,36,47,61,75,92,110,125],"bow":[3,14,28,38,45,53,61,72]}
var folder:String
var g
func _initialize():
 Engine.physics_ticks_per_second=30
 run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
 folder=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 root.msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.phone=args.has("--phone")
 if lod.phone:lod.preferences={"mode":"smooth","scale":65,"distance":80,"shadows":false,"adaptive":true}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.hud.hide()
 g.muted=true
 g.day=1
 g.mins=725.
 g.update_sky()
 g.hero.root.show()
 g.road_life.rng.seed=2412
 g.road_life.paint(g,g.canoe.get_node("Canoe"),"canoe")
 lod.web_budget(g,false)
 await process_frame
 for key in LENGTH:
  if key not in args:continue
  g.water_clock=13.25
  g.river_run=g.water_clock*.43
  g.game_time=13.25
  g.leave_vehicle(Vector3(28.75,g.DECK+.02,-7.73))
  g.swimming.strokes.phase=0.
  g.swimming.strokes.pace=0.
  g.damage.effects.clear()
  if g.get("disturbance")!=null:g.disturbance.reset(g)
  g.tie_to(0)
  g.hero.root.rotation=Vector3.ZERO
  g.hero.root.visible=true
  g.pos=g.actor.position
  var foot=key=="jump" or key=="swim"
  var warm=0
  if key=="jump":
   if not g.swimming.jump(g):
    printerr("Jump blocked")
    quit(1)
    return
  elif key=="swim":
   g.leave_vehicle(Vector3(30.,-1.49,23.))
   g.swimming.after_move(g,g.actor.position)
   g.swimming.entered=false
   g.yaw=0.
   warm=37
  else:
   g.mode="boat"
   g.heading=0.
   g.canoe.position=Vector3(28.6,-.08,39.)
   g.actor.position=g.canoe.position+Vector3.UP*.33
   g.speed=0.
   g.stroke_phase=0.
   g.previous_blade=-1.
   g.blade_wet=false
   g.boat_blade.visible=true
   warm=95
  for j in range(-warm,LENGTH[key]):
   g.game_time+=DT
   g.update_life(DT)
   if foot:
    g.on_foot(DT,Vector2(0.,1.) if key=="swim" else Vector2.ZERO,true)
   else:
    var steer=-.42 if key=="turn" and j>=3 and j<36 else 0.
    var brake=key=="turn" and j>=44
    g.paddle_step(DT,Vector2(steer,1.) if not brake else Vector2.ZERO,brake)
   g.pos=g.actor.position
   g.hero.root.position=g.pos
   g.pose(g.hero,DT,0. if foot else g.speed,0 if foot else 2)
   if foot:g.swimming.animate(g,DT)
   else:
    g.paddle_pose()
    g.blade_contact(DT)
   g.finish_clothes(g.hero)
   if foot and g.swimming.plunge>=.52:print("Entry ",key," ",j," ",g.pos)
   camera(key,j)
   g.damage.effects.tick(g,DT)
   if j<0:continue
   if j%15==0:print("Frame ",key," ",j," ",g.pos," speed ",g.speed)
   if not args.has("--video") and j not in STILLS[key]:continue
   lod.select_meshes(g)
   g.contact_light.update(g)
   if j==0 or not args.has("--video"):
    await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   if root.get_texture().get_image().save_png(folder.path_join("%s-%03d.png"%[key,j]))!=OK:
    quit(1)
    return
  print("Recorded ",key)
 quit()

func camera(key,j):
 var p=g.pos
 g.cam.fov=52.
 var aim=Vector3(28.75,.05,-2.04)
 match key:
  "jump":
   var t=smoothstep(20.,53.,float(j))
   g.cam.position=Vector3(35.,3.47,1.9).lerp(Vector3(32.45,1.63,.29),t)
   aim=Vector3(28.75,3.53,-5.47).lerp(aim,t)
  "swim":
   g.cam.position=Vector3(p.x+1.85,1.55,p.z-2.31)
   aim=Vector3(p.x,-.14,p.z+.16)
  "wake":
   g.cam.position=Vector3(p.x+3.13,4.23,p.z+8.51)
   aim=Vector3(p.x,-.17,p.z+2.02)
  "turn":
   g.cam.position=Vector3(28.8,10.9,p.z+4.1)
   aim=Vector3(28.8,-.2,p.z+1.44)
  "bow":
   g.cam.position=Vector3(p.x+4.15,1.36,p.z-4.71)
   aim=Vector3(p.x,.32,p.z-.1)
 g.cam.look_at(aim)
