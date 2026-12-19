extends RefCounted

# Swimming is still controlled by the same CharacterBody3D. It never
# teleports across the bank or loses collision with bridge piers or boats.
const LEVEL=-.225
var strokes=preload("res://swim_pose.gd").new()
var blend=0.
var wet=false
var last_dry=Vector3.ZERO
var entered=false
var sample=0.
var step_time=0.
var pulse=0
var air=0.
var duration=.94
var vault=false
var takeoff=Vector3.ZERO
var through_water=0.
var plunge=0.

func on_bridge(g,p):
 return absf(p.y-g.DECK)<.22 and g.crossing_at(p.x,p.z)

func jump_target(g):
 if wet or air>0. or g.mode!="foot" or not g.board.is_empty() or g.tea or g.oars_and_pedals.pushing:return null
 var p=g.actor.position
 if absf(p.x-g.CHANNEL_X)>42. or absf(p.z)>g.CHANNEL_LIMIT-3.:return null
 if g.groves.busy() or g.groves.holding or g.cafe.locked() or g.well.busy or g.village_dog.petting or not g.fauna.handling.is_empty() or not g.paddy.action.is_empty():return null
 var span=g.closest_span(p.z)
 if on_bridge(g,p):
  if absf(p.z-span)<2.05 or absf(p.x-g.CHANNEL_X)>7.8:return null
  var z=span+signf(p.z-span)*8.95
  var aim=clampf(p.x,g.bank_at(z,true)+6.6,g.bank_at(z,false)-6.6)
  var target=Vector3(aim,LEVEL,z)
  if g.river_depth(aim,z)<1.35 or not clear_landing(g,p,target):return null
  return target
 if p.y>.45 or p.y<-.19 or absf(p.z-span)<5.:return null
 for west in [true,false]:
  var x=g.bank_at(p.z,west)
  var side=1. if west else -1.
  var gap=(x-p.x)*side
  if gap>1.7 or gap< -1.59:continue
  var target=Vector3(x+side*6.27,LEVEL,p.z)
  if g.river_depth(target.x,target.z)<1.25 or not clear_landing(g,p,target):continue
  return target
 return null

func clear_landing(g,p,target):
 for j in 13:
  var local=g.canoe.to_local(p.lerp(target,j/12.))
  if absf(local.x)<1.13 and absf(local.z)<3.57:return false
 for r in g.river_visits.visitors:
  if r.m.root.visible and r.m.root.position.distance_squared_to(target)<2.6:return false
 return true

func jump(g):
 var point=jump_target(g)
 if point==null:return false
 var a=g.actor
 last_dry=a.position
 vault=on_bridge(g,a.position)
 duration=1.48 if vault else .94
 air=duration
 # Rise above the intact parapet before pushing forward. The capsule
 # remains solid against the deck, both rails and the piers throughout.
 takeoff=(point-a.position)/(duration-(.365 if vault else 0.))
 takeoff.y=(point.y-a.position.y)/duration+4.905*duration
 g.hero.root.rotation.y=atan2(-takeoff.x,-takeoff.z)
 g.yaw=g.hero.root.rotation.y+.31
 g.pitch=.38 if vault else .25
 a.velocity=takeoff
 return true

func fly(g,dt):
 var a=g.actor
 var old=a.position
 var step=duration-air+.5*dt
 var forward=smoothstep(.305,.425,step) if vault else 1.
 a.velocity=Vector3(takeoff.x*forward,takeoff.y-9.81*step,takeoff.z*forward)
 a.move_and_slide()
 air=maxf(0.,air-dt)
 # A capsule pressed against the rail can still report side contact
 # while sliding straight up it. Only allow this during vertical lift.
 var rising_along_rail=vault and forward==0. and a.position.y>old.y
 if a.is_on_ceiling() or a.is_on_floor() or (a.is_on_wall() and not rising_along_rail):air=0.
 g.speed=0.
 if a.position.y<=LEVEL+.085 or air<=0.:
  air=0.
  after_move(g,old)
  if wet:
   plunge=.53
   a.velocity=g.current_at(a.position)
   var point=Vector3(a.position.x,LEVEL,a.position.z)
   for i in 40:
    var dir=Vector3(sin(i*2.4),0.,cos(i*2.4))
    var lift=2.6+1.31*sin(i*.76)
    var fx=g.damage.effects
    fx.spawn(fx.DROP,point,dir*(1.1+.49*cos(i*1.42))+Vector3.UP*lift,lift*.204,.09)

