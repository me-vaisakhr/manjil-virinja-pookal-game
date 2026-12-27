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
const PUSH_TIME=.10
const ENTRY_TIME=.56
var duration=.94
var vault=false
var takeoff=Vector3.ZERO
var through_water=0.
var kicking=false
var plunge=0.
var entry_velocity=Vector3.ZERO

func on_bridge(g,p):
 return absf(p.y-g.DECK)<.22 and g.crossing_at(p.x,p.z)

func jump_target(g):
 if wet or air>0. or g.mode!="foot" or not g.board.is_empty() or g.tea or g.oars_and_pedals.pushing:return null
 var p=g.actor.position
 if absf(p.x-g.CHANNEL_X)>42. or absf(p.z)>g.CHANNEL_LIMIT-3.:return null
 if g.groves.busy() or g.groves.holding or g.cafe.locked() or g.well.busy or g.village_dog.petting or not g.fauna.handling.is_empty() or not g.paddy.action.is_empty():return null
 var span=g.closest_span(p.z)
 if g.ferry_deck(p.x,p.z,.34):return null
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
  var pt=p.lerp(target,j/12.)
  if g.shuttle.near_hull(pt,1.22):return false
  var local=g.canoe.to_local(pt)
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
 duration=1.43 if vault else .94
 air=duration+PUSH_TIME
 plunge=0.
 # Rise above the intact parapet before pushing forward. The capsule
 # remains solid against the deck, both rails and the piers throughout.
 takeoff=(point-a.position)/(duration-(.365 if vault else 0.))
 takeoff.y=(point.y-a.position.y)/duration+4.905*duration
 g.hero.root.rotation.y=atan2(-takeoff.x,-takeoff.z)
 a.velocity=Vector3.ZERO
 g.hero.grounded=[null,null]
 return true

func fly(g,dt):
 var a=g.actor
 # Keep both feet on the deck for the push, then follow the capsule.
 # Ease the camera behind the leading shoulder instead of snapping it.
 var aim=g.hero.root.rotation.y+.46
 var ease=1.-exp(-dt*9.)
 g.yaw=lerp_angle(g.yaw,aim,ease)
 g.pitch=lerpf(g.pitch,.38 if vault else .25,ease)
 if air>duration+.00001:
  air=maxf(duration,air-dt)
  g.speed=0.
  return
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
  var impact_velocity=a.velocity
  after_move(g,old)
  if wet:
   plunge=ENTRY_TIME
   g.disturbance.plunge(g,a.position,impact_velocity)
   a.velocity=g.current_at(a.position)
   entry_velocity=(impact_velocity-a.velocity)*Vector3(.62,0.,.62)

func airborne(m):
 var t=1.-air/duration
 var crouch=smoothstep(-PUSH_TIME/duration,0.,t)*(1.-smoothstep(0.,.10,t))
 var drive=smoothstep(.0,.16,t)*(1.-smoothstep(.21,.53,t))
 var tuck=smoothstep(.09,.27,t)*(1.-smoothstep(.38,.78,t))
 var spread=smoothstep(.18,.49,t)*(1.-smoothstep(.53,.87,t))
 var entry=smoothstep(.62,.94,t)
 var lean=-.58*crouch-.27*drive-.48*tuck+.17*spread+.045*entry
 # Rotate about the hips. Over the rail the leading knee comes to the
 # chest, the other heel follows, then both feet extend for entry.
 m.body.rotation=Vector3(lean,.26*(drive-tuck),-.14*tuck)
 # Counterbalance the chest during the push. As the knees fold, move
 # the pelvis back while the feet keep their original ground contact.
 var press=.161+.68*crouch
 var shift=.19*crouch
 var rise=.061+sqrt(maxf(0.,pow(.71*cos(press),2.)-shift*shift))
 m.body.position=Vector3(0.,rise,shift)-m.body.basis*(Vector3.UP*.79)
 m.head.rotation=Vector3(-.12-lean*.58,0.,.045*tuck)
 m.grounded=[null,null]
 m.gait=0.
 for j in 2:
  var side=2.*j-1.
  var lead=1. if j==0 else 0.
  var knee_lift=(1.09+.53*lead if vault else .84+.43*lead)*tuck
  var thigh=press+atan2(shift,rise-.061)+knee_lift+(.86*lead-.38)*drive+.14*spread-.161*entry
  var bend=2.*press+(.87+.62*(1.-lead))*tuck+.39*drive+.17*spread-.322*entry
  m.legs[j].rotation=Vector3(thigh-lean,0.,side*(.09*tuck-.065*entry))
  m.knees[j].rotation=Vector3(-bend,0.,0.)
  m.feet[j].rotation=Vector3(press-atan2(shift,rise-.061)-.82*entry-.38*tuck,0.,0.)
  var swing=-.95*crouch+(1.08+.89*side)*drive+.31*tuck-.23*spread
  m.arms[j].rotation=Vector3(swing-lean,side*.23*tuck,side*(.14+.15*drive+1.34*spread-.055*entry))
  m.fore[j].rotation=Vector3(.27+.63*drive+.35*tuck-.17*entry,0.,0.)
  m.hands[j].rotation=Vector3.ZERO


