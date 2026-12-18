extends RefCounted

# Trees own stable fruit sockets. Only the stone and dislodged fruit need
# trajectories. Nearby leaves are pooled, distant crowns sway in the shader.
const Air=preload("res://breeze.gd")
const C=preload("res://craft.gd")
const Woods=preload("res://woodland.gd")
const U=Vector3.UP
const G=9.81
const PICK=.78
const Motion=preload("res://throw_motion.gd")
const Drape=preload("res://mango_drape.gd")
const Landing=preload("res://mango_landing.gd")
const RELEASE=Motion.RELEASE
const FOLLOW=Motion.FOLLOW
var motion=Motion.new()
var shoulder_view=0.
var look_point=Vector3.ZERO
var trail_time=0.
var trail_v=Vector3.ZERO
var trail_a=Vector3.ZERO
var trail_origin=Vector3.ZERO
var trail_fade=0.
var preview_start=Vector3.ZERO
var preview_velocity=Vector3.ZERO
var preview_time=0.
const GOLD=Color("ffc250")
const SHADE=Color("594937")
var orchards=[]
var leaves=[]
var sources={}
var nearby=[]
var cell=Vector2i(90000,90000)
var cooldown=.3
var r=RandomNumberGenerator.new()
var stone:MeshInstance3D
var holding=false
var phase="idle"
var clock=0.
var target
var pending
var choices=[]
var cursor=0
var power=0.
var contest=preload("res://orchard_round.gd").new()
var high_arc=false
var crosswind=0.
var miss=INF
var trim=0.
var focus=0.
var gravity=Vector3.DOWN*G
var startled=false
var birds=[]
var launch=Vector3.ZERO
var velocity=Vector3.ZERO
var duration=0.
var ready=false
var previous_day=-1
var fall_timer=72.
var flying=[]
var settled=[]
var pick_at=Vector3.ZERO
var recovery=0.

func setup(g):
 r.seed=19840622
 var b=C.new()
 b.egg(Vector3.ZERO,Vector3(.041,.033,.035),Color("a6957b"),8,4)
 stone=b.flush(g)
 stone.name="Laterite pebble"
 stone.visible=false
 # A mango has a broad shoulder and a smaller, off-axis beak.
 var rings=[[-.147,-.029,.003],[-.12,-.014,.049],[-.066,-.005,.086],[.018,.0,.105],[.082,.005,.085],[.114,.005,.051],[.123,.0,.003]]
 for i in 6:
  for k in 12:
   var q=Woods.ray(k*TAU/12.)*Vector3(1.,1.,.78)
   var n=Woods.ray((k+1)*TAU/12.)*Vector3(1.,1.,.78)
   var a=rings[i]
   var d=rings[i+1]
   var p=Vector3(a[1],a[0],0)
   var v=Vector3(d[1],d[0],0)
   var c=GOLD.lerp(Color("ec6b26"),smoothstep(-.1,1.,q.z)*.91).lerp(Color("b6bf38"),smoothstep(2.,6.,float(i))*.87)
   b.face(p+q*a[2],v+q*d[2],v+n*d[2],p+n*a[2],c)
 b.rod(U*.106,U*.164,.012,SHADE,.009,5)
 var model=b.flush(g)
 for tree in g.mango_sites:
  var plot={"center":tree.center,"crop":[]}
  for at in tree.sites:
   var obj=MeshInstance3D.new()
   obj.mesh=model.mesh
   obj.position=at
   obj.rotation.y=r.randf_range(-PI,PI)
   obj.visibility_range_end=46.
   g.add_child(obj)
   plot.crop.append({"obj":obj,"at":at,"state":"ripe","date":-1,"v":Vector3.ZERO,"age":0.,"spin":0.,"hits":0})
  # A fallen forked stick, separate from the crop and pebble mesh.
  var at=tree.center+Vector3(.8,0,.82)
  at.y=g.surface_height(at.x,at.z)+.044
  b.rod(Vector3(-.66,0,0),Vector3(.06,0,.045),.033,Color("8c5b34"),.027)
  b.rod(Vector3(.06,0,.045),Vector3(.9,.042,-.01),.027,Color("b18354"),.012)
  b.rod(Vector3(.36,.015,.027),Vector3(.59,.083,.22),.017,Color("aa7949"),.008)
  plot.branch=b.flush(g,at)
  plot.branch.visibility_range_end=22.
  plot.bird=preload("res://orchard_myna.gd").new()
  plot.bird.setup(g,plot,(orchards.size()%6+.5)*TAU/6.)
  birds.append(plot.bird)
  orchards.append(plot)
  # Small scatter patches show where to search for a loose pebble.
  for i in 33:
   var v=tree.center+Woods.ray(i*2.4)*r.randf_range(1.56,3.64)
   if g.in_field(v.x,v.z) or g.near_building(v.x,v.z,.68):continue
   for j in 4:
    var p=v+Woods.ray(j*1.93)*r.randf_range(.054,.235)
    p.y=g.surface_height(p.x,p.z)+.012
    b.egg(p-tree.center,Vector3(.062,.039,.045)*r.randf_range(.53,1.42),Color("a38863")*r.randf_range(.72,1.1),5,3)
  if not b.vertices.is_empty():
   var scatter=b.flush(g,tree.center)
   scatter.visibility_range_end=23.
   scatter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 model.free()
 for at in g.wind_trees:
  var id=_cell(at)
  if not sources.has(id):sources[id]=[]
  sources[id].append(at)
 for i in 14:
  Woods.blade(b,Vector3.ZERO,Vector3(.172,-.027,0),.048,[Color("9c9b38"),Color("d38b3b"),Color("8aa337"),Color("caa654")][i%4])
  var obj=b.flush(g)
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  obj.visible=false
  leaves.append({"obj":obj,"life":0.,"k":i*.91,"rest":0.})
 ready=true

