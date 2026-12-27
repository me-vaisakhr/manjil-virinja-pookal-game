extends RefCounted

const Hours=preload("res://school_hours.gd")
const Rooms=preload("res://campus_rooms.gd")
const Cast=preload("res://school_cast.gd")
const Pitch=preload("res://school_pitch.gd")
const STEP=preload("res://atmosphere.gd").STEP
const FIRST=Cast.PUPILS
const BEATS=["ask","think","answer","affirm"]
const DURATIONS=[2.85,1.1,2.4,2.5]
var teacher=-1
var pupil=-1
var subject=""
var phase=""
var lines=[]
var time=0.
var window=-1
var event=-1
var return_paths=[]
var retry=0.
var field=""
var partner={}
var pairs=[]
var spoken={}
var next_group=0
var peer_delay=0.
var gathering=-1

func clear():
 _clear_peers()
 teacher=-1
 pupil=-1
 phase=""
 return_paths.clear()
 window=-1
 event=-1
 retry=0.

func performing(i:int)->bool:
 return teacher>=0 and (i==teacher or i==pupil)

func describe(i:int,point:Vector3):
 var place="School ground" if field!="" else "School courtyard"
 var doing="Coaching "+subject if field!="" else "Explaining "+subject
 if i==pupil:
  doing="Thinking it over" if phase=="think" else ("Answering "+Cast.NAMES[teacher] if phase=="answer" else "Listening to "+Cast.NAMES[teacher])
 elif phase=="answer":doing="Listening to "+Cast.NAMES[pupil]
 if phase=="walk":doing="Meeting "+Cast.NAMES[teacher if i==pupil else pupil]
 return {"current":doing,"next":("Watch "+subject if i==pupil else "Supervise play") if field!="" else ("Staff room" if i==teacher else "Return to friends"),"place":place,"point":point}

# The previous period supplies the topic. Each exchange is a small problem,
# time to work it out, a child's answer and a response to that answer.
const TOPICS={
 "Maths":["Four pairs of sandals. How many sandals?","Two, four, six… eight!","Eight. You counted in twos."],
 "Numbers":["Hold up three fingers. Now one more?","Four!","Right. One more makes four."],
 "Malayalam":["What does 'puzha' mean?","A river, like the one by the ferry.","Yes. Write that word on your slate."],
 "English":["Do we say 'a owl' or 'an owl'?","An owl. Like an egg?","Exactly. Both start with a vowel sound."],
 "Reading":["What tells you where to pause?","The little comma?","Yes. Try reading it aloud that way."],
 "Science":["How does a seedling take up water?","Through the roots!","Yes. Water the soil around them."],
 "Nature study":["A nest has fallen. Should we take it?","No. Watch for the parent birds.","Good. Give them some space."],
 "Drawing":["How would you draw a mango leaf?","A curved line down the middle first.","Good. Add the little veins next."],
 "Music":["Can you sing those first three notes?","Sa… ri… ga!","Good. Now keep the same beat."],
 "Stories":["Why did the crow drop its food?","It opened its beak to sing!","Yes. The fox knew it would."],
 "Social studies":["How do we cross here without a bridge?","Take the ferry from the kadavu.","Right. Mark both banks on your map."],
 "Games":["What keeps us clapping together?","We listen for the beat.","That's it. Let's try it after the bell."],
 "Cricket":["Where should you look as you bat?","At the ball, right onto the bat.","Good. Keep your head still too."],
 "Football":["Where can you run after a pass?","Into space, away from my marker.","Yes. Give your teammate a way back."]
}
const EXTRAS={
 "Maths":["Twelve mangoes for three of us. Each?","Four. Three fours are twelve.","Exactly. An equal share."],
 "Reading":["How do you know someone is speaking?","The little marks around their words.","Yes. Try a different voice for them."],
 "Science":["Where does the water in a puddle go?","Some of it rises as vapour.","Right. That's evaporation."],
 "Cricket":["How do you call for a run?","Call 'yes' and watch my partner.","Good. Make the call early."],
 "Football":["Which part of your foot for a short pass?","The inside, so it goes straight.","Right. Point your other foot at me."]
}

