extends RefCounted

const Hours=preload("res://school_hours.gd")
const STEP=preload("res://atmosphere.gd").STEP
const Rooms=preload("res://campus_rooms.gd")
const Pitch=preload("res://school_pitch.gd")
const Cast=preload("res://school_cast.gd")
const Football=preload("res://school_football.gd")
const Cricket=preload("res://school_cricket.gd")
const Yard=preload("res://campus_yard.gd")
const FIRST=Cast.PUPILS
const STAFF=5
const SEATS=8
var yard=Yard.new()
var bell_delay=0.
var focus=""
const TOUCHLINE=Vector3(-18.4,.48,-60.)
const COURT=Vector3(-22.,.48,-41.8)
const CAMPUS=Vector3(-24.,0.,-57.)
const ENTRANCE=Vector3(-7.,.43,-42.3)
const EAST=Vector3(-8.75,.44,-54.75)
const FIELD_GATE=Vector3(-18.3,.44,-54.75)
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var rooms=Rooms.new()
var pitch=Pitch.new()
var people=Cast.new()
var stage="Closed"
var subjects=[]
var slot=""
var sim
var playing=false
var watching=false
var clock=0.
var saved_fov=61.
var saved_rate=0
var action=false
var secondary=false
var current_day=-1
var last_minute=-1.
var nearby=false
var lineup=[]
var walkers=[]
var round_id=0
var rest=0.
var kickoff=0.
var shelter=false
var ready=false
var warm_frame=-1
var assembling=false
var hop_time=0.
var close_view=0.
var chats=preload("res://school_conversations.gd").new()
var actions=preload("res://teacher_actions.gd").new()
var visitor=preload("res://classroom_visit.gd").new()

func setup(g):
 rooms.build(g)
 pitch.build(g)
 yard.build(g)
 for i in Cast.N:walkers.append({"p":ENTRANCE,"queue":[],"delay":0.,"transfer":null})
 # The roster is built only when the campus is in view.
 _bell(g,true)

# A save on campus should open on an occupied school. Reuse the active
# loading screen for those saves only. Approach from elsewhere is streamed.
func resume_nearby(g):
 if g.pos.distance_squared_to(CAMPUS)>=48.*48. or stage=="Closed":return
 while not ready:
  await g.startup_progress.call("Opening Kadavu school",.985+people.people.size()*.00007)
  ready=people.warm(g)
 tick(g,0.)

func _bell(g,snap):
 var next=Hours.at(g.day,g.mins)
 var day_changed=current_day!=g.day
 var cover=g.raining if next in ["Assembly","Break","Arrival"] else g.weather_amount>.82
 if next==slot and not day_changed and cover==shelter and not snap:return
 var prev=stage
 var old_slot=slot
 var old_cover=shelter
 if day_changed:
  current_day=g.day
  round_id=0
  _teams()
  for i in Cast.N:
   var w=walkers[i]
   w.attends=Hours.attends(current_day,i) if i<FIRST else Hours.weekday(current_day) or i==FIRST
   w.arrival=Hours.arrival(current_day,i) if i<FIRST else 0.
   w.dismissal=Hours.dismissal(current_day,i) if i<FIRST else Hours.GATE_CLOSE
 # Pair spectators only when everyone is about to take their places.
 # Loading a saved game restores the relationship ledger after setup.
 if next=="Games" and (slot!="Games" or snap) and "social" in g and g.social:
  chats.pair_spectators(g.social,lineup)
 if next!=slot and nearby and not snap and next not in ["Home","Closed","Arrival"]:
  _ring(g)
  g.message("School bell   ·   "+("Period %s"%next if next.is_valid_int() else str(next)),2.5)
 slot=next
 subjects=Hours.subjects(g.day,next)
 stage="Lessons" if next.is_valid_int() else next
 rooms.update_boards(subjects,stage)
 shelter=cover
 if stage!="Games" or shelter:
  if playing:leave(g,"Lightning nearby. Everyone is sheltering." if shelter else "Time to go home.")
  _clear_match()
 if snap or old_slot!=slot or old_cover!=shelter:
  hop_time=0.
  for i in Cast.N:_route(i,prev,old_cover,snap,old_slot)
  rest=0.

func _teams():
 # A different group gets first pick each day. Everyone can bat, keep,
 # play hopscotch or watch, independent of their uniform.
 lineup.clear()
 # Keep the same after-school group until they leave for the day.
 for j in 12:
  var pick=posmod(j+round_id*5,12)
  lineup.append(Hours.player(current_day,pick))

# Follow the timetable west along the veranda (e.g. Monday’s Maths
# moves from IV to III to II), wrapping at the end of the wing.
# Staff seats stay fixed. A period argument also lets break-time activities
# find the teacher who just taught the class.
const WING=[4,3,0,1,2]
func _room(i,period=slot):
 if i<FIRST:return i/SEATS
 if not str(period).is_valid_int():return i-FIRST
 return WING[posmod(WING.find(i-FIRST)-int(period)+1,STAFF)]

