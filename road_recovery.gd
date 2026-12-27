extends RefCounted
# Road incidents end in seconds. Convalescence uses village minutes and
# stable identities, independent of repairs, police cases and streamed rigs.
const PLAYER="player"
const MAX_RECORDS=96
const HOURS=[0.,12.,36.,72.]
const LABEL=["","Bruised","Sprain","Heavy bruising"]
const WELL={"severity":"","hours":0,"strength":0.,"pace":1.,"sprint":true}
var records={}
var models={}
var drivers={}
var pooled={}
var next_bind=0.

static func _time(g):
 return 1440.*g.day+g.mins

static func _valid(n):
 return (n is int or n is float) and is_finite(n)

func snapshot():
 return records.duplicate(true)

func restore(data):
 _unbind()
 records.clear()
 next_bind=0.
 if not data is Dictionary:return
 for id in data:
  var row=data[id]
  if not id is String or id=="" or id.length()>128 or not row is Dictionary:continue
  if not _valid(row.get("grade")) or not _valid(row.get("start")) or not _valid(row.get("end")):continue
  var grade=int(row.grade)
  if grade<1 or grade>3 or row.start<0. or row.end<=row.start or row.end-row.start>HOURS[grade]*60.+.01:continue
  records[id]={"grade":grade,"start":row.start,"end":row.end,"aided":row.get("aided")==true}
  if records.size()>=MAX_RECORDS:break

func _condition(g,id):
 var row=records.get(id)
 if not row:return WELL
 var left=row.end-_time(g)
 if left<=0.:return WELL
 var strength=[0.,.33,.69,1.][row.grade]*smoothstep(0.,.93,left/(row.end-row.start))
 return {"severity":LABEL[row.grade],"hours":ceili(left/60.),"strength":strength,
  "pace":1.-.42*strength,"sprint":strength<.42}

func player(g):
 return _condition(g,PLAYER)

func status(g,node):
 if records.is_empty() or not is_instance_valid(node):return WELL
 if node==g.actor or node==g.hero.root:return player(g)
 for id in models:
  if models[id].root==node:return _condition(g,id)
 for id in drivers:
  var c=drivers[id]
  if c.body==node or c.get("art")==node:return _condition(g,id)
 return WELL

func _record(g,id,speed,exposed):
 if not is_finite(speed):return
 # These are game difficulty thresholds. Cabin speed is mass-adjusted
 # delta-v. An unprotected walker or rider has a lower injury threshold.
 var limits=Vector3(3.7,6.5,10.) if exposed else Vector3(6.,9.,12.5)
 if speed<limits.x:return
 var grade=3 if speed>=limits.z else (2 if speed>=limits.y else 1)
 var now=_time(g)
 var end=now+HOURS[grade]*60.
 if records.has(id) and records[id].end>end:return
 if not records.has(id) and records.size()>=MAX_RECORDS:
  var first=""
  for key in records:
   if key!=PLAYER and (first=="" or records[key].end<records[first].end):first=key
  records.erase(first)
 records[id]={"grade":grade,"start":now,"end":end,"aided":false}
 next_bind=0.

# Resolve only visible actors, with no Node references in the save. A pupil
# uses the same identity in class, on the road and at home.
func _nearby(g):
 var known={g.hero.root:PLAYER}
 var beat=g.market_beat
 if beat.working:
  known[beat.people.porter.root]="market/porter"
  known[beat.people.officer.root]="market/constable"
 if g.incidents.station.officer:known[g.incidents.station.officer]="station/constable"
 for a in g.households.visible:
  if a.m:known[a.m.root]=a.id
 if g.school.nearby:
  for i in g.school.people.people.size():
   var m=g.school.people.people[i]
   if m:known[m.root]="school/%d"%i
 for w in g.walker:
  if w.get("m"):known[w.m.root]=w.get("social_id","walker/"+w.who)
 for r in g.passengers.riders+g.passengers.calls:
  if r.get("m"):known[r.m.root]="passenger/"+r.who
 for r in g.auto_stand.arrivals:known[r.m.root]="auto/"+r.who
 for i in g.river_visits.visitors.size():known[g.river_visits.visitors[i].m.root]="river/%d"%i
 for i in range(1,mini(7,g.cast.size())):known[g.cast[i].root]="staff/%d"%i
 if g.post.rounds.m:known[g.post.rounds.m.root]="post/carrier"
 for i in g.shuttle.riders.size():
  var r=g.shuttle.riders[i]
  if r.m:known[r.m.root]="ferry/%d"%i
 return known

