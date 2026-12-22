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
const Courts=preload("res://courts.gd")
var sites=[]
var staffed={}
var last_actor_frame=-1
var selected=-1
var scene_time=-1.
var saved={}
var player_figure
var focus_site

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

# Low laterite boundary with a lime coping and an open pedestrian gate.
func _boundary(court,wall,mid,size,lime):
 wall.box(mid+Y*.38,size+Y*.84,Color("8c4932"))
 wall.box(mid+Y*.84,size+Vector3(.09,.1,.09),lime)
 _block(court,mid.x,mid.z,size.x,size.z,.89)

func _entrance(court,index):
 var wall=preload("res://craft.gd").new()
 var stone=[Color("88452f"),Color("9d5439"),Color("713d2c"),Color("ad6444")]
 var lime=[Color("d9c9a9"),Color("cda57b"),Color("d4ceb2")][index%3]
 for side in [-1,1]:
  # Leave a two-metre service opening on the residence side.
  var spans=[[-15.,18.],[20.,25.]] if side<0 else [[-15.,25.]]
  for span in spans:
   _boundary(court,wall,Vector3(side*7.79,0.,(span[0]+span[1])*.5),Vector3(.32,0.,span[1]-span[0]),lime)
  for z in [-15.,-8.,-1.,6.,13.,18.,20.,24.6]:
   var post=Vector3(side*7.79,0.,z)
   wall.box(post+Y*.46,Vector3(.44,.92,.44),lime*.86)
   wall.box(post+Y*.96,Vector3(.51,.08,.51),lime)
  var mid=Vector3(side*4.88,.28,25.)
  wall.box(mid,Vector3(5.84,.54,.34),Color("593d31"))
  for row in 3:
   for j in range(10+row%2):
    var width=.292 if row%2 and j in [0,10] else .584
    var x=clampf((j+.5-.5*(row%2))*.584,.146,5.694)
    wall.box(Vector3(side*(1.96+x),.099+row*.18,25.),Vector3(width-.012,.168,.38),stone[posmod(j*3+row+side+index,4)])
  wall.box(mid+Y*.315,Vector3(5.88,.09,.46),lime)
  var pier=Vector3(side*1.82,0.,25.)
  wall.box(pier+Y*.47,Vector3(.49,.94,.51),lime*.84)
  wall.box(pier+Y*.97,Vector3(.60,.10,.62),stone[1])
  wall.box(pier+Y*1.043,Vector3(.53,.05,.55),lime)
  _block(court,mid.x,25.,5.88,.46,.64)
  _block(court,pier.x,25.,.55,.56,1.07)
 _boundary(court,wall,Vector3(0,0,-15.),Vector3(15.6,0.,.32),lime)
 wall.flush(court).name="Laterite entrance"