func _cell(p):
 return Vector2i(floori(p.x/20.),floori(p.z/20.))

func _shed(g,dt,wind):
 var where=_cell(g.pos)
 if where!=cell:
  cell=where
  nearby.clear()
  for x in range(-1,2):
   for z in range(-1,2):
    nearby.append_array(sources.get(cell+Vector2i(x,z),[]))
 cooldown-=dt
 var scatter=cooldown<=0. and not nearby.is_empty()
 for leaf in leaves:
  var obj=leaf.obj
  if leaf.life<=0.:
   if not scatter:continue
   var source=nearby[r.randi_range(0,nearby.size()-1)]
   var at=source+Woods.ray(r.randf_range(0.,TAU))*r.randf_range(1.1,2.82)
   if at.distance_squared_to(g.pos)>22.*22.:continue
   scatter=false
   cooldown=r.randf_range(.42,1.26)/(wind.length()+.39)
   obj.position=at
   obj.visible=true
   leaf.life=10.
   leaf.rest=0.
  leaf.life-=dt
  if leaf.rest>0.:
   leaf.rest+=dt
   if leaf.rest>2.5:leaf.life=0.
  else:
   var t=leaf.k+leaf.life*3.5
   obj.position+=(wind*1.29+Vector3(sin(t)*.33,-.92+.26*cos(t),cos(t*.88)*.51))*dt
   obj.rotation=Vector3(sin(t)*1.21,t*1.16,cos(t)*.78)
   var ground=g.surface_height(obj.position.x,obj.position.z)+.036
   if obj.position.y<ground:
    leaf.rest=.01
    obj.position.y=ground
    obj.rotation=Vector3(0,t,0)
  if leaf.life<=0.:obj.visible=false

# A pebble can keep bouncing after the player has regained balance.
# Suppress competing interaction hints until it comes to rest.
func following_shot():
 return recovery>0. or phase in ["flight","bounce"]

func busy():
 return contest.active or recovery>0. or (holding and phase in ["collect","pick","aim","throw"])

