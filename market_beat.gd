extends RefCounted
# A day's market shift. The court keeps running when the player ignores a
# dropped purse. Police knowledge starts with a witness or a report.
const Haul=preload("res://market_haul.gd")
const Crew=preload("res://beat_cast.gd")
const CARTER="market/carter"
const POLICE="market/constable"
const DROP=Vector3(-48.23,.08,3.99)
const PICK=Vector3(-48.23,0.,4.53)
const PAY=8
const TIP=2
var safety=preload("res://market_safety.gd").new()
var haul=Haul.new()
var lift=preload("res://cart_lift.gd").new()
var people=Crew.new()
var purse
var working=false
var shift=-1
# Position between shop counters, seconds on watch, where to look. Stand
# well back from the grain rack and porter route (z <= 5.5). The longer
# watches face into the court from the two ends of the shopfront.
const BEAT=[
 [Vector3(-62.8,0.,6.92),34.,Vector3(-56.,0.,1.)],
 [Vector3(-54.,0.,6.22),4.,Vector3(-56.2,0.,8.5)],
 [Vector3(-40.9,0.,6.83),42.,Vector3(-48.,0.,1.)],
 [Vector3(-49.6,0.,6.28),6.,Vector3(-47.4,0.,8.5)],
 [Vector3(-62.8,0.,6.92),46.,Vector3(-58.,0.,-.5)],
 [Vector3(-58.4,0.,6.42),5.,Vector3(-60.6,0.,8.5)],
 [Vector3(-40.9,0.,6.83),30.,Vector3(-46.,0.,-.5)],
 [Vector3(-45.2,0.,6.32),3.,Vector3(-43.,0.,8.5)]
]
var post=0
var watch=0.
var phase="rounds"
var elapsed=0.
var incident_day=-1
var result=""
var owed=0
var reported=false
var chase_start=Vector3.ZERO
var contact=0.
var delay=0.
var around_stand=false

func snapshot():
 return {"day":incident_day,"result":result,"owed":owed,"safety":safety.snapshot()}

func restore(data):
 if not data is Dictionary:return
 safety.restore(data.get("safety",{}))
 incident_day=int(data.get("day",-1))
 result=str(data.get("result",""))
 owed=clampi(int(data.get("owed",0)),0,PAY+2)
 # No money changes hands in the middle of the scene. Return an
 # unfinished delivery to the schedule after a cold start.
 if result in ["lost","taken"] and not owed:incident_day=-1
 shift=-1

func _stage(next):
 phase=next
 elapsed=0.

func _wake(g):
 var state=g.rng.state
 if not purse:
  haul.build(g)
  people.build(g)
  purse=people.pouch(g,g)
 if shift!=g.day:
  shift=g.day
  post=((g.day-1)*2)%BEAT.size()
  people.officer.root.position=BEAT[post][0]
  watch=BEAT[post][1]
  if haul.handled==3:haul.depart()
  people.porter.root.position=haul.station()
  around_stand=false
  delay=0.
  _stage("rounds")
  contact=0.
  reported=false
  purse.hide()
 g.rng.state=state
 working=true
 haul.set_active(true)
 for m in [people.officer,people.porter]:m.root.show()

func _sleep():
 working=false
 haul.set_active(false)
 for m in [people.officer,people.porter]:m.root.hide()
 purse.hide()

func tick(g,dt):
 if dt<=0.:return
 # Keep the shift alive along the whole road circuit, including the
 # opposite riverbank. Cull outside the village with hysteresis.
 var margin=34. if working else 25.
 var p=g.actor.position
 var near=absf(p.x)<68.+margin and absf(p.z)<52.+margin
 if not near or g.mins<360. or g.mins>=1080.:
  # Finish an occupied trip at the next usable shoulder, even if the
  # market closes while the cart is halfway across the bridge.
  if g.mode=="cart":lift.closing=true
  else:
   if working:_sleep()
   return
 if not working or shift!=g.day:_wake(g)
 people.porter.on_round=false
 elapsed+=dt
 haul.roll(g,dt)
 if g.mode=="cart":lift.tick(g,haul,dt)
 if phase=="rounds":
  if safety.tick(g,dt,people.officer,people.porter,haul.cart):
   _pause(g,people.officer,g.actor.position,dt,"warn")
  else:_patrol(g,dt)
  _delivery(g,dt)
 else:_incident(g,dt)

func _face(m,point,dt):
 var delta=point-m.root.position
 if absf(delta.x)+absf(delta.z)>.001:
  m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-delta.x,-delta.z),dt*6.3)

