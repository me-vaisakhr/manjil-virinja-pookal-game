extends RefCounted
# Each incident has a single lifecycle. A witness may raise the alarm,
# a victim may complain, or a player who saw a crash can report it.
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
var last_payment={}

func snapshot():
 var rows=[]
 for c in open_cases:
  if not c.driver or (not c.witness and not c.reported):continue
  rows.append({"id":c.id,"kind":c.kind,"x":c.at.x,"z":c.at.z,"fee":c.fee,"witness":c.witness,"reported":c.reported,
   "occupied":c.get("occupied",true),"exchanged":c.get("exchanged",false),"helped":c.helped,"left":c.left,
   "filed":c.filed,"surrendered":c.get("surrendered",false),"victim":c.victim_id,"day":c.day,"injured":c.get("injured",0)})
 return {"next":next_id,"cases":rows,"paid":paid_total,"last_payment":last_payment.duplicate()}

static func _number(value,default_value=0.):
 if (value is int or value is float) and is_finite(value):return value
 return default_value

func restore(data):
 paid_total=0
 last_payment={}
 target={}
 option=""
 open_cases.clear()
 assigned=-1
 next_id=1
 if not data is Dictionary or not data.get("cases") is Array:return
 paid_total=maxi(0,int(_number(data.get("paid"))))
 var receipt=data.get("last_payment")
 if receipt is Dictionary:
  var amount=int(_number(receipt.get("amount")))
  var number=int(_number(receipt.get("id")))
  var count=int(_number(receipt.get("count")))
  if amount>0 and amount<=paid_total and number>0 and count>0 and count<=16:
   last_payment={"amount":amount,"id":number,"count":count,"closed":receipt.get("closed")==true}
 # Earlier saves had a release timer but no per-case custody flag.
 # Filed alone can also mean the constable finished a scene inspection.
 var after_release=_number(data.get("grace"))>0.
 var used={}
 for row in data.cases:
  if not row is Dictionary or row.get("kind") not in TYPES:continue
  if not (row.get("fee") is float or row.get("fee") is int):continue
  var at=Vector3(_number(row.get("x"),INF),0.,_number(row.get("z"),INF))
  if not at.is_finite() or at.length()>5000.:continue
  var fee=clampi(int(_number(row.fee)),0,250)
  if fee==0:continue
  var settled_custody=row.get("surrendered",after_release and row.get("filed")==true)==true
  # A paid report can leave a gap. Never renumber the reports that
  # remain or reuse the number on a receipt after loading a save.
  var id=int(_number(row.get("id")))
  if id<1 or id>=2147483647 or used.has(id):id=next_id
  used[id]=true
  open_cases.append({"id":id,"kind":row.kind,"at":at,"fee":fee,"witness":true,"reported":settled_custody or row.get("reported",true)!=false,
   "occupied":row.get("occupied",true)!=false,"exchanged":row.get("exchanged")==true,"helped":row.get("helped")==true,"left":row.get("left")==true,
   "filed":settled_custody or row.get("filed")==true,"surrendered":settled_custody,
   "victim":null,"victim_id":str(row.get("victim","")),"day":int(_number(row.get("day"))),"driver":true,"age":0.,"injured":clampi(int(_number(row.get("injured"))),0,60)})
  next_id=maxi(next_id,id+1)
  if open_cases.size()>=16:break
 next_id=maxi(next_id,clampi(int(_number(data.get("next"),1)),1,2147483647))