func teacher_for(room,period=slot):
 if not str(period).is_valid_int():return FIRST+room
 return FIRST+WING[posmod(WING.find(room)+int(period)-1,STAFF)]

func _zone(i,phase,wet):
 if phase in ["Closed","Home"]:return "gate"
 if phase=="Games":
  if i!=FIRST and i not in lineup:return "gate"
  return "class" if wet else "field"
 if i>=FIRST and phase in ["Lunch","Break"]:return "staff"
 if phase in ["Lessons","Lunch"] or wet:return "class"
 return "yard"

func _spot(i,phase=stage,wet=shelter):
 var room=_room(i)
 var k=i%SEATS
 match _zone(i,phase,wet):
  "staff":return Rooms.staff_seat(room)
  "gate":return ENTRANCE
  "class":return Rooms.teacher(room) if i>=FIRST else Rooms.seat(room,k)
  "field":
   if i==FIRST:return Vector3(-22.,.44,-56.)
   var j=lineup.find(i)
   if j<6:return Pitch.CENTER+X*(-5.5+2.*j)+Z*9.65
   if j<10:return Pitch.CENTER+X*([-6.,-4.,4.,6.][j-6])-Z*9.89
   return Pitch.CENTER+Z*(10.65 if j==10 else 11.98)+X*.65
 if phase=="Assembly":
  var line=(room+2)%5
  if i>=FIRST:return Vector3(-28.+line*2.,.44,-34.35)
  return Vector3(-28.52+line*2.+(k%2)*.9,.44,-36.-(k/2)*1.22)
 var a=Rooms.approach(room)
 if i>=FIRST:return a+X*2.88+Z*1.49
 return a+X*(k%4-1.5)*1.24+Z*(.84+1.0*(k/4))

func _staff_path(room):
 var d=Rooms.staff_door()
 var a=Rooms.staff_aisle(room)
 return [Rooms.staff_approach(),d,Vector3(d.x,a.y,a.z),a]

func on_campus(i)->bool:
 return nearby and ready and i>=0 and i<FIRST and people.people[i].root.visible

# The entrance is the single handoff between a child's household path
# and school route. Keep the crossing on village time even at fast-forward
# speed, on a saved game, and during a player match that slows the clock.
func _transfer(i,leaving):
 var w=walkers[i]
 var length=0.
 var at=w.p
 for target in w.queue:
  length+=at.distance_to(target)
  at=target
 var start=w.arrival
 var pace=1.46
 w.delay=0.
 if leaving:
  start=Hours.LAST_GAME if Hours.plays(current_day,i) else Hours.DISMISSAL
  var available=(w.dismissal-start)/STEP
  var seat=i%SEATS
  var wait=.69*(3-seat%4)+2.8*(1-seat/4) if stage=="Games" else .22*maxi(0,lineup.find(i))
  w.delay=maxf(wait,available-length/1.25)
  pace=length/(available-w.delay)
 w.transfer={"start":start,"pace":pace,"last":-1.}