func _walk(g,m,point,pace,dt,action=""):
 m.on_round=true
 pace*=m.get("recovery_pace",1.)
 var p=m.root.position
 point.y=p.y
 var goal=point
 # Pass a stationary visitor on the open shopfront side of the sacks.
 var player=g.actor.position
 if p.z>=4.85 and point.z>=4.85 and g.mode=="foot" and absf(player.x-p.x)<1.65 and absf(player.z-p.z)<.74 and (point.x-p.x)*(player.x-p.x)>0.:
  point.z=clampf(player.z+(.8 if player.z<5.72 else -.8),4.91,6.56)
  point.x=move_toward(p.x,point.x,.78)
 _face(m,point,dt)
 var dir=p.direction_to(point)
 var target=p.move_toward(point,pace*dt*clampf(-dir.dot(m.root.basis.z),.0,1.))
 m.root.position=target
 people.play(g,m,dt,target.distance_to(p)/dt,action,elapsed)
 return target.distance_squared_to(goal)<.0001

func _pause(g,m,point,dt,action):
 _face(m,point,dt)
 people.play(g,m,dt,0.,action,elapsed)

func _patrol(g,dt):
 var c=people.officer
 var p=g.actor.position
 # Follow only through the shopfront lane. Remember the complaint when
 # someone leaves the market instead of chasing them through shop walls.
 if owed and g.mode=="foot" and p.z>3.45 and p.z<8. and p.x> -64. and p.x< -41.:
  watch=0.
  if c.root.position.distance_to(p)<1.94:
   contact+=dt
   _pause(g,c,p,dt,"warn")
   if contact>1.7 and g.cash>0:_settle(g,true)
  else:
   contact=0.
   _walk(g,c,Vector3(p.x,0.,clampf(p.z,5.25,6.25)),3.28,dt)
  return
 contact=0.
 if c.root.position.z<5.18:
  watch=0.
  _walk(g,c,Vector3(c.root.position.x,0.,5.21),1.14,dt)
  return
 var stop=BEAT[post]
 # Never wait on an occupied spot or resume a break in the middle of
 # the lane after intervening. Safety warnings run before this routine.
 if watch>0. and c.root.position.distance_to(stop[0])>.55:watch=0.
 if watch>0.:
  var focus=stop[2]
  var action=""
  if stop[1]>10.:
   focus.x+=sin(watch*.43)*2.6
   if watch<4. and phase=="rounds":action="write"
  _pause(g,c,focus,dt,action)
  watch=maxf(0.,watch-dt)
  if watch==0.:post=(post+1)%BEAT.size()
 elif g.mode=="foot" and p.distance_to(stop[0])<.82:
  post=(post+1)%BEAT.size()
 elif _walk(g,c,stop[0],1.14,dt):
  watch=stop[1]

func _delivery(g,dt):
 var m=people.porter
 if not haul.stopped or haul.handled<3:
  if around_stand:
   around_stand=not _walk(g,m,Vector3(-51.,0.,5.18),1.48,dt)
   return
  var target=haul.station()
  var leaving=not haul.stopped and absf(haul.cart.position.x-m.root.position.x)<4.5 and absf(haul.cart.position.z-m.root.position.z)<2.4 and absf(target.z-m.root.position.z)>6.
  if leaving:_pause(g,m,haul.cart.position,dt,"")
  elif m.root.position.distance_squared_to(target)>.0001:
   _walk(g,m,target,1.35,dt)
  elif haul.stopped:
   var facing=haul.cart.rotation.y+(PI*.5 if haul.to_shop else -PI*.5)
   if haul.lift==0. and absf(angle_difference(m.root.rotation.y,facing))>.01:
    m.root.rotation.y=rotate_toward(m.root.rotation.y,facing,dt*5.2)
    people.play(g,m,dt,0.,"",0.)
   else:haul.transfer(g,people,dt)
  else:_pause(g,m,haul.cart.position,dt,"warn" if haul.cart.position.distance_to(target)<3.5 else "")
  return
 if haul.to_shop and not owed and incident_day!=g.day and g.actor.position.distance_to(DROP)<18.:
  incident_day=g.day
  result="lost"
  reported=false
  purse.show()
  purse.position=haul.cart.to_global(Vector3(.46,1.18,.67))
  _stage("drop")
  g.message("The cart driver dropped his pay by the sacks.",4.)
  return
 _pause(g,m,haul.cart.position,dt,"talk")
 delay+=dt
 if delay>=2.:
  delay=0.
  haul.depart()