func _free_hands(g):
 return g.mode=="foot" and g.board.is_empty() and not (g.in_house or g.swimming.wet or g.tea or g.umbrellas.requested)

func _close(g):
 var best=null
 var range2=1.08*1.08
 for f in settled:
  var d=g.pos.distance_squared_to(f.obj.position)
  if d<range2:
   best=f
   range2=d
 return best

func _nearest(g):
 var best=null
 var score=4.75*4.75
 for tree in orchards:
  var d=g.pos.distance_squared_to(tree.center)
  if d>score:continue
  if tree.bird.state=="perch" and tree.bird.obj.visible:
   best=tree
   score=d
   continue
  for f in tree.crop:
   if f.state=="ripe":
    best=tree
    score=d
    break
 return best

func _choices(g):
 var result=[]
 for tree in orchards:
  if tree.center.distance_squared_to(g.pos)>81.:continue
  for f in tree.crop:
   if f.state!="ripe":continue
   var diff=f.at-(g.pos+U*1.38)
   if diff.length_squared()>70.56:continue
   var score=diff.length()*.15-diff.normalized().dot(-g.cam.global_basis.z)*2.1
   # The trunk can obscure a far-side fruit, including from a steep angle.
   var line=Geometry3D.get_closest_point_to_segment(tree.center+U*1.88,g.pos+U*1.3,f.at)
   if Vector2(line.x-tree.center.x,line.z-tree.center.z).length()<.50:score+=5.
   result.append({"f":f,"score":score})
  if tree.bird.state=="perch" and tree.bird.obj.visible:
   result.append({"f":tree.bird,"score":20.+tree.bird.at.distance_to(g.pos)})
 result.sort_custom(func(a,b):return a.score<b.score)
 return result

func prompt(g):
 if not ready or not _free_hands(g):return false
 if phase=="idle":
  if _close(g):
   g.prompt="Pick up the mango" if g.fruit<99 else "Mango basket full"
   if _nearest(g):g.prompt+="   ·   T   Mango Toss"
  elif _nearest(g) and not g.in_field(g.pos.x,g.pos.z):
   g.prompt="Pick up pebble   ·   T   Mango Toss"
   if "catches" in g and g.catches.branch_near(g):g.prompt="Pebble    T   Mango Toss    B   Branch"
  else:return false
 elif phase=="aim":
  g.prompt="Throw when green" if contest.active else "Throw when green   ·   T   Mango Toss"
 elif phase in ["pick","throw","collect"]:
  g.prompt="Wait   ·   Picking up mango" if phase=="collect" else ("Wait   ·   Picking up pebble" if phase=="pick" else "Wait   ·   Throwing")
 else:return false
 g.active="Grove"
 return true

func interact(g):
 if recovery>0. or not _free_hands(g):return
 if phase=="aim":
  _preview(g.hero)
  phase="throw"
  clock=0.
  return
 if phase!="idle":return
 var f=_close(g)
 if f:
  if g.fruit>=99:
   g.message("Leave a mango for the squirrel or stow some in a car boot.",2.7)
   return
  pending=f
  phase="collect"
  holding=true
  clock=0.
  pick_at=f.obj.position
  return
 if not _nearest(g):return
 _pick(g)

func _pick(g):
 choices=_choices(g)
 if contest.active:
  choices=choices.filter(func(c):return c.f is Dictionary)
  if not contest.choose(choices):
   contest.feedback="Tree cleared!   ·   Collect your mangoes"
   contest.finish()
   return
 if choices.is_empty():return
 target=choices[0].f
 contest.end_time=0.
 phase="pick"
 clock=0.
 cursor=0
 trim=0.
 power=0.
 focus=.48
 high_arc=false
 crosswind=0.
 gravity=Vector3.DOWN*G
 holding=true
 # The nearby patch contains loose stones. Expose the exact stone at the
 # player's feet before bending to retrieve it.
 pick_at=g.hero.root.to_global(Vector3(.32,.0,-.53))
 pick_at.y=g.surface_height(pick_at.x,pick_at.z)+.035
 stone.position=pick_at
 stone.visible=true

