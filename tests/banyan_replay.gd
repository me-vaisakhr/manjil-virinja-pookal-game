extends SceneTree
# Rotate the camera around the actual walking rig with fixed studio lighting.
# Same actor, pose clock and camera path on both releases.
const Identity=preload("res://identity.gd")
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 var out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 root.msaa_3d=Viewport.MSAA_4X
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("284044")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e6eeff")
 env.ambient_light_energy=.59
 var camera=Camera3D.new()
 g.add_child(camera)
 camera.environment=env
 camera.current=true
 camera.fov=27.
 camera.keep_aspect=Camera3D.KEEP_HEIGHT
 for light in [[Vector3(1.7,2.6,-2.2),1.1,Color("fff3e4")],[Vector3(-1.3,1.7,2.7),1.,Color("fff9ec")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
 var ids=[11,3]
 for index in ids:
  var p=Identity.preset(index)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  m.phase=.31
  var dt=1./48.
  for i in range(-24,192):
   var n=i/2
   var t=maxf(0.,i/192.)
   m.root.position=Vector3(0.,0.,-i*dt*1.16)
   g.pose(m,dt,1.16)
   if index==3:
    var lift=.5-.5*cos(t*TAU*2.)
    g.grasp(m,1,m.root.to_global(Vector3(.33-.048*lift,.776+.556*lift,-.205-.056*lift)),1.)
   g.finish_clothes(m)
   if i<0 or i%2:continue
   if "--preview" in args and n not in [0,12,24,36,48,72]:continue
   var angle=t*TAU
   var aim=m.body.to_global(Vector3(0.,1.307,0.))
   camera.position=aim+Vector3(sin(angle),.28+.28*pow(sin(angle),2.),-cos(angle))*1.04
   camera.look_at(aim)
   await process_frame
   await RenderingServer.frame_post_draw
   var path=out.path_join("vest-%02d-%03d.png"%[index,n])
   if root.get_texture().get_image().save_png(path)!=OK:quit(1);return
  m.root.hide()
  print("CAPTURE ",index)
 quit()