func _route(i,prev,was_wet,snap,old_slot=slot):
 var w=walkers[i]
 var room=_room(i)
 var k=i%SEATS
 var goal=_spot(i)
 var from=_zone(i,prev,was_wet)
 var to=_zone(i,stage,shelter)
 if stage=="Closed" or not w.attends:
  w.queue.clear()
  w.delay=0.
  w.transfer=null
  w.p=ENTRANCE
  return
 # Reconstruct partially completed walks when streaming in mid-journey.
 if i<FIRST and stage=="Arrival" and (snap or last_minute<w.arrival):
  from="gate"
  snap=false
 elif i<FIRST and to=="gate" and snap and last_minute<w.dismissal:
  prev="Lessons" if stage=="Games" else "Games"
  from=_zone(i,prev,shelter)
  w.p=_spot(i,prev,shelter)
  snap=false
 if snap:
  w.queue.clear()
  w.delay=0.
  w.transfer=null
  w.p=goal
  return
 var origin=_room(i,old_slot)
 var changing=from=="class" and to=="class" and origin!=room
 if from==to and to!="yard" and not changing:return
 w.transfer=null
 w.queue.clear()
 w.delay=0.
 var a=Rooms.approach(room)
 var lane=((room+2)%5-2)*.24
 var road=Vector3(-8.75+lane,.44,-42.75+lane)
 if from=="class":
  w.delay=5.6 if i>=FIRST else (.69*(3-k%4)+2.8*(1-k/4))
  if i<FIRST:
   w.queue.append_array([Rooms.seat(room,k)-Z*.16, Rooms.aisle(room,k)-Z*.16])
  else:w.queue.append(Rooms.teacher(origin))
  var exit_point=Rooms.approach(origin)
  w.queue.append_array([Rooms.door(origin),exit_point])
  if changing:
   w.delay=.15+.2*(i-FIRST)
   # Use the far side of the veranda when walking against the flow.
   if exit_point.x<a.x:w.queue.append_array([exit_point+Z*.95,a+Z*.95])
 elif from=="staff":
  var back=_staff_path(origin)
  back.reverse()
  w.queue.append_array(back)
  w.delay=origin*.58
 elif from=="field":
  w.queue.append_array([FIELD_GATE,EAST,road])
  w.delay=.22*maxi(0,lineup.find(i))
 elif from=="gate":
  w.p=ENTRANCE
  if i>=FIRST:w.delay=room*5.3+4.9
 elif prev=="Assembly":
  w.queue.append(Vector3(w.p.x,.44,-41.8))
 if to=="staff":
  w.queue.append(Vector3(-40.5,.44,-41.9))
  w.queue.append_array(_staff_path(room))
 elif to=="class":
  if from=="yard":w.delay=0. if i>=FIRST else 1.6+k*.82
  w.queue.append_array([a,Rooms.door(room)])
  if i<FIRST:w.queue.append_array([Rooms.aisle(room,k)-Z*.16,goal-Z*.16])
 elif to=="field":
  w.queue.append_array([road,EAST+X*lane+Z*lane,FIELD_GATE+Z*lane])
  if lineup.find(i) in [6,7,8,9]:w.queue.append(Vector3(goal.x,.44,-56.6))
 elif to=="gate":w.queue.append(road)
 elif stage=="Assembly":w.queue.append(Vector3(goal.x,.44,-41.78))
 w.queue.append(goal)
 if i<FIRST and (from=="gate" or to=="gate"):_transfer(i,to=="gate")

func _clear_match():
 if assembling:
  for j in 6:walkers[lineup[j]].queue.clear()
 assembling=false
 sim=null
 pitch.select("")
 action=false
 secondary=false

func _begin(kind,human,wet):
 assembling=false
 sim=Football.new() if kind=="Football" else Cricket.new()
 sim.start(human,wet,917*current_day+31*round_id+13)
 pitch.select(kind)
 action=false
 secondary=false
 kickoff=1.45 if human else 0.
 close_view=1. if kind=="Cricket" else 0.
 playing=human

func _pick_game(wet):
 # Damp soil favours football. On dry days tally six individual choices.
 var votes=0
 for i in 6:
  if posmod(lineup[i]*7+current_day*3+i*2+round_id,11)<6:votes+=1
 return "Football" if wet or votes>3 or (votes==3 and (current_day+round_id)%2==0) else "Cricket"

func _regroup(g):
 round_id+=1
 _teams()
 if "social" in g and g.social:chats.pair_spectators(g.social,lineup)
 hop_time=0.
 for i in lineup:
  var w=walkers[i]
  w.queue.clear()
  w.delay=0.
  if lineup.find(i)>=6:w.queue.append(_spot(i))

func _games(g,dt,snap):
 if sim and g.raining and pitch.field=="Cricket":
  if playing:leave(g,"Rain stopped play. The crease is wet.")
  _clear_match()
 if sim==null:
  rest-=dt
  if rest>0.:return
  for i in 6:
   if not walkers[lineup[i]].queue.is_empty():return
  _begin(_pick_game(g.raining),false,g.raining)
  if not snap:
   # Walk to the crease / kick-off mark before the ball goes live.
   for j in 6:
    var v=sim.pos[j]
    walkers[lineup[j]].queue.append(Pitch.CENTER+Vector3(v.x,0.,v.y))
   assembling=true
   pitch.select(pitch.field,false)
 if assembling:
  for j in 6:
   if not walkers[lineup[j]].queue.is_empty():return
  assembling=false
  pitch.select(pitch.field)
 if pitch.field=="Football":sim._wet=g.raining
 var stick=Vector2.ZERO
 if playing and not watching:
  stick=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
 var old=sim.pos.duplicate()
 if kickoff>0.:kickoff-=dt
 else:sim.tick(dt,stick,action,secondary)
 action=false
 secondary=false
 if playing:
  var batting=pitch.field=="Cricket" and sim.phase in ["runup","delivery"]
  close_view=move_toward(close_view,1. if batting else 0.,dt*(1.95 if batting else 1.42))
 pitch.draw_ball(sim)
 for j in 6:
  var i=lineup[j]
  var v=sim.pos[j]
  var facing=sim.facing[j]
  var motion=v.distance_to(old[j])/maxf(dt,.001)
  var moving=motion>.09
  var pose="run" if moving else "idle"
  var power=sim.kick[j]
  var bib=0 if j<3 else 1
  if pitch.field=="Football":
   if power>.01:pose="kick"
  else:
   bib=0 if j<2 else 1
   if j<2:pose="carry" if moving else "bat"
   elif power>.01:pose="bowl"
  var p=Pitch.CENTER+Vector3(v.x,0.,v.y)
  walkers[i].p=p
  people.show_person(i,p,atan2(-facing.x,-facing.y),pose,clock,power if pose in ["kick","bat","bowl"] else motion,bib)
 if sim.finished:
  if playing:leave(g,sim.result)
  rest=4.
  _clear_match()
  _regroup(g)

