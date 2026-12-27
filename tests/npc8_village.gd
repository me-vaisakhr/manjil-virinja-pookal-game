extends SceneTree
# Preserve the clock, sightline, clothes and camera on both sides.
# Only the player and this pair are posed. The village stays frozen.
const Identity=preload("res://identity.gd")
const Family=preload("res://family_cast.gd")
const Talk=preload("res://chatter.gd")
const Hello=preload("res://greetings.gd")
const DT=1./48.
var args=OS.get_cmdline_user_args()
var g
var centre=Vector3(-4.17,0.,8.63)
func _initialize():run.call_deferred()

func actor(id,z,yaw):
 var p=Identity.preset(id)
 var m=g.person(centre+Vector3(0.,0.,z),p.shirt,p.cloth,p.hair,p.female,yaw,p)
 m.root.position.y=g.surface_height(m.root.position.x,m.root.position.z)+.004
 m.pedestrian=true
 m.phase=.31
 return m

func scene(id,count):
 var talk=id=="street"
 var known=id=="friend"
 var a=actor(2 if talk else (5 if known else 7),.75,0.)
 var b=actor(7 if talk or known else 16,-.75,PI)
 var family=Family.new()
 var member={"m":a,"id":"home/riverside/2","who":"Ravi","task":"Waiting for the bus","walking":false,"mood":"neutral","greet":0.,"trait":"friendly","seed":417,"tool":null}
 var shade=Node3D.new()
 shade.visible=false
 a.root.add_child(shade)
 var w={"who":"Leela","m":a,"shade":shade,"delay":0.}
 var v={"who":"Ravi","m":b,"shade":shade,"delay":0.}
 var chat=Talk.new()
 var hello=Hello.new()
 g.walker.clear()
 g.walker.append(w)
 g.walker.append(v)
 if known:
  w.met=g.day
  # Choose a previously met walker whose existing roll gives eye
  # contact, without a raised-hand wave, in both versions.
  for i in 80:
   var ticket=posmod(hash([w.who,a.profile.seed,i+1,g.day,0]),100)
   if ticket>=58 and ticket<86:
    w.visits=i
    break
 if not talk:g.hero=b
 var origin=centre
 origin.y=a.root.position.y
 g.pos=origin+Vector3(2.9,0.,0.) if talk else b.root.position
 g.actor.position=g.pos
 var aim=origin+Vector3(.0,1.17,0.)
 var view=Vector3(3.75,.215,-.39)
 var height=1.98
 # Keep the lens on the tea-stall side of the parked vehicles.
 if not talk:height=1.89
 g.cam.position=aim+view
 g.cam.look_at(aim)
 g.cam.fov=rad_to_deg(2.*atan(.5*height/view.length()))
 for i in range(-8,count*2):
  var time=i*DT
  g.game_time=24.+time
  for m in [a,b]:
   g.pose(m,DT,0.)
   m.head.rotation=Vector3.ZERO
  if talk:
   if i==0:chat.encounter(g)
   if i==1 and chat.pair.size()!=2:
    printerr("No visible street pair")
    quit(2)
    return
   if i>=0 and not chat.pair.is_empty():chat.tick(g,DT)
   for m in [a,b]:
    if m.has("chat_point"):g.attend(m,m.chat_point,DT,.84)
    g.small_motion(m,DT,m.has("chat_point"),m.get("chat_speaking",false),false)
  else:
   if known:
    if i>=0:hello.pass_by(g,w,DT)
    g.attend(a,b.head.global_position,DT,a.get("attention",0.))
    g.small_motion(a,DT,a.get("attention",0.)>.25,false,true)
   else:
    if time>=.21:
     member.greet=maxf(0.,3.32-time)
     member.mood="warm" if member.greet>0. else "neutral"
    family.animate(g,{},member,time+6.,DT)
    family.react(g,member,time+6.,DT)
   g.small_motion(b,DT,false,false,false)
  for m in [a,b]:g.finish_clothes(m)
  if i<0 or i%2:continue
  var n=i/2
  if "--preview" in args and n not in ([0,29,54,97,121,157] if talk else [0,16,24,31,42,53]):continue
  if "--check" in args and n not in ([28,102] if talk else [17,25]):continue
  await process_frame
  await RenderingServer.frame_post_draw
  var dest=args[0].path_join("%s-%03d.png"%[id,n])
  if root.get_texture().get_image().save_png(dest)!=OK:quit(1);return
 a.root.hide()
 b.root.hide()
 print("CAPTURE ",id," recognized ",w.has("recognized")," wave ",w.get("raise_hand",false))

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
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
 g.raining=false
 g.update_sky()
 for m in g.cast:m.root.hide()
 g.bicycle.hide()
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.cam.near=.04
 g.cam.far=30.
 centre.y=g.surface_height(centre.x,centre.z)
 g.leave_vehicle(centre)
 g.hero.root.hide()
 for id in ["street","elder","friend"]:
  if "--only" in args and not id in args:continue
  await scene(id,168 if id=="street" else (48 if id=="friend" else 78))
 quit()