func surrender():
 # Resolve all known charges together, including a complaint still on
 # its way from a witness. Leave the compensation at the station.
 for c in open_cases:
  if not c.driver or not (c.reported or c.witness):continue
  c.reported=true
  c.filed=true
  c.surrendered=true
 assigned=-1
 call_age=0.
 scene_age=0.
 option=""
 target={}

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
 var attended=injury or kind=="Cart damage" or (kind=="Vehicle damage" and occupied)
 var known=seen or attended
 var fee=0
 if driver:fee=clampi(roundi(speed*.65)+(4 if injury else 0),2,18)
 var victim_id=_identity(g,victim)
 if driver and victim_id!="":g.social.remember(victim_id,"disrupted",g.day,g.mins)
 var c={"id":next_id,"kind":kind,"at":at,"age":0.,"fee":fee,"day":g.day,"occupied":attended,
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
 if injury and "aid" in system and g.get("ready_to_play"):system.aid.respond(g,system,c,speed)
 if injury:
  g.message("You were hit   ·   A witness can report the driver." if victim==g.actor else "Injured pedestrian   ·   Stop and go over to help.",4.)
 elif c.get("injured",0)>0:
  var who="1 injured occupant" if c.injured==1 else "%d injured occupants"%c.injured
  g.message(who+("   ·   Stop to exchange details." if driver else "   ·   You can report the crash."),4.)
 elif driver and known:g.message(kind+("   ·   Stop to exchange details." if c.occupied else "   ·   Leave your contact details."),3.8)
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
  if c.get("surrendered",false):continue
  c.age+=dt
  if not c.get("transport",false) and is_instance_valid(c.victim) and system.people.active(c.victim):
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
   if dist<52.*52.:
    var notice="Police received a complaint" if c.driver else "Incident reported"
    if c.get("statement",false):notice="A witness reported the crash"
    g.message(notice+"   ·   The patrol is on its way.",3.2)
  if assigned==c.id:
   call_age+=dt
   if system.station.at_scene:
    if scene_age==0. and dist<32.*32.:g.message("Constable   ·   Come over and give your account.",4.)
    scene_age+=dt
   if (scene_age>27. or call_age>125.) and not ("warrant" in system and system.warrant.pursuing):
    assigned=-1
    system.station.recall(g)
    c.filed=true
    if not c.driver:_finish(g,system,c)
    else:
     g.save_game()
     if dist<45.*45.:g.message("The constable filed a report. Visit Kadavu station.",3.2)
  if not c.driver and c.age>160.:_finish(g,system,c)

func _scene_action(c,system,point):
 if c.filed or c.at.distance_to(point)>3.3:return ""
 if not c.driver:return "" if c.reported else "report"
 if c.helped or c.get("exchanged",false):return ""
 # A fallen person needs aid first. After recovery, only offer to speak
 # to them if they're actually here, never at an empty crash marker.
 if c.kind=="Pedestrian":
  if c.get("transport",false) or not is_instance_valid(c.victim) or not c.victim.is_visible_in_tree():return ""
  if system.people.active(c.victim) or c.victim.global_position.distance_to(point)>2.3:return ""
 if c.kind=="Property damage" or not c.get("occupied",true):return "note"
 return "exchange"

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
  if c.get("surrendered",false) or c.helped or not is_instance_valid(c.victim) or c.victim==g.actor:continue
  if system.people.can_help(c.victim) and c.victim.global_position.distance_to(point)<1.7:
   target=c
   option="help"
   break
 var desk=system.station
 if option=="" and point.distance_to(desk.desk)<2.32 and point.z>desk.entry.z-.26:
  option="desk"
 elif option=="" and (desk.at_scene or ("warrant" in system and system.warrant.pursuing and desk.phase=="approach")) and point.distance_to(desk.officer.global_position)<2.55:
  option="officer"
 if option=="":
  for c in open_cases:
   var action=_scene_action(c,system,point)
   if action=="":continue
   option=action
   target=c
   if c.driver:break
 if option=="":return false
 g.active="Road incident"
 g.prompt={"desk":"Kadavu police   ·   Incident register","officer":"Speak to the constable",
  "report":"Report the accident","help":"Help the injured pedestrian",
  "exchange":"Exchange contact details","note":"Leave contact details"}[option]
 return true

func use(g,system):
 if not prompt(g,system):return
 if option=="help":
  if system.people.help(g,target.victim):
   target.helped=true
   if "recovery" in system:system.recovery.assist(g,target.victim)
   if target.victim_id!="":g.social.remember(target.victim_id,"helped",g.day,g.mins)
   g.social.remember(POLICE,"helped",g.day,g.mins)
   if target.driver:target.fee=maxi(1,target.fee-3)
   g.finished("You helped the injured pedestrian.")
  return
 if option in ["exchange","note"]:
  target.exchanged=true
  # A note lets the owner identify the driver and make a claim.
  # The player has not filed a police report.
  if option=="note":target.witness=true
  g.finished("Contact details left for the owner." if option=="note" else "Contact details exchanged.")
  return
 if option=="report":
  target.reported=true
  target.witness=true
  g.finished("Accident reported   ·   Speak to the constable or visit the station.")
  return
 var row={}
 for c in open_cases:
  if c.id==assigned or (option=="desk" and row.is_empty() and (c.driver or not c.reported)):row=c
 var bills=_reported()
 if option=="desk" and bills.size()>0 and not (row.get("driver",false) and row.reported):
  row=bills[0]
 if row.is_empty():
  if g.market_beat.owed>0:
   g.menu("Kadavu police   ·   Missing wages complaint",[["Return the money",g.market_beat._settle.bind(g,false)],["Leave",g.stay]])
  else:
   var note=_receipt_line() if not last_payment.is_empty() else "\nThe market patrol is at the grain yard from 6 am to 6 pm."
   g.menu("Kadavu police   ·   No outstanding cases."+note,[["Leave",g.stay]])
  return
 var heading=("Accident report  #%d\n" if row.reported else "Unreported accident  #%d\n")%row.id
 if row.day>0:heading+="Day %d  ·  "%row.day
 heading+="Pedestrian injury" if row.kind=="Pedestrian" else row.kind
 if row.get("injured",0)>0:heading+="  ·  %d injured"%row.injured
 if row.get("surrendered",false):heading+="  ·  Released"
 elif row.get("statement",false):heading+="  ·  Witness on file"
 elif row.helped:heading+="  ·  Assistance recorded"
 elif row.get("exchanged",false):heading+="  ·  Details exchanged"
 if not row.driver:
  g.menu(heading+"\nWitness statement",[["Give a statement",_statement.bind(g,system,row)],["Leave",g.stay]])
  return
 # The register applies payments to compensation first. Only the
 # unpaid part of the original leaving-the-scene fine can remain.
 var recipient={"Pedestrian":"the injured pedestrian","Vehicle damage":"the vehicle owner",
  "Property damage":"the property owner","Cart damage":"the cart owner"}[row.kind]
 var fine=mini(6,row.fee) if row.left else 0
 if row.fee>fine:heading+="\nCompensation for %s  ·  ₹%d"%[recipient,row.fee-fine]
 if fine:heading+="\nLeft the scene  ·  ₹%d fine due"%fine
 heading+="\nThis report ₹%d"%row.fee
 var total=_total(bills)
 if bills.size()>1:
  heading+="  ·  All %d reports ₹%d"%[bills.size(),total]
  var others=bills.filter(func(c):return c.id!=row.id)
  for c in others.slice(0,2):
   heading+="\nAlso open  #%d  ·  %s  ·  ₹%d"%[c.id,c.kind,c.fee]
  if others.size()>2:heading+="\n%d more reports  ·  ₹%d"%[others.size()-2,_total(others.slice(2))]
 if option=="desk":heading+=_receipt_line()
 heading+="\nWallet ₹%d"%g.cash if g.cash>0 else "\nWallet empty"
 var choices=[]
 if g.cash<=0:
  choices.append(["How to pay later",g.message.bind("Bring cash to the station. You can pay in parts.",4.)])
 else:
  var amount=mini(g.cash,row.fee)
  var label="Pay report #%d"%row.id if fine else "Pay compensation"
  label+="  ·  ₹%d"%amount
  if amount<row.fee:label="Pay ₹%d now  ·  ₹%d still due"%[amount,row.fee-amount]
  choices.append([label,_payment(g,system,[row],amount)])
 if option=="officer" and "warrant" in system and row.reported and not row.get("surrendered",false):
  choices.append(["Surrender to the constable",system.warrant.arrest.bind(g,system)])
 if option=="desk" and bills.size()>1 and g.cash>=total:
  choices.append(["Pay all %d reports  ·  ₹%d"%[bills.size(),total],_payment(g,system,bills,total)])
 choices.append(["Leave",g.stay])
 g.menu(heading,choices)

# Keep the desk total in sync with the HUD. Neither witness statements
# nor complaints in transit are part of a bulk payment.
func _reported():
 return open_cases.filter(func(c):return c.driver and c.reported and c.fee>0)

static func _total(rows):
 var total=0
 for c in rows:total+=c.fee
 return total

func _payment(g,system,rows,amount):
 var balances=rows.map(func(c):return c.fee)
 return _pay.bind(g,system,rows,balances,amount,option)

# Keep the last transaction visible on a return visit, even after the
# transient receipt has gone. Earlier saves only stored a lifetime total.
func _receipt_line():
 if last_payment.is_empty():return ""
 var record="Last payment ₹%d  ·  "%last_payment.amount
 if last_payment.count>1:record+="%d reports closed"%last_payment.count
 else:record+="#%d "%last_payment.id+("closed" if last_payment.closed else "part paid")
 return "\n"+record

func _pay(g,system,rows,balances,amount,where):
 # Check the entire quote before touching the wallet. A stale menu
 # must never apply its price to another report, even after a reload.
 if amount<=0 or amount>g.cash or not prompt(g,system) or option!=where:return
 if where=="officer" and assigned!=rows[0].id:return
 if rows.size()>1 and _reported().size()!=rows.size():return
 for i in rows.size():
  var c=rows[i]
  if c.fee!=balances[i] or not open_cases.any(func(entry):return is_same(entry,c)):return
 g.cash-=amount
 paid_total+=amount
 for c in rows:
  c.fee=c.fee-amount if rows.size()==1 else 0
  if c.fee==0:_finish(g,system,c)
 last_payment={"amount":amount,"id":rows[0].id,"count":rows.size(),"closed":rows[0].fee==0}
 var left=_reported()
 var receipt="Paid ₹%d  ·  "%amount
 if rows.size()>1:receipt+="Closed %d reports"%rows.size()
 elif rows[0].fee>0:receipt+="#%d balance ₹%d"%[rows[0].id,rows[0].fee]
 else:receipt+="#%d closed"%rows[0].id
 if rows[0].fee>0 and not rows[0].reported:receipt+="  ·  Pending claim"
 elif left.is_empty():receipt+="  ·  No reports due"
 elif left.size()==1:
  receipt+="  ·  1 report left"
  if rows[0].fee==0:receipt+=" (₹%d)"%_total(left)
 else:receipt+="  ·  %d reports left (₹%d)"%[left.size(),_total(left)]
 g.finished(receipt)

func _statement(g,system,row):
 if not open_cases.has(row) or row.driver:return
 _finish(g,system,row)
 g.social.remember(POLICE,"helped",g.day,g.mins)
 g.finished("Statement recorded. Thank you for reporting it.")