func _cross_campus(i,dt):
 var w=walkers[i]
 var trip=w.transfer
 if last_minute<trip.start:
  people.hide_person(i)
  return true
 var elapsed=(last_minute-maxf(trip.start,trip.last))/STEP
 # A stationary clock can still animate a replay or a test scene.
 if last_minute==trip.last:elapsed=dt
 trip.last=last_minute
 if w.delay>0.:
  w.delay-=elapsed
  if w.delay>0.:
   var at_desk=w.p.is_equal_approx(Rooms.seat(i/SEATS,i%SEATS))
   people.show_person(i,w.p,0.,"sit" if at_desk else "idle",clock,0.,-1)
   return true
  elapsed=-w.delay
  w.delay=0.
 var budget=trip.pace*elapsed
 while not w.queue.is_empty():
  var target=w.queue[0]
  var delta=target-w.p
  var length=delta.length()
  if budget+.00001<length:
   w.p=w.p.move_toward(target,budget)
   people.show_person(i,w.p,atan2(-delta.x,-delta.z),"walk",clock,trip.pace,-1)
   return true
  w.p=target
  w.queue.pop_front()
  budget-=length
 w.transfer=null
 return false

func _walk(i,dt):
 var w=walkers[i]
 if w.queue.is_empty():return false
 if w.transfer:return _cross_campus(i,dt)
 if w.delay>0.:
  w.delay-=dt
  if w.p.distance_to(ENTRANCE)<.25:people.hide_person(i);return true
  var sitting=i<FIRST and w.p.is_equal_approx(Rooms.seat(i/SEATS,i%SEATS))
  people.show_person(i,w.p,0.,"sit" if sitting else "idle",clock,0.,-1)
  return true
 var delta=w.queue[0]-w.p
 var pace=2.48 if stage in ["Home","Games"] and i<FIRST else 1.46
 var yaw=atan2(-delta.x,-delta.z)
 if i<FIRST and w.p.distance_squared_to(Rooms.seat(i/SEATS,i%SEATS))<.052:
  pace=.85
  if absf(delta.x)<.01:yaw=0.
 w.p=w.p.move_toward(w.queue[0],dt*pace)
 if w.p.is_equal_approx(w.queue[0]):w.queue.pop_front()
 people.show_person(i,w.p,yaw,"run" if pace>2. else "walk",clock,pace,-1)
 return true

# Only one child volunteers, on the explanation beat. Change desks
# every question without consuming the world's random sequence.
func _volunteer(room,adult):
 if actions.states[room].phase!="lesson" or not walkers[adult].queue.is_empty():return -1
 if visitor.room==room and visitor.teacher_pose!="":return -1
 var turn=floori((clock+adult*3.47)/11.)
 var i=room*SEATS+posmod(turn+3*(current_day-1)+2*room+int(slot),SEATS)
 var w=walkers[i]
 if not w.attends or not w.queue.is_empty() or not w.p.is_equal_approx(Rooms.seat(room,i%SEATS)):return -1
 return i

# A teacher takes a few steps, stops to explain the lesson, turns to
# the slate and writes, then comes back to face the class.
func _teach(i,dt):
 var w=walkers[i]
 var room_id=_room(i)
 if visitor.room==room_id and visitor.teacher_pose!="":
  var door=Rooms.door(room_id)+U*1.18
  var to=visitor.target-w.p
  var turn=atan2(-to.x,-to.z)
  people.show_person(i,w.p,turn,visitor.teacher_pose,clock,visitor.gesture,-1,door)
  return
 if actions.teach(self,i,dt):return
 var anchor=Rooms.teacher(room_id)
 var t=fposmod(clock+i*3.47,22.)
 var side=1. if t<11. else -1.
 t=fposmod(t,11.)
 var goal=anchor
 var writing=stage=="Lessons" and t>=5. and t<8.
 goal.x+=side*1.05
 if writing:goal.z-=.67
 var delta=goal-w.p
 var step=1.13*dt
 var pose="idle"
 var yaw=PI
 var pace=0.
 if delta.length_squared()>.0001:
  w.p=w.p.move_toward(goal,step)
  yaw=atan2(-delta.x,-delta.z)
  pace=minf(1.13,delta.length()/maxf(dt,.001))
  pose="walk"
 elif writing:
  yaw=0.
  pose="chalk"
 elif stage=="Lessons" and t<4.3:
  pose="teach"
  var child=_volunteer(room_id,i)
  if child>=0 and t>1.15:
   var point=walkers[child].p+U*.97
   var delta0=point-w.p
   var cue=smoothstep(1.15,2.02,t)-smoothstep(3.37,4.3,t)
   yaw=lerp_angle(PI,atan2(-delta0.x,-delta0.z),cue*.78)
   people.show_person(i,w.p,yaw,pose,clock,cue,-1,point)
   return
 people.show_person(i,w.p,yaw,pose,clock,pace,-1)

