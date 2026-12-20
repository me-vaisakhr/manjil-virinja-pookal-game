extends RefCounted
# A small festival on the east bank. All offsets in the court are in the
# church's local coordinates. Local -Z is the interior of each building.
const Yard=preload("res://christmas_yard.gd")
const Shrines=preload("res://kadavu_shrines.gd")
const Y=Vector3.UP
var church
var temple
var mosque
var group
var crib
var tree
var marker
var band=preload("res://christmas_carol.gd").new()
var prayers=preload("res://kadavu_prayer.gd").new()
var yard=Yard.new()
var sounds=[]
var clock=0.
var g

func _node(parent,label,p,turn=0.):
 var n=Node3D.new()
 n.name=label
 parent.add_child(n)
 n.position=p
 n.rotation.y=turn
 return n

func _site(label,x,z,turn):
 var n=_node(g,label,Vector3(x,g.height_at(x,z),z),turn)
 var walls=StaticBody3D.new()
 walls.name="Walls"
 n.add_child(walls)
 return n

func _block(n,x,z,width,depth,h):
 var c=CollisionShape3D.new()
 c.shape=BoxShape3D.new()
 c.shape.size=Vector3(width,h,depth)
 c.position=Vector3(x,h*.5,z)
 n.get_node("Walls").add_child(c)

func _audio(n,track,p,radius,db):
 var key="res://fleet/noel_"+track+".kv"
 if not FileAccess.file_exists(key):return
 var player=AudioStreamPlayer3D.new()
 player.stream=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(key))
 player.stream.loop=true
 player.unit_size=5.
 player.max_distance=radius
 player.volume_db=db
 player.max_db=db
 if g.playback.online:player.bus=g.loan.voice.BUS
 n.add_child(player)
 player.position=p
 sounds.append(player)

func setup(game):
 g=game
 var original=g.rng.state
 g.rng.seed=25121985
 church=_site("ChristmasCourt",85.,19.,PI)
 temple=_site("LampCourt",84.,-39.,0.)
 # North is -Z. The local prayer axis points approximately 292°.
 mosque=_site("WestCourt",-67.,25.,deg_to_rad(68.))
 preload("res://christmas_church.gd").build(church)
 Shrines.temple(temple)
 Shrines.mosque(mosque)
 for side in [-1,1]:
  _block(church,side*5.43,-1.,.5,12.9,7.)
  _block(church,side*3.67,5.14,4.44,.38,5.)
  _block(church,side*4.73,4.24,2.61,2.66,9.)
  for row in 6:_block(church,side*2.7,-2.7+1.15*row,2.77,.55,.94)
 _block(church,0,-5.8,10.9,3.45,3.)
 _block(temple,0,-1.,13.24,11.73,4.)
 _block(temple,0,5.47,.81,.8,3.)
 _block(mosque,0,-.4,11.85,11.,5.)
 _block(mosque,0,5.46,5.,.91,.43)
 crib=_node(church,"Pulkoodu",Vector3(-5.7,0,9.),.57)
 tree=_node(church,"Tree",Vector3(5.55,0,9.4),-.32)
 preload("res://christmas_crib.gd").build(crib)
 preload("res://christmas_tree.gd").build(tree)
 _block(church,-5.7,9.,4.,3.4,2.)
 _block(church,5.55,9.4,2.75,2.75,3.)
 for side in [-1,1]:
  for z in [13.,22.]:_block(church,side*12.1,z,6.55,8.28,3.5)
  for z in [8.,15.8,23.6]:_block(church,side*6.98,z,.14,.14,4.)
 marker=_node(g,"Carols",Vector3(-4.72,g.height_at(-4.72,2.65),2.65),1.28)
 yard.build(g,church,temple,mosque,marker)
 group=_node(church,"CarolParty",Vector3.ZERO)
 band.setup(g,group)
 _ground_party()
 yard.light(group,Vector3(2.,1.86,2.2),4.6,.68,"ffdbb4")
 yard.light(group,Vector3(-.38,2.95,3.5),7.6,2.46,"ffdfb5")
 prayers.setup(g,church,temple,mosque)
 _audio(group,"carol",Vector3(0,1.55,.35),24.,-5.)
 _audio(church,"church",Vector3(3.,7.,4.),39.,-7.)
 _audio(temple,"temple",Vector3(-1.,2.,4.),24.,-6.)
 _audio(mosque,"mosque",Vector3(4.,.8,4.),22.,-4.)
 g.rng.state=original
 pose(0.)

