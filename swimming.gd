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

func clear():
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
 var strong=1.46 if fast else .94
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
 strokes.pose(g,dt,blend)
 if not wet:return
 var p=g.actor.position
 step_time-=dt
 if strokes.splash:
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