func setup(game):
 g=game
 var original=g.rng.state
 g.rng.seed=25121985
 for i in Courts.SITES.size():
  var plot=g.holy_sites.plots[i]
  var site
  if i<3:
   site=_site(["ChristmasCourt","LampCourt","WestCourt"][i],plot.p.x,plot.p.y,plot.angle)
   if i==0:preload("res://christmas_church.gd").build(site)
   elif i==1:Shrines.temple(site)
   else:Shrines.mosque(site)
  else:
   site=sites[i%3].duplicate(0)
   g.add_child(site)
   site.position=Vector3(plot.p.x,plot.level,plot.p.y)
   site.rotation.y=plot.angle
  sites.append(site)
 church=sites[0]
 temple=sites[1]
 mosque=sites[2]
 for i in sites.size():
  var site=sites[i]
  Courts.decorate(g,site,i)
  Courts.update(site,i%3,g.mins,0.,g.raining)
  if i%3==0:
   for side in [-1,1]:
    _block(site,side*5.43,-1.,.5,12.9,7.)
    _block(site,side*3.67,5.14,4.44,.38,5.)
    _block(site,side*4.73,4.24,2.61,2.66,9.)
    for row in 6:_block(site,side*2.7,-2.7+1.15*row,2.77,.55,.94)
   _block(site,0,-5.8,10.9,3.45,3.)
  elif i%3==1:
   # Keep only the inner sanctum private. Both sides of the lamp lead
   # onto the mandapam, with a smooth collision slope over the two steps.
   _block(site,0,-3.32,5.76,6.65,4.)
   _block(site,0,2.35,5.52,4.70,.354)
   for side in [-1,1]:
    for z in [.304,4.145]:_block(site,side*2.24,z,.34,.34,3.)
    _block(site,side*4.739,2.846,4.,.84,2.6)
    _block(site,side*6.345,-1.76,.43,8.91,1.4)
   var ramp=CollisionShape3D.new()
   ramp.shape=BoxShape3D.new()
   ramp.shape.size=Vector3(3.15,.05,.80)
   ramp.rotation.x=atan2(.354,.72)
   ramp.position=Vector3(0,.155,5.055)
   site.get_node("Walls").add_child(ramp)
   _block(site,0,5.47,.81,.8,3.)
  else:
   _block(site,0,-5.1,11.,.38,4.)
   for side in [-1,1]:
    _block(site,side*5.26,-.42,.35,9.2,4.)
    _block(site,side*3.57,4.37,4.,.43,4.)
   _block(site,0,-.4,10.45,11.,.32)
 crib=_node(church,"Pulkoodu",Vector3(-5.7,0,9.),.57)
 tree=_node(church,"Tree",Vector3(5.55,0,9.4),-.32)
 preload("res://christmas_crib.gd").build(crib)
 preload("res://christmas_tree.gd").build(tree)
 _block(church,-5.7,9.,4.,3.4,2.)
 _block(church,5.55,9.4,2.75,2.75,3.)
 for side in [-1,1]:
  for z in [8.,15.8,23.6]:_block(church,side*6.98,z,.14,.14,4.)
 marker=_node(g,"Carols",Vector3(-4.72,g.height_at(-4.72,2.65),2.65),1.28)
 yard.build(g,church,temple,mosque,marker)
 # A residence on the side path for the duty rota.
 for i in sites.size():
  var court=sites[i]
  if i>0:yard._garden(court)
  var homes=g.holy_sites.plots[i].homes
  for j in homes.size():
   var h=homes[j]
   yard._home(court,h.at.x,h.at.y,h.turn,["edba74","97cdb9","eabaad","fff5ca"][(i+j)%4])
   var house=Vector3(h.at.x,0.,h.at.y)
   var frame=Basis(Y,h.turn)
   var body=house-frame.z*.63
   _block(court,body.x,body.z,5.24 if h.turn else 8.3,8.3 if h.turn else 5.24,3.5)
   for side in [-1,1]:
    for x in [1.32,3.81]:
     var post=house+frame*Vector3(side*x,0,3.)
     _block(court,post.x,post.z,.34,.34,3.)
   g.collide_top(court.to_global(house),court.global_basis*frame,8.3,6.6)
  _entrance(court,i)
 group=_node(church,"CarolParty",Vector3.ZERO)
 yard.light(group,Vector3(2.,1.86,2.2),4.6,.68,"ffdbb4")
 yard.light(group,Vector3(-.38,2.95,3.5),7.6,2.46,"ffdfb5")
 prayers.setup(g,sites)
 var args=OS.get_cmdline_user_args()
 if not (args.has("--phone") or args.has("--safe-gpu")):
  for i in sites.size():_staff(i,true)
 _audio(group,"carol",Vector3(0,1.55,.35),24.,-5.)
 _audio(church,"church",Vector3(3.,7.,4.),39.,-7.)
 _audio(temple,"temple",Vector3(-1.,2.,4.),24.,-6.)
 _audio(mosque,"mosque",Vector3(4.,.8,4.),22.,-4.)
 g.rng.state=original
 pose(0.)

# Keep all buildings, prompts and audio active. On phones the actors are
# built during the approach, before the 72 m prayer / 58 m carol cutoffs.
# Saved arrivals and fast travel must also work on the first frame.
func _staff(i,immediate):
 if not immediate:
  var frame=Engine.get_process_frames()
  if frame==last_actor_frame:return
  last_actor_frame=frame
 while prayers.build_next(sites[i],i):
  if not immediate:return
 if i==0:
  band.setup(g,group,immediate)
  if band.members.size()<band.FORM.size():return
  _ground_party()
 staffed[i]=true