# Use the school's regular walker and doors in both directions. Save the
# exact outward trip so that weather changes can turn a walker back safely.
func _depart(w,route):
 var back=[w.p]+route
 back.reverse()
 back.pop_front()
 return_paths.append(back)
 w.queue.append_array(route)
 w.delay=0.

func _finish(s):
 for n in return_paths.size():
  var w=s.walkers[teacher if n==0 else pupil]
  # A rainy break sends children directly to class via the school routine.
  if n==1 and s.shelter and s.stage=="Break":continue
  w.queue=return_paths[n].slice(maxi(0,w.queue.size()-1))
  w.delay=0.
 teacher=-1
 pupil=-1
 phase=""
 return_paths.clear()
 retry=0.

static func _duration(w,route):
 var p=w.p
 var seconds=0.
 for stop in route:
  seconds+=p.distance_to(stop)/1.46+.07
  p=stop
 return seconds

func _begin(s,adult,child,topic,out,child_out,key):
 teacher=adult
 pupil=child
 subject=topic
 phase="walk"
 field=s.pitch.field if s.stage=="Games" else ""
 event=key
 time=0.
 lines=TOPICS[topic]
 if EXTRAS.has(topic) and (s.current_day+key+adult)%2==1:lines=EXTRAS[topic]
 _depart(s.walkers[teacher],out)
 if not child_out.is_empty():_depart(s.walkers[pupil],child_out)

func _yard(g,s,key,remaining):
 var lunch=s.stage=="Lunch"
 var lesson=4 if lunch else (2 if g.mins<750. else 6)
 # Let colleagues clear the staff doorway before taking the same path out.
 if lesson==2:
  for i in range(FIRST,Cast.N):
   if s.walkers[i].p.z<Rooms.staff_door().z+.72:return
 var topics=Hours.subjects(s.current_day,str(lesson))
 # After an interruption the same teacher checks the missed concept
 # privately. Prefer an outer row during short breaks to keep paths clear.
 for turn in s.STAFF*2:
  var room=posmod(s.current_day+key+turn+lesson,s.STAFF)
  var review=s.actions.review(s,room,lesson)
  if turn<s.STAFF and (review<0 or (not lunch and review%8<4)):continue
  var adult=s.teacher_for(room,lesson)
  # At break, pick a child on the outer row so the other children needn't
  # be walked through. Lunch starts at a desk and uses the central aisle.
  var k=posmod(s.current_day*3+room+key,8 if lunch else 4)+(0 if lunch else 4)
  if turn<s.STAFF:k=review%8
  var child=room*s.SEATS+k
  var a=s.walkers[adult]
  var c=s.walkers[child]
  if not a.queue.is_empty() or not c.queue.is_empty() or not c.attends:continue
  var out=s._staff_path(adult-FIRST)
  out.reverse()
  var side=signf(Rooms.center_x(room)-Rooms.STAFF_X)
  var meet=Rooms.staff_approach()+Vector3(.32*side,0.,-.45)
  # Meet halfway after lunch when there is time for a longer stroll.
  if lunch:meet.x=lerpf(meet.x,Rooms.center_x(room),.46)
  out.append(meet)
  var route=[]
  if lunch:
   var step=Vector3.FORWARD*.16
   route=[c.p+step, Rooms.aisle(room,k)+step, Rooms.door(room),Rooms.approach(room)]
  var start=Rooms.approach(room) if lunch else c.p
  route.append(Vector3(start.x,meet.y,-40.22))
  route.append(meet+Vector3(1.24*side,0.,-.57))
  var travel=maxf(_duration(a,out),_duration(c,route))
  if remaining<travel*2.+9.85:continue
  _begin(s,adult,child,topics[room],out,route,key)
  if child==review:
   lines=lines.duplicate()
   lines[0]=Cast.NAMES[child]+", "+lines[0].left(1).to_lower()+lines[0].substr(1)
   s.actions.follow_up.erase(adult)
  return

