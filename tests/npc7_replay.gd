extends SceneTree
# Identical poses, cameras, lights and family dialogue for the H6 and H7
# captures. The nine new cues also have a dedicated H7-only performance reel.
const Identity=preload("res://identity.gd")
const Family=preload("res://family_cast.gd")
const Nuance=preload("res://nuance.gd")
const DT=1./48.
const RASAS=["love","joy","sorrow","anger","resolve","fear","disgust","wonder","peace"]
const DIALOGUE={"happy":2,"worried":14,"wary":0,"grateful":5,"thoughtful":11,"warm":7}
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 var hero
 var pos=Vector3.ZERO
 func surface_height(_x,_z):return 0.
var g
var cam
var family=Family.new()
var cues=Nuance.new()
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()

func stage():
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 root.msaa_3d=Viewport.MSAA_2X
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("253c3a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("dfeaff")
 env.ambient_light_energy=.43
 cam=Camera3D.new()
 g.add_child(cam)
 cam.environment=env
 cam.current=true
 cam.fov=28.
 cam.near=.015
 cam.far=9.
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 var backdrop=MeshInstance3D.new()
 backdrop.mesh=QuadMesh.new()
 var shader=Shader.new()
 shader.code="""shader_type spatial;
 render_mode unshaded, fog_disabled, cull_disabled;
 void vertex(){ POSITION=vec4(VERTEX.xy*2.,-.9999,1.); }
 void fragment(){ float v=smoothstep(.0,.79,length(SCREEN_UV-vec2(.38,.55)));
 ALBEDO=mix(vec3(.067,.161,.156),vec3(.008,.021,.022),v); }"""
 var bg=ShaderMaterial.new()
 bg.shader=shader
 backdrop.material_override=bg
 backdrop.extra_cull_margin=2.
 g.add_child(backdrop)
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 for light in [[Vector3(-1.45,1.35,-2.65),.865,Color("fff2de")],[Vector3(1.9,.45,-1.),.204,Color("ecfaff")],[Vector3(1.54,1.9,1.5),1.27,Color("ffd0a7")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
  if light[0].x<0.:
   sun.shadow_enabled=true
   sun.directional_shadow_max_distance=1.4
   sun.shadow_bias=.034
   sun.shadow_normal_bias=.39
   sun.shadow_opacity=.56

func take(id,actor,count):
 var p=Identity.preset(actor)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 g.hero=m
 m.pedestrian=true
 m.phase=.31
 var family_shot=id in DIALOGUE
 var h=m.root.scale.y
 var aim=m.head.get_node("Portrait").to_global(Vector3(0.,.129,-.095))
 cam.position=aim+Vector3(.078 if family_shot else .025,.008,-(.842 if family_shot else .751))*h*(1.16 if p.child else 1.)
 cam.look_at(aim)
 g.pos=Vector3(.14,aim.y-1.50,-1.64)
 var a={"m":m,"mood":"neutral","walking":false,"task":"Idle","trait":"friendly","greet":0.}
 var fast="--check" in args
 for k in range(-12,count*2):
  var n=k/2
  var t=k*DT
  if k==8 and id in RASAS and cues.has_method("feel"):cues.call("feel",m,id,1.42,1.)
  var speaking=family_shot and k>=8 and t<2.23
  g.pose(m,DT,0.)
  m.head.rotation=Vector3.ZERO
  g.small_motion(m,DT,speaking,speaking,false)
  if family_shot:
   a.greet=maxf(0.,2.23-t) if speaking else 0.
   a.mood=id if speaking else "neutral"
   family.react(g,a,t+6.,DT)
  g.finish_clothes(m)
  if k<0 or k%2:continue
  if fast and n not in [13,21,28]:continue
  if "--still" in args and n!=21:continue
  await process_frame
  await RenderingServer.frame_post_draw
  var path=args[0].path_join("%s-%03d.png"%[id,n])
  if root.get_texture().get_image().save_png(path)!=OK:quit(1);return
 m.root.free()
 print("CAPTURE ",id)

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 stage()
 for id in DIALOGUE:
  if "--only" in args and not id in args:continue
  await take(id,DIALOGUE[id],72)
 for id in RASAS:
  if "--only" in args and not id in args:continue
  await take(id,2,48)
 g.free()
 quit()
