extends RefCounted

# World-space history shared by all river users. An impulse belongs to
# the water parcel, not the next position of the object that made it.
var field=preload("res://river_field.gd").new()
var spray=preload("res://river_spray.gd").new()
const MAX_PATCHES=12
var patches:=PackedVector4Array() # X, Z, elapsed seconds, impact strength
var currents:=PackedVector2Array()
var published:=0
var last_swirl:=0.
var ferry_wet:=false
var ferry_tip:=Vector3.ZERO

class Trail:
 const SAMPLE=.31
 const LENGTH=12
 const LIFE=3.1
 var points:=PackedVector4Array() # X, Z, age, speed through water
 var drift:=PackedVector2Array()
 var count:=0
 var clock:=0.
 var contact:=0.
 var last:=Vector3.INF
 var elapsed:=0.
 var force:=0.
 var forward:=Vector3.FORWARD
 var uniform_name:String
 var length_name:String
 func _init(id:String):
  uniform_name=id
  length_name=id+"_count"
  points.resize(LENGTH)
  drift.resize(LENGTH)

 func reset(mat):
  count=0
  force=0.
  contact=0.
  last=Vector3.INF
  elapsed=0.
  clock=0.
  mat.set_shader_parameter(length_name,0)

 func sample(g,field,boat,speed:float,dt:float,is_ferry:bool):
  if not boat:return
  var p:Vector3=boat.position
  var nearby=p.distance_squared_to(g.actor.position)<46.*46.
  var flowing:Vector3=g.current_at(p) if nearby else Vector3.ZERO
  if not nearby or dt>.5 or (last!=Vector3.INF and p.distance_squared_to(last)>9.):
   if count or force>0.:reset(g.water_mat)
   last=Vector3.INF
   return
  var axis:Vector3=-boat.basis.z
  axis.y=0.
  axis=axis.normalized()
  if is_ferry:
   # The ferry can receive visual steps less often than the physics loop.
   elapsed+=dt
   var delta:=p-last
   delta.y=0.
   if last!=Vector3.INF and delta.length_squared()>.000001:
    speed=(delta/elapsed-flowing).dot(axis) if g.shuttle.phase=="cross" else 0.
    force=lerpf(force,clampf(speed,0.,4.),1.-exp(-elapsed*9.))
    elapsed=0.
   elif elapsed>.13:force=move_toward(force,0.,dt*9.)
  else:force=speed
  last=p
  var v:=absf(force)
  if force<0.:axis=-axis
  var moving:=v>.36
  if count==0 and not moving:return
  var flow:=Vector2(flowing.x,flowing.z)
  clock+=dt
  contact-=dt
  for i in count:
   var q:=points[i]
   q.x+=drift[i].x*dt
   q.y+=drift[i].y*dt
   q.z+=dt
   points[i]=q
  while count>0 and points[count-1].z>LIFE:count-=1
  if moving:
   var cut:=p+axis*2.13
   var head:=Vector4(cut.x,cut.z,0.,v)
   # Keep a live bow sample and store discrete parcels behind it. Cut
   # the strip at reversal rather than drawing across the whole canoe.
   if axis.dot(forward)<0.:count=0
   forward=axis
   if count==0 or clock>=SAMPLE:
    clock=fmod(clock,SAMPLE)
    count=mini(count+1,LENGTH)
    for i in range(count-1,0,-1):
     points[i]=points[i-1]
     drift[i]=drift[i-1]
   points[0]=head
   drift[0]=flow
   if contact<=0.:
    contact=.11
    var lift:=.035*smoothstep(.4,3.3,v)
    var beam:=axis.cross(Vector3.UP)*.38
    field.hit(cut+beam,lift,.35)
    field.hit(cut-beam,lift,.35)
    field.hit(p-axis*2.15,-lift*.65,.36)
  g.water_mat.set_shader_parameter(length_name,count)
  if count>1:g.water_mat.set_shader_parameter(uniform_name,points)

var player=Trail.new("trail_a")
var ferry=Trail.new("trail_b")

