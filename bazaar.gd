extends RefCounted
const Finish=preload("res://building_finish.gd")
# The west market occupies the dry strip south of the turning loop. In each
# shop's frame the customer stands on +Z, looking through the serving hatch.
const Craft=preload("res://craft.gd")
const Looks=preload("res://identity.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const TEAK=Color("69402a")
const WOOD=Color("a76a3b")
const COIR=Color("cb9852")
const BRASS=Color("e6ae42")
const MILK=Color("fff1c4")
const DARK=Color("2b2925")
const TEAL=Color("205e57")
const TIN=Color("b3c3c1")
const RED=Color("bd422b")
const BLUE=Color("365075")
const Counter=preload("res://counter_service.gd")
const Portrait=preload("res://portrait.gd")
const FRONT=1.5
const HALF=2.15
const BAY=Vector3(-77,0.,2.)
# Display name, Malayalam sign, location, business hours, fascia, keeper, stock.
const ROW={
 "grocery":["Palacharakku Kada","പലചരക്കു കട",-43.,7,20,TEAL,1,"Rice  ·  Tackle  ·  Papers"],
 "produce":["Fruit & Vegetables","പഴം പച്ചക്കറി",-47.4,6,19,Color("586930"),12,"Local harvest"],
 "market":["Fish & Chicken","മീനും കോഴിയും",-51.8,6,18,Color("25486a"),3,"Fresh catch"],
 "textile":["Textiles","തുണിക്കട",-56.2,9,20,Color("832f3e"),17,"Handloom  ·  Cotton"],
 "sandals":["Sandals","ചെരിപ്പുകട",-60.6,9,20,Color("693a22"),9,"Chappals  ·  Leather"],
 "watches":["Watches","വാച്ചുകട",-65.,9,20,Color("314547"),16,"Clocks  ·  Straps"],
 "barber":["Barber Shop","ബാർബർ ഷോപ്പ്",-69.4,8,20,Color("315170"),15,"Haircut  ·  Shave"],
 "repair":["Repair Garage","വർക്ക്‌ഷോപ്പ്",-77.,7,19,Color("8a3522"),19,"Motor works"]
}
# Lunch starts in local minutes. Staff take turns eating behind their counters
# so an arriving customer can interrupt a break without locking out an errand.
const JOB={
 "grocery":[765,"Grocer","Tie up rice packets","Stack the parcels"],
 "produce":[740,"Vegetable seller","Check mangoes for bruises","Grade the fruit"],
 "market":[725,"Fishmonger","Check the fresh catch","Lay fish on ice"],
 "textile":[795,"Cloth merchant","Check the kasavu border","Fold the cotton"],
 "sandals":[785,"Cobbler","Test the straps","Polish the straps"],
 "watches":[810,"Watchmaker","Inspect the dial","Wind the watch"],
 "barber":[750,"Barber","Fold the towels","Stack fresh linen"],
 "repair":[775,"Mechanic","Check a spare tube","Inspect the valve"]
}
enum Duty {CLOSED, CUSTOMER, LUNCH, TILL, CHECK, PREPARE}
var _meal:Mesh
var _notes:Mesh
var sites={}
var signs=[]
var clock_hands=[]
var font_ml
var last_tick=-1.
var c=Craft.new()
var opal:StandardMaterial3D
# Keep the signs, masonry, shutters, collision and schedules in the world.
# The iPhone starts with a 32 m camera. Stock and staff begin to arrive
# before that range, and survive a U-turn, a bus ride or a trip for tea.
const PREPARE=38.
const RELEASE=104.
const SERVE=6.
const ARRIVAL=20.
var stream=OS.get_cmdline_user_args().has("--iphone-start")
var last_frame=-1
var last_pos=Vector3.INF
enum Part {STOCK, CLOTHES, FACE, EYES, LIPS, FINISH, READY}

static func title(id:String)->String:
 return ROW[id][0] if ROW.has(id) else ""

static func hours(id:String)->String:
 if not ROW.has(id):return ""
 var a=ROW[id]
 return "%d AM – %d PM"%[a[3],a[4]-12]

static func is_open(id:String,mins:float)->bool:
 if not ROW.has(id):return false
 var hour=fposmod(mins,1440.)/60.
 return hour>=ROW[id][3] and hour<ROW[id][4]

func nearby(pos:Vector3)->String:
 if pos.z<5.75 or pos.z>8.12:return ""
 for id in sites:
  var v=pos-sites[id].point
  if absf(v.x)<1.93 and absf(v.y)<1.07:return id
 return ""

func relocate(p:Vector3)->Vector3:
 # A save predating the market may be inside one of the new foundations.
 for s in sites.values():
  var v=(p-s.base).abs()
  if v.x<HALF+.33 and v.z<FRONT+.33:return s.point
 for signpost in signs:
  var v=(p-signpost).abs()
  if v.x<.43 and v.z<.43:return signpost+Z*.77+Y*.05
 return p

func setup(g):
 if not sites.is_empty():return
 var state=g.rng.state
 font_ml=preload("res://fonts/board.tres")
 var street=Node3D.new()
 street.name="West Bazaar"
 g.add_child(street)
 for id in ROW:
  var row=ROW[id]
  var base=Vector3(row[2],g.surface_height(row[2],9.5),9.5)
  var shell=Node3D.new()
  shell.name=id.capitalize()
  street.add_child(shell)
  shell.transform=Transform3D(Basis(Y,PI),base)
  var point=base-Z*2.5
  point.y=g.surface_height(point.x,point.z)+.026
  var s={"base":base,"point":point,"shell":shell,"open":is_open(id,g.mins)}
  sites[id]=s
  g.solid(base.x,base.z,2*HALF,2*FRONT,3.55,base.y-.17)
  s.wall=g.walls.get_child(-1)
  s.wall.set_meta("bazaar",id)
  _frame(g,id,s)
  # Sample the phase in the same row order on every visit. Constructing
  # a body later must never consume the live world's random stream.
  s.phase=g.rr(0,6)
  s.part=Part.STOCK
  s.arrival={}
  s.duty=Duty.CLOSED
  s.shutter.visible=not s.open
  s.lamp.visible=s.open
  if not stream:counter(g,id)
 _directions(g,street,-8.15,-5.25,.2,"WEST BAZAAR     50 m")
 _directions(g,street,-40.,-5.1,PI*.5,"BAZAAR     13 m")
 _forecourt(street)
 g.rng.state=state

# Called immediately for loaded positions and exchanges, including a
# same-frame trip to a counter before the next physics tick.
func counter(g,id):
 var s=sites[id]
 for part in range(s.part,Part.READY):_prepare(g,id,s)
 return s

func _prepare(g,id,s):
 match s.part:
  Part.STOCK:
   if id=="watches":g.village_clock.sync(g.mins)
   _display(g,id,s)
   s.goods.visible=s.open
  Part.CLOTHES:
   var m=g.person_upper(s.base+Y*.146-Z*.29,0.,_profile(ROW[id]),s.phase)
   m.root.hide()
   m.root.name="Keeper"
   m.root.reparent(s.shell,true)
   s.pending=m
  Part.FACE:Portrait.build_skin(g,s.pending,s.pending.profile)
  Part.EYES:Portrait.build_eyes(g,s.pending,s.pending.profile)
  Part.LIPS:Portrait.build_lips(g,s.pending,s.pending.profile)
  Part.FINISH:
   var m=s.pending
   g.person_lower(m)
   g.pose(m,0.,0.)
   g.finish_clothes(m)
   s.keeper=m
   s.erase("pending")
   _workpiece(id,s)
   m.root.reset_physics_interpolation()
   m.root.visible=s.open
 s.part+=1

func _release(g,id,s):
 # The hands on a wall clock and a keeper's wrist are owned by this
 # shop. Remove their bindings even when the village minute has not changed.
 var faces=g.village_clock.faces
 for i in range(faces.size()-1,-1,-1):
  var hour=faces[i].hour
  if not is_instance_valid(hour) or s.shell.is_ancestor_of(hour):faces.remove_at(i)
 if id=="watches":clock_hands.clear()
 s.goods.free()
 if s.has("pending"):s.pending.root.free()
 if s.has("keeper"):s.keeper.root.free()
 for key in ["goods","display","pending","keeper","sample","prop","stock_piece"]:s.erase(key)
 s.arrival.clear()
 s.duty=Duty.CLOSED
 s.part=Part.STOCK

func tick(g):
 var dt=clampf(g.game_time-last_tick,0.,.08)
 last_tick=g.game_time
 var pos=g.actor.position
 var jump=stream and pos.distance_squared_to(last_pos)>SERVE*SERVE
 last_pos=pos
 var frame=Engine.get_process_frames()
 var closest=PREPARE*PREPARE
 var next=""
 var distant=""
 for id in sites:
  var s=sites[id]
  var opened=is_open(id,g.mins)
  if opened!=s.open:
   s.open=opened
   s.shutter.visible=not opened
   if s.has("goods"):s.goods.visible=opened
   s.lamp.visible=opened
  var d=pos.distance_squared_to(s.point)
  if stream:
   # The exchange owns the keeper's pose and props until the hands part.
   if d>RELEASE*RELEASE and s.part!=Part.STOCK and not s.shell.has_node("Exchange"):distant=id
   if s.part!=Part.READY:
    if d<=SERVE*SERVE or (jump and d<=ARRIVAL*ARRIVAL):
     counter(g,id)
     last_frame=frame
    else:
     if d<closest and (opened or is_open(id,g.mins+15.)):
      closest=d
      next=id
     continue
  var m=s.keeper
  m.root.visible=opened and d<54.*54.
  if not opened or d>17.*17.:
   if not s.arrival.is_empty():
    if s.has("sample"):s.sample.hide()
    s.arrival.clear()
   if s.prop.visible:s.prop.hide()
   s.duty=Duty.CLOSED
   continue
  g.pose(m,dt,0.)
  var guest=d<7. and absf(s.point.x-pos.x)<1.93 and pos.z<s.base.z-FRONT
  var glance=atan2(s.point.x-pos.x,maxf(.1,s.base.z-pos.z)) if guest else .15*sin(g.game_time*.8+s.base.x)
  m.head.rotation.y=lerp_angle(m.head.rotation.y,clampf(glance,-.63,.63),minf(1.,dt*5.))
  var visit=Counter.visit(s.arrival,guest and g.get("mode") in [null,"foot"],dt)
  g.small_motion(m,dt,guest,Counter.talking(visit),false)
  s.duty=Duty.CUSTOMER if guest else _duty(id,g.mins)
  _work(g,id,s,dt)
  if visit>=0. or s.has("sample"):Counter.sales(g,id,s,visit)
  g.finish_clothes(m)
 # A slow frame can contain several physics ticks. Never start a second
 # speculative job in that frame. Re-evaluate distance after each move.
 if stream and frame!=last_frame and (next!="" or distant!=""):
  if next!="":_prepare(g,next,sites[next])
  else:_release(g,distant,sites[distant])
  last_frame=frame

static func _duty(id,mins):
 var t=fposmod(mins,1440.)
 if not is_open(id,t):return Duty.CLOSED
 if t>=JOB[id][0] and t<JOB[id][0]+20.:return Duty.LUNCH
 if t>=ROW[id][4]*60.-18.:return Duty.TILL
 # Inspect stock at opening, then alternate preparation with checks. This
 # depends on the village clock even when the player sleeps or fast-forwards.
 var since=t-ROW[id][3]*60.
 return Duty.CHECK if fmod(since,16.+ROW[id][6]%5)<5. else Duty.PREPARE

func describe(id,mins):
 var task=JOB[id]
 var duty=_duty(id,mins)
 var names=["At home","Serve a customer","Lunch break","Count the day's takings",task[2],task[3]]
 if duty==Duty.CLOSED:return {"current":names[duty],"next":"Open at "+hours(id).get_slice(" – ",0)}
 if sites[id].duty==Duty.CUSTOMER:return {"current":names[Duty.CUSTOMER],"next":names[duty]}
 var next=duty
 for minute in range(1,21):
  next=_duty(id,mins+minute)
  if next!=duty:break
 return {"current":names[duty],"next":"Close the shutters" if next==Duty.CLOSED else names[next]}

# One movable mesh per keeper, sharing the lunch box and cash across all stalls.
func _workpiece(id,s):
 var root=s.keeper.root
 if _meal==null:
  c.rod(-Y*.05,Y*.031,.105,TIN,.117,12)
  c.egg(Y*.032,Vector3(.101,.03,.101),MILK)
  c.egg(Y*.054,Vector3(.048,.014,.048),Color("c27927"))
  var sample=c.flush(root)
  _meal=sample.mesh
  sample.free()
  c.box(Vector3.ZERO,Vector3(.154,.017,.084),Color("99ad82"))
  c.box(Y*.01,Vector3(.125,.005,.062),MILK)
  c.rod(Y*.012,Y*.015,.023,Color("546b51"))
  sample=c.flush(root)
  _notes=sample.mesh
  sample.free()
 match id:
  "grocery":
   c.box(Vector3.ZERO,Vector3(.17,.112,.13),COIR)
   c.box(Vector3.ZERO,Vector3(.012,.115,.135),MILK)
   c.box(Vector3.ZERO,Vector3(.176,.114,.009),MILK)
  "produce":
   # Use one mesh for stock handling and for the customer's close view.
   # Keep the stem off-centre and the bottom on the palm contact plane.
   var begin=c.vertices.size()
   var smooth=c.anatomical
   c.anatomical=true
   c.egg(Vector3.ZERO,Vector3(.081,.071,.061),Color("eb9323"),16,10)
   for v in range(begin,c.vertices.size()):
    var p=c.vertices[v]
    var u=p.x/.081
    var height=p.y/.071
    var ripe=Color("eba72d").lerp(Color("cb4a19"),smoothstep(.02,.95,-u+.36*height))
    c.colors[v]=ripe.lerp(Color("79943b"),smoothstep(.37,1.38,u+.61*height))
    p.y+=.011*u*(1.-absf(height))
    p.x+=.017*height*height+.01*height
    c.vertices[v]=p
   var stem=Vector3(.028,.066,0.)
   c.rod(stem,stem+Vector3(.016,.022,.002),.005,TEAK,.003,7)
   c.anatomical=smooth
   c.face(stem+Y*.009,stem+Vector3(.023,.018,.011),stem+Vector3(.065,.002,0.),stem+Vector3(.028,.01,-.017),Color("58742d"))
  "market":
   c.egg(Vector3.ZERO,Vector3(.127,.049,.04),Color("829fab"))
   c.face(X*.097,X*.166+Y*.05,X*.149,X*.166-Y*.05,TIN)
   c.egg(-X*.077+Y*.014-Z*.029,Vector3.ONE*.009,DARK,5,3)
  "textile","barber":
   c.box(Vector3.ZERO,Vector3(.262,.067,.115),MILK)
   for x in [.08,.1]:c.box(X*x,Vector3(.012,.072,.12),BRASS if id=="textile" else TEAL)
  "sandals":
   c.egg(Vector3.ZERO,Vector3(.128,.012,.065),TEAK)
   for side in [-1,1]:c.rod(X*.077+Y*.058,-X*.02+Z*.051*side,.014,COIR)
  "watches":
   c.box(Vector3.ZERO,Vector3(.177,.009,.038),TEAK)
   c.rod(Vector3.ZERO,Y*.019,.031,BRASS)
   c.rod(Y*.019,Y*.022,.026,MILK)
   c.box(Y*.024+X*.009,Vector3(.019,.003,.004),DARK)
  "repair":
   c.ring(Vector3.ZERO,X,Y,.127,.022,DARK,18)
   c.rod(-Y*.124,-Y*.076,.009,BRASS)
 s.prop=c.flush(root)
 s.prop.visibility_range_end=17.
 s.prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 s.prop.hide()
 s.stock_piece=s.prop.mesh
 s.duty=Duty.CLOSED
 s.effort=0.

func _work(g,id,s,dt):
 var m=s.keeper
 var prop=s.prop
 s.effort=move_toward(s.effort,0. if s.duty==Duty.CUSTOMER else 1.,dt*4.)
 prop.visible=s.effort>.8
 if s.effort<=0.:return
 var cycle=fposmod(g.game_time*(.157+.007*(ROW[id][6]%6))+s.base.x,1.)
 var lift=smoothstep(.09,.37,cycle)-smoothstep(.68,.92,cycle)
 var twist=sin(TAU*cycle*2.)*lift
 var meal=s.duty==Duty.LUNCH
 var till=s.duty==Duty.TILL
 var inspect=s.duty==Duty.CHECK
 var item=_meal if meal else (_notes if till else s.stock_piece)
 if prop.mesh!=item:prop.mesh=item
 var width=.133 if id in ["textile","barber","repair"] else .09
 if meal or till:width=.096
 var height=1.018+(.24 if inspect else .092)*lift
 var shift=.045*twist if not inspect and not meal else 0.
 var tilt=0. if meal or (id=="repair" and not till) else -.51*lift
 prop.transform=Transform3D(Basis(X,tilt)*Basis(Y,.36*twist),Vector3(shift,height,-.326))
 m.head.rotation.x=lerpf(m.head.rotation.x,-.38+.21*lift,s.effort)
 for j in 2:
  var grip=prop.transform*(X*(j*2-1)*width)
  if j==1:
   if meal:
    var mouth=m.head.get_node("Portrait").to_global(preload("res://portrait.gd")._front(m.profile,0.,.064,.008))
    grip=Vector3(.033,height+.082,-.314).lerp(m.root.to_local(mouth),lift)
   elif not inspect:grip+=Vector3(-.034,.046,.019)*twist
  g.grasp(m,j,m.root.to_global(grip),s.effort)

func _profile(row):
 var p=Looks.preset(row[6])
 p.seed+=4951
 p.face=(p.face+3)%6
 p.hair_color=Color("47352a") if p.age>58 else Color("211b15")
 p.shirt=[MILK,Color("9c4b37"),Color("477672"),Color("bb8449"),BLUE][row[6]%5]
 if p.female:p.cloth=row[5].lightened(.17)
 return Looks.derive(p)

func _label(g,node,at,words,height,tint=MILK):
 var board=g.text3(node,at,words,height/48.,0.,tint)
 board.outline_size=1
 board.visibility_range_end=43.
 return board

func _directions(g,node,x,z,yaw,words):
 var p=Vector3(x,g.surface_height(x,z),z)
 signs.append(p)
 var pole=Vector3(0,2.35,0)
 c.box(Y*1.22,Vector3(.118,2.63,.118),TEAK)
 c.box(pole,Vector3(2.83,.555,.135),TEAL)
 for dy in [-.24,.24]:c.box(pole+Y*dy+Z*.072,Vector3(2.78,.022,.02),BRASS)
 var tip=pole-X*1.30+Z*.087
 c.box(tip+X*.21,Vector3(.41,.045,.02),MILK)
 for k in [-1.,1.]:c.rod(tip,tip+X*.123+Y*k*.104,.026,MILK)
 var model=c.flush(node,p,yaw)
 model.visibility_range_end=76.
 _label(g,model,pole+X*.225+Z*.086,words,.186)
 g.solid(x,z,.15,.15,2.65,p.y)

func _forecourt(node):
 # The painted brackets sit on the level patch beyond the bus's swept area.
 for side in [-1.,1.]:
  for end in [-1.,1.]:
   var at=BAY+Vector3(side*1.91,.013,end*3.7)
   c.box(at-X*side*.47,Vector3(.99,.009,.067),BRASS)
   c.box(at-Z*end*.72,Vector3(.065,.009,1.497),BRASS)
  for j in 7:
   c.box(BAY+Vector3(side*1.91,.014,(j-3)*.598),Vector3(.067,.009,.261),MILK)
 var paint=c.flush(node)
 paint.name="Repair bay"
 paint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 paint.visibility_range_end=64.

func _frame(g,id,s):
 var row=ROW[id]
 var tint=row[5]
 var shop=s.shell
 var stall=id in ["produce","market"]
 var garage=id=="repair"
 var wash=MILK.lerp(tint,.21)
 # Plinth, limewash, damp skirt, painted jambs and open serving counter.
 var plinth=c.vertices.size()
 c.box(-Y*.034,Vector3(4.30,.357,3.),Color("9b5035"))
 Finish.mark(c,plinth,Finish.PLINTH,.14)
 Finish.wash(c,Vector3(0,1.531,-1.394),Vector3(4.29,2.78,.19),wash,Basis.IDENTITY,.14)
 for side in [-1.,1.]:
  Finish.wash(c,Vector3(side*2.065,1.43,0),Vector3(.163,2.65,2.89),wash,Basis.IDENTITY,.14)
  c.box(Vector3(side*2.061,.397,0),Vector3(.181,.545,2.91),tint)
  Finish.board(c,Vector3(side*2.043,1.49,1.393),Vector3(.182,2.738,.204),tint)
  for y in [.21,2.277]:
   c.box(Vector3(side*2.045,y,1.394),Vector3(.22,.117,.241),TEAK)
  c.rod(Vector3(side*2.035,1.97,1.41),Vector3(side*2.035,2.76,2.026),.049,TEAK)
  c.box(Vector3(side*1.89,2.82,.03),Vector3(.122,.123,4.14),TEAK)
 c.box(Vector3(0,.525,1.07),Vector3(3.994,.802,.716),TEAK*.77)
 for j in 21:
  var q=Vector3((j-10)*.189,.519,1.431)
  Finish.board(c,q,Vector3(.181,.756,.048),tint.lightened(.07+.042*sin(j*4.1)))
 Finish.board(c,Vector3(0,.212,1.455),Vector3(3.982,.073,.049),TEAK)
 if id=="market":c.box(Vector3(0,.911,1.068),Vector3(4.,.085,.834),TIN)
 else:Finish.board(c,Vector3(0,.911,1.068),Vector3(4.,.085,.834),WOOD)
 # Rounded hardwood nosing over the brass lip.
 var brass=c.vertices.size()
 c.box(Vector3(0,.872,1.469),Vector3(3.97,.021,.035),BRASS)
 Finish.mark(c,brass,Finish.BRASS)
 c.rod(Vector3(-1.995,.929,1.484),Vector3(1.995,.929,1.484),.023,TIN if id=="market" else COIR,-1,10)
 # Split timber folding panels stacked in the jambs.
 for side in [-1.,1.]:
  for i in 4:
   Finish.board(c,Vector3(side*(1.918-i*.053),1.75,1.18),Vector3(.047,1.58,.501),WOOD*(.69+i*.107))
 _roof(tint,stall,garage)
 c.box(Vector3(0,2.59,2.037),Vector3(4.25,.691,.122),tint)
 for y in [2.291,2.89]:
  c.box(Vector3(0,y,2.106),Vector3(4.178,.027,.019),BRASS)
 for side in [-1.,1.]:
  c.box(Vector3(2.047*side,2.592,2.106),Vector3(.021,.599,.019),BRASS)
 # Coir-bound reed blinds, a painted trade panel and a hanging enamel shade.
 var width=1.12 if stall else .79
 for side in [-1.,1.]:
  var x=side*(2.-width*.5)
  for i in 9:
   var y=2.23-i*.042
   c.rod(Vector3(x-width*.5,y,1.63),Vector3(x+width*.5,y,1.63),.021,COIR.darkened(.12+.09*cos(i)),.019,5)
  for dx in [-.31,.31]:c.rod(Vector3(x+dx*width,2.27,1.66),Vector3(x+dx*width,1.86,1.66),.009,TEAK)
 c.rod(Vector3(0,2.73,1.78),Vector3(0,2.165,1.78),.009,DARK)
 c.rod(Vector3(0,2.17,1.78),Vector3(0,2.09,1.78),.051,TEAL,.166)
 c.egg(Vector3(0,2.065,1.78),Vector3(.049,.072,.049),MILK)
 # One enamel panel per frontage. Its lettering clears the beading and
 # stays with the woodwork when the stock is put away at closing time.
 var sign_at=Vector3(0,.555,1.476)
 Finish.board(c,sign_at,Vector3(2.64,.434,.041),TEAK)
 c.box(sign_at+Z*.025,Vector3(2.578,.381,.013),BRASS)
 c.box(sign_at+Z*.035,Vector3(2.554,.357,.012),tint.darkened(.46))
 for end in [-1.,1.]:
  for h in [-.124,.124]:
   var stud=sign_at+Vector3(1.22*end,h,.042)
   c.rod(stud,stud+Z*.008,.013,BRASS)
  var trim=sign_at+X*end*1.625
  for h in [-.21,.21]:
   Finish.board(c,trim+Y*h,Vector3(.443,.036,.04),TEAK)
  for x in [-.204,.204]:
   Finish.board(c,trim+X*x,Vector3(.036,.39,.04),TEAK)
  c.box(trim,Vector3(.121,.121,.031),COIR,Basis(Z,PI*.25))
 var panel=_label(g,shop,sign_at+Z*.046,row[7],.159)
 panel.visibility_range_end=25.
 var model=c.flush(shop)
 model.material_override=g.architecture
 model.visibility_range_end=126.
 model.name="Counter and tiled eaves"
 s.signboard=_label(g,shop,Vector3(0,2.688,2.12),row[1],.227)
 s.signboard.font=font_ml
 s.signboard.language="ml"
 var caption=title(id).to_upper()
 _label(g,shop,Vector3(0,2.425,2.12),caption,.141,Color("ffe39c"))
 var lamp=OmniLight3D.new()
 lamp.light_color=Color("ffdbac")
 lamp.omni_range=3.62
 lamp.light_energy=1.32 if id in ["watches","barber"] else 1.03
 lamp.distance_fade_enabled=true
 lamp.distance_fade_begin=13.
 lamp.distance_fade_length=6.
 shop.add_child(lamp)
 lamp.position=Vector3(-.25,2.09,.726)
 s.lamp=lamp
 # The grille remains inside the same collider as the serving counter.
 var slats=c.vertices.size()
 for i in 17:
  c.box(Vector3(0,.999+i*.091,1.463),Vector3(3.96,.094,.066),tint.lightened(.19+.026*(i%3)))
  c.box(Vector3(0,.957+i*.091,1.5),Vector3(3.96,.017,.013),tint*.74)
 Finish.mark(c,slats,Finish.IRON,.95)
 c.box(Vector3(0,1.67,1.514),Vector3(2.75,.375,.038),DARK)
 c.box(Vector3(0,1.02,1.535),Vector3(.25,.042,.068),TIN)
 var lock=c.vertices.size()
 c.box(Vector3(0,.96,1.561),Vector3(.077,.1,.047),BRASS)
 Finish.mark(c,lock,Finish.BRASS)
 s.shutter=c.flush(shop)
 s.shutter.material_override=g.architecture
 s.shutter.name="Locked shutter"
 s.shutter.visibility_range_end=94.
 _label(g,s.shutter,Vector3(0,1.67,1.543),"CLOSED    /    "+hours(id),.156)

func _roof(tint,stall,garage):
 var rise=.25 if garage else (.37 if stall else .67)
 var hue=Color("818c82") if garage else (Color("93432b") if stall else Color("af512d"))
 c.box(Vector3(0,2.875,0),Vector3(4.35,.092,4.053),TEAK)
 for side in [-1.,1.]:
  var peak=Vector3(0,2.957+rise,0)
  var eave=Vector3(0,2.957,2.13*side)
  # Preserve the shallow corrugated sheet on the repair garage.
  if garage:
   var sheet=c.vertices.size()
   var pitch=Basis(X,side*atan(rise/2.13))
   c.box(peak.lerp(eave,.5),Vector3(4.382,.092,peak.distance_to(eave)),hue*.72,pitch)
   for i in 23:
    var off=X*((i-11)*.189)+Y*.045
    c.rod(peak+off,eave+off,.024,hue*(.87+.15*sin(i)),-1.,6)
   Finish.mark(c,sheet,Finish.SHEET,2.957)
  for end in [-1.,1.]:
   var offset=X*end*2.146
   c.face(peak+offset,eave+offset,eave+offset-Y*.036,peak+offset-Y*(rise+.036),TEAK)
 if garage:
  var cap=c.vertices.size()
  c.rod(Vector3(-2.19,3.01+rise,0),Vector3(2.19,3.01+rise,0),.078,hue)
  Finish.mark(c,cap,Finish.SHEET,2.957)
 else:preload("res://tiled_roof.gd").hip(c,Y*2.957,2.19,2.13,2.19,rise,hue)
 if stall:
  for j in 15:
   var at=Vector3((j-7)*.281,2.20,2.06)
   var dye=tint if j%2 else MILK
   c.box(at,Vector3(.28,.154,.072),dye)
   c.egg(at-Y*.079,Vector3(.141,.072,.035),dye,8,4)

func _display(g,id,s):
 var stock=Node3D.new()
 stock.name="Day stock"
 s.shell.add_child(stock)
 s.goods=stock
 var tint=ROW[id][5]
 # The two visible bulbs share the original per-shop light budget.
 var bulbs=Craft.new()
 if not opal:
  opal=bulbs.material
  opal.emission_enabled=true
  opal.emission=Color("ffdb99")
  opal.emission_energy_multiplier=1.25
 bulbs.material=opal
 for side in [-1.,1.]:
  var cap=Vector3(side*.937,2.218,.537)
  c.rod(cap+Y*.617,cap,.009,DARK)
  c.rod(cap+Y*.114,cap,.037,BRASS,-1,10)
  c.rod(cap,cap-Y*.106,.041,tint,.162,18)
  c.rod(cap-Y*.106,cap-Y*.115,.163,BRASS,-1,18)
  bulbs.egg(cap-Y*.137,Vector3(.045,.063,.045),MILK,10,5)
  Finish.board(c,Vector3(side*1.963,.6,-.175),Vector3(.033,.9,2.231),tint)
  Finish.board(c,Vector3(side*1.947,1.048,-.175),Vector3(.064,.054,2.233),TEAK)
  for h in [1.22,1.92,2.62]:
   Finish.board(c,Vector3(side*1.972,h,-.15),Vector3(.045,.05,2.25),TEAK)
 var light=bulbs.flush(stock)
 light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 light.visibility_range_end=20.
 Finish.board(c,Vector3(0,2.68,-1.247),Vector3(3.942,.093,.094),TEAK)
 Finish.board(c,Vector3(0,.595,-1.276),Vector3(3.925,.89,.036),tint)
 if id in ["grocery","textile","sandals","repair"]:
  for y in [.441,.924,1.407,1.89]:
   Finish.board(c,Vector3(0,y,-1.053),Vector3(3.82,.053,.432),TEAK)
   c.box(Vector3(0,y,-.835),Vector3(3.83,.033,.033),COIR)
  for x in [-1.88,-.566,.566,1.88]:Finish.board(c,Vector3(x,1.28,-1.056),Vector3(.052,2.17,.422),WOOD)
 match id:
  "grocery":_grocer(stock)
  "textile":_textiles()
  "produce":_produce(stock)
  "market":_fish_and_fowl()
  "sandals":_sandals()
  "barber":_barber()
  "watches":_clocks(stock,g.village_clock)
  "repair":_workshop()
 var goods=c.flush(stock)
 goods.material_override=g.architecture
 goods.name=id.capitalize()+" display"
 goods.visibility_range_end=48.
 s.display=goods

func _tin(p,h,r,hue):
 c.rod(p,p+Y*h,r,hue,-1,10)
 c.rod(p+Y*h*.22,p+Y*h*.51,r+.002,MILK,-1,10)
 c.rod(p+Y*h,p+Y*(h+.023),r+.007,TIN,-1,10)

func _scale(x):
 var p=Vector3(x,.956,1.04)
 c.rod(p,p+Y*.065,.177,TEAL,.144)
 c.box(p+Y*.178,Vector3(.223,.242,.193),TEAL)
 c.rod(p+Y*.22,p+Y*.22+Z*.12,.128,BRASS,-1,16)
 c.rod(p+Y*.22+Z*.12,p+Y*.22+Z*.125,.111,MILK,-1,16)
 c.rod(p+Y*.22+Z*.132,p+Y*.31+Z*.132+X*.034,.009,RED)
 c.rod(p+Y*.313,p+Y*.388,.097,TIN,.231,16)

func _grocer(stock):
 var palette=[TEAL,BRASS,RED,BLUE,Color("913345"),COIR]
 for row in 4:
  for j in 12:
   var p=Vector3((j-5.5)*.299,.468+row*.483,-1.061)
   _tin(p,.212+.133*((row*7+j)%3)/2.,.098,palette[(row*3+j)%6])
 # Jute sacks of rice, masoor and green gram with folded lips.
 for j in 3:
  var p=Vector3(-1.465+j*.498,.955,1.055)
  var h=.306+.042*sin(j*5.)
  c.rod(p,p+Y*h,.18,COIR,.216,12)
  c.rod(p+Y*(h-.045),p+Y*h,.229,COIR.lightened(.19),.225,12)
  var dye=[MILK,RED,Color("8e9e43")][j]
  c.egg(p+Y*h,Vector3(.206,.084,.206),dye)
  for k in 18:
   var unit=Z.rotated(Y,k*2.4)
   var r=sqrt(k/18.)*.18
   c.egg(p+Y*(h+.083-r*r*1.27)+unit*r,Vector3(.021,.012,.012),dye*(.79+.23*sin(k)),5,3)
 _scale(.59)
 for i in 2:
  var jar=preload("res://refreshments.gd").new().jar(stock,["biscuit","murukku"][i])
  jar.position=Vector3(1.059+i*.386,.954,1.072)
 # Folded papers and cotton spools in front of the grocer.
 for i in 6:
  var sheet=Vector3(.041+.003*sin(i),.961+i*.013,1.221)
  c.box(sheet,Vector3(.438,.012,.291),MILK if i%2 else Color("d2cdba"))
 c.box(Vector3(.041,1.035,1.133),Vector3(.389,.007,.037),DARK)
 for i in 3:
  for j in 5:
   c.box(Vector3(.041+(i-1)*.13,1.035,1.175+.035*j),Vector3(.103,.007,.009),TEAK)
  var spool=Vector3(-.129+i*.156,.954,.913)
  c.rod(spool,spool+Y*.133,.052,WOOD)
  c.rod(spool+Y*.016,spool+Y*.114,.057,[MILK,RED,TEAL][i])
 # Cane rods with darkened nodes, line guides and bound grips.
 for j in 4:
  var foot=Vector3(1.468+.085*j,.147,-.532)
  var tip=foot+Y*(2.361+.059*j)-X*(.426-.096*j)
  c.rod(foot,tip,.025,COIR,.009,7)
  c.rod(foot,foot.lerp(tip,.173),.029,TEAK)
  for i in 6:
   var t=.21+i*.151
   c.rod(foot.lerp(tip,t),foot.lerp(tip,t+.009),.026-.002*i,TEAK)
   c.ring(foot.lerp(tip,t)+Z*.036,X,Z,.021,.005,TIN,7)

func _textiles():
 var dyes=[TEAL,RED,Color("713452"),BLUE,Color("ddac4c"),MILK]
 for row in 4:
  for j in 6:
   var p=Vector3((j-2.5)*.616,.47+row*.483,-1.07)
   for i in 4:
    var q=p+Y*(.048+.093*i)+X*.016*sin(row*4+i)
    c.box(q,Vector3(.487,.088,.359),dyes[(j+row*3+i)%6])
    c.box(q+X*.156,Vector3(.03,.09,.361),BRASS)
 for side in [-1.,1.]:
  for i in 4:
   var p=Vector3(side*(.55+i*.31),.955,1.027)
   var tint=MILK if (i==2 and side>0) else dyes[(i+(3 if side<0 else 0))%6]
   if side<0:
    c.rod(p,p+Y*.51,.139,tint,-1,11)
    c.rod(p+Y*.51,p+Y*.519,.046,TEAK)
    for y in [.04,.1]:c.rod(p+Y*y,p+Y*(y+.027),.14,BRASS,-1,11)
   else:
    c.rod(p+Y*1.223,p+Y*1.857,.013,TEAK)
    c.box(p+Y*.682,Vector3(.295,1.18,.069),tint)
    for y in [.174,.241,.996]:c.box(p+Y*y,Vector3(.296,.032,.072),BRASS)
    for j in 8:c.rod(p+Vector3(j*.036-.125,.092,0),p+Vector3(j*.036-.125,.046,0),.007,tint)
 # A brass-ended measuring rule across the counter.
 c.box(Vector3(.019,.967,1.376),Vector3(1.23,.024,.078),COIR)
 for k in 31:
  c.box(Vector3(-.581+k*.04,.98,1.366),Vector3(.006,.004,.056 if k%5==0 else .023),TEAK)

func _crate(x,width):
 var p=Vector3(x,.988,1.065)
 c.box(p,Vector3(width,.058,.633),WOOD)
 for side in [-1.,1.]:
  c.box(p+X*side*(width*.5-.019)+Y*.079,Vector3(.031,.157,.637),COIR)
  for y in [.05,.12]:
   c.box(p+Z*.31*side+Y*y,Vector3(width,.056,.025),COIR)

func _produce(stock):
 var dyes=[Color("cb3622"),Color("ffac29"),Color("65953b"),Color("8b385d")]
 for j in 4:
  var x=(j-1.5)*.876
  _crate(x,.844)
  if j==2:
   for i in 11:
    for k in 2:
     var base=Vector3(x+(i-5)*.071,1.076+.018*sin(i),.837+.278*k)
     var tip=base+Vector3(.039,.133,.217)
     c.rod(base,tip,.046,dyes[j]*(.93+.11*sin(i)),.009,6)
     c.rod(base,base+Y*.021+Z*.029,.051,Color("91ad50"),.04,6)
   continue
  for i in 4:
   for k in 3:
    var p=Vector3(x+(i-1.5)*.191,1.139+.021*sin(j+i+k),.86+k*.198)
    var tint=dyes[j]*(.93+.098*sin(j*6+i*4+k))
    c.egg(p,Vector3(.091,.139 if j==3 else .092,.091),tint,8,5)
    c.rod(p+Y*.074,p+Y*.14+X*.015,.017,Color("4c6b30"),.007,5)
 for side in [-1.,1.]:
  var bananas=preload("res://refreshments.gd").new().bunch(stock)
  bananas.position=Vector3(side*1.293,2.243,.934)
  c.rod(bananas.position,bananas.position+Y*.595,.014,COIR)
  var rack=Vector3(.98*side,.815,-.945)
  c.box(rack,Vector3(1.44,.099,.656),TEAK)
  for x in [-.56,.56]:c.box(rack+X*x-Y*.343,Vector3(.068,.667,.591),WOOD)
  for i in 4:
   for k in 2:
    var p=rack+Vector3((i-1.5)*.331,.201,k*.306-.151)
    c.egg(p,Vector3(.169,.153,.148),Color("4b742e"))
    c.egg(p,Vector3(.118,.166,.156),Color("75933e"))

func _fish_and_fowl():
 # Fish on a bed of chipped ice. A wire coop sits to the right.
 c.box(Vector3(-.809,1.002,1.066),Vector3(1.753,.094,.679),TIN)
 for j in 51:
  c.egg(Vector3(-1.585+.096*(j%17),1.05,.857+.2*floori(j/17.)),Vector3(.087,.034,.111),Color("d8e8de")*(.89+.09*sin(j)),6,3)
 for i in 8:
  var p=Vector3(-1.57+i*.211,1.118,1.101)
  c.egg(p,Vector3(.077,.063,.206),Color("749499"))
  c.egg(p+Y*.032,Vector3(.066,.04,.171),Color("354b58"))
  c.face(p-Z*.144,p-Z*.318-X*.089,p-Z*.278,p-Z*.318+X*.089,Color("577782"))
  for side in [-1.,1.]:
   c.egg(p+Vector3(side*.045,.028,.143),Vector3.ONE*.018,MILK,6,4)
   c.egg(p+Vector3(side*.045,.033,.153),Vector3.ONE*.012,DARK,6,4)
 for j in 2:
  var p=Vector3(.694+j*.631,1.184,1.013)
  var hen=MILK if j==0 else Color("c8844c")
  c.egg(p,Vector3(.135,.154,.204),hen)
  c.egg(p+Vector3(0,.135,.156),Vector3(.079,.105,.077),hen)
  c.rod(p+Vector3(0,.133,.193),p+Vector3(0,.119,.291),.035,BRASS,.001,6)
  for k in 3:c.egg(p+Vector3(0,.241,.106+k*.041),Vector3(.022,.044,.026),RED,6,4)
  for side in [-1.,1.]:
   c.egg(p+Vector3(.052*side,.167,.211),Vector3.ONE*.011,DARK)
   c.rod(p+X*.06*side-Y*.214,p+X*.06*side-Y*.086,.017,BRASS)
   c.rod(p-Z*.094,p+X*.065*side+Y*.083-Z*.281,.069,hen*.75,.018)
 for y in [.979,1.584]:
  c.box(Vector3(1.017,y,1.05),Vector3(1.385,.046,.757),WOOD)
 for side in [-1.,1.]:
  for i in 14:
   var p=Vector3(.364+i*.1,.994,1.05+side*.36)
   c.rod(p,p+Y*.586,.007,TEAK)
  for i in 8:
   var p=Vector3(1.015+side*.65,.994,.713+i*.092)
   c.rod(p,p+Y*.586,.007,TEAK)

func _sandals():
 for row in 5:
  for pair in 6:
   var at=Vector3((pair-2.5)*.594,.469+row*.483,-1.023) if row<4 else Vector3((pair-2.5)*.59,.955,1.111)
   var dye=[TEAK,RED,TEAL,DARK,WOOD,BLUE][(pair+row*2)%6]
   for side in [-1.,1.]:
    var p=at+X*side*.094
    c.egg(p+Y*.019,Vector3(.079,.023,.167),DARK)
    c.egg(p+Y*.031,Vector3(.077,.017,.166),COIR)
    if row==4 and pair in [2,3]:
     c.egg(p+Y*.076,Vector3(.078,.06,.165),TEAK)
     c.egg(p+Y*.106-Z*.036,Vector3(.07,.073,.104),TEAK)
     c.egg(p+Y*.166-Z*.071,Vector3(.046,.014,.065),DARK)
     for j in 3:
      c.rod(p+Vector3(-.036,.173-j*.009,.014+j*.018),p+Vector3(.036,.173-j*.009,.014+j*.018),.005,COIR,-1,6)
     continue
    var toe=p+Z*.096+Y*.088
    c.rod(toe,toe-Y*.047,.009,dye)
    for k in [-1.,1.]:
     var arch=p+Vector3(k*.049,.094,.032)
     c.rod(p+Vector3(k*.067,.034,-.041),arch,.013,dye)
     c.rod(arch,toe,.014,dye)
    if pair%2==1:c.box(p+Vector3(0,.077,.04),Vector3(.131,.021,.066),dye)
 for i in 4:
  var p=Vector3((i-1.5)*.875,2.092,1.012)
  c.rod(p+Y*.091,p+Y*.736,.008,TEAK)
  c.box(p,Vector3(.754,.181,.109),TEAK)
  for j in 3:c.box(p+X*(j-1)*.181,Vector3(.094,.069,.117),COIR)

func _barber():
 # Mirror, hydraulic chair, striped pole, combs and glass tonic bottles.
 # Green and cream ceramic splashback with narrow grout lines.
 for j in 6:
  for i in 11:
   var tile=Vector3(-1.754+i*.17,.973+j*.183,-1.274)
   var dye=TEAL if j in [0,5] else Color("eee9cb")
   c.box(tile,Vector3(.166,.178,.028),dye.darkened(.065+.04*sin(j+2*i)))
 for h in [1.012,1.489,2.055]:
  Finish.board(c,Vector3(-.913,h,-1.082),Vector3(1.894,.051,.405),TEAK)
  c.box(Vector3(-.913,h,-.872),Vector3(1.88,.018,.018),COIR)
  if h>2.:continue
  for j in 8:
   var at=Vector3(-1.68+j*.215,h+.026,-1.086)
   var shade=[TEAL,Color("753626"),BLUE,Color("cab889")][j%4]
   _tin(at,.145+.061*(j%3),.072,shade)
   c.rod(at+Y*(.175+.061*(j%3)),at+Y*(.208+.061*(j%3)),.032,DARK)
 var p=Vector3(1.125,1.542,-1.217)
 Finish.board(c,p,Vector3(1.453,1.335,.139),TEAK)
 c.box(p+Z*.075,Vector3(1.329,1.214,.018),Color("9db4b9"))
 for side in [-1.,1.]:
  c.box(p+Y*.609*side+Z*.086,Vector3(1.36,.021,.021),BRASS)
  c.box(p+X*.671*side+Z*.086,Vector3(.021,1.221,.021),BRASS)
  var fixture=p+Vector3(.52*side,.54,.105)
  c.rod(fixture,fixture+Z*.098,.052,TEAK,.032)
  c.egg(fixture+Z*.136,Vector3.ONE*.064,MILK)
 for i in 2:c.box(p+X*(.35-i*.143)+Z*.093,Vector3(.037+i*.041,1.112,.007),Color("ccdbce"),Basis(Z,-.382))
 p=Vector3(1.047,.145,-.187)
 c.rod(p,p+Y*.058,.326,TIN)
 c.rod(p,p+Y*.578,.091,DARK)
 c.box(p+Y*.569,Vector3(.642,.141,.571),RED)
 c.box(p+Y*.876-Z*.251,Vector3(.62,.582,.131),RED)
 for j in 6:
  var seam=p+Vector3((j-2.5)*.097,.89,-.183)
  c.rod(seam-Y*.259,seam+Y*.259,.048,Color("8d2c23"),-1,10)
  for h in [-.126,.126]:c.egg(seam+Y*h+Z*.046,Vector3(.012,.012,.006),BRASS,6,4)
 c.box(p+Y*1.242-Z*.244,Vector3(.37,.169,.129),TEAK)
 for k in [-1.,1.]:
  c.box(p+X*k*.327+Y*.831,Vector3(.082,.077,.472),TEAK)
  for z in [-.154,.154]:c.rod(p+Vector3(k*.322,.61,z),p+Vector3(k*.322,.822,z),.018,TIN)
 p=Vector3(-1.426,.954,.996)
 for j in 14:
  c.rod(p+Y*(j*.081),p+Y*((j+1)*.081),.092,[RED,MILK,BLUE,MILK][j%4],-1,12)
 c.egg(p+Y*1.15,Vector3.ONE*.114,BRASS)
 for j in 5:
  var q=Vector3(-1.016+.177*j,.954,1.12)
  var tint=[TEAL,RED,BRASS,BLUE,TEAL][j]
  c.rod(q,q+Y*.177,.067,tint)
  c.rod(q+Y*.048,q+Y*.146,.069,MILK,-1,12)
  c.rod(q+Y*.063,q+Y*.084,.071,tint,-1,12)
  c.rod(q+Y*.177,q+Y*.223,.067,tint,.029)
  c.rod(q+Y*.223,q+Y*.259,.031,TIN)
 for j in 4:c.box(Vector3(1.22,.995+j*.086,1.07),Vector3(.607,.082,.395),[MILK,TEAL][j%2])
 var comb=Vector3(.488,.97,1.21)
 c.box(comb,Vector3(.279,.019,.036),DARK)
 for i in 19:c.box(comb+Vector3(-.126+i*.014,0,.052),Vector3(.007,.013,.087),DARK)

func _clocks(stock,clock):
 # Watchmaker's spare parts cabinet and straps on brass hooks.
 Finish.board(c,Vector3(0,.742,-1.073),Vector3(3.83,1.184,.382),TEAK)
 for i in 12:
  for j in 3:
   var pull=Vector3((i-5.5)*.315,.848+.184*j,-.863)
   Finish.board(c,pull,Vector3(.305,.176,.044),WOOD.darkened(.07+.08*sin(i+j)))
   c.box(pull+Z*.026,Vector3(.11,.055,.012),BRASS)
   c.rod(pull+Z*.03,pull+Z*.063,.016,DARK,.023)
 Finish.board(c,Vector3(0,1.345,-1.053),Vector3(3.887,.058,.483),TEAK)
 for sign0 in [-1.,1.]:
  var rack=Vector3(.607*sign0,2.042,-1.229)
  Finish.board(c,rack,Vector3(.298,.067,.111),TEAK)
  for i in 3:
   var pin=rack+X*(i-1)*.087+Z*.05
   c.rod(pin,pin+Z*.08,.012,BRASS)
   c.box(pin+Z*.053-Y*.199,Vector3(.056,.401,.02),[TEAK,BLUE,WOOD][i])
   c.box(pin+Z*.066-Y*.036,Vector3(.07,.028,.016),BRASS)
 # Bangles and red wrist threads wound round a felt-covered stand.
 for side in [-1.,1.]:
  c.rod(Vector3(side*.144-1.82,.953,1.157),Vector3(side*.144-1.82,1.154,1.157),.017,TEAK)
 var bar=Vector3(-1.82,1.157,1.157)
 c.rod(bar-X*.192,bar+X*.192,.057,TEAL)
 for j in 11:
  c.ring(bar+X*((j-5)*.024),Y,Z,.066,.008,BRASS if j<7 else RED,12)
 for j in 3:
  var p=Vector3((j-1)*1.224,1.875 if j!=1 else 2.237,-1.135)
  var r=.39 if j!=1 else .314
  c.rod(p-Z*.136,p,r+.041,[TEAK,BRASS,TEAL][j],-1,32)
  c.rod(p,p+Z*.009,r+.018,BRASS,-1,36)
  c.rod(p,p+Z*.014,r,MILK,-1,32)
  for k in 60:
   if k%5==0:continue
   var mark=Basis(Z,k*TAU/60.)
   c.box(p+mark.y*r*.924+Z*.016,Vector3(.006,r*.055,.003),TEAK,mark)
  for k in 12:
   var radial=Y.rotated(Z,k*TAU/12.)
   c.rod(p+radial*r*.814+Z*.018,p+radial*r*.951+Z*.018,.013,DARK)
  for period in [720.,60.]:
   var b=Craft.new()
   var tip=r*(.777 if period==60. else .55)
   b.rod(-Y*.031,Y*tip,.017,DARK if period==720. else RED,.008,6)
   var hand=b.flush(stock,p+Z*(.039 if period==720. else .069))
   hand.visibility_range_end=29.
   clock_hands.append({"node":hand,"period":period})
  clock.bind_face(clock_hands[-2].node,clock_hands[-1].node,Z,"wall")
  c.rod(p+Z*.012,p+Z*.093,.033,BRASS)
 # Two leaning showcases. The hands rotate about the normal of their
 # own tray, keeping twelve uphill even while village time is skipped.
 for side in [-1.,1.]:
  var tray=Node3D.new()
  tray.name="Velvet watch tray "+("A" if side<0. else "B")
  stock.add_child(tray)
  tray.transform=Transform3D(Basis(X,.666),Vector3(side*1.024,1.139,1.107))
  var b=tray.basis
  var q=tray.position
  var velvet=Color("1e554d") if side<0. else Color("672737")
  for end in [-1.,1.]:
   Finish.board(c,Vector3(q.x+end*.561,1.084,.966),Vector3(.052,.258,.071),TEAK)
  Finish.board(c,q,Vector3(1.284,.062,.501),TEAK,b)
  c.box(q+b.y*.034,Vector3(1.253,.012,.478),velvet.darkened(.42),b)
  for end in [-1.,1.]:
   c.box(q+b.z*.239*end+b.y*.046,Vector3(1.266,.026,.021),BRASS,b)
   c.box(q+b.x*.627*end+b.y*.046,Vector3(.014,.026,.48),BRASS,b)
  for i in 6:
   var style=(i+(0 if side<0. else 1))%3
   var metal=[BRASS,TIN,Color("e69b75")][style]
   var strap=[Color("6a3324"),Color("162940"),Color("c48447")][style]
   var ink=[Color("342821"),MILK,Color("512e20")][style]
   var face=[MILK,Color("142b47"),Color("ffe2b3")][style]
   var pad=Vector3((i-2.5)*.204,.047,0.)
   var base=q+b*pad
   c.box(base,Vector3(.19,.019,.427),velvet,b)
   var mid=base+b.y*.022
   c.box(mid,Vector3(.061,.022,.35),strap,b)
   for end in [-1.,1.]:
    c.box(mid+X*.024*end+b.y*.0115,Vector3(.002,.002,.313),COIR,b)
    c.box(mid+b.z*.06*end+b.y*.006,Vector3(.082,.017,.018),metal,b)
   for k in 4:
    var hole=mid+b.z*(.097+.018*k)+b.y*.011
    c.rod(hole,hole+b.y*.002,.004,DARK,-1,6)
   c.box(mid-b.z*.163+b.y*.011,Vector3(.071,.013,.012),metal,b)
   var edge=c.vertices.size()
   c.rod(mid,mid+b.y*.024,.064,metal,.062,24)
   c.rod(mid+b.y*.024,mid+b.y*.028,.062,metal.lightened(.24),.057,24)
   c.rod(mid+X*.058+b.y*.014,mid+X*.073+b.y*.014,.01,metal)
   Finish.mark(c,edge,Finish.BRASS)
   var centre=mid+b.y*.031
   c.rod(centre-b.y*.004,centre,.052,face,-1,24)
   for k in 12:
    var rot=b*Basis(Y,-TAU*k/12.)
    c.box(centre-rot.z*.044+b.y*.001,Vector3(.003 if k%3 else .006,.002,.007 if k%3 else .012),ink,rot)
   c.rod(centre,centre+b.y*.011,.0045,metal)
   var hands=Craft.new()
   var pivot=pad+Y*.053
   hands.rod(Z*.005,-Z*.026,.0036,ink,.0024,7)
   var hour=hands.flush(tray,pivot+Y*.004)
   hands.rod(Z*.005,-Z*.039,.0028,RED if style!=1 else BRASS,.0016,7)
   var minute=hands.flush(tray,pivot+Y*.008)
   hour.visibility_range_end=9.
   minute.visibility_range_end=9.
   clock.bind_face(hour,minute,Y,"counter")

func _workshop():
 for row in 4:
  for side in [-1.,1.]:
   for j in 4:
    var p=Vector3(side*(.737+j*.307),.469+row*.483,-1.041)
    _tin(p,.313,.117,[RED,TEAL,BLUE,COIR][(j+row)%4])
 # Tubed tyres, a pressed rim with a five-stud centre and a bench vice.
 for i in 2:
  var hub=Vector3(-1.219,1.393,.931-i*.253)
  for j in 4:c.ring(hub+Z*(j-1.5)*.048,X,Y,.352,.085,DARK,21)
  if i==0:
   c.rod(hub,hub+Z*.131,.272,TIN,-1,22)
   c.rod(hub+Z*.131,hub+Z*.141,.219,Color("5c6563"),-1,22)
   for j in 5:
    var bolt=hub+Z*.141+X.rotated(Z,j*TAU/5.)*.117
    c.rod(bolt,bolt+Z*.027,.029,TIN,-1,6)
 var q=Vector3(1.29,.955,1.16)
 c.rod(q,q+Y*.116,.152,BLUE)
 c.box(q+Y*.185,Vector3(.413,.179,.182),BLUE)
 for dx in [-.136,.136]:
  c.box(q+X*dx+Y*.29,Vector3(.123,.122,.257),TIN)
 c.rod(q+Y*.18+X*.156,q+Y*.18+X*.347,.038,DARK)
 c.rod(q+X*.31+Y*.017,q+X*.31+Y*.34,.019,TIN)
 for j in 4:
  var a=Vector3(-.421+j*.237,.979,1.207)
  c.rod(a,a-Z*.304,.022,TIN)
  c.ring(a,X,Z,.041,.013,TIN,8)
  for k in [-1.,1.]:c.rod(a-Z*.304,a-Z*.392+X*k*.042,.017,TIN)
