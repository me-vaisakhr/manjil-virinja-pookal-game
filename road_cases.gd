extends RefCounted
# Each incident has a single lifecycle. A witness may raise the alarm,
# a victim may complain, or a player can file a report at the desk.
const POLICE="market/constable"
const TYPES=["Pedestrian","Vehicle damage","Property damage","Cart damage"]
var open_cases=[]
var next_id=1
var assigned=-1
var call_age=0.
var scene_age=0.
var target={}
var option=""
var paid_total=0

func snapshot():
 var rows=[]
 for c in open_cases:
  if not c.driver or (not c.witness and not c.reported):continue
  rows.append({"id":c.id,"kind":c.kind,"x":c.at.x,"z":c.at.z,"fee":c.fee,"witness":c.witness,"reported":c.reported,"exchanged":c.get("exchanged",false),"helped":c.helped,"left":c.left,"filed":c.filed,"victim":c.victim_id,"day":c.day,"injured":c.get("injured",0)})
 return {"next":next_id,"cases":rows,"paid":paid_total}

static func _number(value,default_value=0.):
 if (value is int or value is float) and is_finite(value):return value
 return default_value

func restore(data):
 paid_total=0
 target={}
 option=""
 open_cases.clear()
 assigned=-1
 next_id=1
 if not data is Dictionary or not data.get("cases") is Array:return
 paid_total=maxi(0,int(_number(data.get("paid"))))
 for row in data.cases:
  if not row is Dictionary or row.get("kind") not in TYPES:continue
  if not (row.get("fee") is float or row.get("fee") is int):continue
  var at=Vector3(_number(row.get("x"),INF),0.,_number(row.get("z"),INF))
  if not at.is_finite() or at.length()>5000.:continue
  var fee=clampi(int(_number(row.fee)),0,250)
  if fee==0:continue
  open_cases.append({"id":next_id,"kind":row.kind,"at":at,"fee":fee,"witness":true,"reported":true,
   "exchanged":row.get("exchanged")==true,"helped":row.get("helped")==true,"left":row.get("left")==true,"filed":row.get("filed")==true,
   "victim":null,"victim_id":str(row.get("victim","")),"day":int(_number(row.get("day"))),"driver":true,"age":0.,"injured":clampi(int(_number(row.get("injured"))),0,60)})
  next_id+=1
  if open_cases.size()>=16:break
 next_id=maxi(next_id,int(_number(data.get("next"),1)))

func _identity(g,victim):
 if not is_instance_valid(victim):return ""
 for a in g.households.visible:
  if a.get("m") and a.m.root==victim:return a.get("id","")
 if g.market_beat.working:
  if g.market_beat.people.porter.root==victim:return "market/porter"
  if g.market_beat.people.officer.root==victim:return POLICE
 return ""

func _seen(g,system,at,victim,art):
 var result=false
 var witnesses=0
 var driver=art.get_parent()
 var skip=[]
 if driver is CollisionObject3D:skip.append(driver.get_rid())
 if g.loan.active and g.loan.art==art and g.loan.blocker:skip.append(g.loan.blocker.get_rid())
 for group in [g.cast,g.presence.rows]:
  for m in group:
   var node=m.root
   if node==g.hero.root or node==victim or m.get("ride_active",false) or not node.is_visible_in_tree():continue
   var gap=at-node.global_position
   if gap.length_squared()>169. or absf(gap.y)>2.6:continue
   # A crash can turn heads behind the driver. Only a clear view counts.
   if gap.normalized().dot(-node.global_basis.z)<.08:
    if gap.length_squared()<25.:system.people.startle(g,node,at)
    continue
   var ray=PhysicsRayQueryParameters3D.create(node.global_position+Vector3.UP*1.45,at+Vector3.UP*1.1,1|2|4,skip)
   if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
   result=true
   system.people.startle(g,node,at)
   witnesses+=1
   if witnesses>=3:return true
 return result