func _routine(i,dt):
 var w=walkers[i]
 if stage=="Closed" or not w.attends or last_minute>=w.dismissal:
  if w.transfer:
   w.p=ENTRANCE
   w.queue.clear()
   w.transfer=null
  people.hide_person(i)
  return
 if _walk(i,dt):return
 if chats.performing(i) or chats.show_peer(self,i):return
 var zone=_zone(i,stage,shelter)
 if zone=="gate":
  people.hide_person(i)
  return
 var p=w.p
 var yaw=PI if i>=FIRST else 0.
 var t=clock+i*1.753
 var pose="idle"
 if zone=="staff":
  pose="eat" if stage=="Lunch" else "write"
 elif zone=="class":
  if i>=FIRST:
   _teach(i,dt)
   return
  elif stage=="Lunch":pose="eat"
  elif stage=="Lessons":
   if visitor.room==i/SEATS:
    var look=visitor.glance(i)
    if look>0.:
     people.show_person(i,p,yaw,"glance",clock,look,-1,visitor.target)
     return
   if actions.seated(self,i):return
   var teacher=teacher_for(i/SEATS)
   var beat=fposmod(clock+teacher*3.47,11.)
   if beat>.82 and beat<4.26:
    var who=_volunteer(i/SEATS,teacher)
    if who==i:
     people.show_person(i,p,yaw,"hand",clock,beat,-1,walkers[teacher].p+U*1.52)
     return
    elif who>=0 and i==(who^2) and beat>1.25:
     var interest=smoothstep(1.25,1.88,beat)-smoothstep(3.48,4.26,beat)
     people.show_person(i,p,yaw,"sit",clock,interest,-1,walkers[who].p+U*.99)
     return
   pose="write" if fposmod(t,9.)<4. else "sit"
  else:pose="sit"
 elif stage=="Games":
  var j=lineup.find(i)
  if i<FIRST and j>=0 and j<6 and sim and not assembling:return
  if j>=10:
   # Walk to the grid and back between turns. The foot lands exactly
   # when the body reaches the centre of each chalk square.
   var step=fposmod(hop_time+8.*(j-10),16.)
   var start=Pitch.CENTER+Z*11.48-X*.305
   var waiting=_spot(i)
   if step<1. or step>=7.:
    p=waiting.lerp(start,clampf(minf(step,8.-step),0.,1.))
    if step<8.:
     var towards=start-waiting if step<1. else waiting-start
     people.show_person(i,p,atan2(-towards.x,-towards.z),"walk",clock,towards.length(),-1)
     w.p=p
     return
    yaw=PI*.5
   else:
    var hop=8.*(1.-absf((step-4.)/3.))
    var phase=fposmod(hop,1.)
    p=start-X*.61*(floorf(hop)+smoothstep(0.,1.,phase))
    yaw=PI*.5 if step<4. else -PI*.5
    w.p=p
    people.show_person(i,p,yaw,"hop",clock,sin(phase*PI),-1)
    return
  else:
   var d=Pitch.CENTER-p
   yaw=atan2(-d.x,-d.z)
   if i<FIRST and fposmod(t,7.)<1.85:pose="cheer"
 elif stage=="Assembly":
  yaw=0. if i>=FIRST else PI
  # A short quiet greeting after the last walkers arrive. Anchor it to
  # village minutes so loading a save mid-assembly cannot replay the cue.
  var delay=.16+.065*(i/SEATS)+.032*((7*i)%11) if i<FIRST else .0
  var cue=(last_minute-Hours.ASSEMBLY)/STEP-23.-delay
  if cue>=0. and cue<6.:
   people.show_person(i,p,yaw,"assembly",clock,cue,-1)
   return
  if i>=FIRST:pose="teach"
 elif stage=="Break" or stage=="Arrival":
  yaw=PI*.5 if i%2 else -PI*.5
  if i<FIRST and fposmod(t,8.)<2.:pose="cheer"
 people.show_person(i,p,yaw,pose,clock,.69 if pose=="walk" else 1.,-1)

func board_disturbed(room:int):
 if room>=0 and room<STAFF:visitor.last_board=room