func control(g,key):
 if recovery>0. and key in [KEY_E,KEY_T,KEY_TAB,KEY_Q,KEY_B]:return true
 if key==KEY_ESCAPE and contest.active:
  contest.cancel()
  if phase in ["aim","pick","throw"]:_clear()
  g.message("Left Mango Toss   ·   Fallen fruit is yours to collect",2.)
  return true
 if key==KEY_T and not contest.active and phase in ["aim","idle"] and g.active=="Grove" and _free_hands(g):
  if contest.start(g,_nearest(g)):
   _clear()
   _pick(g)
  return true
 if contest.active and not holding and key in [KEY_E,KEY_T,KEY_Q,KEY_TAB,KEY_B]:return true
 if not holding:return false
 if key==KEY_ESCAPE:
  _clear()
  return true
 if key==KEY_SPACE and phase in ["pick","aim"]:
  high_arc=not high_arc
  return true
 if key in [KEY_TAB,KEY_Q]:
  if phase in ["pick","aim"]:
   cursor=posmod(cursor+(-1 if key==KEY_Q else 1),choices.size())
   target=choices[cursor].f
   trim=0.
   focus=.42
  return true
 if key==KEY_E:
  interact(g)
  return true
 return false

func _clear(keep_follow=false):
 motion.release_hands()
 if pending!=null and pending.state=="ground":pending.obj.position=pick_at
 if stone:stone.visible=false
 pending=null
 if not keep_follow:recovery=0.
 holding=false
 choices.clear()
 phase="idle"
 clock=0.
 target=null

func hang_time(d):
 # A lob buys clearance above the trunk at the cost of more wind drift.
 return clampf(1.13+.033*d,1.18,1.41) if high_arc else clampf(.36+.052*d,.41,.84)

func _speed(p,q,seconds):
 var right=(q-p).cross(U).normalized()
 # Set the neutral range with the headwind component. The player
 # still needs to steer into the crosswind and time the release.
 var forward=U.cross(right)
 var range_drift=.5*seconds*seconds*gravity.dot(forward)
 return ((q+right*trim-forward*range_drift-p)/seconds+U*(G*seconds*.5))*(.5+power)

func _preview(m):
 preview_start=m.root.to_global(Motion.socket(high_arc))
 preview_time=hang_time(preview_start.distance_to(target.at))
 preview_velocity=_speed(preview_start,target.at,preview_time)
 crosswind=.5*preview_time*preview_time*gravity.dot((target.at-preview_start).cross(U).normalized())

func _arc(t):
 return launch+velocity*t+gravity*(.5*t*t)

func _release(g):
 holding=false
 clock=0.
 phase="flight"
 recovery=FOLLOW
 startled=false
 miss=INF
 launch=stone.position
 duration=hang_time(launch.distance_to(target.at))
 velocity=_speed(launch,target.at,duration)
 trail_v=velocity
 trail_origin=launch
 trail_a=gravity
 trail_time=0.
 trail_fade=1.
 look_point=target.at
 motion.release_hands()
 g.sound(295.,.118,.29,.084)

func _drop(f,v):
 Landing.drop(f,v,r)
 flying.append(f)