func march(t):
 var a=fposmod(t,32.)
 var z=9.2+1.1*(minf(8.,a)-clampf(a-20.,0.,8.))
 group.position=Vector3(0,.015,z)
 group.rotation.y=PI*(smoothstep(18.,20.,a)+smoothstep(28.,30.,a))
 band.walking=a<8. or (a>=20. and a<28.)
 var x=fposmod(a+2.,32.)-2.
 band.walk_mix=maxf(1.-smoothstep(3.75,4.25,absf(x-4.)),1.-smoothstep(3.75,4.25,absf(x-24.)))

func pose(t):
 clock=t
 march(t)
 var eye=g.cam.global_position
 for site in [church,mosque,temple]:
  var near=eye.distance_squared_to(site.global_position)<164.*164.
  if near!=site.visible:site.visible=near
 var nearby=eye.distance_squared_to(group.global_position)<58.*58.
 if nearby!=group.visible:group.visible=nearby
 if nearby:
  band.tick(t)
  _shadow_pose()
 if church.visible:yard.animate(t)
 prayers.tick(t)

func tick(dt):
 pose(clock+dt)
 for p in sounds:
  var audible=not g.muted and g.cam.global_position.distance_to(p.global_position)<p.max_distance
  if audible and not p.playing:p.play(fposmod(clock,p.stream.get_length()))
  elif not audible and p.playing:p.stop()

func free_to_visit():
 return g.mode=="foot" and g.board.is_empty() and not g.swimming.wet and g.swimming.air<=0. and not g.tea and not g.chaya.active and not g.well.busy and not g.village_dog.petting and not g.catches.busy() and not g.groves.busy() and not g.groves.holding and not g.cafe.locked() and not g.fauna.handling and g.paddy.action.is_empty() and not g.oars_and_pedals.pushing and not g.traffic_brain.rescue.busy()

func prompt():
 if not marker or g.mode!="foot" or g.active!="":return
 if (g.pos.distance_to(marker.position)<2.1 or g.pos.distance_to(church.position)<25. or g.pos.distance_to(temple.position)<15. or g.pos.distance_to(mosque.position)<15.) and free_to_visit():
  g.active="Village visit"
  g.prompt="Christmas carol & village visits"

func menu():
 if not free_to_visit():
  g.message("Finish this activity and stand on foot to visit.",3.)
  return
 var tip="Visit the carol after dusk for the star lights."
 if not g.hud.get("touch"):tip+=" Press ] to change the clock speed."
 g.menu("Christmas in Kadavu\n"+tip,[
  ["Christmas carol",visit.bind(church,22.)],["Pulkoodu & church",visit.bind(church,7.)],
  ["Temple lamps",visit.bind(temple,12.)],["Mosque courtyard",visit.bind(mosque,10.)],
  ["Tea shop",visit.bind(null,0.)]])

func visit(site,z):
 if not free_to_visit():return
 var p=site.to_global(Vector3(0,.06,z)) if site else g.START
 g.leave_vehicle(p)
 g.yaw=site.rotation.y if site else 0.
 g.pitch=.035
 g.hero.root.position=p
 g.hero.root.rotation.y=g.yaw
 g.update_camera(1.)
 pose(clock)
 g.message("F6   Village visits    ·    E   Nearby activities",4.)

# Project feathered contact patches under the dancers. One dynamic batch
# keeps the feet grounded in the glow from the shadowless paper lanterns.
var shadows:MultiMeshInstance3D
var shadow_data=[]
func _ground_party():
 var shader=Shader.new()
 shader.code="""shader_type spatial;
 render_mode unshaded,cull_disabled,depth_draw_never;
 void fragment(){
  vec2 d=UV*2.-1.;
  ALBEDO=vec3(.067,.027,.027);
  ALPHA=COLOR.a*pow(max(0.,1.-dot(d,d)),2.);
 }"""
 var mat=ShaderMaterial.new()
 mat.shader=shader
 var p=PlaneMesh.new()
 p.size=Vector2(1.,1.)
 p.material=mat
 shadows=MultiMeshInstance3D.new()
 shadows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.mesh=p
 mm.instance_count=band.members.size()*3
 shadows.multimesh=mm
 group.add_child(shadows)
 for m in band.members:
  shadow_data.append(m.root)
  shadow_data.append(m.feet[0])
  shadow_data.append(m.feet[1])

func _shadow_pose():
 var mm=shadows.multimesh
 var view=group.global_transform.affine_inverse()
 for i in shadow_data.size():
  var p=view*shadow_data[i].global_position
  var foot=i%3!=0
  var a=clampf(1.42-8.*p.y,.12,1.)
  if foot:p.z+=.048
  p.y=.018
  mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(.337,1,.54) if foot else Vector3(1.32,1,.91)),p))
  mm.set_instance_color(i,Color(1,1,1,.57*a if foot else .42))