func tick(g,dt):
 yard.tick(g,dt)
 rooms.tick(dt)
 bell_delay=maxf(0.,bell_delay-dt)
 var distance=g.pos.distance_squared_to(CAMPUS)
 var near=playing or distance<48.*48.
 # Warm one actor per rendered frame on approach. A saved game can
 # also open directly on the pitch. Hold play until the lineup is ready.
 if not ready and (near or distance<78.*78.):
  if Hours.at(g.day,g.mins)=="Closed" and Hours.at(g.day,g.mins+1.)=="Closed":
   if near and (current_day!=g.day or stage!="Closed"):_bell(g,true)
   return
  if OS.has_feature("web") and not g.test:
   if warm_frame!=Engine.get_process_frames():
    warm_frame=Engine.get_process_frames()
    ready=people.warm(g)
   if not ready:return
  elif near:
   people.build(g)
   ready=true
 if not near:
  if nearby:
   visitor.leave()
   chats.clear()
   for i in Cast.N:people.hide_person(i)
   _clear_match()
  nearby=false
  return
 var jump=not nearby or current_day!=g.day or g.mins<last_minute or g.mins-last_minute>2.
 nearby=true
 last_minute=g.mins
 clock+=dt
 if jump:chats.clear()
 _bell(g,jump)
 visitor.tick(g,self,dt,jump)
 actions.tick(g,self,dt,jump)
 if stage=="Games" and not shelter:
  if walkers[lineup[10]].queue.is_empty() and walkers[lineup[11]].queue.is_empty():hop_time+=dt
  _games(g,dt,jump)
 chats.peers(g,self,dt)
 for i in Cast.N:
  # While a bus is late the family rig is still outside. The pupil
  # joins their classmates only when the household reaches the gate.
  if i<FIRST and g.households.pupils[i].has("commuting"):
   people.hide_person(i)
   continue
  _routine(i,dt)
 chats.tick(g,self,dt,jump)

func describe(i):
 var teacher=i>=FIRST
 var room=_room(i)
 var m=people.people[i]
 if chats.performing(i):return chats.describe(i,m.root.global_position)
 var loc="Std "+Rooms.ROOMS[room]
 var activity=stage
 var next="Go home"
 var index=Hours.SLOTS.find(int(slot) if slot.is_valid_int() else slot)
 if index>=0 and index+1<Hours.SLOTS.size():
  var following=str(Hours.SLOTS[index+1])
  next=Hours.subjects(current_day,following)[_room(i,following)] if following.is_valid_int() else following
 if stage=="Lessons":
  activity=("Teaching " if teacher else "Learning ")+subjects[room]
  if m.school_pose=="hand":activity="A question in "+subjects[room]
  elif m.school_pose=="roll":activity="Taking attendance"
  elif m.school_pose=="wipe":activity="Cleaning the blackboard"
  elif m.school_pose=="correct":activity="Calling the class to order"
  elif m.school_pose=="chalk":activity="Writing on the blackboard"
  elif m.school_pose in ["glance","notice"]:activity="Looking at a visitor"
  elif m.school_pose=="address":activity="Speaking to a visitor"
  elif m.school_pose=="dismiss":activity="Asking the visitor to step outside"
 elif teacher and stage in ["Lunch","Break"]:
  loc="Staff room"
  activity="Having lunch" if stage=="Lunch" else "Marking books"
 elif stage=="Lunch":activity="Eating lunch"
 elif stage=="Games":
  if i<FIRST and i not in lineup:
   loc="School gate"
   activity="Going home"
  elif shelter:activity="Sheltering from the storm"
  else:
   loc="School ground"
   var j=lineup.find(i)
   activity="Supervising play" if i==FIRST else "Going home"
   if i<FIRST and j>=0:
    var sport=pitch.field if pitch.field!="" else "games"
    activity="Playing "+sport if j<6 else ("Watching "+sport if j<10 else "Hopscotch")
  next="Go home"
 elif stage=="Home":activity="Going home"
 elif stage=="Arrival" and not Hours.weekday(current_day):next="Games"
 if chats.partner.has(i):
  var peer=chats.partner[i]
  activity=("Talking to " if peer.speaker==i else "Listening to ")+Cast.NAMES[peer.b if peer.a==i else peer.a]
  if stage=="Break":loc="School courtyard"
 if not walkers[i].queue.is_empty() and stage=="Lessons":activity="Heading to "+subjects[room]
 return {"current":activity,"next":next,"place":loc,"point":m.root.global_position}

func _ring(g):
 rooms.ring()
 g.loan.voice.school_bell(g,Rooms.BELL)
 bell_delay=2.5

func _action(g,what,text):
 focus=what
 g.active="Campus"
 g.prompt=text