func _flight(g,dt):
 # Sweep each travelled segment, clipped at solid obstacles. Sphere entry
 # distance makes the nearest real fruit win even at low frame rates.
 var p=stone.position
 var q=_arc(clock)
 var ray=PhysicsRayQueryParameters3D.create(p,q,1|2|4|16)
 var hit=g.get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit.is_empty():q=hit.position
 miss=minf(miss,target.at.distance_to(Geometry3D.get_closest_point_to_segment(target.at,p,q)))
 var direction=(q-p).normalized()
 var travel=q.distance_to(p)
 var fruit=null
 for tree in orchards:
  if tree.center.distance_squared_to(p)>64.:continue
  for f in tree.crop:
   if f.state!="ripe":continue
   var offset=f.obj.position-p
   var along=direction.dot(offset)
   var discriminant=.146*.146-offset.length_squared()+along*along
   if discriminant<0.:continue
   var half_chord=sqrt(discriminant)
   var entry=maxf(0.,along-half_chord)
   if along+half_chord<0. or entry>travel:continue
   fruit=f
   travel=entry
 if fruit:q=p+direction*travel
 for bird in birds:
  if bird.state!="perch" or not bird.obj.visible:continue
  if Geometry3D.get_closest_point_to_segment(bird.at,p,q).distance_squared_to(bird.at)<1.05:
   bird.startle(g)
   startled=true
   g.message("The myna took flight!",1.85)
 stone.position=q
 stone.rotate_x(15.*dt)
 trail_time=clock-dt+dt*clampf(travel/maxf(.00001,p.distance_to(_arc(clock))),0.,1.)
 var impact=velocity+gravity*trail_time
 var reason=""
 if fruit:
  var normal=(q-fruit.obj.position).normalized()
  _drop(fruit,Landing.impulse(impact,normal))
  if not contest.active:
   g.sound(750.,.083,.34,.162)
   g.message("Mango down!   ·   Follow the gold diamond" if is_same(fruit,target) else "Another mango fell!   ·   Watch where it rolls",2.)
  velocity=impact.bounce(normal)*.24
 elif not hit.is_empty() or q.y<=g.surface_height(q.x,q.z)+.04 or clock>=3.:
  var earth=hit.is_empty() or (hit.normal.y>.64 and absf(q.y-g.surface_height(q.x,q.z))<.22)
  if not earth:reason="Blocked   ·   Try a lob or the other side of the tree" if not high_arc else "Blocked   ·   Try the other side of the tree"
  else:
   var offset=trim+crosswind
   var correction="aim left" if offset>0. else "aim right"
   if absf(offset)<.14:correction="too soft" if power<.5 else "too strong"
   reason=("Close!   %d cm off   ·   "%roundi(miss*100.) if miss<.40 else "Missed   ·   ")+correction
  if not startled and not contest.active:g.message(reason,1.95)
  velocity=impact.bounce(U if hit.is_empty() else hit.normal)*.19
 else:return
 contest.settle(g,target,fruit,launch,reason)
 phase="bounce"
 clock=0.

func _fruit(g,dt):
 for i in range(flying.size()-1,-1,-1):
  var f=flying[i]
  if Landing.update(g,f,dt):
   flying.remove_at(i)
   settled.append(f)

func _dawn(g):
 if previous_day==g.day:return
 previous_day=g.day
 for tree in orchards:
  for f in tree.crop:
   if f.state=="taken" and f.date<g.day:_ripen(f)

func _ripen(f):
 f.obj.position=f.at
 f.obj.rotation.z=0.
 f.obj.visible=true
 f.state="ripe"
 f.date=-1