func open(g,system,kind,at,speed,victim,art,driver,occupied=true,other_art=null):
 var seen=_seen(g,system,at,victim,art)
 var injury=kind=="Pedestrian"
 if injury and speed<system.people.FALL:
  if driver:g.message("Careful!   ·   Give people room to cross.",2.)
  return
 if not injury and speed<3.:return
 # An occupied vehicle, the cart driver or a struck person can complain.
 var known=seen or injury or kind=="Cart damage" or (kind=="Vehicle damage" and occupied)
 var fee=0
 if driver:fee=clampi(roundi(speed*.65)+(4 if injury else 0),2,18)
 var victim_id=_identity(g,victim)
 if driver and victim_id!="":g.social.remember(victim_id,"disrupted",g.day,g.mins)
 var c={"id":next_id,"kind":kind,"at":at,"age":0.,"fee":fee,"day":g.day,
  "victim":victim,"victim_id":victim_id,"driver":driver,"witness":known,"reported":false,"helped":false,"left":false,"filed":false}
 if kind=="Vehicle damage" and "inertia" in g:
  c.injured=0
  for cabin in [art,other_art]:
   if is_instance_valid(cabin):
    var status=g.inertia.condition(cabin)
    if status.remaining>0.:c.injured+=status.count
 next_id+=1
 if open_cases.size()>=16:
  # Consolidate old, unpaid compensation rather than forgiving it.
  var prior=open_cases.pop_front()
  if prior.id==assigned:system.station.recall(g);assigned=-1
  if prior.driver and prior.witness:
   for old in open_cases:
    if old.driver and old.witness:
     old.fee=mini(250,old.fee+prior.fee)
     break
 open_cases.append(c)
 if injury:
  g.message("You were hit   ·   A witness can report the driver." if victim==g.actor else "Injured pedestrian   ·   Stop and go over to help.",4.)
 elif c.get("injured",0)>0:
  var who="1 injured occupant" if c.injured==1 else "%d injured occupants"%c.injured
  g.message(who+("   ·   Stop and report the crash." if driver else "   ·   You can report the crash."),4.)
 elif driver and known:g.message(kind+"   ·   Stop to exchange details.",3.8)
 elif not driver:g.message("Road accident   ·   You can report it to the police.",3.)
 if (known and driver) or victim==g.actor:g.save_game()

func _finish(g,system,c):
 if assigned==c.id:
  system.station.recall(g)
  assigned=-1
 open_cases.erase(c)
 target={}
 option=""

func tick(g,system,dt):
 if open_cases.is_empty():return
 for i in range(open_cases.size()-1,-1,-1):
  var c=open_cases[i]
  c.age+=dt
  if is_instance_valid(c.victim) and system.people.active(c.victim):
   c.at=c.victim.global_position
  var dist=c.at.distance_squared_to(g.actor.position)
  if c.driver and c.witness and not c.left and not c.get("exchanged",false) and not c.helped and not c.filed and c.age>1. and dist>22.*22.:
   c.left=true
   c.fee+=6
   g.social.remember(POLICE,"disrupted",g.day,g.mins)
   g.message("Left the scene   ·   Report to Kadavu police station.",4.)
   g.save_game()
  if not c.reported and c.witness and c.age>=3.:
   c.reported=true
  if not c.reported and c.age>45.:
   _finish(g,system,c)
   continue
  if c.reported and not c.filed and assigned==-1 and system.station.phase=="station":
   assigned=c.id
   call_age=0.
   scene_age=0.
   system.station.dispatch(g,c.at)
   if dist<52.*52.:g.message("Incident reported   ·   The patrol is on its way.",3.2)
  if assigned==c.id:
   call_age+=dt
   if system.station.at_scene:
    if scene_age==0. and dist<32.*32.:g.message("Constable   ·   Come over and give your account.",4.)
    scene_age+=dt
   if scene_age>27. or call_age>125.:
    assigned=-1
    system.station.recall(g)
    c.filed=true
    if not c.driver:_finish(g,system,c)
    else:
     g.save_game()
     if dist<45.*45.:g.message("The constable filed a report. Visit Kadavu station.",3.2)
  if not c.driver and c.age>160.:_finish(g,system,c)