func _ground(s,key,remaining):
 if not s.sim or s.assembling or s.playing or s.pitch.field=="":return
 # Only the coach walks. The child is already watching on the far touchline,
 # and can join the next round the instant the playing six rotate.
 var child=s.lineup[9]
 if not s.walkers[child].queue.is_empty() or not s.walkers[FIRST].queue.is_empty():return
 var spectator=s.walkers[child].p
 # Use the narrow strip between the back of the net and the bamboo rail.
 var out=[Vector3(-18.25,.44,-56.),Vector3(-18.25,.44,spectator.z),spectator+Vector3.RIGHT*1.36]
 if remaining<_duration(s.walkers[FIRST],out)*2.+10.:return
 _begin(s,FIRST,child,s.pitch.field,out,[],key)

func _line(g,s):
 var who=pupil if phase=="answer" else teacher
 if g.left>0. or g.mode!="foot" or not g.board.is_empty() or not g.actions.is_empty() or g.show_map or g.help:return
 if g.pos.distance_squared_to(s.walkers[who].p)>8.5*8.5:return
 var q=PhysicsRayQueryParameters3D.create(g.pos+Vector3.UP*1.25,s.walkers[who].p+Vector3.UP*1.12,1)
 if not g.get_world_3d().direct_space_state.intersect_ray(q).is_empty():return
 var text=lines[0 if phase=="ask" else (1 if phase=="answer" else 2)]
 g.message(Cast.NAMES[who]+"   “"+text+"”",2.65 if phase=="ask" else 2.22)

func _face(g,s,i,other):
 var w=s.walkers[i]
 if not w.queue.is_empty():return
 var child=i==pupil
 var talking=phase=="answer" if child else phase in ["ask","affirm"]
 var target=s.walkers[other].p+Vector3.UP*(1.48 if child else 1.1)
 var aim=target-w.p
 var yaw=atan2(-aim.x,-aim.z)
 var gesture=smoothstep(.05,.52,time)-smoothstep(1.4,2.27,time)
 if field!="" and phase=="ask":
  # A short glance toward the play follows the coach's outstretched hand.
  var pitch=Pitch.CENTER-w.p
  yaw=lerp_angle(yaw,atan2(-pitch.x,-pitch.z),gesture*(.52 if child else .39))
 s.people.show_person(i,w.p,yaw,"address" if talking else "notice",s.clock,gesture,-1,target)
 var m=s.people.people[i]
 var think=smoothstep(0.,.35,time)-smoothstep(.72,1.1,time) if child and phase=="think" else 0.
 var nod=sin(time*TAU)*.099 if phase=="affirm" and time<1. else 0.
 m.head.rotation.x+=(.22 if child else -.18)-.36*think+nod
 if think>0.:
  # Hand to chin as the child searches for the answer.
  g.grasp(m,0,m.head.get_node("Portrait").to_global(Vector3(-.095,.027,-.178)),think)
 elif phase=="answer" and child:
  g.grasp(m,0,m.root.to_global(Vector3(-.315,1.635,-.22)),gesture)
 elif field!="" and phase=="ask" and not child:
  var dir=m.root.to_local(Pitch.CENTER)
  dir.y=0.
  var hand=1 if dir.x>0. else 0
  var point=Vector3(.22*(2*hand-1),1.28,0.)+dir.normalized()*.51
  g.grasp(m,hand,m.root.to_global(point),gesture)

