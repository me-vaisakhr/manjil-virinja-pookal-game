extends RefCounted
# One visit spans all three rooms, even if the player steps back onto the
# veranda for a moment. Never greet someone just because a house streamed in.
const Rooms=preload("res://house_rooms.gd")
const UP=Vector3.UP
var last=Vector3.INF
var house
var seen={}
var speaker
var caption=""
var until=0.
var check_at=0.
var recent={}
var greeted=false

func clear():
 if house:
  for a in house.family:
   a.erase("visitor_look")
   if a.has("welcome"):
    a.erase("welcome")
    a.greet=0.
    a.mood="neutral"
 house=null
 speaker=null
 caption=""
 seen.clear()
 greeted=false
 check_at=0.

func respond():
 if speaker:speaker.erase("welcome")
 speaker=null
 caption=""
 greeted=true

static func _visible_to(g,a):
 if not a.m or not a.m.root.visible or a.outdoors or a.task=="Sleeping":return false
 var ray=PhysicsRayQueryParameters3D.create(a.m.head.global_position,g.actor.position+UP*(1.52*g.hero.profile.height/178.),1)
 return g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

static func _welcome(g,a,known,wary):
 if wary:return "Is something the matter?" if a.child else "Please ask before coming in."
 if a.child:
  if g.social.recalled(a.id,"tutored",g.day,2):return "You’re back! I’ve tried another sum."
  if a.task=="Studying":return "I’m nearly done. Want to see?"
  return "Come and see!" if known else "Someone’s here!"
 if a.task=="Eating":return "Have you eaten? Come, sit."
 if a.task=="Cooking":return "Come in. Mind the stove."
 if g.raining:return "Come in out of the rain."
 if g.mins<390. or g.mins>1240.:return "Everything all right at this hour?"
 match a.get("pastime",""):
  "Drinking tea":return "I’ve just made tea. Want some?"
  "Reading the paper":return "Have you seen today’s news?"
 match a.trait:
  "practical":return "Come in. Can you lend a hand?" if known else "Who are you looking for?"
  "lively":return "There you are! What’s the news?" if known else "Hello! What brings you here?"
  "reserved":return "Oh, it’s you. Come in." if known else "Yes? Can I help you?"
 return "Good to see you again!" if known else "Namaskaram. Come in."

func _notice(g,k):
 var best=null
 var score=INF
 for a in house.family:
  if seen.has(a.slot) or not _visible_to(g,a):continue
  seen[a.slot]=true
  if a.greet>0.:continue
  # A bystander glances up without joining the greeting or dropping a tool.
  a.visitor_look=k.clock+1.15+.11*(a.seed%6)
  if greeted or a.walking:continue
  var rank=g.actor.position.distance_to(a.m.root.position)+(1.9 if a.child else 0.)+(.6 if a.has("exchange") else 0.)
  if rank<score:
   score=rank
   best=a
 if not best:return
 var known=g.social.recalled(best.id,"met",g.day,7) or g.social.trust(best.id)>0
 var wary=g.social.trust(best.id)<0
 k.encounters.interrupt(best)
 speaker=best
 speaker.greet=3.1
 speaker.mood="wary" if wary else ("warm" if known or best.trait in ["friendly","lively"] else "thoughtful")
 speaker.welcome=true
 greeted=true
 recent[house.serial]=k.clock
 until=k.clock+speaker.greet
 caption=best.who+"    “"+_welcome(g,best,known,wary)+"”"

func tick(g,k,jump):
 var p=g.actor.position
 var prior=last
 last=p
 if jump or g.mode!="foot" or not prior.is_finite() or p.distance_squared_to(prior)>9.:
  clear()
  return
 if not house:
  for h in k.near:
   if h.player or h.frame.origin.distance_squared_to(p)>25.:continue
   var inv=h.frame.affine_inverse()
   var q=inv*p
   if q.z>=Rooms.FRONT_Z or absf(q.y-Rooms.SILL)>.75:continue
   var before=inv*prior
   if before.z<Rooms.FRONT_Z:continue
   var crossing=before.lerp(q,(before.z-Rooms.FRONT_Z)/(before.z-q.z))
   if absf(crossing.x)>Rooms.WIDTH*.5 or h.doors[2].fraction<.45:continue
   if k.clock-recent.get(h.serial,-60.)<23.:return
   house=h
   break
 if not house:return
 var local=house.frame.affine_inverse()*p
 if absf(local.x)>4.48 or local.z>Rooms.FRONT_Z+.08 or local.z< -3.45 or absf(local.y-Rooms.SILL)>1.4:
  clear()
  return
 if k.clock<check_at:return
 check_at=k.clock+.17
 if speaker and (k.clock>=until or not _visible_to(g,speaker)):
  speaker.greet=0.
  speaker.mood="neutral"
  respond()
 if not g.dialogue.is_empty():return
 _notice(g,k)