func hit_walker(g,node,speed):
 if speed<3.7 or not g.get("ready_to_play"):return
 var id=PLAYER if node==g.actor else _nearby(g).get(node,"")
 if id=="":return
 _record(g,id,speed,true)
 _bind(g)

func assist(g,node):
 for id in models:
  if models[id].root!=node:continue
  var r=records.get(id)
  if r and not r.aided and r.end>_time(g):
   r.aided=true
   r.end-=.2*(r.end-_time(g))
  return

static func _crew(c):
 if c.get("coach",false):return "crew/coach"
 if c.get("model")=="jeep":return "station/constable"
 return "crew/%s/%s/%s"%[c.get("driver","commuter"),c.get("model","jeep"),c.get("lane",0)]

static func _player_on(g,art):
 match g.mode:
  "drive":return g.loan.art==art
  "jeep":return g.jeep_art==art
  "ride":return g.ride and g.ride.art==art
  "bus":return g.bus_art==art
  "moto":return g.riding.active and g.riding.active.art==art
  "bike":return art.get_parent()==g.bicycle
 return false

func hit_vehicle(g,art,speed,car=null):
 if not g.get("ready_to_play") or not is_instance_valid(art) or speed<3.7:return
 var exposed=art.get_meta("fleet_key","") in ["scooter","bullet","bike"]
 var player_on=_player_on(g,art)
 if player_on:_record(g,PLAYER,speed,exposed)
 # Live passengers retain their own injury after they alight. Never
 # transfer a borrowed vehicle's driver's condition to the next driver.
 var hurt=g.inertia.sample(art).get("hurt",{})
 if hurt:
  if car and (not player_on or g.mode in ["ride","bus"]):
   _record(g,_crew(car),speed,exposed)
  if hurt.riders:
   var known=_nearby(g)
   for key in hurt.riders:
    if not is_instance_id_valid(key):continue
    var id=known.get(instance_from_id(key),"")
    if id!="" and id!=PLAYER:_record(g,id,speed,exposed)
 _bind(g)

func _unbind():
 for m in models.values():m.erase("recovery_pace")
 for c in drivers.values():
  c.erase("recovery_pace")
  if is_instance_valid(c.get("art")):c.art.remove_meta(&"crew_strain")
 models.clear()
 drivers.clear()
 pooled.clear()

func _bind(g):
 _unbind()
 next_bind=.35
 if records.is_empty():return
 if records.has(PLAYER):models[PLAYER]=g.hero
 if records.size()==models.size():return
 var known=_nearby(g)
 for node in known:
  var id=known[node]
  if id==PLAYER or not records.has(id) or not is_instance_valid(node) or not node.is_visible_in_tree():continue
  var m=g.incidents.people._model(g,node)
  if m:
   models[id]=m
   m.recovery_pace=_condition(g,id).pace
 for w in g.walker:
  if w.has("social_id") and models.has(w.social_id):pooled[w.social_id]=w
 for list in [g.traffic,g.traffic_brain.commuters,[g.traffic_brain.coach,g.incidents.station.car]]:
  for car in list:
   if not car:continue
   var id=_crew(car)
   if not records.has(id):continue
   drivers[id]=car
   var strength=_condition(g,id).strength
   car.recovery_pace=1.-.38*strength
   if is_instance_valid(car.get("art")) and not car.get("borrowed",false):car.art.set_meta(&"crew_strain",strength)