func tick(g,s,dt,jump):
 if jump:clear()
 if s.stage not in ["Break","Lunch","Games"]:
  if teacher>=0:clear()
  return
 var games=s.stage=="Games"
 var bell=Hours.LAST_GAME if games else (795 if s.stage=="Lunch" else (670 if g.mins<750. else 890))
 if window!=bell:
  clear()
  window=bell
 var remaining=(bell-g.mins)/STEP
 if teacher>=0:
  if s.shelter and games:
   # School has already supplied the shelter routes to the entire team.
   clear()
   return
  if s.shelter or g.raining or g.atmosphere.rate!=0 or (games and (s.playing or not s.sim or s.lineup[9]!=pupil or s.pitch.field!=field)):
   _finish(s)
   return
  if phase=="walk":
   if s.walkers[teacher].queue.is_empty() and s.walkers[pupil].queue.is_empty():
    phase="ask"
    _line(g,s)
  else:
   time+=dt
   var beat=BEATS.find(phase)
   if time>=DURATIONS[beat]:
    if beat==BEATS.size()-1:
     _finish(s)
     return
    time-=DURATIONS[beat]
    phase=BEATS[beat+1]
    if phase!="think":_line(g,s)
  _face(g,s,teacher,pupil)
  _face(g,s,pupil,teacher)
  return
 if s.shelter or g.raining or s.playing or g.atmosphere.rate!=0 or remaining<16.:return
 retry-=dt
 if retry>0.:return
 retry=.32
 if games:
  if event!=s.round_id:_ground(s,s.round_id,remaining)
 else:
  # Lunch leaves time for a second child after the tiffin boxes are put away.
  var key=1 if bell==795 and g.mins>=775. else 0
  var start=760. if bell==795 else (655.5 if bell==670 else 880.5)
  if g.mins>=start and event!=key:_yard(g,s,key,remaining)

# The four spectators stand in two separated pairs. Choose the grouping
# with the strongest existing friendships. Never change the playing six,
# coach's post or hopscotch rotation, and keep tied groups in roll order.
static func pair_spectators(memory,team):
 var best=7
 var value=-INF
 for j in range(7,10):
  var left=[7,8,9]
  left.erase(j)
  var score=memory.affinity(memory.id_for_school(team[6]),memory.id_for_school(team[j]))
  score+=memory.affinity(memory.id_for_school(team[left[0]]),memory.id_for_school(team[left[1]]))
  if score>value:
   value=score
   best=j
 var old=team[7]
 team[7]=team[best]
 team[best]=old

func _clear_peers():
 partner.clear()
 pairs.clear()
 spoken.clear()
 gathering=-1
 peer_delay=0.
 next_group=0

func recall(memory,i,day,fallback):
 var story=memory.news(memory.id_for_school(i),day)
 if story and story.source.begins_with("school/"):
  var source=story.source.trim_prefix("school/")
  if source.is_valid_int() and int(source)>=0 and int(source)<FIRST and int(source)!=i:
   var who=Cast.NAMES[int(source)]
   if story.event=="tutored":return "I heard you helped "+who+" with those sums. Can you show me too?"
   if story.event=="disrupted":return "I heard "+who+" missed part of the lesson. Let’s talk out here."
 if partner.has(i):
  var p=partner[i]
  var other=p.b if p.a==i else p.a
  return "I’m catching up with "+Cast.NAMES[other]+"."
 return fallback

# A conversation is heard only within the group. Teacher coaching,
# objectives and player dialogue have priority over incidental chatter.
func _overhear(g,s,i,line):
 if g.left>0. or g.mode!="foot" or not g.board.is_empty() or not g.actions.is_empty() or g.show_map or g.help:return false
 if teacher>=0 and g.pos.distance_squared_to(s.walkers[teacher].p)<11.*11.:return false
 var at=s.walkers[i].p
 if g.pos.distance_squared_to(at)>3.8*3.8:return false
 var q=PhysicsRayQueryParameters3D.create(g.pos+Vector3.UP*1.2,at+Vector3.UP,1)
 if not g.get_world_3d().direct_space_state.intersect_ray(q).is_empty():return false
 g.message(Cast.NAMES[i]+"   “"+line+"”",2.34)
 return true