func airborne(m):
 var t=clampf(1.-air/duration,0.,1.)
 var fold=sin(PI*t)
 var tuck=(1.-smoothstep(.4,.66,t))*smoothstep(0.,.22,t) if vault else 0.
 m.body.rotation.x=-.23*fold-.16*tuck
 for j in 2:
  var side=2.*j-1.
  m.arms[j].rotation=Vector3(.21+1.16*fold,0.,side*(.58+.57*fold))
  m.fore[j].rotation.x=.35*fold
  m.legs[j].rotation.x=fold*(.79+.35*side)+.53*tuck
  m.knees[j].rotation.x=-1.22*fold-.37*tuck


func clear():
 air=0.
 plunge=0.
 through_water=0.
 wet=false
 entered=false
 blend=0.
 sample=0.
 last_dry=Vector3.ZERO

func depth(g,p:Vector3):
 if absf(p.x-28.75)>42.:return 0.
 if g.crossing_at(p.x,p.z) and p.y>0.:return 0.
 if p.y>-.04:
  for port in g.PORTS:
   if absf(p.z-port[0])>1.44:continue
   var inset=(p.x-g.bank_at(port[0],port[1]))*(1. if port[1] else -1.)
   if inset>=-1.9 and inset<2.07:return 0.
 return g.river_depth(p.x,p.z)

func pace(g,normal,fast):
 var p=g.actor.position
 sample=depth(g,p)
 if sample<=.01 or p.y>.12:return normal
 var weight=smoothstep(.0,.53,sample)
 var strong=1.65 if fast else 1.19
 return lerpf(lerpf(normal,.83,weight),strong,blend)

func before_move(g):
 if not wet:return
 var a=g.actor
 # Push past the moored canoe along the tangent, never through its hull.
 var here=g.canoe.to_local(a.position)
 if absf(here.z)<3.45 and absf(here.x)<1.43:
  var s=clampf(here.z/3.,-1.,1.)
  var centre=g.canoe.to_global(Vector3(0,0,s*3.))
  centre.y=a.position.y
  a.velocity=g.presence.slide(a.position,a.velocity,centre,.45+.642*(1.-s*s),g.get_physics_process_delta_time())
 if blend>.95 and not a.is_on_floor():a.velocity.y=0.

func after_move(g,old):
 var a=g.actor
 var p=a.position
 if absf(p.x-28.75)>42. and not wet:return
 if wet:p.z=clampf(p.z,-g.CHANNEL_LIMIT+.1,g.CHANNEL_LIMIT-.1)
 var d=depth(g,p)
 var now=d>.01 and p.y<LEVEL+.12
 entered=not wet and now
 if not wet and not now and d<=.001 and p.y>=-.16 and a.is_on_floor():
  last_dry=p
 if entered and last_dry==Vector3.ZERO:last_dry=old
 wet=now
 var h=g.hero.profile.height/178.
 blend=smoothstep(.81*h,1.25*h,d) if wet else 0.
 if wet:
  # Only cap the sinking axis. Horizontal contacts stay authoritative.
  var bottom=LEVEL-1.27*h
  if p.y<bottom or d>1.33*h:
   p.y=bottom
   a.velocity.y=0.
  a.position=p
  if entered:
   g.hand_anim=0.
   g.call_gesture=0.

func animate(g,dt):
 if air>0.:
  airborne(g.hero)
  if g.hero.has_wrap:g.finish_clothes(g.hero)
  return
 plunge=maxf(0.,plunge-dt)
 var surface=g.wave_height(g.actor.position,g.water_clock)-LEVEL if wet else 0.
 strokes.pose(g,dt,blend,null,through_water,surface-.14*sin(PI*plunge/.53))
 if not wet:return
 var p=g.actor.position
 step_time-=dt
 if strokes.splash and not entered:
  for i in 2:
   var pt=strokes.palms[i]
   g.water_mat.set_shader_parameter("blade_in" if i==0 else "blade_out",Vector3(pt.x,pt.z,g.water_clock))
  g.contacts.emit(g,"pull",p,-10.)
 elif entered or (blend<.55 and g.speed>.13 and step_time<0.):
  var foot=p+g.hero.root.global_basis.x*(.15 if pulse%2==0 else -.15)
  g.water_mat.set_shader_parameter("blade_in" if pulse%2==0 else "blade_out",Vector3(foot.x,foot.z,g.water_clock))
  if entered:g.contacts.emit(g,"splash",p,-9.)
  pulse+=1
  step_time=.54
 entered=false