func tick(g,dt):
 if "catches" in g:
  var loose=g.stock.get("branch",0)<1 and g.stock.get("rod",0)<1
  for tree in orchards:
   if tree.branch.visible!=loose:tree.branch.visible=loose
 if not ready:return
 var framing=contest.active or phase in ["pick","aim","throw","flight"] or recovery>0.
 shoulder_view=move_toward(shoulder_view,1. if framing else 0.,dt*1.31)
 if phase!="flight":trail_fade=maxf(0.,trail_fade-dt*5.)
 contest.end_time=maxf(0.,contest.end_time-dt)
 contest.pulse=maxf(0.,contest.pulse-dt)
 if contest.active and (not _free_hands(g) or g.pos.distance_to(contest.home)>5.4):contest.cancel()
 _dawn(g)
 var wind=Air.sample(g.game_time,g.pos,g.weather_amount)
 g.arbor_shader.set_shader_parameter("breeze",Vector2(wind.x,wind.z))
 g.arbor_shader.set_shader_parameter("clock_s",g.game_time)
 _shed(g,dt,wind)
 for bird in birds:bird.tick(g,dt)
 fall_timer-=dt*(wind.length()+.54)
 if fall_timer<=0. and phase=="idle" and not contest.active:
  fall_timer=r.randf_range(63.,119.)
  var tree=_nearest(g)
  if tree and settled.size()<3:
   for f in tree.crop:
    if f.state=="ripe":
     _drop(f,wind*.4)
     break
 _fruit(g,dt)
 if phase=="idle":
  if contest.active and recovery<=0.:_pick(g)
  return
 clock+=dt
 if phase=="flight":
  _flight(g,dt)
  return
 if phase=="bounce":
  velocity.y-=G*dt
  stone.position+=velocity*dt
  if stone.position.y<=g.surface_height(stone.position.x,stone.position.z)+.032 or clock>1.5:_clear(true)
  return
 if not _free_hands(g):
  _clear()
  return
 if phase=="collect":
  if g.pos.distance_to(pick_at)>1.9:_clear()
  return
 if target==null or target.state not in ["ripe","perch"] or not target.obj.visible or target.at.distance_to(g.pos)>9.2:
  _clear()
  return
 if phase=="pick" and g.pos.distance_to(pick_at)>1.6:_clear()
 if phase=="aim":
  power=pingpong(clock*(.61+.044*contest.spent if contest.active else .61),1.)
  var steer=float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
  trim=clampf(trim+steer*dt*(1.64 if high_arc else 1.14),-2.9,2.9)
  # A gust acts during the whole flight. The challenge amplifies it as
  # the stones get lighter. Freeze this acceleration on release.
  gravity=wind*(1.45+.30*contest.spent if contest.active else .31)-U*G
  if focus>0. and "yaw" in g:
   focus-=dt
   var diff=target.at-g.pos
   g.yaw=lerp_angle(g.yaw,atan2(-diff.x,-diff.z),1.-exp(-dt*11.))
   var tilt=-.17
   if "view_dist" in g:
    # If the normal camera boom would crop a high mango, use the
    # player's eye height for a steep upward look under the canopy.
    var rise=diff.y-1.567*g.hero.profile.height/178.
    var gap=Vector2(diff.x,diff.z).length()
    var projected=atan2(rise*cos(tilt)+gap*sin(tilt),g.view_dist+gap*cos(tilt)-rise*sin(tilt))
    if projected>.43 or g.use_view:
     tilt=-clampf(atan2(rise,gap),.12,1.19)
   g.pitch=lerpf(g.pitch,tilt,1.-exp(-dt*13.))

func _hand(m):
 return m.hands[1].to_global(Motion.PALM)

func animate(g,dt):
 if not ready:return
 if recovery>0.:
  recovery=maxf(0.,recovery-dt)
  if _free_hands(g) and not holding and absf(g.speed)<.78:
   motion.follow(g,g.hero,look_point,FOLLOW-recovery)
  else:recovery=0.
 if not holding:return
 if not _free_hands(g):
  _clear()
  return
 var m=g.hero
 if phase in ["pick","collect"]:
  var x=clampf(clock/PICK,0.,1.)
  var a=smoothstep(0.,.49,x)*(1.-smoothstep(.54,1.,x))
  if phase=="collect":
   var v=pick_at-g.pos
   if v.length()>.3 and x<.49:m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-v.x,-v.z)+.36,dt*11.)
  Drape.bend(g,m,a,pick_at)
  motion.fingers(m,false,x>=.45 and pending==null)
  var grip=m.root.to_global(Vector3(.31,1.,-.301)).lerp(pick_at,a)
  Motion.reach(g,m,grip,Vector3(1.,-.64,.75))
  var obj=pending.obj if pending else stone
  obj.position=pick_at.lerp(_hand(m),smoothstep(.35,.56,x))
  if x<1.:return
  clock=0.
  if pending:
   pending.state="taken"
   pending.date=g.day
   pending.obj.visible=false
   settled.erase(pending)
   g.fruit+=1
   g.message("Ripe mango   ·   %d in your bag"%g.fruit,1.9)
   g.sound(533.,.19,1.28,.14)
   _clear()
   return
  phase="aim"
 var diff=target.at-g.pos
 if absf(g.speed)<.78 or phase=="throw":
  m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-diff.x,-diff.z),dt*12.)
 _preview(m)
 var aim_at=target.at+(target.at-preview_start).cross(U).normalized()*trim
 if phase=="aim":
  motion.aim(g,m,aim_at,power,dt)
 else:
  motion.drive_throw(g,m,aim_at,minf(RELEASE,clock),power,high_arc,preview_velocity)
 stone.position=_hand(m)
 if phase=="throw" and clock>=RELEASE-.000001:_release(g)