func clear():
 air=0.
 plunge=0.
 entry_velocity=Vector3.ZERO
 through_water=0.
 kicking=false
 wet=false
 entered=false
 blend=0.
 sample=0.
 last_dry=Vector3.ZERO

func depth(g,p:Vector3):
 if absf(p.x-28.75)>42.:return 0.
 if g.crossing_at(p.x,p.z) and p.y>0.:return 0.
 if p.y>-.04:
  if g.ferry_deck(p.x,p.z,.18):return 0.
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

func before_move(g,dt):
 if not wet:return
 var a=g.actor
 # Continue a short way into the water. The current carries the body
 # once the relative entry velocity has been dissipated by drag.
 if plunge>0.:
  var elapsed=ENTRY_TIME-plunge
  plunge=maxf(0.,plunge-dt)
  if blend>.85:
   var carry=exp(-7.8*(elapsed+dt*.5))
   var relative=g.current_at(a.position)+entry_velocity*carry
   a.velocity=relative.lerp(a.velocity,smoothstep(.17,.48,elapsed))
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

func entry_lift():
 return 1.27*pow(maxf(0.,1.-(ENTRY_TIME-plunge)/.24),1.65)

func animate(g,dt):
 if air>0.:
  airborne(g.hero)
  g.finish_clothes(g.hero)
  return
 var surface=g.wave_height(g.actor.position,g.water_clock)-LEVEL if wet else 0.
 var elapsed=ENTRY_TIME-plunge
 if wet:surface+=g.disturbance.height_at(g.actor.position)*.36
 var settle=smoothstep(.02,.23,elapsed)
 if plunge>0. and wet:
  # The swimmer collision origin moves to depth immediately. Carry the
  # visible body down from first foot contact, then buoy it up to tread.
  airborne(g.hero)
  g.hero.body.position.y+=entry_lift()
 var effort=through_water*smoothstep(.20,.50,elapsed)
 strokes.pose(g,dt,blend*settle,null,effort,surface-(.205+.145*smoothstep(2.,4.,entry_velocity.length()))*sin(PI*elapsed/ENTRY_TIME))
 # One pressure pulse per foot on the propulsive part of the kick.
 # Submerged feet push water without throwing spray into the air.
 var kick=wet and plunge<=0. and blend>.7 and strokes.pace>.5 and strokes.phase>.63 and strokes.phase<.83
 if strokes.crawl>.5:kick=wet and blend>.7 and fposmod(strokes.phase*6.,1.)<.45
 if kick and not kicking:
  for i in 2:
   if strokes.crawl>.5 and i!=floori(strokes.phase*6.)%2:continue
   var shoe=g.hero.feet[i].global_position
   g.disturbance.disturb(g,shoe,g.hero.root.global_basis.z*1.45,.13,shoe.y>LEVEL-.12)
 kicking=kick
 if not wet:return
 var p=g.actor.position
 step_time-=dt
 if strokes.splash and not entered:
  for i in 2:
   if strokes.impact_arm>=0 and i!=strokes.impact_arm:continue
   var pt=strokes.palms[i]
   var sweep=g.hero.root.global_basis*Vector3(1.5*(2.*i-1.),0.,1.32)
   g.disturbance.disturb(g,pt,sweep,.14+.09*strokes.pace)
  g.contacts.emit(g,"pull",p,-10.)
 elif entered or (blend<.55 and g.speed>.13 and step_time<0.):
  var foot=p+g.hero.root.global_basis.x*(.15 if pulse%2==0 else -.15)
  if plunge<=0.:g.disturbance.disturb(g,foot,g.actor.velocity,.14)
  if entered:g.contacts.emit(g,"splash",p,-9.)
  pulse+=1
  step_time=.54
 entered=false
