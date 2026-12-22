extends "res://cast.gd"
var feeding_point=Vector3.ZERO
var feeding_time=0.
var paws=[]
var canine
var village_dog=preload("res://village_dog.gd").new()
var player_vehicle_speed=0.
var nervous=0.
func critter(shape_height,radius,start):
 var node=CharacterBody3D.new()
 node.collision_layer=16
 node.collision_mask=1|2|4|16
 node.floor_snap_length=.24
 node.floor_max_angle=.91
 node.position=start+UP*.18
 var collider=CollisionShape3D.new()
 collider.shape=CapsuleShape3D.new()
 collider.shape.radius=radius
 collider.shape.height=shape_height
 collider.position=UP*(shape_height*.5+.005)
 node.add_child(collider)
 add_child(node)
 return node

var wander_rng=RandomNumberGenerator.new()

func dry_walk(here,home,stride,radius):
 var best=-INF
 var target=here
 var pull=smoothstep(radius*.5,radius,here.distance_to(home))
 if self.mins>1040. or self.mins<330.:pull=1.
 for i in 8:
  var dir=Vector3.FORWARD.rotated(UP,wander_rng.randf_range(0.,TAU))
  var p=here+dir*wander_rng.randf_range(.32,1.)*stride
  if not in_region(p.x,p.z,2.) or road_distance(p.x,p.z)<3.55:continue
  if river_depth(p.x,p.z)>.04 or river_depth((p.x+here.x)*.5,(p.z+here.z)*.5)>.04:continue
  p.y=surface_height(p.x,p.z)
  if absf(p.y-here.y)>.55:continue
  var score=wander_rng.randf()+pull*dir.dot(here.direction_to(home))*2.
  if score>best:
   target=p
   best=score
 return target

func steer_animal(node,goal,pace,accel,dt):
 var delta=goal-node.position
 delta.y=0.
 var f=delta.normalized()
 if delta.length()<.14:pace=0.
 if pace>.01:
  var desired=f
  f=Vector3.ZERO
  var first=node.position+UP*.25
  for k in [0.,.64,-.64,1.1,-1.1,1.65,-1.65]:
   var ray=desired.rotated(UP,k)
   var ahead=first+ray*(.59+pace*.21)
   if river_depth(ahead.x,ahead.z)>.05:continue
   var ask=PhysicsRayQueryParameters3D.create(first,ahead,1|2|4|16,[node.get_rid()])
   if get_world_3d().direct_space_state.intersect_ray(ask).is_empty():
    f=ray
    break
 var horizontal=node.velocity
 horizontal.y=0
 horizontal=horizontal.move_toward(f*pace,dt*accel)
 node.velocity=horizontal
 node.velocity.y=-.45 if node.is_on_floor() else -2.2
 node.move_and_slide()
 if node.position.y< -2.8:node.position=goal+UP*.32
 return horizontal


var wildlife=preload("res://wildlife.gd").new()
var egret_flock=[]
var fowl=[]
var yard_dog:Node3D
var dog_tail:Node3D
var dog_legs=[]
var sluice:Node3D
var lamp_flame:MeshInstance3D
var stove_flame:MeshInstance3D
var well=preload("res://well21.gd").new()
var stir_time=0.
var farm_level=.03
var dog_home=Vector3(-4.25,0,4.35)
var dog_target=dog_home
var dog_timer=1.
var hand_anim=0.
var uniforms=[]
var water_clock=0.
var wildlife_clock=0.
var fishing_wave=8.
var boat_blade:Node3D
var birds_fled=0
var foam_rings=[]
var clouds=[]
var new_roots=[]
var villagers_home=[]
var tea_cups=[]
var fish_silhouettes=[]

