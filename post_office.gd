extends RefCounted
const Clock=preload("res://village_calendar.gd")
const Editor=preload("res://letter_editor.gd")
const Ledger=preload("res://post_ledger.gd")
var rounds=preload("res://post_round.gd").new()
var visitors=preload("res://post_visits.gd").new()
var ledger=Ledger.new()
var stamp_time=-1.
var tracking=0
var notice=""

func restore(data):
 ledger.restore(data)
 rounds.last=-1.
 notice=""
 tracking=0
 stamp_time=-1.

func tick(g,dt):
 visitors.tick(g,dt)
 rounds.tick(g,dt)
 _serve(g,dt)
 if stamp_time>=0. and not visitors.serving:
  stamp_time+=dt
  if stamp_time>=2.3:stamp_time=-1.
 if notice!="" and g.left<=0. and g.dialogue=="":
  g.message(notice,4.5)
  notice=""
 if tracking:
  var map=g.hud.atlas
  if map.pin_name!="Postman":tracking=0
  elif map.pin.distance_squared_to(map.planar(rounds.position))>4.:
   map.choose(map.planar(rounds.position),"Postman")

func deliver(g,id):
 var item=ledger.deliver(id,g.day*1440+g.mins)
 if not item:return
 if tracking==item.number:
  tracking=0
  if g.hud.atlas.pin_name=="Postman":g.hud.atlas.clear_pin()
 notice="Letter %03d delivered to %s   ·   %s"%[item.number,item.who,_date(item.due)]
 g.save_game()

func _date(absolute):
 return Clock.date(int(absolute/1440))+"  "+Clock.stamp(int(absolute)%1440)

func _open(g):
 if g.mode!="foot":return false
 if g.actor.position.z> -25.2 and g.actor.position.distance_squared_to(g.postal_art.root.to_global(Vector3(-2.78,.34,2.87)))<2.1:return true
 return g.shops.is_open("POST OFFICE",g.mins) and g.room_for(g.actor.position)=="POST OFFICE"

func counter(g):
 if not _open(g):return
 var rows=[["Write a letter   ·   Rs 1 postage",choose_address.bind(g,0)]]
 if g.room_for(g.pos)=="POST OFFICE" and not g.flags.get("post",false):rows.append(["Collect the school letter",school.bind(g)])
 if g.flags.get("reply",false) and not g.flags.get("mailed",false):rows.append(["Post the headmaster’s reply",reply.bind(g)])
 rows.append(["Check the letter register",register.bind(g,0)])
 rows.append(["Leave",g.stay])
 if g.room_for(g.pos)=="POST OFFICE":
  g.menu("Kadavu Post Office   ·   Postmaster\n“Who are you writing to? Our rounds leave at 10 am and 3:30 pm.”",rows)
 else:g.menu("Kadavu   ·   Letter box\nCollections at 10 am and 3:30 pm. Inland letters cost Rs 1.",rows)

func school(g):
 if g.flags.get("post",false):return
 g.flags.post=true
 stamp_time=0.
 g.finished("Take this envelope to the school across the river.")

func reply(g):
 if g.flags.get("reply",false) and not g.flags.get("mailed",false):
  g.flags.mailed=true
  g.cash+=3
  g.finished("School reply posted. +Rs 3")
 else:counter(g)

func choose_address(g,page):
 var rows=[]
 for stop in rounds.addresses.slice(page*3,page*3+3):
  var label=stop.who+"   ·   "+stop.place
  if ledger.pending(stop.id):label+="   ·   In transit"
  rows.append([label,compose.bind(g,stop,"")])
 if rounds.addresses.size()>3:
  rows.append(["More addresses" if page==0 else "Previous addresses",choose_address.bind(g,1-page)])
 rows.append(["Back",counter.bind(g)])
 g.menu("Address book   ·   East bank\nChoose a villager to receive your letter.",rows)

func compose(g,stop,initial):
 if not _open(g) or g.slate_editor:return
 if ledger.pending(stop.id):
  g.menu(stop.who+"   ·   In transit\nWait for the previous letter to arrive before sending another.",[
   ["Check the register",register.bind(g,0)],["Back",choose_address.bind(g,0)]])
  return
 g.slate_editor=Editor.new()
 g.slate_editor.begin(g,stop,initial)