func tick(g,people,dt):
 if records.is_empty():return
 next_bind-=dt
 var now=_time(g)
 for id in records.keys():
  var r=records[id]
  if now>=r.end or now<r.start:
   records.erase(id)
   if id==PLAYER and now>=r.end:g.message("Recovered   ·   Back to full pace.",3.)
   next_bind=0.
 # Regional walkers trade rigs when they leave the streaming radius.
 # A recycled body must never inherit the previous actor's injury.
 for id in pooled:
  if not pooled[id].get("m") or pooled[id].m.root!=models[id].root:next_bind=0.
 if next_bind<=0.:_bind(g)
 for id in models:
  var m=models[id]
  if not is_instance_valid(m.root) or not m.root.is_visible_in_tree() or people.reactions.has(m.root.get_instance_id()):continue
  if id==PLAYER:
   if g.mode!="foot" or g.board or g.hand_anim>0. or g.swimming.wet or g.swimming.air>0.:continue
   if g.switches.homes.motion or g.well.busy or g.cafe.locked() or g.sand.busy() or g.chaya.active:continue
   if g.tea or g.call_gesture>0. or g.fauna.handling or g.paddy.action or g.groves.busy() or g.glance.weight>.01:continue
   if m.has("umbrella") and m.umbrella.node.visible:continue
  if m.get("ride_active",false) or m.get("work_count",0)>0 or m.get("holding_cup",false) or m.get("lap_mix",0.)>.01:continue
  var strength=_condition(g,id).strength
  # A stopped passenger still favours the sore side. Keep the signal
  # readable at street distance, fading with the same saved injury.
  _guard(g,people,m,strength if id==PLAYER else minf(1.,strength*1.65))

# A weighted step and a protective hand over the ribs. Pivot around the
# pelvis, undo the tilt on both legs and leave the planted feet untouched.
func _guard(g,p,m,w):
 if w<.01:return
 var step=.5+.5*cos(TAU*m.get("phase",0.))
 var shift=m.get("stride",0.)*step
 var canopy=m.umbrella.node if m.has("umbrella") and m.umbrella.node.visible else null
 var wrist=m.root.to_local(m.hands[1].global_position) if canopy else Vector3.ZERO
 var t=g.game_time
 var rest=m.body.transform
 var tilt=Basis(Vector3.RIGHT,-w*(.15+.059*shift+.009*sin(t*3.1)))*Basis(Vector3.BACK,w*(.046+.063*shift))
 var hip=Vector3.UP*.79
 var next=tilt*rest.basis
 p._joint(m.body,Transform3D(next,rest*hip-next*hip),1.)
 for leg in m.legs:p._joint(leg,m.body.transform.affine_inverse()*rest*leg.transform,1.)
 p._turn(m.head,Vector3(-.15+.036*sin(t*2.6),.12,-.09),w)
 p._expression(m,.25+.18*shift,.12,w)
 # The umbrella shaft is under the rig root. Follow the gripping wrist
 # through the torso tilt, leaving the other arm free to protect the ribs.
 var hand=0 if canopy else 1
 if canopy:
  var pose=canopy.transform
  pose.origin+=m.root.to_local(m.hands[1].global_position)-wrist
  p._joint(canopy,pose,1.)
 var bones=[m.arms[hand],m.fore[hand],m.hands[hand]]
 var old=[bones[0].transform,bones[1].transform,bones[2].transform]
 # Walking and clothing layers can leave tiny residual scale on the
 # wrist. Grasp interpolates rotations only. The saved transform above
 # restores the authored wrist scale as soon as this overlay clears.
 bones[2].basis=bones[2].basis.orthonormalized()
 g.grasp(m,hand,m.body.to_global(Vector3(.07 if canopy else -.07,1.07+.012*sin(t*3.1),-.218)),smoothstep(0.,.66,w))
 for i in 3:p.joints.append([bones[i],old[i],bones[i].transform])
 if m.get("has_wrap",false):
  p.garments.append([m,m.lap_mix,g])
  g.finish_clothes(m)
