extends SceneTree
# Controlled in-engine comparison, using actual village models and lighting.
const Identity=preload("res://identity.gd")
const DT=1./24.
var g
var out=""
func _initialize():run.call_deferred()
func shot(name,m,offset,target,frames):
 var home=m.root.position
 g.cam.position=home+offset
 g.cam.look_at(home+target)
 for i in frames:
  g.pose(m,DT,0.)
  m.head.rotation.y=.20*sin(i*DT*1.5)
  m.head.rotation.x=.035*sin(i*DT*2.)
  g.small_motion(m,DT,i>=12 and i<54,i>=22 and i<45,true)
  g.finish_clothes(m)
  await process_frame
  await RenderingServer.frame_post_draw
  if i%4==0 or i==32:
   root.get_texture().get_image().save_png(out.path_join("%s-%03d.png"%[name,i]))
 print("CAPTURE ",name)
func run():
 out=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(out)
 root.msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.phone=false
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
 var at=Vector3(-4.6,0.,8.1)
 at.y=g.surface_height(at.x,at.z)+.012
 for entry in [["adult",0],["woman",2],["elder",4],["child",13]]:
  var p=Identity.preset(entry[1])
  var m=g.person(at,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  m.phase=.31
  var h=m.root.scale.x
  await shot(entry[0],m,Vector3(.27,1.54,-1.02)*h,Vector3(0.,1.49,0.)*h,60)
  if entry[0]=="adult":
   await shot("full",m,Vector3(.48,1.12,-3.18)*h,Vector3(0.,.88,0.)*h,36)
  m.root.hide()
 quit()