static func _topic(g,s,i,friend):
 var id=g.social.id_for_school(i)
 if g.social.recalled(id,"tutored",g.day,1):
  return ["I worked out those sums with a little help.","Show me how you did it?"]
 if g.social.recalled(id,"disrupted",g.day,1):
  return ["I missed a bit when our visitor came in.","Here, you can look at my notes."]
 if s.stage=="Games":
  if s.pitch.field=="Cricket":return ["Think we can run two?","Only if it gets past the bowler!"]
  return ["Pass to me on the left next time?","I’ll look up before I kick."]
 if friend:return ["Same place after the bell?","Wait for me by the gate!"]
 if (i+g.day)%2==0:return ["I’ve got a piece of raw mango.","I’ve got salt in my tiffin!"]
 return ["Did you see that nest by the gate?","Two little beaks poking out!"]

func _free(s,i):
 var w=s.walkers[i]
 return w.attends and w.queue.is_empty() and not performing(i) and s.people.people[i].root.visible

func _pair(g,s,group):
 var candidates=s.lineup.slice(6,10) if s.stage=="Games" else range(group*s.SEATS,(group+1)*s.SEATS)
 var best=-INF
 var a=-1
 var b=-1
 for n in candidates.size():
  var i=candidates[n]
  if spoken.has(i) or not _free(s,i):continue
  for j in candidates.slice(n+1):
   if spoken.has(j) or not _free(s,j):continue
   var distance=s.walkers[i].p.distance_squared_to(s.walkers[j].p)
   if distance>(4.1 if s.stage=="Games" else 2.65):continue
   var bond=g.social.affinity(g.social.id_for_school(i),g.social.id_for_school(j))
   if bond<0:continue
   # Classmates may turn to the next row or their immediate neighbour.
   # Vary tied preferences between bells, without consuming the world RNG.
   var score=bond*2.+posmod(i*43+j*17+g.day*29+gathering*13,97)/97.
   if score>best:
    a=i
    b=j
    best=score
 if a<0:return
 if (g.day+gathering+a)%2:
  var tmp=a
  a=b
  b=tmp
 var chat={"a":a,"b":b,"speaker":a,"start":s.clock,"lines":_topic(g,s,a,best>=2.),"heard":false}
 pairs.append(chat)
 for i in [a,b]:
  partner[i]=chat
  spoken[i]=true

func peers(g,s,dt):
 var games=s.stage=="Games"
 if not (games or s.stage=="Break") or s.shelter or g.raining or s.playing or g.atmosphere.rate!=0 or not "social" in g or not g.social or (games and (not s.sim or s.assembling)):
  if gathering>=0:_clear_peers()
  return
 var key=s.round_id+2 if games else (0 if g.mins<750. else 1)
 if key!=gathering:
  _clear_peers()
  gathering=key
 for n in range(pairs.size()-1,-1,-1):
  var p=pairs[n]
  var t=s.clock-p.start
  if t>=5.8 or not _free(s,p.a) or not _free(s,p.b):
   partner.erase(p.a)
   partner.erase(p.b)
   pairs.remove_at(n)
  elif t>=2.95 and p.speaker==p.a:
   # Only an uninterrupted exchange earns familiarity or passes news.
   p.speaker=p.b
   g.social.contact(g.social.id_for_school(p.a),g.social.id_for_school(p.b),g.day,g.mins,"school")
   if p.heard:_overhear(g,s,p.b,p.lines[1])
  elif t>=.34 and not p.has("started"):
   p.started=true
   p.heard=_overhear(g,s,p.a,p.lines[0])
 peer_delay-=dt
 if peer_delay>0.:return
 peer_delay=1.62
 _pair(g,s,next_group)
 if not games:next_group=(next_group+1)%s.STAFF

func show_peer(s,i):
 if not partner.has(i):return false
 var p=partner[i]
 var talking=i==p.speaker
 var to=s.walkers[p.b if p.a==i else p.a].p
 var at=s.walkers[i].p
 var t=fposmod(s.clock-p.start,2.95)
 var gesture=smoothstep(.08,.63,t)-smoothstep(1.5,2.41,t)
 s.people.show_person(i,at,atan2(at.x-to.x,at.z-to.z),"address" if talking else "notice",s.clock,gesture,-1,to+Vector3.UP*1.11)
 if not talking:s.people.people[i].head.rotation.x-=.13*gesture*sin(t*7.)
 return true