func march(t):
 var a=fposmod(t,32.)
 var z=9.2+1.1*(minf(8.,a)-clampf(a-20.,0.,8.))
 group.position=Vector3(0,.015,z)
 # Turn on individual feet. Never spin the whole formation through bystanders.
 for j in band.members.size():
  var lag=.11*j
  band.members[j].turn=PI*(smoothstep(18.+lag,19.32+lag,a)+smoothstep(28.+lag,29.32+lag,a))
 band.walking=a<8. or (a>=20. and a<28.)
 var x=fposmod(a+2.,32.)-2.
 band.walk_mix=maxf(1.-smoothstep(3.75,4.25,absf(x-4.)),1.-smoothstep(3.75,4.25,absf(x-24.)))

# Keep the equipped item in the wardrobe. Swap only the two meshes so
# walking, ankle IK and the prayer camera share the same barefoot state.
var shoe_owner
var pair
var shod=[]
var bare=[]
var barefoot_site

func _prepare_pair(m):
 shoe_owner=m.root
 pair=Node3D.new()
 pair.name="PlayerFootwear"
 shod.clear()
 bare.clear()
 var previous=g.b
 g.b=preload("res://craft.gd").new()
 g.b.anatomical=true
 var skin=m.profile.duplicate()
 skin.footwear=2
 for j in 2:
  var side=2*j-1
  shod.append(m.feet[j].mesh)
  g.cobble(skin,side)
  var foot=g.b.flush(pair)
  bare.append(foot.mesh)
  foot.free()
  g.cobble(m.profile,side,true)
  g.b.flush(pair,Vector3(.092*side,.066,0.))
 g.b=previous

func _footwear():
 var m=g.hero
 if not m or not m.has("feet"):return
 if not is_instance_valid(shoe_owner) or shoe_owner!=m.root:
  if is_instance_valid(pair):
   pair.hide()
   pair.queue_free()
   pair=null
  barefoot_site=null
 var inside=null
 var local=Vector3.ZERO
 if g.mode=="foot" and m.profile.footwear!=2:
  for site in sites:
   if site.global_position.distance_squared_to(g.pos)>30.*30.:continue
   local=site.to_local(g.pos)
   if absf(local.x)<7.79 and local.z> -15. and local.z<25.:
    inside=site
    break
 if inside==barefoot_site:return
 if inside:
  if not is_instance_valid(pair):_prepare_pair(m)
  if not pair.get_parent():inside.add_child(pair)
  elif pair.get_parent()!=inside:pair.reparent(inside,false)
  var side_gate=local.x< -6. and absf(local.z-19.)<1.5
  pair.position=Vector3(-8.23,0.,20.57) if side_gate else Vector3(2.22,0.,25.48)
  pair.rotation.y=-PI*.5 if side_gate else 0.
  pair.scale=m.root.scale
  pair.show()
 else:
  pair.hide()
 for j in 2:m.feet[j].mesh=bare[j] if inside else shod[j]
 barefoot_site=inside

func pose(t):
 _footwear()
 var elapsed=absf(t-clock)
 clock=t
 var eye=g.cam.global_position
 for i in sites.size():
  var site=sites[i]
  Courts.update(site,i%3,g.mins,elapsed,g.raining,g.pos)
  var d2=eye.distance_squared_to(site.global_position)
  # The carol moves up to 18 m beyond the church origin.
  if d2<110.*110. and not staffed.has(i):_staff(i,d2<80.*80.)
  var near=d2<164.*164.
  if near!=site.visible:site.visible=near
 march(t)
 var nearby=eye.distance_squared_to(group.global_position)<58.*58.
 if nearby!=group.visible:group.visible=nearby
 if nearby:
  band.tick(t)
  _shadow_pose()
 if church.visible:yard.animate(t)
 prayers.tick(t,sites,elapsed)