func reset(g):
 field.reset(g)
 player.reset(g.water_mat)
 ferry.reset(g.water_mat)
 spray.reset()
 patches.clear()
 currents.clear()
 last_swirl=0.
 ferry_wet=false
 ferry_tip=Vector3.ZERO
 published=0
 g.water_mat.set_shader_parameter("froth_count",0)

func height_at(point:Vector3)->float:
 return field.height_at(point)

func plunge(g,point:Vector3,velocity:Vector3):
 var relative:Vector3=velocity-g.current_at(point)
 var strength:=clampf(sqrt(relative.y*relative.y+.17*relative.length_squared())*.104,.32,1.)
 disturb(g,point,velocity,strength)

func disturb(g,p:Vector3,velocity:Vector3,strength:float,throw_drops=true):
 if p.distance_squared_to(g.actor.position)>34.*34.:return
 field.hit(p,-(.009+.196*strength),.2+.32*strength)
 if throw_drops:spray.burst(g,p,velocity,strength)
 var current:Vector3=g.current_at(p)
 var drift:=Vector2(current.x,current.z)+Vector2(velocity.x,velocity.z).limit_length(5.)*.055
 var slot:=patches.size()
 var patch:=Vector4(p.x,p.z,0.,strength)
 if slot<MAX_PATCHES:
  patches.append(patch)
  currents.append(drift)
 else:
  # A hard landing must survive overlapping minor paddle strokes.
  var minimum:=INF
  for i in slot:
   var q:=patches[i]
   var left:=q.w*(1.-q.z/(1.15+q.w*1.6))
   if left<minimum:
    minimum=left
    slot=i
  if strength<minimum:return
  patches[slot]=patch
  currents[slot]=drift

func _foam(g,dt:float):
 if patches.is_empty():return
 for i in range(patches.size()-1,-1,-1):
  var q:=patches[i]
  q.z+=dt
  if q.z>1.15+q.w*1.6:
   patches.remove_at(i)
   currents.remove_at(i)
  else:
   q.x+=currents[i].x*dt
   q.y+=currents[i].y*dt
   patches[i]=q
 if patches.size()!=published:
  published=patches.size()
  g.water_mat.set_shader_parameter("froth_count",published)
 if published>0:
  # Godot requires the uploaded uniform array to have its declared length.
  var data:=patches.duplicate()
  data.resize(MAX_PATCHES)
  g.water_mat.set_shader_parameter("froth",data)

func _ferry_blade(g,dt:float):
 var s=g.shuttle
 if not s.boat or s.phase!="cross" or s.power<.15 or not s.boat.visible:
  ferry_wet=false
  ferry_tip=Vector3.ZERO
  return
 var tip:Vector3=s.blade.to_global(Vector3.DOWN*1.91)
 var level:float=g.wave_height(tip,g.water_clock)
 var wet:=tip.y<level
 if wet!=ferry_wet and ferry_tip!=Vector3.ZERO:
  var velocity:Vector3=(tip-ferry_tip)/maxf(dt,.001)
  var axis:Vector3=-s.blade.global_basis.y
  var at:=tip
  if absf(axis.y)>.05:at+=axis*((level-tip.y)/axis.y)
  disturb(g,at,velocity.limit_length(6.),.23 if wet else .15)
 ferry_wet=wet
 ferry_tip=tip

func tick(g,dt:float):
 if dt<=0.:return
 var speed:float=g.speed if g.mode=="boat" and g.board.is_empty() else 0.
 player.sample(g,field,g.canoe,speed,dt,false)
 ferry.sample(g,field,g.shuttle.boat,0.,dt,true)
 _ferry_blade(g,dt)
 # The swimmer displaces the water at the shoulders. Passing swimmers,
 # hand strokes and boat impulses all enter the same local wave field.
 last_swirl-=dt
 if g.swimming.wet and g.swimming.blend>.62 and g.swimming.plunge<=0. and last_swirl<=0.:
  var pace:float=g.swimming.through_water
  if pace>.18:
   var power:=smoothstep(.18,1.65,pace)
   field.hit(g.actor.position-g.hero.root.global_basis.z*.4,.028*power,.34)
   last_swirl=.15
 field.tick(g,g.actor.position,dt,g.water_mat.get_shader_parameter("water_detail")<2)
 _foam(g,dt)
 spray.update(g)
