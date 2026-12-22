extends RefCounted

const Calendar=preload("res://village_calendar.gd")
const CARPET=Vector3(0.,0.,1.8)
const STAGE=Vector3(0.,0.,-1.55)
const BEATS=8
const WINDOW=.19
var guests=preload("res://event_guests.gd").new()
var site=preload("res://maidan.gd").new()
var motion=preload("res://event_actions.gd").new()
var book=Calendar.new()
var frame=Transform3D(Basis.IDENTITY,Calendar.FIELD)
var info={}
var row={}
var clock=0.
var rhythm={}
var last_minute=-1
var started=false
var reset_guests=false

func snapshot():
 return book.snapshot()

func restore(data,day):
 motion.stop()
 rhythm.clear()
 info={}
 row={}
 last_minute=-1
 reset_guests=true
 site.posted=-1
 book.restore(data,day)

func _sync(g):
 var stamp=g.day*1440+floori(g.mins)
 if stamp==last_minute:return
 last_minute=stamp
 var next=Calendar.at(g.day,g.mins)
 if next.get("id","")!=info.get("id","") or next.get("stage","")!=info.get("stage",""):
  motion.stop()
  rhythm.clear()
  row={}
 info=next
 if book.invited!=-1 and (g.day>book.invited or (g.day==book.invited and info.is_empty() and Calendar.next(g.day,g.mins).day>g.day)):
  book.invited=-1

func _remind(g):
 if info and info.stage!="prepare" and book.invited==g.day and g.left<=0. and g.dialogue=="":
  g.message(info.title+"   ·   "+Calendar.label(info)+" at Kadavu maidan",5.)
  book.invited=-1
  g.save_game()

func tick(g,dt):
 if not started:
  frame.origin.y=g.surface_height(frame.origin.x,frame.origin.z)
  started=true
 clock+=dt
 _sync(g)
 if book.invited==g.day:_remind(g)
 if reset_guests:
  guests.tick(g,0.,{},frame)
  reset_guests=false
 if info and not row and g.actor.position.distance_squared_to(frame.origin)<3600.:
  row=book.record(info)
 site.tick(g,frame,info,row.get("petals",0),book.level(),clock)
 if row:info.served=row.served
 guests.tick(g,dt,info,frame)
 if not rhythm and not motion.action:return
 if not _available(g) or g.dialogue!="":
  motion.stop()
  rhythm.clear()
  return
 if rhythm:
  if not _at_stage(g):
   rhythm.clear()
   g.message("You stepped away from the melam.",2.)
  elif clock>=rhythm.start+BEATS-1.+.39:
   var score=rhythm.score
   rhythm.clear()
   row.score=maxi(row.score,score)
   _finish(g,"%d of 8 beats   ·   "%score+("The drummers nod to you!" if score>=6 else "Clap as the rings meet."),score>=6)
  else:motion.clap(g,clock-rhythm.clapped)
 if motion.action:
  var result=motion.tick(g,dt)
  if result:_commit(g,result)

func _available(g):
 return g.feast.free_to_visit() and not g.sand.busy() and not g.switches.homes.motion and not g.school.playing and g.feast.scene_time<0.

func _at_stage(g):
 var q=g.actor.position-frame.origin
 return absf(q.x)<1.64 and absf(q.z-STAGE.z)<1.94

func _target(g):
 var q=g.actor.position-frame.origin
 q.y=0.
 if q.distance_squared_to(Calendar.SIGN)<3.5:return ["calendar","Read village calendar"]
 if book.level()>0 and q.distance_squared_to(Calendar.WATER)<2.6:return ["drink","Drink from the clay pot"]
 if not info or not row or not site.host:return []
 if rhythm:return ["clap","Clap on the beat"]
 var guest
 var closest=1.43*1.43
 for a in guests.present:
  if a.walking:continue
  var d=a.world.distance_squared_to(g.actor.position)
  if d<closest:
   closest=d
   guest=a
 if guest and (not _at_stage(g) or closest<Vector2(absf(q.x)-.8,q.z-STAGE.z).length_squared()):
  if info.stage=="meal" and not guest.has_meal and guest.id not in row.served:
   return ["serve","Serve sadya to "+guest.who,guest]
  return ["chat","Talk to "+guest.who,guest]
 if info.stage in ["prepare","gather","main"] and q.distance_squared_to(CARPET)<2.9 and row.petals<3:
  return ["flowers","Lay flowers   ·   %d / 3"%row.petals]
 if _at_stage(g):
  if info.kind=="wedding" and info.stage in ["gather","main"]:return ["greet","Greet "+info.title]
  if info.kind=="fair" and info.stage=="main":return ["play","Clap along with the chenda"]
  return ["calendar",Calendar.label(info)+"   ·   Programme"]
 return []