func _announce(g,line):
 if g.actor.position.distance_to(DROP)<20.:g.message(line,3.6)

func _incident(g,dt):
 var c=people.officer
 var m=people.porter
 var man=m.root.position
 var police=c.root.position
 var at=DROP
 purse.show()
 match phase:
  "drop","lost":
   _patrol(g,dt)
   _pause(g,m,haul.cart.position,dt,"talk")
   if phase=="drop":
    var f=minf(1.,elapsed/.64)
    at=haul.cart.to_global(Vector3(.46,1.18,.67)).lerp(DROP,f)
    at.y+=1.05*f*(1.-f)
    if f==1.:_stage("lost")
   elif elapsed>10.:
    if police.distance_to(DROP)<3.2:
     _stage("collect")
    else:
     _stage("approach")
  "approach","inspect":
   _patrol(g,dt)
   var ready=Vector3(DROP.x-.54,0.,DROP.z)
   if phase=="approach":
    if _walk(g,m,ready,1.22,dt):_stage("inspect")
   else:
    _pause(g,m,DROP,dt,"inspect")
    if elapsed>=.78:at=people.hand(m)
    if elapsed>=1.4:
     result="taken"
     _stage("flee")
     _announce(g,"The porter took the pay! Call out or tell the constable.")
  "flee":
   var goal=Vector3(-41.85,0.,5.)
   if man.x< -47.8:goal=Vector3(-47.45,0.,5.)
   _walk(g,m,goal,2.85,dt,"carry")
   at=people.hand(m)
   if reported or elapsed>2.45 or police.distance_to(man)<4.:
    if police.distance_to(man)<1.3:
     _stage("stop")
     _announce(g,"Constable   ·   Stop there! Give the pouch back.")
    else:
     _walk(g,c,Vector3(man.x,0.,5.78),3.96,dt)
   else:_patrol(g,dt)
  "stop":
   _pause(g,m,police,dt,"carry")
   _pause(g,c,man,dt,"warn")
   at=people.hand(m)
   if elapsed>1.65:
    chase_start=at
    _stage("handover")
  "handover":
   _pause(g,m,police,dt,"talk")
   _pause(g,c,man,dt,"carry")
   at=chase_start.lerp(people.hand(c),smoothstep(0.,.65,elapsed))
   if elapsed>.72:_stage("recover")
  "collect","pickup":
   _pause(g,m,police,dt,"talk")
   if phase=="collect":
    if absf(police.x-PICK.x)>.14 and police.z>5.1:
     _walk(g,c,Vector3(PICK.x,0.,5.26),2.18,dt)
    elif _walk(g,c,PICK,2.18,dt):_stage("pickup")
   else:
    _pause(g,c,DROP,dt,"inspect")
    if elapsed>=.78:at=people.hand(c)
    if elapsed>1.4:_stage("recover")
  "recover":
   _pause(g,m,police,dt,"talk")
   var destination=Vector3(-48.23,0.,3.87)
   if police.x> -47.95:destination=Vector3(-48.16,0.,5.1)
   if _walk(g,c,destination,1.62,dt,"carry") and destination.z<4.:
    _stage("return")
   at=people.hand(c)
  "return":
   _pause(g,m,police,dt,"")
   _pause(g,c,haul.art.driver.root.global_position,dt,"carry")
   at=people.hand(c).lerp(haul.art.driver.root.global_position+Vector3(0.,.34,.31),smoothstep(.48,1.26,elapsed))
   if elapsed>1.26:
    result="reported" if reported else "recovered"
    _announce(g,"The driver has his pay back. The constable is writing it down.")
    _stage("statement")
  "statement":
   purse.hide()
   _pause(g,c,man,dt,"write")
   _pause(g,m,police,dt,"talk")
   if elapsed>=3.4:_finish()
   return
 purse.position=at

func _finish():
 # A porter coming back from the far end of the row passes behind the
 # trestle. A porter already between the wagon and trestle exits directly.
 around_stand=people.porter.root.position.z>4.1 or people.porter.root.position.x> -48.85
 purse.hide()
 haul.depart()
 delay=0.
 _stage("rounds")

func _available():
 return phase in ["lost","approach"] or (phase=="inspect" and elapsed<.78)