func prompt(g):
 focus=""
 if g.mode!="foot" or not g.board.is_empty() or playing:return
 var p=g.pos
 if p.x< -50. or p.x> -6. or p.z> -30. or p.z< -79.:return
 if Vector2(p.x-Rooms.BELL.x,p.z-Rooms.BELL.z).length()<1.68:
  _action(g,"bell","Pull the bell rope")
 elif Vector2(p.x-Yard.MAST.x,p.z-Yard.MAST.z).length()<1.82:
  _action(g,"flag","Lower school flag" if yard.raised else "Hoist school flag")
 elif p.distance_to(Rooms.staff_notice())<2.35 or p.distance_to(ENTRANCE)<1.85:
  _action(g,"board","Read school hours")
 elif p.z< -54. and p.x< -7. and stage=="Games" and not shelter and ready:
  var pick=pitch.field if sim else _pick_game(g.raining)
  if p.distance_to(Pitch.KIT)<1.85 and not g.raining:pick="Football" if pick=="Cricket" else "Cricket"
  _action(g,pick,"Watch or join "+pick.to_lower())
 elif nearby and ready:
  for r in STAFF:
   if p.distance_squared_to(Rooms.door(r))<.62:
    _action(g,r,"Read Std "+Rooms.ROOMS[r]+" timetable")
    return
  var best=3.7
  var closest=-1
  for i in Cast.N:
   var m=people.people[i]
   if not m.root.visible:continue
   var d=p.distance_squared_to(m.root.position)
   if d>=best or not preload("res://street_talk.gd").clear(g,m.root.position):continue
   best=d
   closest=i
  if closest>=0:
   # Timetables already use integer room ids 0..4.
   _action(g,{"pupil":closest} if closest<FIRST else closest,"Talk to "+Cast.NAMES[closest])
   return
  for r in STAFF:
   if p.distance_to(Rooms.door(r))<1.5:
    _action(g,r,"Read Std "+Rooms.ROOMS[r]+" timetable")
    return

func use(g):
 prompt(g)
 if focus is Dictionary:
  var i=focus.pupil
  var id=g.social.id_for_school(i)
  var known=g.social.recalled(id,"met",g.day)
  g.social.remember(id,"met",g.day,g.mins)
  var quote="Hello again! Walk back with us after school?" if known else "I’m in Std "+Rooms.ROOMS[_room(i)]+"."
  if g.social.trust(id)<0 and g.social.recalled(id,"disrupted",g.day):quote="Please let us listen to Teacher this time."
  elif g.social.recalled(id,"tutored",g.day,1):quote="I did the mango sums again without help today!"
  elif stage=="Lessons":quote="We’re in the middle of "+subjects[_room(i)]+". Let’s talk at break."
  elif stage=="Lunch":quote="Have you brought your lunch? Come sit with us."
  elif stage=="Break":quote="Want to see our playground before the bell rings?"
  if stage in ["Break","Lunch","Games"] and not g.social.recalled(id,"disrupted",g.day) and not g.social.recalled(id,"tutored",g.day,1):
   quote=chats.recall(g.social,i,g.day,quote)
  g.message(Cast.NAMES[i]+"   “"+quote+"”",3.6)
  return
 if focus is int:
  var r=_room(focus) if focus>=FIRST else focus
  var lesson=subjects[r] if not subjects.is_empty() else stage
  if focus>=FIRST:
   g.social.remember(g.social.id_for_school(focus),"met",g.day,g.mins)
   var quote="Come back for games at half past three."
   if stage=="Lessons":quote="We’re studying "+lesson+" in Std "+Rooms.ROOMS[r]+" today."
   elif stage=="Lunch":quote="Have you eaten? Class starts again at quarter past one."
   elif stage=="Break":quote="I’ve a few more notebooks to mark before the bell."
   g.message(Cast.NAMES[focus]+"   “"+quote+"”",4.)
  else:
   var next=Hours.subjects(g.day,str(int(slot)+1))[r] if slot.is_valid_int() and int(slot)<7 else ""
   g.message("Std "+Rooms.ROOMS[r]+"   ·   "+lesson+("   ·   Next "+next if next!="" else ""),3.)
  return
 match focus:
  "bell":
   if bell_delay<=0.:
    _ring(g)
    g.hand_anim=1.
    if g.muted:g.message("The school bell rings.",1.8)
  "board":timetable(g)
  "flag":yard.raised=not yard.raised
  "Cricket","Football":
   var match_kind=pitch.field if sim else focus
   g.menu("School ground   ·   "+match_kind,[
    ["Watch "+match_kind.to_lower(),join.bind(g,match_kind,true)],
    ["Join "+focus.to_lower(),join.bind(g,focus)],["Leave",g.stay]])

func timetable(g):
 g.message("Assembly 9:10 am  ·  Lunch 12:30 pm  ·  Games 3:30 pm",4.)