# HUD projection is read-only. It never rewrites an in-flight velocity.
func _trail(h,cam):
 if trail_fade<=0. or trail_time<=0.:return
 var last=Vector2.ZERO
 var visible=false
 for i in 11:
  var u=i*.1
  var t=trail_time-minf(.156,trail_time)*(1.-u)
  var p=trail_origin+trail_v*t+trail_a*(.5*t*t)
  if cam.is_position_behind(p):
   visible=false
   continue
  var px=cam.unproject_position(p)
  if visible:
   h.draw_line(last,px,Color(h.gold,.83*u*trail_fade),1.+u*2.,true)
  last=px
  visible=true
 if visible and phase=="flight":
  h.draw_arc(last,5.5,0.,TAU,20,Color(h.white,.76),1.4,true)

func _guide(h,cam):
 if phase=="pick":return
 var flow=fposmod(h.g.game_time*1.3,1.)
 var n=clampi(roundi(preview_time*29.),13,31)
 for i in n+1:
  var u=1. if i==n else (i+flow)/n
  var t=preview_time*u
  var p=preview_start+preview_velocity*t+gravity*(.5*t*t)
  if cam.is_position_behind(p):continue
  var uv=cam.unproject_position(p)
  var glow=.5+.5*cos(TAU*(u-h.g.game_time*.91))
  var radius=1.75+1.14*glow
  if i==n:
   h.draw_circle(uv,6.,h.shadow)
   h.draw_circle(uv,4.,h.white)
  else:
   h.draw_circle(uv,radius+1.,h.shadow)
   h.draw_circle(uv,radius,h.gold.lerp(h.white,glow*.68))