func review(g,stop,words):
 var eta=rounds.eta(stop.id,g.day,g.mins)
 g.menu("To "+stop.who+"   ·   "+stop.place+"\n"+words+"\n\nExpected delivery   ·   "+_date(eta),[
  ["Buy stamp and send   ·   Rs 1",send.bind(g,stop,words,eta,ledger.serial)],
  ["Edit letter",compose.bind(g,stop,words)],["Discard",counter.bind(g)]])

func send(g,stop,words,eta,ticket):
 if ticket!=ledger.serial or not _open(g):return
 if g.cash<Ledger.FEE:
  g.menu("Postage due\nYou need Rs 1 for a stamp.",[["Back to letter",review.bind(g,stop,words)],["Leave",g.stay]])
  return
 if eta!=rounds.eta(stop.id,g.day,g.mins):
  review(g,stop,words)
  return
 var item=ledger.send(stop,words,g.day*1440+floori(g.mins),eta)
 if not item:return
 g.cash-=Ledger.FEE
 if g.room_for(g.pos)=="POST OFFICE":stamp_time=0.
 g.hand_anim=1.
 g.save_game()
 receipt(g,item)

func register(g,page):
 var rows=[]
 for item in ledger.letters.slice(page*3,page*3+3):
  rows.append(["%03d   ·   %s   ·   %s"%[item.number,item.who,_status(g,item)],receipt.bind(g,item)])
 if ledger.letters.size()>3:
  var next=page+1 if (page+1)*3<ledger.letters.size() else 0
  rows.append(["Older letters" if next else "Newest letters",register.bind(g,next)])
 if not rows:
  if _open(g):rows.append(["Write a letter",choose_address.bind(g,0)])
  else:rows.append(["Mark the post office",g.stalls.pin.bind(g,g.markers["Post office"],"Post office")])
 rows.append(["Close",g.stay])
 g.menu("Letter register   ·   Kadavu\n"+("No letters yet. Visit the counter between 9 am and 5 pm." if not ledger.letters else "Select a letter to read it or see its delivery time."),rows)

func _status(g,item):
 if item.received:return "Delivered"
 return "Out for delivery" if g.day*1440+g.mins>=rounds.start_at(item.id,item.due) else "At the counter"

func receipt(g,item):
 var rows=[]
 var details=_status(g,item)
 var start=rounds.start_at(item.id,item.due)
 if not item.received:
  if g.day*1440+g.mins<start:
   rows.append(["Wait until dispatch   ·   "+_date(start),_wait.bind(g,item,start)])
  else:rows.append(["Follow the postman on the map",_track.bind(g,item)])
 for stop in rounds.addresses:
  if stop.id==item.id:rows.append(["Mark "+stop.who+"’s gate",g.stalls.pin.bind(g,stop.point,stop.who+"’s home")])
 rows.append(["Letter register",register.bind(g,0)])
 rows.append(["Close",g.stay])
 g.menu("Letter %03d   ·   %s   ·   Rs 1 paid\nTo %s   ·   %s\n%s"%[item.number,details,item.who,_date(item.due),item.text],rows)

func _track(g,item):
 if item.received or not rounds.out:return
 tracking=item.number
 g.stalls.pin(g,rounds.position,"Postman")

func _wait(g,item,start):
 g.menu("Advance to "+_date(start)+"?\nVillage time will pass. Meet the postman just outside the post office.",[
  ["Wait at the steps",_dispatch.bind(g,item,start)],["Back",receipt.bind(g,item)]])

func _dispatch(g,item,start):
 if item.received or g.day*1440+g.mins>=start:return
 if not g.feast.free_to_visit() or g.school.playing or g.sand.action!="" or g.trails.book.has("tiffin") or g.passengers.chosen or g.events.motion.action:
  g.message("Finish your current activity and return on foot.")
  return
 g.day=int(start/1440)
 g.mins=float(start%1440)
 g.update_sky()
 g.shops.tick(g)
 g.routines.tick(g)
 var p=g.markers["Post office"]
 g.leave_vehicle(p)
 g.hero.root.position=p
 g.yaw=-PI*.5
 g.hero.root.rotation.y=g.yaw
 g.pitch=.16
 rounds.tick(g,0.)
 g.update_camera(1.)
 _track(g,item)

