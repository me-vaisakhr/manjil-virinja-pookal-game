extends RefCounted

# The public vallam uses its own landings downstream of the personal canoe.
# One oarsman and three regulars rotate. Arriving passengers have a full
# round trip ashore before they need the ferry again.
const Hull=preload("res://hull_motion.gd")
var hull=Hull.new()
const Seats=preload("res://ferry_seats.gd")
const Fleet=preload("res://fleet.gd")
const Identity=preload("res://identity.gd")
const Greetings=preload("res://greetings.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SEAT=Vector3(0,.33,1.122)
const NAMES=["Kadavu","Ferry Camp"]
const PEOPLE=["Sankari","Sreedharan","Lissy"]
var DURATION={"approach":3.1,"board":4.3,"cross":0.,"land":4.3,"walk":3.1}
var channel=preload("res://ferry_channel.gd").new()
var passage=preload("res://ferry_pass.gd").new()
var held=0.
var climb_from=Vector3.ZERO
var walk_time=0.
var boarding_time=0.
var last_bank=0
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
 channel.setup(g,self)
 DURATION.cross=channel.duration
 g.ferry_decks=channel.decks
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

# Water traffic uses the same test in both directions. Keep the channel
# clear at the bow and stern as well as alongside the two canoes.
func _overlap(p,yaw,q,other_yaw):
 if p.distance_squared_to(q)>49.:return false
 var a=Vector3(sin(yaw),0.,cos(yaw))*2.52
 var b=Vector3(sin(other_yaw),0.,cos(other_yaw))*2.52
 var points=Geometry3D.get_closest_points_between_segments(p-a,p+a,q-b,q+b)
 return points[0].distance_squared_to(points[1])<1.55*1.55

func clear_for_player(p,course):
 if not boat:return true
 return not _overlap(p,course,boat.position,boat.rotation.y) and channel.clear_of_jetties(p,course)

func _hull_offset(p):
 var axis=Vector3(sin(boat.rotation.y),0.,cos(boat.rotation.y))*2.52
 var center=boat.position
 center.y=p.y
 return p-Geometry3D.get_closest_point_to_segment(p,center-axis,center+axis)

func near_hull(p,radius):
 return boat and p.distance_squared_to(boat.position)<28. and _hull_offset(p).length_squared()<radius*radius

# Treat the moving hull as a horizontal capsule even at swimming depth.
# Slide along the side instead of trapping a swimmer against the pier.
func separate(g):
 if not boat or absf(g.actor.position.x-g.CHANNEL_X)>42.:return
 var p=g.actor.position
 if near_hull(p,1.04):
  var away=_hull_offset(p)
  if away.length_squared()<.00001:away=boat.basis.x
  var gap_to_hull=_hull_offset(p).length()
  if g.swimming.wet and g.ferry_deck(p.x,p.z,1.) and away.x*(p.x-boat.position.x)>0.:
   var projected=p+away.normalized()*(1.04-gap_to_hull)
   if g.ferry_deck(projected.x,projected.z,.20):
    away=Z*(1. if p.z>=boat.position.z else -1.)
  p+=away.normalized()*minf(.16,1.04-gap_to_hull)
 for i in riders.size():
  var r=riders[i]
  if not r.m.root.visible or (i==active and phase=="cross"):continue
  var gap=p-r.m.root.position
  gap.y=0.
  if gap.length_squared()<.41:
   p+=(gap.normalized() if gap.length_squared()>.0001 else -Z)*(.645-gap.length())
 g.actor.position=p

func _phase(next):
 phase=next
 age=0.
 delayed=false
 held=0.

func _move(g,t,dt):
 var frame=passage.next(g,self,t,dt)
 if frame==null:return false
 boat.transform=frame
 if g.mode=="foot":separate(g)
 return true

func _open(g):
 return g.mins>=360. and g.mins<1080. and g.weather_amount<=.82

func _advance(g,dt):
 if phase in ["closed","wait"]:
  if not _open(g):
   _phase("closed")
   return
  if phase=="closed" or age>=20.:_phase("approach")
  else:
   age+=dt
   return
 var t=minf(age+dt,DURATION[phase])
 if phase=="cross":
  delayed=not _move(g,t/DURATION.cross,dt)
  held=held+dt if delayed else 0.
  if delayed:return
 age=t
 if age<DURATION[phase]:return
 match phase:
  "approach":_phase("board")
  "board":
   if g.mode!="ferry" or boarding_time>=walk_time+DURATION.board:_phase("cross")
  "cross":
   bank=1-bank
   riders[active].side=bank
   _phase("land")
  "land":
   if g.mode=="ferry":
    g.leave_vehicle(Seats.entry(self,bank)+U*.012)
    g.hero.root.position=g.pos
    g.hero.root.rotation=Vector3(0.,PI*.5 if bank==0 else -PI*.5,0.)
    g.message("Welcome to "+NAMES[bank]+"   ·   Step ashore")
   _phase("walk")
  "walk":
   trips+=1
   active=(active+1)%3
   _phase("wait")

func _landing_at(g):
 if g.mode!="foot" or not boat or not g.board.is_empty() or g.swimming.air>0.:return -1
 var p=g.actor.position
 for i in 2:
  var delta=p-channel.decks[i]
  if g.swimming.wet and absf(delta.z)<2.66 and absf(delta.x)<2.55:return i
  if absf(delta.z)>1.54:continue
  var reach=delta.x*(1. if i==0 else -1.)
  if reach>=-2.94 and reach<=2.4:return i
 return -1

func boarding_point(i):
 return Seats.entry(self,i)

func safe_landing():
 return Seats.entry(self,bank)+U*.012

func _ready_here(i):
 return i==bank and phase in ["closed","wait","approach","board"]

func prompt(g):
 if g.mode=="ferry":
  g.active="Ferry" if held>3. else ""
  g.prompt="Return to "+NAMES[bank] if held>3. else ""
  return true
 var i=_landing_at(g)
 if i<0 or g.well.busy or g.village_dog.petting or g.catches.busy() or g.chaya.active or g.cafe.locked() or g.school.playing or g.groves.busy() or g.groves.holding or g.fauna.handling or g.paddy.action:return false
 g.active="Ferry"
 if g.swimming.wet:g.prompt="Climb onto jetty"
 elif not _open(g):
  g.active="Closed"
  g.prompt="Ferry paused   ·   Thunderstorm" if g.weather_amount>.82 else "Ferry   ·   6 am – 6 pm"
 else:
  g.prompt=("Board ferry" if _ready_here(i) else "Catch next ferry")+"   ·   "+NAMES[1-i]
 return true

func use(g):
 if g.mode=="ferry":
  if held>3.:
   g.leave_vehicle(safe_landing())
   g.message("Back on the jetty. The channel is blocked.")
  return
 var i=_landing_at(g)
 if i<0:return
 if g.swimming.wet:
  g.leave_vehicle(Seats.entry(self,i)+U*.012)
  g.update_prompt()
  return
 if not _open(g):return
 if _ready_here(i):_embark(g,i)
 else:
  g.menu("Next ferry to "+NAMES[1-i]+"   ·   Free crossing",[
   ["Wait here and board",_embark.bind(g,i)],["Stay on the bank",g.stay]])

func _embark(g,i):
 if _landing_at(g)!=i or not _open(g):return
 # As at a bus stop, advance the service only on an explicit wait.
 # Keep passenger turns, storm closure and water traffic authoritative.
 var elapsed=0.
 while not _ready_here(i) and elapsed<2.*(DURATION.cross+40.):
  _advance(g,.125)
  elapsed+=.125
  g.mins+=.125*g.atmosphere.STEP
  if held>4. or not _open(g):break
 if not _ready_here(i) or not _open(g):
  g.message("The channel is blocked" if delayed else "The ferry has finished for today")
  return
 if phase in ["closed","wait"]:_phase("approach")
 last_bank=i
 climb_from=g.actor.position
 walk_time=climb_from.distance_to(Seats.entry(self,i))/1.52
 boarding_time=0.
 g.swimming.clear()
 g.actor.velocity=Vector3.ZERO
 g.speed=0.
 g.mode="ferry"
 g.travel_view=false
 g.update_goal()
 g.update_prompt()

func goal(g):
 g.task="KADAVU FERRY   /   "+NAMES[1-last_bank].to_upper()
 g.goal_pos=Seats.entry(self,1-last_bank)
 g.objective="Stepping ashore" if phase=="land" else "Boarding at "+NAMES[bank]
 if phase=="cross":
  g.objective="Waiting for a clear passage" if delayed else "Arriving in %d s"%ceili(DURATION.cross-age)

func _player(g,dt):
 var at
 if phase in ["approach","board"] and boarding_time<walk_time:
  var goal=Seats.entry(self,bank)
  at=climb_from.lerp(goal,boarding_time/walk_time)
  if g.ferry_deck(at.x,at.z):at.y=.12
  var d=goal-climb_from
  g.hero.root.global_transform=Transform3D(Basis(U,atan2(-d.x,-d.z)).scaled(Vector3.ONE*(g.hero.profile.height/178.)),at)
  g.pose(g.hero,dt,1.52)
 else:
  var t=clampf((boarding_time-walk_time)/DURATION.board,0.,1.)
  if phase=="land":t=1.-age/DURATION.land
  at=Seats.hero(g,self,t,phase=="land",dt)
 g.actor.position=at
 g.pos=at

func _pose(g,r,i,dt):
 var m=r.m
 var side=r.side
 var slot=waits[side][i]
 var entry=entries[side]
 r.speech=0.
 if i==active and phase in ["board","cross","land"]:
  var out=phase=="land"
  var t=1. if phase=="cross" else age/DURATION.board
  Seats.rider(g,self,r,1.-t if out else t,out,dt)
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
  var along=1.-t if phase=="walk" else t
  at=slot.lerp(entry,along)
  # Clear the bow lane before reaching the planks.
  at.z=lerpf(slot.z,entry.z,smoothstep(.0,.72,along))
  var foot=g.surface_height(at.x,at.z)+.02
  at.y=lerpf(foot,.12,clampf((along-.325)/.205,0.,1.))
  face=(entry-slot)*(-1. if phase=="walk" else 1.)
 var yaw=rotate_toward(m.root.rotation.y,atan2(-face.x,-face.z),dt*4.3)
 m.root.global_transform=Transform3D(Basis(U,yaw).scaled(Vector3.ONE*r.size),at)
 g.pose(m,dt,slot.distance_to(entry)/DURATION.approach if moving else 0.)
 r.companion=companion>=0
 if not moving:
  g.attend(m,target,dt,.86)
  var turn=fposmod(clock+(3.5 if i>companion else 0.),7.)
  if r.companion and turn<2.45:r.speech=1.
 Seats.shore(g,r,dt)
 if phase=="land" and side==bank and i==(active+1)%3:
  # Reaching to shade the eyes can leave a stretched IK basis.
  # The wave blends rotations and needs a rigid frame at each joint.
  for joint in [m.arms[1],m.fore[1],m.hands[1]]:
   joint.basis=joint.basis.orthonormalized()
  Greetings.hand_wave(m,age/1.28)

func tick(g,dt):
 if not boat:return
 if day!=g.day:
  day=g.day
  trips=0
 clock+=dt
 if g.mode=="ferry":boarding_time+=dt
 var previous=boat.position
 var heading=boat.rotation.y
 _advance(g,dt)
 var on_water=phase=="cross"
 var rowing=on_water and not delayed
 power=move_toward(power,1. if rowing else 0.,dt*3.)
 stroke=fposmod(stroke+dt*(.5+3.85*power),TAU)
 var aft=1. if on_water else 0.
 var bow=aft if g.mode=="ferry" else 0.
 if phase=="board":
  aft=Hull.transfer(age/DURATION.board)
  if g.mode=="ferry":bow=Hull.transfer((boarding_time-walk_time)/DURATION.board)
 elif phase=="land":
  aft=Hull.transfer(1.-age/DURATION.land)
  if g.mode=="ferry":bow=aft
 var crew=Vector3(0. if phase=="closed" else 1.,aft,bow)
 var edge=(1. if bank else -1.)*(sin(PI*aft)+sin(PI*bow))
 var turn=angle_difference(heading,boat.rotation.y)/maxf(dt,.0001)
 var surge=0.
 if rowing:
  var velocity=(boat.position-previous)/maxf(dt,.0001)-g.current_at(boat.position)
  surge=clampf(-boat.basis.z.dot(velocity),-4.,4.)
 var blade_load=Hull.purchase(stroke/TAU)*power
 hull.step(g,boat,boat.rotation.y,dt,crew,edge,surge,turn,blade_load,blade_load*680.)
 var near=boat.position.distance_squared_to(g.actor.position)<70.*70.
 boat.visible=near
 var running=near and phase!="closed"
 oarsman.root.visible=running
 if running:Seats.row(g,self,dt)
 elif near:blade.transform=g.stowed_paddle()
 for i in 3:
  var r=riders[i]
  var on_board=i==active and phase in ["board","cross","land"]
  r.m.root.visible=running if on_board else (phase!="closed" and waits[r.side][i].distance_squared_to(g.actor.position)<70.*70.)
  if r.m.root.visible:_pose(g,r,i,dt)
 if g.mode=="ferry":_player(g,dt)

func notebook(g):
 var status="Closed" if phase=="closed" else ("%s to %s"%[PEOPLE[active],NAMES[1-bank if phase in ["approach","board","cross","wait"] else bank]])
 if delayed:status="Waiting for the channel to clear"
 elif phase=="closed" and g.weather_amount>.82:status="Sheltering from the storm"
 var rows=[]
 for i in 2:rows.append([NAMES[i]+" landing",g.stalls.pin.bind(g,boarding_point(i),NAMES[i]+" ferry")])
 rows.append(["Back",g.stay])
 g.menu("Kadavu ferry   ·   6 am – 6 pm   ·   Free\n"+status+"   ·   %d crossings today"%trips,rows)