func tick(dt):
 pose(clock+dt)
 if g.flags.get("kuri_day",-1)==g.day:prayers.sandalwood(g.hero).show()
 elif g.hero.has("kuri") and is_instance_valid(g.hero.kuri):g.hero.kuri.hide()
 for p in sounds:
  var audible=not g.muted and g.cam.global_position.distance_to(p.global_position)<p.max_distance
  if p.get_parent()!=group:
   var k=sites.find(p.get_parent())%3
   var near=sites[k]
   for j in [k+3,k+6]:
    if g.cam.global_position.distance_squared_to(sites[j].position)<g.cam.global_position.distance_squared_to(near.position):near=sites[j]
   if p.get_parent()!=near:p.reparent(near,false)
   audible=not g.muted and g.cam.global_position.distance_to(p.global_position)<p.max_distance and Courts.service(k%3,g.mins,g.day)
  if audible and not p.playing:p.play(fposmod(clock,p.stream.get_length()))
  elif not audible and p.playing:p.stop()

func free_to_visit():
 return g.mode=="foot" and g.board.is_empty() and not g.swimming.wet and g.swimming.air<=0. and not g.tea and not g.chaya.active and not g.well.busy and not g.village_dog.petting and not g.catches.busy() and not g.groves.busy() and not g.groves.holding and not g.cafe.locked() and not g.fauna.handling and g.paddy.action.is_empty() and not g.oars_and_pedals.pushing and not g.traffic_brain.rescue.busy()

func prompt():
 selected=-1
 if not marker or g.mode!="foot":return
 for i in sites.size():
  var local=sites[i].to_local(g.pos)
  if absf(local.x)>6.3 or local.z< -5. or local.z>13.:continue
  if not free_to_visit():return
  selected=i
  g.active="Court"
  g.prompt=("Offer prayer" if Courts.opened(i%3,g.mins) else "Closed") + "  ·  "+Courts.SITES[i][2]
  return
 if g.active!="":return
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
 g.message("F6   Village visits    ·    F7   School & games    ·    E   Nearby activities",4.)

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

# A temporary dressed copy keeps the inventory, footwear and player pose intact.
func draw_scene(h):
 var width=h.size.x
 var height=h.size.y
 var border=clampf(height*.055,24.,52.)
 h.draw_rect(Rect2(0,0,width,border),Color("091512"))
 h.draw_rect(Rect2(0,height-border,width,border),Color("091512"))
 h.line_text(26.,border*.5+6.,Courts.SITES[selected][2],17,h.gold,h.title)
 h.line_text(width*.5,height-border*.5+5.,"Back   ·   End prayer" if h.get("touch") else "Esc   ·   End prayer",15,h.white,null,true)

func begin_prayer():
 if selected<0 or not free_to_visit() or scene_time>=0.:return
 var kind=selected%3
 if not Courts.opened(kind,g.mins):
  g.message(Courts.SITES[selected][2]+"   ·   "+Courts.TIMES[kind],4.)
  return
 focus_site=sites[selected]
 var p=g.hero.profile.duplicate(true)
 p.footwear=2
 # Tuck the hair under the prayer cap on the temporary figure only.
 if kind==2 and not p.female and p.hair!=prayers.Hair.BALD:
  p.hair=prayers.Hair.CREW
 if kind==1 and not p.female and p.age>=18:
  p.top=0
  p.court_shirt=true
  p.tuck=false
  p.bottom=1
  p.towel=false
 preload("res://identity.gd").derive(p)
 var old=g.b
 var state=g.rng.state
 g.b=preload("res://craft.gd").new()
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,0,p.female,0.,p)
 g.cast.erase(m)
 g.b=old
 g.rng.state=state
 m.root.reparent(focus_site,false)
 # Keep the centre aisle open for the priest's walk from the lectern.
 m.root.position=[Vector3(.72,.054,-1.06),Vector3(1.44,.04,6.32),Vector3(.82,.35,2.07)][kind]
 m.personal=true
 m.phase=0.
 m.prayer=kind
 m.face=[.13,.16,0.][kind]
 if kind==0:m.beads=prayers._rosary(m.body)
 if kind==2:
  if p.female:prayers._veil(m.head)
  else:prayers._cap(m.head)
 if g.flags.get("kuri_day",-1)==g.day:prayers.sandalwood(m).show()
 player_figure=m
 saved={"camera":g.cam.global_transform,"fov":g.cam.fov,"shown":g.hero.root.visible,"freeze":g.jeep.freeze}
 g.jeep.freeze=true
 g.hero.root.hide()
 g.active="Prayer"
 g.prompt="End prayer" if g.hud.get("touch") else "End prayer   ·   Esc"
 scene_time=0.
 cinematic(0.)

