extends RefCounted
# Keep talk targets separate from the transient art used by the crowd pool.
var target
var range_sq
var second
var second_range

static func clear(g,point):
 var ray=PhysicsRayQueryParameters3D.create(g.pos+Vector3.UP*1.16,point+Vector3.UP,1)
 return g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _consider(g,w):
 var m=w.m.root
 if not m.visible or not w.has("who"):return
 var r=m.position.distance_squared_to(g.pos)
 if r>=second_range or not clear(g,m.position):return
 if r<range_sq:
  second=target
  second_range=range_sq
  target=w
  range_sq=r
 else:
  second=w
  second_range=r

func prompt(g):
 target=null
 second=null
 if g.mode!="foot" or g.in_house or g.groves.holding or g.groves.busy():return false
 range_sq=2.05*2.05
 second_range=range_sq
 for w in g.walker:_consider(g,w)
 for a in g.passengers.calls:
  if a.state in ["wait","walk","errand","done"]:_consider(g,a)
 for a in g.passengers.riders:
  if a.state in ["wait","done"]:_consider(g,a)
 if not target:return false
 g.active="Neighbour"
 # Where two people are standing together, avoid the closer body
 # blocking access to the other one, especially in a bus queue.
 if second and second_range>1.54*1.54:second=null
 g.prompt="Talk to "+target.who+(" or "+second.who if second else "")
 return true

static func _passenger(g,a,known):
 var line=g.traffic_brain.service12
 var choices=[]
 var quote=""
 if a.kind=="bus":
  var dest=a.get("alight",line.ORDER[(line.ORDER.find(a.start)+1)%line.ORDER.size()])
  if a.state in ["errand","done"]:
   quote="I got down at "+line.name_of(dest)+"."
   if a.has("errand"):quote+=" I need to "+a.errand.to_lower()+"."
  else:
   quote="I’m going to "+line.name_of(dest)+"."
   if g.stop_idx==a.start and g.bus_wait>.6:quote+=" That’s my bus!"
   elif g.raining:quote+=" I hope it gets here before we’re soaked."
   choices.append(["When’s the bus?",_times.bind(g,a.start)])
 else:
  if a.state=="done":quote="Thanks for the lift. I made it in good time."
  elif a.kind=="boat":quote="I’m waiting for a crossing upriver."
  else:quote="I’m on my way to school."
 if known:quote="Hello again! "+quote
 choices.append(["See you later",g.stay])
 a.speech=2.6
 g.menu(a.who+"\n“"+quote+"”",choices)
 g.speaking_id=a.m.root.get_instance_id()

static func _times(g,index):
 var line=g.traffic_brain.service12
 line.wait_for=index
 line.inspect(g)

func use(g):
 if second:
  g.menu("Who would you like to talk to?",[[target.who,_talk.bind(g,target)],[second.who,_talk.bind(g,second)],["Keep walking",g.stay]])
  return
 _talk(g,target)

static func _talk(g,a):
 if not a or not a.get("m") or not is_instance_valid(a.m.root) or not a.m.root.visible:return
 if a.m.root.position.distance_squared_to(g.pos)>2.28*2.28 or not clear(g,a.m.root.position):return
 var rider=a.has("seat")
 if rider and a.state in ["enter","exit","ride"]:return
 var id="passenger/"+a.who if rider else a.get("social_id","walker/"+a.who)
 var known=g.social.recalled(id,"met",g.day,7)
 g.social.remember(id,"met",g.day,g.mins)
 if rider:
  _passenger(g,a,known)
  return
 g.chatter.interrupt(a)
 g.greetings.reply(g,a)
 a.delay=4.
 var reply=a.story
 if a.has("plan") or a.get("regional",false):
  var detail=g.journal.describe(g,{"kind":"walker","subject":a})
  reply=detail.current+"   ·   "+detail.place+"   ·   Next, "+detail.next
 elif known:
  reply="Best wait under the shop eaves until it clears." if g.raining else ("I must get home before dark." if g.mins>1050 else "See you at Rajan’s later for tea.")
 a.met=g.day
 g.chatter.talk(g,a,reply)
 if known:g.dialogue=g.dialogue.replace("“","“Hello again! ")
