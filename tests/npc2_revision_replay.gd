extends SceneTree
# Run this same external replay against each main pack. Cameras, poses,
# daylight, costume, identity and frame selection are locked to the script.
const Identity=preload("res://identity.gd")
const DT=1./48.
const SHOTS=[
 ["bend",3,Vector3(.97,1.23,-.66),Vector3(.15,1.13,-.105),.708],
 ["stride",11,Vector3(1.15,1.09,-2.44),Vector3(0.,.859,0.),1.975],
 ["calf",3,Vector3(1.29,.452,-.74),Vector3(.01,.322,-.027),.746],
 ["shirt",0,Vector3(.46,1.31,-1.6),Vector3(.02,1.201,-.065),1.16],
 ["shield",0,Vector3(-.70,1.427,-1.91),Vector3(-.06,1.219,-.065),1.152],
 ["sari",2,Vector3(.62,1.29,-1.75),Vector3(.03,1.153,-.06),1.22],
 ["school",13,Vector3(.79,1.06,-2.28),Vector3(0.,.853,0.),1.96]]
var g
var out
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 seed(4866)
 g=load("res://village.tscn").instantiate()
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
 var home=Vector3(-4.1,0.,8.1)
 for take in SHOTS:
  var id=take[0]
  if "--only" in args and not id in args:continue
  var p=Identity.preset(take[1])
  var m=g.person(home,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  m.phase=.31
  var walking=id in ["stride","calf","school"]
  var h=m.root.scale.x
  var view=take[2]-take[3]
  g.cam.fov=rad_to_deg(2.*atan(.5*take[4]/view.length()))
  var rain=preload("res://rain_reaction.gd").new()
  var count=32 if id not in ["sari","school"] else 1
  for i in range(-24,96):
   var t=maxi(0,i)*DT
   var f=.5-.5*cos(TAU*t/2.)
   var at=home
   if walking:at.z+=1.16-float(i)*DT*1.16
   at.y=g.surface_height(at.x,at.z)+.01
   m.root.position=at
   rain.clear_pose()
   g.pose(m,DT,1.16 if walking else 0.)
   if not walking and id!="shield":
    g.grasp(m,1,m.root.to_global(Vector3(.33-.048*f,.776+.556*f,-.205-.056*f)),1.)
   g.finish_clothes(m)
   # The gameplay rain animation is layered in _process, after clothing.
   if id=="shield":rain._shield(g,m,t,1.)
   if i<0 or i%3!=0:continue
   if "--preview" in args and i not in [0,48]:continue
   if count==1 and i!=48:continue
   g.cam.position=at+take[2]*h
   g.cam.look_at(at+take[3]*h)
   await process_frame
   await RenderingServer.frame_post_draw
   var file=out.path_join("%s-%03d.png"%[id,i/3])
   var pic=root.get_texture().get_image()
   if pic.save_png(file)!=OK:quit(1);return
  m.root.hide()
  print("CAPTURE ",id," ",Time.get_ticks_msec())
 quit()
