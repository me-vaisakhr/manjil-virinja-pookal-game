extends RefCounted
# A short encounter borrows a pedestrian's wait timer. Neither traveller
# advances an itinerary or teleports to a dialogue marker while talking.
const CLEAR=[
 ["Did the postman come this way?","He stopped for tea. You’ll catch him there."],
 ["That hen got out again!","Shake the banana leaves. She’ll come running."],
 ["Did you hear the radio score?","Only the last over. The power went out."],
 ["How’s the catch today?","Two karimeen. One nearly took my line."],
 ["Coming for the evening show?","Save me a seat by the aisle."],
 ["Is the shop still selling those bananas?","Ask Meena. She keeps a bunch by the door."],
 ["Rajan’s made fresh pazham pori.","Leave one for me this time!"]]
const RAIN=[
 ["You came without an umbrella?","I only went out to get the paper!"],
 ["The rain’s reached the paddy.","Good thing Leela opened the sluice."],
 ["Can you hear the frogs already?","They started before the first drop."]]
const KIDS=[
 ["Whose turn is it to bat?","Mine. You had two turns yesterday!"],
 ["Did you finish the sums?","All except the last one. Show me?"]]
var pair=[]
var line=[]
var wait=.7
var time=0.
var cooldown=0.
var round_id=0

func interrupt(w):
 for a in pair:
  if is_same(w,a.w):stop();return

func stop():
 for a in pair:
  a.m.erase("chat_point")
  a.m.erase("chat_speaking")
  a.m.erase("street_exchange")
  if a.w and a.w.get("chatting",false):
   a.w.erase("chatting")
   if a.w.delay<=.18:a.w.delay=0.
 pair=[]
 line=[]
 time=0.

func eligible(g,w):
 if not w.get("active",true) or not w.has("m") or w.get("abode",false):return false
 if w.get("meal_stage","")!="" or w.get("service","")!="" or w.get("answered",0.)>g.game_time:return false
 if w.has("plan") and w.get("working",false) and w.plan[w.index].act not in ["wait","look","play"]:return false
 var m=w.m
 if not m.root.visible or m.get("ride_active",false) or m.get("holding_cup",false):return false
 var p=m.root.position
 return p.distance_to(g.pos)<17. and absf(p.x-g.road(p.z))>3.12 and absf(p.z-g.path_z(p.x))>3.05

static func _id(a):
 return a.w.get("social_id","walker/"+a.who) if a.w else "staff/"+a.who

func encounter(g):
 var nearby=[]
 for w in g.walker:
  if eligible(g,w) and w.get("next_chat",0.)<=g.game_time:
   nearby.append({"w":w,"m":w.m,"who":w.who})
 if nearby.is_empty():return
 var count=nearby.size()
 # Passing the banyan, the field, or the landing allows a brief greeting
 # with someone at work. Shop counter staff also talk between customers.
 for i in [4,3,2,5,1]:
  var m=g.cast[i]
  if not m.root.visible or m.get("holding_cup",false) or (i==1 and (g.chaya.busy or g.cafe.locked())):continue
  nearby.append({"w":null,"m":m,"who":["","Rajan","Leela","Mani","Gopi","Meena"][i]})
 var best=INF
 for i in count:
  var a=nearby[i]
  var p=a.m.root.position
  for j in range(i+1,nearby.size()):
   var b=nearby[j]
   var d=p.distance_to(b.m.root.position)
   if d<1.05 or d>(2.72 if b.w else 3.35) or absf(p.y-b.m.root.position.y)>.63:continue
   var score=d+.32*p.distance_to(g.pos)-.19*g.social.affinity(_id(a),_id(b))
   if score>=best or not g.greetings.visible(g,a.m,b.m.head.global_position):continue
   best=score
   pair=[a,b]
 if pair.is_empty():return
 var kids=pair[0].m.profile.child and pair[1].m.profile.child
 var topics=KIDS if kids else (RAIN if g.raining else CLEAR)
 line=topics[round_id%topics.size()]
 round_id+=1
 time=0.
 cooldown=g.game_time+17.
 var affinity=g.social.affinity(_id(pair[0]),_id(pair[1]))
 for j in 2:
  var a=pair[j]
  a.m.erase("passing_ack")
  a.m.street_exchange={"first":j==0,"time":0.,"warmth":clampf(affinity/2.,-1.,1.),"free":a.w!=null}
  if a.w:
   a.w.erase("recognized")
   a.w.next_chat=g.game_time+65.
   a.w.chatting=true

func tick(g,dt):
 if g.mode not in ["foot","sit","bike"] or g.mins<330. or g.mins>=1230. or g.well.busy or g.village_dog.petting or g.cafe.locked():
  if not pair.is_empty():stop()
  return
 if pair.is_empty():
  if g.game_time<cooldown or not g.households.encounters.pair.is_empty():return
  wait-=dt
  if wait>0.:return
  wait=.63
  encounter(g)
  if pair.is_empty():return
 time+=dt
 if pair[0].m.root.position.distance_to(pair[1].m.root.position)>3.85:stop();return
 for i in 2:
  var a=pair[i]
  var m=a.m
  if not m.root.visible or (a.w and (not eligible(g,a.w) or not is_same(a.w.m,m))) or m.root.position.distance_to(g.pos)>19.:
   stop()
   return
  var dest=pair[1-i].m
  if m.has("street_exchange"):m.street_exchange.time=time
  m.chat_point=dest.head.global_position
  m.chat_speaking=(time>.47 and time<3.12) if i==0 else (time>3.47 and time<6.27)
  if a.w:
   a.w.delay=maxf(a.w.delay,.15)
   var v=dest.root.position-m.root.position
   m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-v.x,-v.z),dt*2.32)

 if time>=6.6:
  g.social.contact(_id(pair[0]),_id(pair[1]),g.day,g.mins,"street")
  stop()

func draw(h):
 var text=h.g.post.caption if h.g.get("post") else ""
 if text=="":text=h.g.households.visit.caption
 if text=="":text=h.g.households.encounters.subtitle()
 if text=="":
  if pair.is_empty() or time<.47 or time>6.27:return
  var n=0 if time<3.31 else 1
  var a=pair[n]
  if a.m.root.position.distance_to(h.g.pos)>12.:return
  text=a.who+"    “"+line[n]+"”"
 var pt=18
 var width=h.body.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x+46.
 while width>h.size.x-24 and pt>12:
  pt-=1
  width=h.body.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x+46.
 h.box(Rect2((h.size.x-width)*.5,h.size.y-182,width,44),h.panel,15)
 h.line_text(h.size.x*.5,h.size.y-153,text,pt,h.mint,h.body,true)

func talk(g,w,job):
 var topic=RAIN if g.raining else CLEAR
 var i=posmod(hash(w.who)+g.day+int(w.get("chats",0)),topic.size())
 w.chats=w.get("chats",0)+1
 var q=topic[i]
 g.menu(w.who+"\n“"+q[0]+"”",[["Ask about their day",reply.bind(g,w,job)],["“"+q[1]+"”",reply.bind(g,w,"See you later, then!")],["Where’s the market?",g.stalls.locate.bind(g,"market")],["Say goodbye",g.stay]])
 g.speaking_id=w.m.root.get_instance_id()

func reply(g,w,text):
 w.delay=2.2
 w.answered=g.game_time+2.
 g.message(w.who+"   ·   "+text,4.5)