func draw(h):
 if not ready or h.g.mode!="foot" or h.g.in_house or h.g.dialogue!="":return
 var cam=h.g.cam
 _trail(h,cam)
 contest.draw(h)
 if phase in ["aim","pick","throw"] and target:
  var at=target.at
  var tip=preview_start if phase!="pick" else h.g.hero.root.to_global(Motion.socket(high_arc))
  _guide(h,cam)
  var visible=not cam.is_position_behind(at)
  var pt=cam.unproject_position(at) if visible else Vector2.ZERO
  visible=visible and Rect2(Vector2.ZERO,h.size).grow(-18.).has_point(pt)
  if visible:
   h.draw_arc(pt,16.,0.,TAU,36,h.shadow,4.,true)
   h.draw_arc(pt,16.,0.,TAU,36,h.white if contest.active else h.gold,2.,true)
  if phase in ["pick","throw"]:return
  var label="Myna" if target.state=="perch" else "Mango"
  var x=h.size.x*.5
  var y=h.size.y-234.
  h.box(Rect2(x-277.,y-25.,554.,74.),h.panel,11)
  var shift=roundi(crosswind*100.)
  var wind_text="Calm" if abs(shift)<1 else ("Wind   %d cm "%absi(shift)+("right" if shift>0 else "left"))
  wind_text+=("   ·   Aim %+d cm"%roundi(trim*100.))
  var distance="%.1f m"%tip.distance_to(at)
  var title="Gold mango   +50" if contest.active and is_same(target,contest.bonus) else ("Long shot   +30" if contest.active and tip.distance_to(at)>=4.3 else "Line up the white dot")
  h.line_text(x,y-6.,distance+"      ·      "+wind_text+"      ·      "+title,15,h.mint,null,true)
  var style="Space  Flat" if high_arc else "Space  Lob"
  var keys="Q / Tab  Target    A / D  Aim    "+style+"    Esc  Leave" if visible else "Face the tree     ·     Esc   Cancel"
  h.line_text(x,y+19.,"%s   %d/%d      "%[label,cursor+1,choices.size()]+keys,15,h.white,null,true)
  h.box(Rect2(x-210.,y+31.,420.,6.),h.shadow,3)
  var green=clampf(60./maxf(2.,tip.distance_to(at)),10.,25.)*(.72 if high_arc else 1.)
  h.box(Rect2(x-green,y+30.,green*2.,8.),Color("6ee798"),3)
  var marker=x-210.+420.*power
  h.draw_circle(Vector2(marker,y+34.),7.,h.ink)
  h.draw_circle(Vector2(marker,y+34.),5.,h.white)
  if absf(marker-x)<green:h.draw_arc(Vector2(marker,y+34.),10.,0.,TAU,24,Color("a3f999"),1.6,true)
  h.line_text(x-240.,y+39.,"Soft",13,h.mint,null,true)
  h.line_text(x+243.,y+39.,"Hard",13,h.mint,null,true)
 elif phase=="idle":
  for f in settled:
   var at=f.obj.position+U*.33
   if at.distance_squared_to(h.g.pos)>50. or cam.is_position_behind(at):continue
   h.diamond(cam.unproject_position(at),6.,h.gold)

func snapshot(world=null):
 var rows=[]
 for i in orchards.size():
  var tree=orchards[i]
  for k in tree.crop.size():
   var f=tree.crop[k]
   if f.state in ["ground","fall"]:
    var p=pick_at if f==pending else f.obj.position
    # Resolve mid-air fruit to its landing point on a reload, never award it twice.
    if f.state=="fall":p.y=(world.surface_height(p.x,p.z) if world else tree.center.y)+.106
    rows.append({"tree":i,"index":k,"ground":[p.x,p.y,p.z],"side":-1 if f.state=="ground" and sin(f.obj.rotation.z)<0. else 1})
   if f.state=="taken":rows.append({"tree":i,"index":k,"day":f.date})
 return {"harvest":rows,"toss_best":contest.best}

func reset():
 shoulder_view=0.
 trail_fade=0.
 contest.cancel()
 _clear()
 previous_day=-1
 flying.clear()
 settled.clear()
 for bird in birds:bird.settle()
 for tree in orchards:
  for f in tree.crop:_ripen(f)

func restore(data):
 reset()
 if not data is Dictionary:return
 var high=data.get("toss_best",0)
 contest.best=clampi(int(high),0,2000) if high is float or high is int else 0
 for rec in data.get("harvest",[]):
  if not rec is Dictionary:continue
  var i=int(rec.get("tree",-1))
  var k=int(rec.get("index",-1))
  if i<0 or i>=orchards.size() or k<0 or k>=orchards[i].crop.size():continue
  var f=orchards[i].crop[k]
  if f.state!="ripe":continue
  if rec.has("ground"):
   var xyz=rec.ground
   if not xyz is Array or xyz.size()!=3:continue
   var p=Vector3(float(xyz[0]),float(xyz[1]),float(xyz[2]))
   if not p.is_finite() or p.distance_squared_to(f.at)>49.:continue
   f.obj.position=p
   f.obj.rotation.z=-PI*.5 if rec.get("side")==-1 else PI*.5
   f.state="ground"
   settled.append(f)
   continue
  f.state="taken"
  f.date=int(rec.get("day",0))
  f.obj.visible=false
