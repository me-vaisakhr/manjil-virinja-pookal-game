extends RefCounted
# Neighbours can speak at the table, at a work station or between duties.
# Their timetable always has priority. This owns no paths, tools or bodies.
const U=Vector3.UP
const LENGTH=6.45
var pair=[]
var topic={}
var elapsed=0.
var wait=.38
var sight=0.

func stop():
 for a in pair:a.erase("exchange")
 pair.clear()
 topic={}
 elapsed=0.
 wait=1.2

func interrupt(a):
 if a.has("exchange"):stop()

static func _ready_to_talk(g,a):
 if not a.m or not a.m.root.visible or a.greet>0. or a.walking or not a.queue.is_empty():return false
 if a.world.distance_squared_to(g.pos)>100.:return false
 if a.task=="Working" and a.has("sand_role"):
  return a.sand_action in ["sort","screen","level","record","dredge","wet_lift","wet_return","carry","dump"] and g.sand.stage!="pay"
 return a.task in ["Resting","Studying","Eating","Playing","Lunch break","Working","Waiting for the bus","Sorting vegetables","Winnowing","Cooking"]

static func _place(a,b):
 if a.family==b.family:
  if a.outdoors or b.outdoors:return ""
  if a.task==b.task and a.task=="Eating":return "meal"
  if a.task==b.task and a.task=="Playing":return "play"
  if a.task in ["Studying","Resting"] and b.task in ["Studying","Resting"]:return "home"
  if "Cooking" in [a.task,b.task] and "Sorting vegetables" in [a.task,b.task]:return "kitchen"
  return ""
 if not a.outdoors or not b.outdoors or a.task!=b.task:return ""
 if a.task=="Waiting for the bus":return "bus"
 if a.task=="Lunch break":return "lunch"
 if a.task!="Working" or a.trip.place!=b.trip.place:return ""
 if a.has("sand_role") and b.has("sand_role"):return "landing" if a.sand_role<2 else "site"
 return "field" if a.trip.job=="Field worker" else "work"

static func _clear(g,a,b):
 var eyes=a.m.head.global_position
 var state=g.get_world_3d().direct_space_state
 var ray=PhysicsRayQueryParameters3D.create(eyes,b.m.head.global_position,1)
 if not state.intersect_ray(ray).is_empty():return false
 ray.to=g.pos+U*1.35
 return state.intersect_ray(ray).is_empty()

static func _range(place):
 return 6.45 if place in ["field","landing"] else (4.25 if place in ["site","lunch"] else 3.2)

func _find(g,k):
 var choices=[]
 for a in k.visible:
  if not _ready_to_talk(g,a) or a.get("chat_after",0.)>k.clock:continue
  choices.append(a)
 var best=INF
 var place=""
 for i in choices.size():
  var a=choices[i]
  for j in range(i+1,choices.size()):
   var b=choices[j]
   var at=_place(a,b)
   if at=="":continue
   var d=a.world.distance_to(b.world)
   if d<.56 or d>_range(at):continue
   var score=d+.42*minf(g.pos.distance_to(a.world),g.pos.distance_to(b.world))
   var bond=g.social.affinity(a.id,b.id)
   score-=.32*absi(bond)
   if a.needs.get("companion","")==b.who or b.needs.get("companion","")==a.who:score-=2.
   if at=="meal" and a.child!=b.child:
    score-=1.
    var kid=b if b.child else a
    if g.social.recalled(kid.id,"tutored",g.day,1) or g.social.recalled(kid.id,"disrupted",g.day,1):score-=2.
   if score>=best or not _clear(g,a,b):continue
   score=snappedf(score,.001)
   best=score
   pair=[a,b]
   place=at
 if pair.is_empty():return
 if place=="meal" and pair[1].child:pair.reverse()
 if place=="kitchen" and pair[1].task=="Cooking":pair.reverse()
 if place=="landing" and pair[1].sand_role==0:pair.reverse()
 if place=="lunch" and k.budget.review(k.families[pair[1].family],g.day,g.mins).short:pair.reverse()
 topic={"place":place,"kind":place,"tone":["warm","happy"]}
 topic.lines=_lines(g,k,pair[0],pair[1])
 elapsed=0.
 sight=.4
 for i in 2:
  var a=pair[i]
  var other=pair[1-i]
  # Read relationship history once. An unfinished exchange can never
  # award familiarity, even when either speaker leaves the loaded area.
  var close=other.family==a.family or g.social.affinity(a.id,other.id)>0
  var elder=other.m.profile.age>=60 and other.m.profile.age-a.m.profile.age>=18
  a.exchange={"close":close,"elder":elder,"second":i==1,"who":other.who,"point":other.m.head.global_position,"task":a.task,"seconds":LENGTH,"speaking":false,"mood":topic.tone[i]}

