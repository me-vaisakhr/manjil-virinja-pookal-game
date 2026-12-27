extends SceneTree
# Controlled comparison in the village. Original walk, seat and reach
# solvers drive the same joints on both packs; no synthetic imagery.
const Identity=preload("res://identity.gd")
const DT=1./24.
var g
var out
func _initialize():run.call_deferred()
func shot(name,m,camera,target,mode):
 var h=m.root.scale.x
 g.cam.position=m.root.position+camera*h
 g.cam.look_at(m.root.position+target*h)
 for i in 48:
  var t=i*DT
  if mode=="walk":
   g.pose(m,DT,1.31)
  elif mode=="reach":
   g.pose(m,DT,0.)
   var f=.5-.5*cos(TAU*t/2.)
   g.grasp(m,1,m.root.to_global(Vector3(.28,1.02+.35*f,-.18-.16*f)),1.)
  elif mode=="seat":
   g.pose(m,DT,0.,2)
   g.rest_lap(m,1.)
  g.finish_clothes(m)
  if i%4==0:
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(out.path_join("%s-%03d.png"%[name,i]))
 print("CAPTURE ",name)
func run():
 out=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(out)
 root.msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.hud.hide()
 g.muted=true
 g.day=1
 g.mins=580.
 g.game_time=12.
 g.water_clock=12.
 g.update_sky()
 for m in g.cast:m.root.hide()
 g.bicycle.hide()
 var at=Vector3(-4.1,0.,8.1)
 at.y=g.surface_height(at.x,at.z)+.012
 for entry in [["reach",0,Vector3(1.05,1.32,-1.36),Vector3(.08,1.11,0.),"reach"],["walk",13,Vector3(.95,1.02,-1.63),Vector3(0.,.78,0.),"walk"],["seat",3,Vector3(.83,.77,-1.32),Vector3(.02,.50,0.),"seat"]]:
  if "--seat-only" in OS.get_cmdline_user_args() and entry[0]!="seat":continue
  var p=Identity.preset(entry[1])
  var spot=at
  if entry[0]=="seat":
   # Seat pose places hips .101 above the root; set a real bench top at the correct height.
   var size=p.height/178.
   var height=.35*size
   spot.y+=height
   var top=height+.05*size
   g.b.box(Vector3(0,top-.025,.07),Vector3(.67,.05,.37),Color("805c3e"))
   for x in [-.27,.27]:
    for z in [-.065,.205]:g.b.box(Vector3(x,(top-.05)*.5,z),Vector3(.05,top-.05,.05),Color("65462f"))
   g.b.flush(g,at)
  var m=g.person(spot,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  m.phase=.31
  await shot(entry[0],m,entry[2],entry[3],entry[4])
  m.root.hide()
 quit()