func prompt(g):
 if g.mode!="foot" or g.actor.position.distance_squared_to(frame.origin)>90. or not _available(g):return false
 if motion.action:
  g.active="Closed"
  g.prompt=motion.action.label
  return true
 var item=_target(g)
 if not item:return false
 g.active="Village event"
 g.prompt=item[1]
 return true

func use(g):
 _sync(g)
 if motion.action or not _available(g):return
 var item=_target(g)
 if not item:return
 match item[0]:
  "calendar":open(g)
  "drink":motion.begin(g,"drink",site.water.cup.global_position,"Drinking water",site.water)
  "flowers":motion.begin(g,"flowers",frame*CARPET,"Arranging flowers")
  "play":
   rhythm={"start":ceilf(clock)+1.,"last":-1,"score":0,"clapped":-10.}
   g.left=0.
   g.prompt="Clap on the beat"
  "clap":
   var beat=roundi(clock-rhythm.start)
   if beat<0 or beat>=BEATS or beat<=rhythm.last:return
   rhythm.clapped=clock
   rhythm.last=beat
   if absf(clock-rhythm.start-beat)<=WINDOW:rhythm.score+=1
  "greet":
   var options=[["Offer namaskaram",_bless.bind(g,0)]]
   if row.gift==0:options.append(["Give Rs 5 and wish them well",_bless.bind(g,5)])
   options.append(["Step back",g.stay])
   g.menu(info.title+"   ·   Wedding reception\nWe are glad you could come. Stay for sadya!",options)
  "serve":
   var a=item[2]
   var point=a.world-Vector3.RIGHT*signf(a.world.x-frame.origin.x)*.537
   motion.begin(g,"serve",point,"Laying a banana leaf",a)
  "chat":_chat(g,item[2])

func _bless(g,gift):
 if not _at_stage(g) or not row or info.kind!="wedding" or info.stage not in ["gather","main"] or motion.action:return
 if gift>g.cash:
  g.message("A greeting is always welcome. Keep your money.",3.)
  gift=0
 site.host.greet()
 motion.begin(g,"greet",frame*STAGE,"Namaskaram",gift)

func _chat(g,a):
 var line=book.memory(a.id,g.day)
 if not line:
  match info.stage:
   "meal":line="A little more sambar? Sit with us while the rice is warm."
   "leave":line="I’ll walk home before it gets dark. See you around Kadavu."
   _:
    if info.kind=="wedding":line="I came to wish "+info.title+" well. Have you greeted them?"
    elif row.petals<3:line="Will you help with the flowers? There’s space in the middle."
    else:line="Follow the deep drum. Clap on every other clash of the cymbals."
 if a.id not in row.talked:row.talked.append(a.id)
 g.social.remember(a.id,"met",g.day,g.mins)
 a.greet=3.4
 a.mood="happy"
 g.message(a.who+"   ·   "+line,4.2)
 g.save_game()

func _commit(g,result):
 match result.kind:
  "flowers":
   row.petals=mini(3,row.petals+1)
   site.art.show_stage(info.kind,info.stage,row.petals,g.atmosphere.night>.25 or g.raining)
   _finish(g,"Flower carpet   ·   %d / 3"%row.petals,row.petals==3)
  "serve":
   var a=result.subject
   if a not in guests.present or a.walking or a.has_meal or a.id in row.served:return
   row.served.append(a.id)
   a.served_on=info.id
   a.greet=2.1
   g.social.remember(a.id,"helped",g.day,g.mins)
   _finish(g,a.who+"   ·   Thank you for the sadya!",true)
  "greet":
   row.blessed=true
   if result.subject==5 and row.gift==0 and g.cash>=5:
    row.gift=5
    g.cash-=5
    _finish(g,"You gave "+info.title+" Rs 5.",true)
   else:_finish(g,info.title+" return your greeting.",false)
  "drink":
   g.stamina=minf(100.,g.stamina+20.)
   g.message("Cool water from the clay pot",2.)

func _finish(g,what,helped):
 if helped and book.contribute(row):
  match book.contributions:
   1:what+="   ·   A water stand for the maidan!"
   2:what+="   ·   One more event for a shelter."
   3:what+="   ·   The water stand has a roof!"
 g.finished(what)