func prompt(g,system):
 if g.mode!="foot" or not g.board.is_empty():return false
 var point=g.actor.position
 option=""
 target={}
 if system.people.active(g.actor):
  g.prompt="Helping" if system.people.helper() else "Recovering"
  g.active=""
  return true
 for c in open_cases:
  if c.helped or not is_instance_valid(c.victim) or c.victim==g.actor:continue
  if system.people.can_help(c.victim) and c.victim.global_position.distance_to(point)<1.7:
   target=c
   option="help"
   break
 var desk=system.station
 if option=="" and point.distance_to(desk.desk)<2.32 and point.z>desk.entry.z-.26:
  option="desk"
 elif option=="" and desk.at_scene and point.distance_to(desk.officer.global_position)<2.55:
  option="officer"
 if option=="":
  for c in open_cases:
   if c.filed or c.helped or c.get("exchanged",false) or c.at.distance_to(point)>3.3:continue
   if not c.driver and c.reported:continue
   option="report"
   target=c
   break
 if option=="":return false
 g.active="Road incident"
 g.prompt={"desk":"Kadavu police   ·   Incident register","officer":"Speak to the constable","report":"Report the accident","help":"Help the injured pedestrian"}[option]
 return true

func use(g,system):
 if not prompt(g,system):return
 if option=="help":
  if system.people.help(g,target.victim):
   target.reported=true
   target.helped=true
   if "recovery" in system:system.recovery.assist(g,target.victim)
   if target.victim_id!="":g.social.remember(target.victim_id,"helped",g.day,g.mins)
   g.social.remember(POLICE,"helped",g.day,g.mins)
   if target.driver:target.fee=maxi(1,target.fee-3)
   g.finished("You helped them up and reported the accident.")
  return
 if option=="report":
  _report(g,target)
  return
 var row={}
 for c in open_cases:
  if c.id==assigned or (option=="desk" and row.is_empty() and (c.driver or not c.reported)):row=c
 if row.is_empty():
  if g.market_beat.owed>0:
   g.menu("Kadavu police   ·   Missing wages complaint",[["Return the money",g.market_beat._settle.bind(g,false)],["Leave",g.stay]])
  else:
   g.menu("Kadavu police   ·   No outstanding cases.\nThe market patrol is at the grain yard from 6 am to 6 pm.",[["Leave",g.stay]])
  return
 var heading="Kadavu police   ·   "+row.kind+"   ·   Day %d"%row.day
 if row.get("injured",0)>0:heading+="\nVehicle occupants injured   ·   %d"%row.injured
 if row.left:heading+="\nLeft the scene   ·   Rs 6 additional fine"
 elif row.helped:heading+="\nAssistance recorded"
 elif row.get("exchanged",false):heading+="\nDetails exchanged"
 elif not row.driver:heading+="\nWitness statement"
 if not row.driver:
  g.menu(heading,[["Give a statement",_statement.bind(g,system,row)],["Leave",g.stay]])
 else:
  g.menu(heading,[["Settle compensation   ·   Rs %d"%row.fee,_pay.bind(g,system,row)],["Leave",g.stay]])

func _report(g,row):
 row.reported=true
 row.witness=true
 row.exchanged=true
 g.finished("Details exchanged   ·   Speak to the constable or visit the station.")

func _pay(g,system,row):
 if not open_cases.has(row) or not row.driver:return
 var paid=mini(g.cash,row.fee)
 g.cash-=paid
 row.fee-=paid
 paid_total+=paid
 if row.fee>0:
  g.finished("Rs %d paid   ·   Rs %d outstanding."%[paid,row.fee])
  return
 _finish(g,system,row)
 g.finished("Rs %d paid   ·   Case closed."%paid)

func _statement(g,system,row):
 if not open_cases.has(row) or row.driver:return
 _finish(g,system,row)
 g.social.remember(POLICE,"helped",g.day,g.mins)
 g.finished("Statement recorded. Thank you for reporting it.")