func cinematic(dt):
 scene_time+=dt
 var t=scene_time
 var m=player_figure
 prayers._pose(m,t)
 var at=m.root.position
 var point=at+Y*1.08*m.root.scale.y
 var eye
 if m.prayer==0:
  # The rear worshippers stand at z >= 1.41. Stay in front of them,
  # then frame the rosary from the unoccupied side of the aisle.
  if t<3.5:
   var u=smoothstep(0.,3.5,t)
   eye=Vector3(.42+.14*u,1.88-.19*u,1.22-.42*u)
   point=Vector3(.36,1.66-.12*u,-1.8)
   g.cam.fov=55.
  elif t<7.:
   var u=smoothstep(3.5,7.,t)
   # Preserve space for the full rosary and the cinematic bars.
   eye=at+Vector3(.89-.47*u,1.46,-1.79)*m.root.scale.y
   point.y+=.17*m.root.scale.y
   g.cam.fov=41.
  else:
   # Finish above the priest's path, in front of the altar candles.
   var u=smoothstep(7.,11.,t)
   eye=Vector3(.48-.43*u,2.24+.41*u,-2.26-.72*u)
   point=Vector3(0.,2.96,-6.55)
   var size=g.cam.get_viewport().get_visible_rect().size
   var aspect=size.x/maxf(1.,size.y)
   g.cam.fov=maxf(48.,rad_to_deg(2.*atan(.36/maxf(.42,aspect))))
 elif t<3.5:
  var u=smoothstep(0.,3.5,t)
  # Approach from the empty side of each row, clear of arriving visitors.
  if m.prayer==1:
   eye=Vector3(2.75-.57*u,2.19-.28*u,9.1-.75*u)
   point=Vector3(.88,1.46,5.32)
  else:
   eye=Vector3(1.39-.22*u,2.53-.33*u,3.82-.34*u)
   point=Vector3(.51,1.64,1.62)
  g.cam.fov=55.
 elif t<7.:
  var u=smoothstep(3.5,7.,t)
  eye=at+Vector3(.98-.42*u,1.45,-1.57)*m.root.scale.y
  point.y+=.20*m.root.scale.y
  g.cam.fov=41.
 elif m.prayer==1 and t>=9.:
  var u=smoothstep(9.,11.,t)
  prayers.sandalwood(m).show()
  point=focus_site.to_local(m.head.to_global(Vector3(0,.118,-.085)))
  eye=point+Vector3(.22-.13*u,.05,-.78)
  g.cam.fov=31.
 elif m.prayer==1:
  var u=smoothstep(7.,9.,t)
  eye=at+Vector3(1.62+.35*u,1.38+.38*u,-.19+.27*u)
  point.y+=.12
  g.cam.fov=50.
 else:
  var u=smoothstep(7.,11.,t)
  eye=Vector3(3.21+.64*u,1.70+.82*u,.83+1.34*u)
  point=Vector3(.45,1.48,1.95)
  g.cam.fov=51.
 g.cam.global_position=focus_site.to_global(eye)
 g.cam.look_at(focus_site.to_global(point),Y)
 if t>=11.:
  if m.prayer==1:
   g.flags["kuri_day"]=g.day
   prayers.sandalwood(g.hero).show()
  end_prayer()

func end_prayer():
 if scene_time<0.:return
 scene_time=-1.
 player_figure.root.queue_free()
 player_figure=null
 g.hero.root.visible=saved.shown
 g.cam.global_transform=saved.camera
 g.cam.fov=saved.fov
 g.jeep.freeze=saved.freeze
 g.active=""
 g.prompt=""
 g.update_prompt()
