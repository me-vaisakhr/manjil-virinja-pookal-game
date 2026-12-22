extends RefCounted

# The public vallam uses its own landings downstream of the personal canoe.
# One oarsman and three regulars rotate. Arriving passengers have a full
# round trip ashore before they need the ferry again.
const Craft=preload("res://craft.gd")
const Fleet=preload("res://fleet.gd")
const Crossing=preload("res://crossing.gd")
const Identity=preload("res://identity.gd")
const Nuance=preload("res://nuance.gd")
const Greetings=preload("res://greetings.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SEAT=Vector3(0,.33,1.122)
const REACH=24.4
const NAMES=["Kadavu","East bank"]
const PEOPLE=["Sankari","Sreedharan","Lissy"]
const DURATION={"approach":3.1,"board":4.3,"cross":11.,"land":4.3,"walk":3.1}
var berths=[]
var entries=[]
var waits=[]
var riders=[]
var boat:Node3D
var blade:Node3D
var oarsman
var bank=0
var active=0
var phase="closed"
var age=0.
var clock=0.
var stroke=0.
var power=0.
var delayed=false
var day=-1
var trips=0

func _person(g,id,who):
 var profile=Identity.preset(id)
 if id==3:
  profile.height=178
  profile.bottom=0
  profile.folded=true
  profile.footwear=2
 var m=g.person(Vector3.ZERO,g.ivory,g.teal,0,false,0.,profile)
 g.cast.pop_back()
 m.root.name=who
 m.root.hide()
 return m

func setup(g):
 if boat:return
 var state=g.rng.state
 for i in 2:_landing(g,i)
 if g.walls.has_meta("district_grid"):g.walls.remove_meta("district_grid")
 boat=Node3D.new()
 boat.name="Kadavu shuttle"
 g.add_child(boat)
 Fleet.mount(boat,"canoe")
 blade=Fleet.mount(boat,"paddle")
 blade.transform=g.stowed_paddle()
 oarsman=_person(g,3,"Velu")
 for i in 3:
  var m=_person(g,[2,1,6][i],PEOPLE[i])
  riders.append({"m":m,"side":i%2,"seat":SEAT,"size":m.profile.height/178.,"art":boat,"kind":"boat","speech":0.})
 g.rng.state=state
 boat.position=berths[0]

func _landing(g,i):
 var sign0=1. if i==0 else -1.
 # The east bank bends sharply at the stern. Extend the planking there
 # until the entire loaded hull has water under it.
 var x=g.bank_at(REACH,i==0)
 var depth=3.38 if i==0 else 4.46
 var p=Vector3(x+depth*sign0,-.08,REACH)
 berths.append(p)
 entries.append(p+Vector3(-2.44*sign0,.2,.75))
 var line=[]
 for dz in [-1.47,.14,1.55]:
  var z=REACH+.75+dz
  var sx=g.bank_at(z,i==0)-sign0*1.16
  line.append(Vector3(sx,g.surface_height(sx,z)+.02,z))
 waits.append(line)
 var c=Craft.new()
 var start=x-sign0*.64
 var length=depth-.27
 var z0=REACH+.75
 var count=ceili(length/.24)
 for j in count:
  var q=Vector3(start+sign0*length*(j+.5)/count,.045,z0)
  c.box(q,Vector3(length/count-.006,.15,2.14),g.wood.lightened(.05+.031*(j%4)))
 g.solid(start+sign0*length*.5,z0,length,2.14,.15,-.03)
 for dz in [-1.,1.]:
  for dx in [.12,length-.26]:
   var pier=Vector3(start+sign0*dx,0.,z0+dz)
   c.rod(pier-U*1.64,pier+U*.51,.068,g.wood)
   for n in 3:c.ring(pier+U*(.31+n*.026),X,Z,.077,.014,g.earth,9)
  c.rod(Vector3(start,.34,z0+dz),Vector3(start+sign0*(length-.26),.34,z0+dz),.023,g.earth)
  g.solid(start+sign0*length*.5,z0+dz,length,.12,.48)
 var post=Vector3(start+sign0*.43,0,z0-1.)
 c.rod(post,post+U*1.88,.047,g.dark)
 c.box(post+U*1.62,Vector3(.08,.48,1.54),g.teal.darkened(.48))
 var label=g.text3(g,post+U*1.62-X*sign0*.05,"കടത്തുവള്ളം",.005,-sign0*PI*.5)
 label.font=preload("res://fonts/board.tres")
 label.language="ml"
 label.pixel_size=minf(.005,1.4/label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x)
 c.flush(g)

# Water traffic uses the same test in both directions. Keep the channel
# clear at the bow and stern as well as alongside the two canoes.
func _overlap(p,yaw,q,other_yaw):
 if p.distance_squared_to(q)>49.:return false
 var a=Vector3(sin(yaw),0.,cos(yaw))*2.52
 var b=Vector3(sin(other_yaw),0.,cos(other_yaw))*2.52
 var points=Geometry3D.get_closest_points_between_segments(p-a,p+a,q-b,q+b)
 return points[0].distance_squared_to(points[1])<1.55*1.55

func clear_for_player(p,course):
 if not boat or absf(p.z-REACH)>8.:return true
 if _overlap(p,course,boat.position,boat.rotation.y):return false
 var dir=Vector3(sin(course),0.,cos(course))
 for i in range(-4,5):
  var pt=p+dir*(.71*i)
  if absf(pt.z-REACH-.75)<1.82 and (pt.x<berths[0].x-.1 or pt.x>berths[1].x+.1):return false
 return true

func _phase(next):
 phase=next
 age=0.

func _move(g,progress):
 var t=smoothstep(0.,1.,progress)
 var p=berths[bank].lerp(berths[1-bank],t)
 # Push away parallel to the planks, turn clear of the jetty and let
 # the current carry the stern back alongside the far bank.
 p.z-=.74*sin(PI*t)
 var angle=(1. if bank else -1.)*PI*.5*smoothstep(.015,.34,t)*smoothstep(.015,.34,1.-t)
 if _overlap(p,angle,g.canoe.position,g.canoe.rotation.y):return false
 if g.mode=="foot" and g.actor.position.distance_squared_to(p)<16.:
  var axis=Vector3(sin(angle),0.,cos(angle))*2.52
  var at=Geometry3D.get_closest_point_to_segment(g.actor.position,p-axis,p+axis)
  if at.distance_squared_to(g.actor.position)<1.:return false
 boat.position=p
 boat.rotation.y=angle
 return true

func _advance(g,dt):
 if phase in ["closed","wait"]:
  if g.mins<360. or g.mins>=1080. or g.weather_amount>.82:
   _phase("closed")
   return
  if phase=="closed" or age>=20.:_phase("approach")
  else:
   age+=dt
   return
 var t=minf(age+dt,DURATION[phase])
 delayed=phase=="cross" and not _move(g,t/DURATION.cross)
 if delayed:return
 age=t
 if age<DURATION[phase]:return
 match phase:
  "approach":_phase("board")
  "board":_phase("cross")
  "cross":
   bank=1-bank
   riders[active].side=bank
   _phase("land")
  "land":_phase("walk")
  "walk":
   trips+=1
   active=(active+1)%3
   _phase("wait")

func _pose(g,r,i,dt):
 var m=r.m
 var side=r.side
 var slot=waits[side][i]
 var entry=entries[side]
 m.root.show()
 if i==active and phase=="cross":
  g.passengers.seat_pose(r,dt)
  return
 if i==active and phase in ["board","land"]:
  var out=phase=="land"
  var t=age/DURATION.board
  Crossing.placed(g,m,boat,entry-berths[side],SEAT,r.size,1.-t if out else t,out,dt)
  return
 var moving=i==active and phase in ["approach","walk"]
 var at=slot
 var target=boat.position+U*.97
 var companion=-1
 # The two people left on shore turn towards one another between calls.
 # The passenger motion owns both hands once a crossing starts.
 if not moving and (i!=active or phase=="wait"):
  for j in 3:
   if j==i or riders[j].side!=side or (j==active and phase!="wait"):continue
   companion=j
   target=waits[side][j]+U*1.48
   break
 var face=target-slot
 if moving:
  var t=age/DURATION.approach
  at=slot.lerp(entry,1.-t if phase=="walk" else t)
  var foot=g.surface_height(at.x,at.z)+.02
  at.y=lerpf(foot,.12,smoothstep(.28,.47,1.-t if phase=="walk" else t))
  face=(entry-slot)*(-1. if phase=="walk" else 1.)
 var yaw=rotate_toward(m.root.rotation.y,atan2(-face.x,-face.z),dt*4.3)
 m.root.global_transform=Transform3D(Basis(U,yaw).scaled(Vector3.ONE*r.size),at)
 g.pose(m,dt,slot.distance_to(entry)/DURATION.approach if moving else 0.)
 if moving:return
 g.attend(m,target,dt,.86)
 if at.distance_squared_to(g.actor.position)<32.*32.:
  var turn=fposmod(clock+(3.5 if i>companion else 0.),7.)
  Nuance.tick(g,m,dt,companion>=0,companion>=0 and turn<2.45,true)
  if phase=="land" and side==bank and i==(active+1)%3:
   Greetings.hand_wave(m,age/1.28)

func tick(g,dt):
 if not boat:return
 if day!=g.day:
  day=g.day
  trips=0
 clock+=dt
 _advance(g,dt)
 var on_water=phase=="cross"
 var rowing=on_water and not delayed
 power=move_toward(power,1. if rowing else 0.,dt*3.)
 stroke=fposmod(stroke+dt*(.5+3.85*power),TAU)
 var weight=1. if on_water else 0.
 if phase=="board":weight=smoothstep(.33,.76,age/DURATION.board)
 if phase=="land":weight=smoothstep(.33,.76,1.-age/DURATION.land)
 boat.position.y=-.08-.024*weight+.35*(.225+g.wave_height(boat.position,g.water_clock))
 boat.rotation.x=.008*weight+.009*sin(clock*2.7)
 boat.rotation.z=.018*sin(clock*1.76)+.043*power*sin(stroke)
 var near=boat.position.distance_squared_to(g.actor.position)<70.*70.
 boat.visible=near
 var running=near and phase!="closed"
 if oarsman.root.visible!=running:
  oarsman.root.visible=running
  for r in riders:r.m.root.visible=running
  if not running:blade.transform=g.stowed_paddle()
 if not running:return
 g.pose(oarsman,dt,0.,2)
 g.row_pose(oarsman,boat,blade,stroke,power,0.)
 for i in 3:_pose(g,riders[i],i,dt)

func notebook(g):
 var status="Closed" if phase=="closed" else ("%s to %s"%[PEOPLE[active],NAMES[1-bank if phase in ["approach","board","cross","wait"] else bank]])
 if delayed:status="Waiting for the channel to clear"
 elif phase=="closed" and g.weather_amount>.82:status="Sheltering from the storm"
 var rows=[]
 for i in 2:rows.append([NAMES[i]+" landing",g.stalls.pin.bind(g,entries[i],NAMES[i]+" ferry")])
 rows.append(["Back",g.stay])
 g.menu("Kadavu ferry   ·   6 am – 6 pm\n"+status+"   ·   %d crossings today"%trips,rows)
