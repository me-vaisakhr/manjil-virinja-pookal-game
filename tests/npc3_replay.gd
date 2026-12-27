extends SceneTree
# Identical, externally driven game replays for the two main packs.
const Identity=preload("res://identity.gd")
const Social=preload("res://greetings.gd")
const Work=preload("res://family_work.gd")
const DT=1./48.
class Trial extends "res://cast.gd":
 var hero
 var mins=565.
 var game_time=0.
 var chaya=preload("res://chaya.gd").new()
 func building_y(_x,_z):return 0.
 func surface_height(_x,_z):return 0.
var g
var cam
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 root.msaa_3d=Viewport.MSAA_4X
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("284044")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e6eeff")
 env.ambient_light_energy=.60
 cam=Camera3D.new()
 g.add_child(cam)
 cam.environment=env
 cam.current=true
 cam.fov=28.
 cam.near=.01
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 for light in [[Vector3(1.7,2.6,-2.2),1.16,Color("fff3e4")],[Vector3(-1.3,1.7,2.7),.86,Color("fff9ec")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
 g.hero={"root":g}
 for shot in [["hello",11],["reach",3],["glass",1],["rain",2],["hoe",11]]:
  if "--only" in args and not shot[0] in args:continue
  await replay(shot[0],shot[1])
 g.free()
 quit()

func replay(id,index):
 var p=Identity.preset(index)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.phase=.31
 var um=preload("res://umbrella.gd").new()
 var work=Work.new()
 var role={"m":m,"greet":0.,"seed":0.}
 var obj
 if id=="rain":
  obj=um._build(m)
  obj.node.show()
  obj.lift=1.
  m.pedestrian=true
 if id=="glass":
  g.cast=[null,m]
  m.root.rotation.y=-PI/2
  g.chaya.setup(g)
  g.chaya.begin(g,false)
  obj=g.chaya.cups[1].node
 if id=="hoe":obj=work._piece(m,0,"Field worker")
 var size0=m.root.scale.x
 for step in range(-28,144):
  var t=clampf(float(step)/141.,0.,1.)
  g.game_time=step*DT+1.
  var arm=m.hands[1]
  var aim
  var camera
  if id=="rain":m.root.position.z=-1.08*step*DT
  g.pose(m,DT,1.08 if id=="rain" else 0.)
  match id:
   "hello":
    Social.hand_wave(m,.185+.58*t,1)
    aim=arm.to_global(Vector3(0.,-.074,0.))
    camera=Vector3(-.22+.57*t,.04,-1.).normalized()*.498*size0
   "reach":
    var f=.5-.5*cos(t*TAU)
    g.grasp(m,1,m.root.to_global(Vector3(.34,1.101,-.359)),f)
    aim=arm.to_global(Vector3(-.015,-.071,0.))
    camera=Vector3(1.-.94*f,.04,-.6-.46*f).normalized()*.453*size0
   "rain":
    um._place(g,m,obj,DT)
    aim=obj.node.to_global(Vector3(.006,-.012,0.))
    camera=Vector3(.85-1.55*t,.17,-1.).normalized()*.354*size0
   "glass":
    g.chaya.tick(g,DT)
    aim=obj.to_global(Vector3(.013,.05,0.))
    camera=g.chaya.board.global_basis*Vector3(.95-1.40*t,.21,-1.).normalized()*.351
   "hoe":
    work._dig(g,role,obj,step*DT,DT,true)
    aim=obj.to_global(-Vector3.UP*Work.GRIP)
    camera=Vector3(.56+.64*t,.39,-.98).normalized()*.384*size0
  g.finish_clothes(m)
  if step<0 or step%3:continue
  var n=step/3
  if "--preview" in args and n not in [0,8,16,24,32,40,47]:continue
  cam.position=aim+camera
  cam.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("%s-%03d.png"%[id,n])
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE ",id)
 m.root.hide()
 if id=="glass":g.chaya.cancel(g)