const TALK={
 "register":["Please check today’s register.","That tallies. Enter it on the last line."],
 "collect":["Is the East Jetty bundle ready?","Yes, tie it with the letters for Bridge Road."],
 "post":["Has my letter missed the bag?","There’s room. I’ll put it in the next one."]
}
var caption=""
var pressed=false
var talking=false

func _serve(g,dt):
 var office=g.postal_art
 var master=g.cast[6]
 var job=visitors.serving
 caption=""
 var near=master.root.visible and g.actor.position.distance_squared_to(master.root.position)<225.
 if near:office.tick(dt,true)
 if not near or (not job and stamp_time<0.):
  if talking:
   master.erase("chat_point")
   master.erase("chat_speaking")
   office.stamp.position=office.REST
   talking=false
  pressed=false
  return
 # Keep the in-person transaction in front of the queue. A player's
 # stamped envelope can follow it when there is a gap at the hatch.
 var customer=not job.is_empty()
 var t=job.elapsed if customer else stamp_time*2.2+1.37
 var handing=smoothstep(1.45,2.51,t)-smoothstep(4.75,5.82,t)
 var approach=smoothstep(2.32,3.07,t)-smoothstep(4.03,4.92,t)
 var hit=smoothstep(3.13,3.38,t)-smoothstep(3.55,3.92,t)
 var target=Vector3(-1.84,1.31,-1.07)
 var letter=g.staff_jobs.workers[6].item
 letter.visible=not customer
 if not customer:
  letter.global_transform=Transform3D(Basis.IDENTITY,office.root.to_global(target-Vector3.UP*.006))
 elif g.room_for(g.actor.position)=="POST OFFICE":
  var lines=TALK[job.action]
  if t>.16 and t<2.39:caption=job.who+"    “"+lines[0]+"”"
  elif t>2.46 and t<5.38:caption="Postmaster    “"+lines[1]+"”"
 talking=true
 master.chat_point=(job.world if customer else g.actor.position)+Vector3.UP*1.48
 master.chat_speaking=t>2.46 and t<5.38
 var lift=.157*approach*(1.-hit)+.037*sin(PI*approach)
 office.stamp.position=office.REST.lerp(target,approach)+Vector3.UP*lift
 if hit>=.93 and not pressed:
  pressed=true
  if g.contacts.bank.has("wood"):g.contacts.emit(g,"wood",office.stamp.global_position,-9.)
 if t>4.6 or t<2.:pressed=false
 var lean=smoothstep(1.04,3.06,t)-smoothstep(4.27,5.86,t)
 var tilt=Basis(Vector3.RIGHT,-.29*lean)
 var hip=master.body.transform*master.hips.position
 master.body.basis=tilt
 master.body.position=hip-tilt*master.hips.position
 master.head.rotation.x=-.22*approach+.057*sin(6.*t)
 master.head.rotation.y=-.25+.11*approach
 g.grasp(master,1,office.stamp.global_position+Vector3.UP*.103,handing)
 g.grasp(master,0,office.root.to_global(Vector3(-1.256,1.372,-1.256)),handing)
 g.finish_clothes(master)

func prompt(g):
 if g.mode!="foot" or g.tea or not g.board.is_empty():return false
 if rounds.out and rounds.m and rounds.m.root.visible and g.actor.position.distance_squared_to(rounds.position)<2.25:
  g.active="Postman"
  g.prompt="Talk to the postman"
  return true
 var box_at=g.postal_art.root.to_global(Vector3(-2.78,.34,2.87))
 if g.actor.position.distance_squared_to(box_at)<2.1 and g.actor.position.z> -25.2:
  g.active="Pillar box"
  g.prompt="Post the school reply" if g.flags.get("reply",false) and not g.flags.has("mailed") else "Write and post a letter"
  return true
 return false

func box(g):
 if g.flags.get("reply",false) and not g.flags.has("mailed"):
  reply(g)
  return
 counter(g)

func talk(g):
 g.menu("Postman   ·   East bank\n“I leave Kadavu at ten and half past three. My first stop is Post Road, my last is Paddy Bend.”",[
  ["Check a delivery",register.bind(g,0)],["Let him continue",g.stay]])