func home_furnishings():
 # The potted cuttings sit below the swing of the timber shutters.
 var c=Craft.new()
 for z in [20.52,25.48]:
  c.box(Vector3(-9.143,.581,z),Vector3(.363,.049,.91),wood)
  for side in [-1,1]:
   c.box(Vector3(-9.263,.458,z+.321*side),Vector3(.054,.227,.057),wood)
   c.rod(Vector3(-9.383,.364,z+.321*side),Vector3(-9.046,.562,z+.321*side),.026,wood)
  for dx in [-.25,0,.25]:
   var p=Vector3(-9.143,.606,z+dx)
   c.rod(p,p+UP*.18,.088,red,.115)
   for j in 6:c.rod(p+UP*.15,p+Vector3(rr(-.13,.13),rr(.25,.48),rr(-.11,.11)),.025,leaf,.004)
 for z in [19.25,26.8]:
  c.rod(Vector3(-8.1,.34,z),Vector3(-8.1,.67,z),.26,red,.19)
  for j in 13:
   var top=Vector3(-8.1+rr(-.31,.31),rr(1.02,1.55),z+rr(-.31,.31))
   c.rod(Vector3(-8.1,.64,z),top,.017,green)
   var leaves=green*rr(.72,1.21)
   var axis=Vector3(.83,.58,sin(j*2.4))
   var garden=preload("res://verge.gd")
   garden.leaves(c,top,leaves,.19,j)
   garden.leaves(c,top.lerp(Vector3(-8.1,.64,z),.46),leaves.darkened(.23),.22,j+.7)
   if j%2==0:garden.flower(c,top,axis,.103,Color("c91e35"))
 for i in 11:
  var t=i/10.
  c.rod(Vector3(-7.98,2.67,21.4+3.2*t),Vector3(-7.98,2.54-.18*sin(t*PI),21.4+3.2*t),.019,wood)
  c.egg(Vector3(-7.98,2.53-.18*sin(t*PI),21.4+3.2*t),Vector3(.072,.083,.077),brass if i%2==0 else red)
 var blossoms=c.flush(self)
 blossoms.material_override=plaster
 for i in 16:
  var p=Vector3(rr(-.25,.25),rr(.04,.42),rr(-.25,.25))
  c.rod(Vector3(0,-.42,0),p,.009,leaf,.005,4)
  preload("res://verge.gd").flower(c,p,Vector3(.9,.8,sin(i)),.096,Color("f54844"))
 new_roots.append(c.flush(self,Vector3(-8.1,1.24,19.25)))
 # Bed with cane edge and folded blanket.
 c.box(Vector3(-12.45,.76,26.1),Vector3(2.3,.17,1.29),wood)
 c.box(Vector3(-12.45,.92,26.1),Vector3(2.17,.18,1.22),ivory)
 c.egg(Vector3(-13.22,1.06,26.11),Vector3(.33,.119,.46),pale)
 c.box(Vector3(-11.85,1.035,26.1),Vector3(.71,.07,1.24),teal)
 for i in 5:c.box(Vector3(-11.57-i*.074,1.075,26.1),Vector3(.023,.016,1.24),brass)
 for x in [-13.45,-11.45]:
  for z in [25.59,26.59]:c.rod(Vector3(x,.33,z),Vector3(x,.82,z),.077,wood)
 solid(-12.45,26.1,2.33,1.36,1)
 # Hearth, earthenware, spice shelf, timber table and brass pot.
 c.box(Vector3(-12.52,.64,19.67),Vector3(2.38,.58,1.02),red)
 c.box(Vector3(-12.52,.96,19.67),Vector3(2.45,.09,1.09),dark)
 for h in [1.69,2.18]:
  c.box(Vector3(-12.36,h,19.27),Vector3(2.92,.081,.41),wood)
  for i in 8:
   var p=Vector3(-13.54+i*.33,h,19.29)
   c.rod(p,p+UP*.26,.107,[ivory,red,teal,brass][i%4],.079)
   c.rod(p+UP*.26,p+UP*.29,.087,dark)
 solid(-12.52,19.67,2.42,1.12,1.23)
 c.box(Vector3(-13.37,1.14,23.35),Vector3(.81,.1,1.73),wood)
 for x in [-13.68,-13.06]:
  for z in [22.64,24.06]:c.rod(Vector3(x,.34,z),Vector3(x,1.14,z),.056,wood)
 c.box(Vector3(-13.37,1.45,23.35),Vector3(.28,.51,.86),Color("6a4226"))
 c.box(Vector3(-13.216,1.5,23.35),Vector3(.031,.28,.73),dark)
 for k in 13:c.box(Vector3(-13.186,1.5,23.08+k*.042),Vector3(.02,.26,.016),brass)
 for z in [23.59,23.43]:c.rod(Vector3(-13.19,1.32,z),Vector3(-13.12,1.32,z),.049,pale)
 c.rod(Vector3(-13.32,1.66,23.44),Vector3(-13.46,2.24,23.78),.011,pale)
 solid(-13.37,23.35,.85,1.76,1.3)
 for z in [22.07,23.97]:
  c.rod(Vector3(-10.3,2.95,z),Vector3(-10.3,2.35,z),.016,dark)
  c.rod(Vector3(-10.3,2.28,z),Vector3(-10.3,2.36,z),.19,brass,.04)
 c.rod(Vector3(-8.28,.35,25.49),Vector3(-8.28,1.37,25.49),.058,brass)
 for y in [.39,.53,1.25]:c.rod(Vector3(-8.28,y,25.49),Vector3(-8.28,y+.075,25.49),.21,brass,.147)
 c.flush(self).material_override=plaster
 var glow=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.albedo_color=Color("ffcd68")
 c.egg(Vector3.ZERO,Vector3(.055,.139,.061),brass)
 lamp_flame=c.flush(self,Vector3(-8.28,1.47,25.49))
 lamp_flame.material_override=glow
 stove_flame=preload("res://aduppu.gd").build(self)
 hearth=OmniLight3D.new()
 hearth.omni_range=1.46
 hearth.light_color=Color("ff8126")
 add_child(hearth)
 hearth.position=stove_flame.position+Vector3(0,.076,.114)
 lit_lamp=OmniLight3D.new()
 lit_lamp.omni_range=6.
 lit_lamp.light_color=Color("ffbf64")
 add_child(lit_lamp)
 lit_lamp.position=lamp_flame.position+UP*.26
 var inside=OmniLight3D.new()
 inside.omni_range=5.
 inside.light_color=Color("ffe1ac")
 inside.light_energy=1.4
 add_child(inside)
 inside.position=Vector3(-11.42,2.33,23.)
 return inside