func _target(g):
 if not working or g.mode!="foot":return ""
 var p=g.actor.position
 var officer=p.distance_to(people.officer.root.position)
 var porter=p.distance_to(people.porter.root.position)
 if _available() and p.distance_to(DROP)<1.86:return "purse"
 if not reported and phase in ["flee","stop"] and (porter<6.5 or officer<2.1):return "report"
 if officer<1.9 and (owed or (_available() and not reported)):return "officer"
 if g.bazaar.nearby(p)!="":return ""
 if officer<1.58:return "officer"
 if porter<1.54 and phase=="rounds" and haul.lift==0.:return "porter"
 var cabin=haul.cart.to_local(p)
 if absf(cabin.x)<2.32 and cabin.z>-.76 and cabin.z<3.65 and absf(cabin.y)<1.1:return "driver"
 return ""

func prompt(g):
 if g.mode=="cart":
  lift.prompt(g)
  return true
 var target=_target(g)
 if target=="":return false
 g.active="Market beat"
 match target:
  "purse":g.prompt="Pick up the driver's pouch"
  "report":g.prompt="Call the constable"
  "porter":g.prompt="Talk to the porter"
  "driver":g.prompt="Talk to the cart driver"
  "officer":g.prompt="Settle the complaint" if owed else "Talk to the constable"
 return true

func use(g):
 if g.mode=="cart":lift.use(g);return
 match _target(g):
  "purse":
   g.menu("The driver's pay   ·   Rs %d\nA cloth pouch fell from the bullock cart."%PAY,
    [["Give it back to the driver",_return_pay.bind(g)],["Keep the money",_take.bind(g)],["Leave it",g.stay]])
  "report":_report(g)
  "officer":
   if owed:
    g.menu("Constable   ·   The driver reported his missing wages.\nRs %d still due."%owed,
     [["Pay Rs %d"%mini(owed,g.cash),_settle.bind(g,false)],["Leave",g.stay]])
   elif _available():
    g.menu("Constable   ·   Did you see anything?",[["Show him the dropped pouch",_report.bind(g)],["Leave",g.stay]])
   else:
    var line="Thanks for helping with the driver's pay." if g.social.recalled(POLICE,"helped",g.day) else "I patrol this row while the grain carts are here."
    if phase!="rounds":line="Please stand clear while I sort this out."
    g.menu("Constable   ·   "+line,[["Leave",g.stay]])
  "porter":g.menu("Market porter   ·   I take the paddy off here, then meet the cart at the roadside stand.",[["Leave",g.stay]])
  "driver":
   var line="I bring paddy by the bridge, school and south road until six."
   if haul.journey>=0. and haul.next_stop<haul.route.stops.size():
    line="Next stop, "+str(haul.route.stops[haul.next_stop][1])+". Then back to the bazaar."
   if owed:line="I've told the constable about my pay."
   elif g.social.recalled(CARTER,"helped",g.day):line="I haven't forgotten how you helped me."
   var choices=[["Leave",g.stay]]
   if not owed and phase=="rounds":
    choices.push_front(["Ask for a lift   ·   Free",lift.board.bind(g,haul)])
   elif not owed:line="Give me a moment to sort out the missing pay."
   g.menu("Cart driver   ·   "+line,choices)

func _return_pay(g):
 if not _available():return
 result="returned"
 g.cash+=TIP
 for id in [CARTER,POLICE]:g.social.remember(id,"helped",g.day,g.mins)
 _finish()
 g.finished("Cart driver   ·   Thank you! Take Rs %d for your trouble."%TIP)

func _take(g):
 if not _available():return
 result="complaint"
 owed=PAY
 g.cash+=PAY
 for id in [CARTER,POLICE]:g.social.remember(id,"disrupted",g.day,g.mins)
 _finish()
 g.message("The driver saw you. Return Rs %d or face a Rs 2 fine."%PAY,5.)

func _settle(g,caught):
 if not owed:return
 if caught and result=="complaint":
  owed+=2
  result="fined"
 contact=0.
 var payment=mini(g.cash,owed)
 g.cash-=payment
 owed-=payment
 if not owed:
  result="settled"
  g.social.remember(POLICE,"respect",g.day,g.mins)
 g.message("Constable   ·   Rs %d paid. "%payment+("Case closed." if owed==0 else "Rs %d outstanding."%owed))
 g.save_game()

func _report(g):
 if reported or not (_available() or phase in ["flee","stop"]):return
 reported=true
 if _available():_stage("collect")
 for id in [POLICE,CARTER]:g.social.remember(id,"helped",g.day,g.mins)
 g.message("Constable   ·   I hear you. I'll get the pouch back.")
 g.save_game()
