extends SceneTree
# Matched roadside and riverside views. Both packs run the real bench interaction.
const Identity=preload("res://identity.gd")
const DT=1./48.
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 seed(4866)
 var g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.hud.hide()
 g.muted=true
 g.day=1
 g.mins=565.
 g.game_time=12.
 g.water_clock=12.
 g.update_sky()
 for m in g.cast:m.root.hide()
 g.bicycle.hide()
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.cam.far=35.
 for id in ["bench","grower","river"]:
  if "--only" in args and not id in args:continue
  var p=Identity.preset(7)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  g.hero.root.hide()
  g.hero=m
  m.avatar=true
  m.phase=.31
  var h=m.root.scale.x
  var v=preload("res://route12.gd").bench(g,0)
  var place=Vector3(-3.67,0.,9.55)
  place.y=g.surface_height(place.x,place.z)
  var start=v+Vector3(.81,0.,0.)
  start.y=g.surface_height(start.x,start.z)
  g.leave_vehicle(start)
  m.root.rotation.y=-PI/2
  var work=preload("res://family_work.gd").new()
  var job={"m":m,"task":"Working","trip":{"job":"Plantain grower"},"seed":0.,"greet":0.}
  if id=="river":
   m.root.rotation.y=0.
   g.leave_vehicle(Vector3(30.,-1.49,23.))
   g.swimming.after_move(g,g.actor.position)
   g.swimming.entered=false
   g.yaw=0.
  for i in range(-66 if id=="river" else -8,200 if id=="grower" else 144):
   var t=i*DT
   var aim=v+Vector3(.41,.887,0.)
   var view=Vector3(2.43,.44,-3.03)
   if id=="bench":
    if i==12:g.sit_down(v)
    if i==86:g.interact()
    g.pos=g.actor.position
    m.root.position=g.pos
    g.pose(m,DT,0.,2 if g.mode=="sit" else 0)
    g.commons.tick(g,DT)
   elif id=="grower":
    m.root.position=place
    m.root.rotation.y=0.
    g.pose(m,DT,0.)
    work.pose(g,job,DT,(t-fposmod(p.seed,61.)*.174)/(.96+.018*(p.seed%7)))
    aim=place+Vector3(0.,.835,-.24)*h
    view=Vector3(2.34,.21,-1.18)
   else:
    g.on_foot(DT,Vector2(0.,1.),true)
    g.pos=g.actor.position
    m.root.position=g.pos
    g.pose(m,DT,0.)
    g.swimming.animate(g,DT)
    aim=g.pos+Vector3(0.,-.18-g.pos.y,.14)
    view=Vector3(1.93,.94,-1.44)
   g.finish_clothes(m)
   if i<0 or i%2:continue
   var n=i/2
   if "--preview" in args and n not in [0,14,25,43,53,68]:continue
   g.cam.fov=rad_to_deg(2.*atan((.89 if id=="river" else (1.166 if id=="bench" else 1.02))/view.length()))
   g.cam.position=aim+view
   g.cam.look_at(aim)
   await process_frame
   await RenderingServer.frame_post_draw
   var file=args[0].path_join("%s-%03d.png"%[id,n])
   if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
  m.root.hide()
  print("CAPTURE ",id, " speed ",g.speed)
 quit()