func make_yard():
 var p=Vector3(-5.04,0,17.76)
 well.setup(self,p)
 # Sluice and spillway beside the first bund.
 var q=Vector3(16.4,0,12.97)
 for x in [-.83,.83]:b.box(q+Vector3(x,.48,0),Vector3(.18,1.02,.23),wood)
 b.box(q+UP*.71,Vector3(1.89,.151,.21),wood)
 b.flush(self).material_override=plaster
 for i in 4:b.box(UP*(i*.152),Vector3(1.46,.147,.12),Color("68472d"))
 b.rod(UP*.1,UP*1.1,.056,dark)
 b.rod(UP*1.05-R*.24,UP*1.05+R*.24,.055,wood)
 sluice=b.flush(self,q+UP*.074+Z*.09)
 solid(q.x,q.z,1.75,.23,.69)
 # Outside the tea shop, a long bench and newspaper.
 b.box(Vector3(-4.91,.47,-.2),Vector3(.52,.092,2.71),wood)
 for z in [-1.25,.9]:b.box(Vector3(-4.91,.22,z),Vector3(.4,.44,.136),wood)
 b.flush(self)
 solid(-4.91,-.2,.52,2.71,.54)
 boat_blade=Fleet.mount(canoe,'paddle')
 boat_blade.visible=false
 river_life.setup(self)
 fish_school.setup(self)

var fish_school=preload("res://river_fish.gd").new()
const Hens=preload("res://hens.gd")
func animals():
 wildlife.build(self)
 for i in 8:
  var chicken=Node3D.new()
  add_child(chicken)
  var hue=[Color("ac5726"),Color("372f2a"),ivory][i%3]
  var h=Hens.build(self,chicken,hue,i)
  var base=Vector3(-4.93,0,rr(13.8,16.6)) if i<4 else Vector3(14.08,0,rr(-15.95,-15.12))
  chicken.position=base+R*rr(-1.2,1.2)
  paws.append(critter(.36,.115,chicken.position))
  h.nest=base
  fowl.append(h)
 village_dog.make(self)

func flock_presence(i,show):
 var h=fowl[i]
 if h.body.visible==show:return
 h.body.visible=show
 paws[i].collision_layer=16 if show else 0
 paws[i].collision_mask=23 if show else 0
 paws[i].velocity=Vector3.ZERO
 if show:
  paws[i].position=h.nest+UP*.15
  h.body.position=paws[i].position

func life_tick(dt,where,playing,near_dog,fed):
 wildlife_clock+=dt
 var t=wildlife_clock
 wildlife.tick(self,dt,where,t)
 feeding_time=maxf(0.,feeding_time-dt)
 var tick=minf(.06,dt)
 for i in fowl.size():
  var chicken=fowl[i]
  # A caught bird stays off the ground until a new flock arrives at dawn.
  flock_presence(i,int(self.flags.get("hen_%d"%i,-1))!=self.day)
  if not chicken.body.visible or chicken.chasing:continue
  chicken.spooked=maxf(0.,chicken.spooked-dt)
  var u=chicken.body
  var a=chicken.phase
  chicken.wait=chicken.get("wait",0.)-dt
  if chicken.wait<=0.:
   chicken.patch=dry_walk(u.position,chicken.nest,3.8,15.)
   chicken.wait=chicken.patch.distance_to(u.position)/.68+wander_rng.randf_range(.75,3.2)
  var target=chicken.patch
  var danger=where if where.distance_to(u.position)<yard_dog.position.distance_to(u.position) else yard_dog.position
  var rush=1.35+.23*minf(9.,absf(player_vehicle_speed))
  var flee=u.position.distance_to(danger)<rush or chicken.spooked>0.
  var feeding=feeding_time>0 and u.position.distance_to(feeding_point)<6.
  if feeding:
   target=feeding_point+Vector3(sin(a)*.56,0,cos(a)*.56)
  if flee:target=u.position+(u.position-danger).normalized()*2.3
  if flee or feeding:chicken.wait=0.
  var vel=steer_animal(paws[i],target,2.72 if flee else .68,9.,tick)
  if vel.length()>.1:u.rotation.y=lerp_angle(u.rotation.y,atan2(-vel.x,-vel.z),tick*8.)
  u.position=paws[i].position
  if where.distance_squared_to(u.position)<42.*42.:Hens.animate(chicken,dt,vel.length(),feeding,flee)
 village_dog.tick(self,dt,where,playing,near_dog,fed)
 fish_school.tick(self,dt,where)
