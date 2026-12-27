extends SceneTree
# Isolate the first moment of prayer. Drive actual visits at the same
# point after each visitor arrives. Both packs pick the same time slot.
const Prayer=preload("res://kadavu_prayer.gd")
const U=Vector3.UP
class Village extends "res://cast.gd":
 var mins=600.
 var day=1
 var atmosphere=preload("res://atmosphere.gd").new()
 func surface_height(_x,_z):return 0.
func _initialize():run.call_deferred()

func run():
 var out=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(out)
 var g=Village.new()
 root.add_child(g)
 g.rng.seed=4866
 var cam=Camera3D.new()
 g.add_child(cam)
 cam.current=true
 cam.fov=31.
 cam.far=3.05
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("213f3e")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("dfeaff")
 env.ambient_light_energy=.46
 cam.environment=env
 for f in [[Vector3(-2.,2.,-2.),1.,Color("ffe5c2")],[Vector3(1.,1.8,2.),1.3,Color("ffd3a7")]]:
  var lamp=DirectionalLight3D.new()
  g.add_child(lamp)
  lamp.position=f[0]
  lamp.look_at(Vector3.ZERO)
  lamp.light_color=f[2]
  lamp.light_energy=f[1]
 root.msaa_3d=Viewport.MSAA_2X
 var prayers=Prayer.new()
 prayers.host=g
 for k in 3:
  var j=[0,2,6][k]
  var row=Prayer.VISITORS[j]
  var site=Node3D.new()
  g.add_child(site)
  var m=prayers._place(site,row[1],k,row[2],row[3],row[4])
  m.driver=false
  var gate=Vector3(signf(m.at.x)*.64,0.,6.48) if k!=1 else Vector3(m.at.x,0.,9.55)
  var arrival=4.78 if k==0 else 3.58+gate.distance_to(m.at)*g.atmosphere.STEP/1.22
  var offset=fposmod(j*13.17+k*2.13,18.)
  var elapsed=.25 if k==2 else .36
  for slot in range(21,65):
   g.mins=slot*18.-offset+arrival+elapsed
   prayers.visit(m,site,k,j,0.,1./48.)
   if m.root.visible:break
  if not m.root.visible or m.root.position.distance_to(m.at)>.001:
   printerr("FAIL missing visitor ",k)
   quit(2)
   return
  var aim=m.at+U*1.34*m.root.scale.y
  cam.position=aim+Vector3(1.19,.095,-1.81)*m.root.scale.y
  cam.look_at(aim)
  var at_start=g.mins-elapsed
  var name0=["church","temple","mosque"][k]
  for n in 72:
   # The same normal clock rate as a village visit. No new pose data
   # is supplied to either version and the subjects stay on their marks.
   var t=n/24.
   g.mins=at_start+t*g.atmosphere.STEP
   prayers.visit(m,site,k,j,t,1./24.)
   if not m.root.visible or m.root.position.distance_to(m.at)>.002:
    printerr("FAIL left prayer mark ",name0)
    quit(1)
    return
   if "--preview" in OS.get_cmdline_user_args() and n not in [0,25,36,70]:continue
   await process_frame
   await RenderingServer.frame_post_draw
   if root.get_texture().get_image().save_png(out.path_join("%s-%03d.png"%[name0,n]))!=OK:
    quit(1)
    return
  print("CAPTURE ",name0," game minute ",g.mins)
  site.free()
 quit()
