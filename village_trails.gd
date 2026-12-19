extends RefCounted
# Persistent one-time field notes. Completing a page never consumes an item.
const Birds=preload("res://village_birds.gd")
const ROUTE=[
 ["Tea shop",Vector3(-5.18,0,5),"Look for the serving window."],
 ["West bazaar",Vector3(-51.8,0,7),"Find the fishmonger's painted sign."],
 ["School",Vector3(-7.1,0,-36),"Look for the classroom blackboard."],
 ["East post office",Vector3(46,0,-22.64),"Cross the river to the letter boxes."],
 ["Kadavu jetty",Vector3(20.45,0,10.15),"Find Mani’s fishing spot."]]
var book={}
var active=""
var scan=0.

func count_of(page):
 var n=0
 for i in 5:
  if book.has(page+str(i)):n+=1
 return n

func open(g):
 var rows=[]
 for page in ["Village walk","Birdwatching","Village life"]:
  rows.append(["%s   ·   %d / 5"%[page,count_of(page)],start.bind(g,page)])
 rows.append(["Close",g.stay])
 g.menu("Field notebook   ·   ₹5 for each completed page\nChoose a trail to follow. Your discoveries carry over to tomorrow.",rows)

func start(g,page):
 active=page
 var left=[]
 for i in 5:
  if book.has(page+str(i)):continue
  if page=="Village walk":
   g.stalls.pin(g,ROUTE[i][1],ROUTE[i][0])
   g.message(ROUTE[i][0]+"   ·   "+ROUTE[i][2]+" Follow the green arrow.",5.)
   return
  left.append(Birds.TYPES[i] if page=="Birdwatching" else ["Catch a karimeen","Feed an animal","Water the hibiscus","Deliver the parcel","Ride to a destination"][i])
 if left.is_empty():
  g.message(page+" complete. Reward collected.")
  return
 var hint="Watch birds within 12 m in daylight. Try the paddy and tea shop." if page=="Birdwatching" else "Help the villagers and try their trades."
 g.menu(hint+"\nStill to find   ·   "+", ".join(left),[["Keep exploring",g.stay]])

func stamp(g,page,i,label):
 var key=page+str(i)
 if book.has(key):return
 book[key]=true
 var total=count_of(page)
 if total==5:g.cash+=5
 if total==5 or active==page:
  g.message(label+"   ·   "+page+"  %d/5"%total+("    +₹5" if total==5 else "    3   Notebook"),4.)
 g.save_game()

func tick(g,dt):
 scan-=dt
 if scan>0. or g.mode!="foot" or g.swimming.wet:return
 scan=.38
 for i in 5:
  if book.has("Village walk"+str(i)):continue
  if Vector2(g.pos.x,g.pos.z).distance_to(Vector2(ROUTE[i][1].x,ROUTE[i][1].z))<3.7:
   stamp(g,"Village walk",i,ROUTE[i][0])
   if active=="Village walk" and g.hud.atlas.pin_name==ROUTE[i][0]:
    g.hud.atlas.clear_pin()
    if count_of(active)<5:start(g,active)
 for r in g.wildlife.village.flock:
  if book.has("Birdwatching"+str(r.kind)) or not r.body.visible:continue
  var p=r.body.position
  if g.pos.distance_squared_to(p)>144. or not g.cam.is_position_in_frustum(p):continue
  var ray=PhysicsRayQueryParameters3D.create(g.cam.global_position,p,1|2|4)
  if g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
   stamp(g,"Birdwatching",r.kind,Birds.TYPES[r.kind])
   break