func wait_until(g,target):
 if not g.feast.free_to_visit():return
 if g.mins>=target:g.day+=1
 if target<Hours.DISMISSAL:
  while not Hours.weekday(g.day):g.day+=1
 g.mins=float(target)
 g.update_sky()
 g.shops.tick(g)
 g.routines.tick(g)
 visit(g,target>=Hours.DISMISSAL)

func visit(g,field):
 if not g.feast.free_to_visit():return
 var p=TOUCHLINE if field else COURT
 g.leave_vehicle(p)
 g.hero.root.position=p
 g.yaw=1.15 if field else 0.
 g.hero.root.rotation.y=g.yaw
 g.pitch=.22
 g.update_camera(1.)
 tick(g,0.)
 g.message("Watch, join or choose another game by the kit." if field else "Kadavu school   ·   Standards I–V   ·   "+stage,3.)

func join(g,kind,spectate=false):
 if playing or not g.feast.free_to_visit():return
 if Hours.at(g.day,g.mins)!="Games" or g.weather_amount>.82 or (kind=="Cricket" and g.raining):
  g.message("Wait for a dry pitch." if g.raining else "Games start at 3:30 pm.")
  return
 if not spectate:visit(g,true)
 saved_rate=g.atmosphere.rate
 saved_fov=g.cam.fov
 g.atmosphere.rate=0
 watching=spectate
 if not watching or not sim or pitch.field!=kind:
  for i in 6:walkers[lineup[i]].queue.clear()
  _begin(kind,not watching,g.raining)
 playing=true
 g.actor.velocity=Vector3.ZERO
 g.hero.root.hide()
 g.left=0.
 camera(g)

func key(g,e):
 if not (e is InputEventKey and e.pressed and not e.echo):return
 match e.keycode:
  KEY_ESCAPE:leave(g,"Back on the touchline.")
  KEY_E,KEY_ENTER:
   if watching:
    watching=false
    if pitch.field=="Football":sim._human=true;sim.controlled=sim.RED
    else:sim.human=true;sim.controlled=sim.striker
    action=false
    secondary=false
   else:action=true
  KEY_SPACE:secondary=not watching

func leave(g,reason):
 if not playing:return
 playing=false
 if not watching:
  _clear_match()
  rest=3.
 watching=false
 g.atmosphere.rate=saved_rate
 g.cam.fov=saved_fov
 g.update_sky()
 g.hero.root.show()
 g.update_camera(1.)
 g.message(reason,5.)
 g.update_prompt()

func camera(g):
 if not playing:return
 var ratio=g.cam.get_viewport().get_visible_rect().size.aspect()
 # A low sideline camera for the delivery eases up to reveal the
 # fielders after contact. Preserve aim axes throughout both shots.
 var fov=48.
 var wide=maxf(25.,16./maxf(ratio,.45)/tan(deg_to_rad(fov*.5))+7.)
 var close=maxf(13.,9.3/maxf(ratio,.45)/tan(deg_to_rad(fov*.5)))
 var blend=smoothstep(0.,1.,close_view)
 var focus=Pitch.CENTER+X*(.6*blend)+U*(.48*blend)
 var distance=lerpf(wide,close,blend)
 var angle=lerpf(.91,.46,blend)
 g.cam.fov=fov
 g.cam.position=focus+Vector3(0,sin(angle),cos(angle))*distance
 g.cam.look_at(focus,U)
 g.env.fog_density=.00055+.002*g.weather_amount

func draw(h):
 var mid=h.size.x*.5
 var is_foot=pitch.field=="Football"
 var touch=h.get("touch")
 var headline="RED   "+sim.score+"   BLUE" if is_foot else sim.score
 var hint=sim.hint
 if kickoff>0.:hint="You play red   ·   Attack right" if is_foot else "Bat for the pair   ·   Watch the bounce"
 if watching:hint="Watching   ·   Tap Join to play or exit to leave" if touch else "Watching   ·   E  Join    Esc  Leave"
 var width=minf(h.size.x-44.,540.)
 h.box(Rect2(mid-width*.5,14.,width,77.),h.ink,16)
 h.line_text(mid,45.,headline,22,h.gold,null,true)
 h.line_text(mid,74.,hint,17,h.white,null,true)
 if watching:return
 if touch:
  var guide="Kick to shoot or tackle   ·   Pass to switch" if is_foot else "Aim up or down   ·   Right to loft"
  h.box(Rect2(mid-230.,h.size.y-65.,460.,42.),h.ink,13)
  h.line_text(mid,h.size.y-36.,guide,18,h.white,null,true)
  return
 var tip="WASD  Move     E  Shoot / tackle     Space  Pass / switch" if is_foot else "W/S  Aim    D  Loft    A  Block    E  Swing    Space  Run"
 h.box(Rect2(mid-323.,h.size.y-63.,646.,45.),h.ink,13)
 h.line_text(mid,h.size.y-34.,tip+"      Esc  Leave",17,h.white,null,true)