func _lines(g,k,a,b):
 var bond=g.social.affinity(a.id,b.id)
 if bond<0:
  topic.kind="apology"
  topic.tone=["thoughtful","warm"]
  return ["I’m sorry about earlier.","It’s all right. Let’s start again."]
 match topic.place:
  "meal":
   if a.child:
    var lesson=g.social.when(a.id,"tutored")
    if g.social.when(a.id,"disrupted")>lesson and g.social.recalled(a.id,"disrupted",g.day,1):
     topic.tone=["worried","warm"]
     return ["There was a row in class. I missed a bit.","Show me your book after we eat."]
    if g.social.recalled(a.id,"tutored",g.day,1):
     return ["I got all the mango sums right!","Show me how you did it after breakfast." if g.mins<600. else "You can teach me after we eat."]
    var report=g.social.news(a.id,g.day)
    if report and report.source.begins_with("school/"):
     var source=k.pupils.get(int(report.source.get_slice("/",1)))
     if source:
      if report.event=="tutored":return [source.who+" had help with the sums.","Why don’t you practise together?"]
      return [source.who+" missed part of the lesson.","Share your notes tomorrow."]
   if k.budget.review(k.families[a.family],g.day,g.mins).short:return ["We’re down to the last of the rice.","I’ll check the garden for some tapioca."]
   return ["Pass the pickle, will you?","Just a little. It’s hot!"]
  "play":
   if (a.seed+g.day)%4==0:
    topic.kind="disagreement"
    topic.tone=["anger","worried"]
    return ["My turn! You’ve had the ball for ages.","I only just got it back!"]
   return ["Can you catch this one?","Try the other hand this time!"]
  "home":
   if "Studying" in [a.task,b.task]:return ["Shall we go over the tables?","Start with seven times eight."]
   return ["Is that the evening bus already?","I can hear it by the junction."]
  "kitchen":return ["How many shallots are left?","Enough for the curry. I’ll peel them."]
  "bus":return ["Will we make the first bell?","We will if the bus comes soon."]
  "lunch":
   var mine=k.budget.review(k.families[a.family],g.day,g.mins)
   var theirs=k.budget.review(k.families[b.family],g.day,g.mins)
   if bond>0 and mine.short and mine.received<g.day and theirs.rice>=2 and theirs.shared<g.day:
    topic.share=true
    topic.tone=["worried","warm"]
    return ["There’s no rice left at home.","Take a measure from us. We have enough."]
   return ["Did you bring any lime pickle?","Here, try some of mine."]
  "landing":
   if g.sand.gathering>=0.:return ["It’s softer further out.","Mind your footing in the current."]
   return ["Keep the gravel out of this batch.","I’ll clear the stones on this side."] if not bond else ["Can you see Sukumaran yet?","I’ll call when the lorry turns in."]
  "site":return ["Leave a clear patch for the next load.","I’ll clear this side first."]
  "field":return ["Is the water reaching that row?","Yes, leave the channel open a little longer."]
 return ["It’s picking up again.","We’ll finish this batch together."] if bond else ["Need a hand with that?","Thanks. I’ll take the next lot."]

func tick(g,k,dt,jump):
 if jump or g.mode not in ["foot","sit"] or not g.dialogue.is_empty() or not g.chatter.pair.is_empty() or g.sand.busy():
  if not pair.is_empty():stop()
  return
 if pair.is_empty():
  wait-=dt
  if wait>0.:return
  wait=.54
  _find(g,k)
  if pair.is_empty():return
 var a=pair[0]
 var b=pair[1]
 for actor in pair:
  if not _ready_to_talk(g,actor) or not actor.has("exchange") or actor.task!=actor.exchange.task:
   stop()
   return
 sight-=dt
 if a.world.distance_to(b.world)>_range(topic.place) or (sight<=0. and not _clear(g,a,b)):
  stop()
  return
 if sight<=0.:sight=.4
 elapsed+=dt
 for i in 2:
  var x=pair[i].exchange
  x.point=pair[1-i].m.head.global_position
  x.seconds=maxf(0.,LENGTH-elapsed)
  x.speaking=elapsed>.28+i*3.15 and elapsed<3.08+i*3.15
 if elapsed<LENGTH:return
 # No news, favour or friendship credit for a cut-off conversation.
 g.social.contact(a.id,b.id,g.day,g.mins,topic.kind)
 if topic.get("share",false):
  k.budget.share(k.families[b.family],k.families[a.family],g.day,g.mins)
 for actor in pair:actor.chat_after=k.clock+43.+actor.seed%24
 stop()
 wait=10.

func subtitle():
 if pair.is_empty() or elapsed<.28 or elapsed>6.23:return ""
 var i=0 if elapsed<3.23 else 1
 return pair[i].who+"    “"+topic.lines[i]+"”"