func draw(hud,mid,h):
 var distance=rhythm.start-clock
 var beat=clampi(ceili(-distance-WINDOW),0,BEATS-1)
 var remaining=distance+beat
 var radius=16.+clampf(remaining,0.,1.)*30.
 var center=Vector2(mid,h-173.)
 var ink=hud.mint if absf(remaining)<=WINDOW else hud.gold
 hud.box(Rect2(mid-185.,h-226.,370.,106.),hud.panel,17)
 hud.draw_arc(center,16.,0.,TAU,40,hud.white,2.,true)
 hud.draw_arc(center,radius,0.,TAU,48,ink,3.,true)
 if clock-rhythm.clapped<.18:hud.draw_circle(center,11.,ink)
 hud.line_text(mid-108.,h-175.,"CHENDA",16,hud.gold,null,true)
 hud.line_text(mid-108.,h-150.,"Beat %d / 8"%(beat+1),18,hud.white,null,true)
 hud.line_text(mid+105.,h-175.,"ON TIME",16,hud.mint,null,true)
 hud.line_text(mid+105.,h-150.,str(rhythm.score),20,hud.white,null,true)

func open(g):
 if motion.action:return
 rhythm.clear()
 _sync(g)
 var rows=[]
 for kind in ["fair","wedding"]:
  var item=Calendar.next(g.day,g.mins,kind)
  var name0="Harvest fair" if kind=="fair" else "Wedding"
  var when=Calendar.date(item.day)+"   "+Calendar.stamp(item.start)
  if info and item.id==info.id:when="Now   ·   "+Calendar.label(info)
  rows.append([name0+"   ·   "+when,_details.bind(g,item)])
 rows.append(["Visit the maidan now",visit.bind(g)])
 rows.append(["Mark the maidan on the map",g.stalls.pin.bind(g,Calendar.ENTRY,Calendar.NAME)])
 rows.append(["Close",g.stay])
 var note=["Help at an event to add a drinking water stand.","Help at %d more events to build a shelter."%(3-book.contributions),"Your neighbours built a shelter for the water stand."][book.level()]
 if book.contributions==2:note="Help at one more event to build a shelter."
 g.menu("Kadavu maidan   ·   "+Calendar.date(g.day)+"\n"+note,rows)

func _details(g,item):
 var rows=[]
 var active=info and info.id==item.id
 var name0=item.title
 var main="Chenda melam" if item.kind=="fair" else "Reception"
 var programme=main+" "+Calendar.stamp(item.start+30)+"   ·   Sadya "+Calendar.stamp(item.start+100)
 var heading=name0+"   ·   "+Calendar.date(item.day)
 if active:rows.append(["Join now   ·   "+Calendar.label(info),visit.bind(g)])
 var target=item.start if not active else info.until
 if target<item.end:
  var phase=Calendar.at(item.day,target)
  rows.append(["Wait for "+Calendar.label(phase)+"   ·   "+Calendar.stamp(target),_confirm.bind(g,item.day,target)])
 if not active:
  rows.append(["Remind me when it starts" if book.invited!=item.day else "Cancel reminder",_invite.bind(g,item.day)])
 rows.append(["Mark on map",g.stalls.pin.bind(g,Calendar.ENTRY,Calendar.NAME)])
 rows.append(["Back",open.bind(g)])
 g.menu(heading+"\n"+programme,rows)

func _invite(g,day):
 book.invited=-1 if book.invited==day else day
 g.message("Reminder cancelled." if book.invited<0 else "Reminder set for "+Calendar.date(day),3.)

func _confirm(g,day,minute):
 var label=Calendar.date(day)+"   "+Calendar.stamp(minute)
 g.menu("Advance to "+label+"?\nVillage time will pass and you’ll arrive at the maidan.",[
  ["Wait and visit",_skip.bind(g,day,minute)],["Back",open.bind(g)]])

func _travel(g):
 if not _available(g) or motion.action or g.trails.book.has("tiffin") or g.passengers.chosen or g.sand.action!="":
  g.message("Finish your current activity and return on foot.",3.)
  return false
 return true

func _skip(g,day,minute):
 if not _travel(g) or day<g.day or (day==g.day and minute<=g.mins):return
 g.day=day
 g.mins=float(minute)
 g.update_sky()
 g.shops.tick(g)
 g.routines.tick(g)
 visit(g)

func visit(g):
 if not _travel(g):return
 var p=Calendar.ENTRY
 p.y=g.surface_height(p.x,p.z)+.01
 g.leave_vehicle(p)
 g.hero.root.position=p
 g.yaw=0.
 g.hero.root.rotation.y=0.
 g.pitch=.15
 g.update_camera(1.)
 tick(g,0.)
 var note="Read the noticeboard for the next gathering."
 if info:
  match info.stage:
   "meal":note="Walk up to a guest to serve sadya."
   "main":note="Join the drummers at the front." if info.kind=="fair" else "Walk up to greet the couple."
   "leave":note="Wish your neighbours a safe walk home."
   _:note="Lay flowers in the centre of the pandal."
 g.message("Kadavu maidan   ·   "+note,4.)
