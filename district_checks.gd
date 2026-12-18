extends RefCounted

static func run(g):
 var life=g.district_life
 var paths=[]
 var crossings={}
 var drivers=0
 for c in g.traffic:
  if c.lane<4:continue
  drivers+=1
  if c.path in paths:continue
  paths.append(c.path)
  for i in g.districts.size():
   var p=g.districts[i][1]
   var nearest=c.path.get_closest_point(Vector3(p.x,g.tyre_height(p.x,p.y),p.y))
   if Vector2(nearest.x,nearest.z).distance_to(p)<12.:crossings[i]=true
 g.check(paths.size()>=14 and drivers>=40 and crossings.size()==g.districts.size(),"through services cover all eight settlements")
 var dry=true
 var count=0
 for w in life.records:
  for i in ceili(w.length):
   var q=w.path.sample_baked(i)
   if g.road_distance(q.x,q.z)<3.68:dry=false
   if q.x>g.bank_at(q.z,true)-1. and q.x<g.bank_at(q.z,false)+1.:dry=false
   count+=1
 g.check(dry and count>3000 and life.records.size()>150,"rural paths stay out of the river and driving lanes")
 g.check(life.visits.size()>42,"residents reach actual compound openings and shops")
 var min0=g.mins
 var old=g.actor.position
 var initial=life.present.size()
 var before=g.cast.size()-initial
 var list=g.walker.size()-initial
 var original=_body_ids(life)
 var unique=original.size()==life.ACTORS.size()
 var rainy=g.raining
 var day=100
 var night=100
 var most=0
 var travel=true
 var dialogue=true
 var adults=true
 for after_dark in [false,true]:
  g.mins=1395. if after_dark else 940.
  g.raining=after_dark
  for i in range(1,g.districts.size()):
   var pos=g.districts[i][1]
   g.actor.position=Vector3(pos.x,g.surface_height(pos.x,pos.y),pos.y)
   life.tick(g,.04)
   unique=unique and _balanced(g,life,before,list,original)
   if after_dark:night=mini(night,life.present.size())
   else:day=mini(day,life.present.size())
   most=maxi(most,life.present.size())
   var origins={}
   for w in life.present:
    if after_dark and w.child:adults=false
    if not w.has("shade") or w.story.is_empty() or w not in g.walker or w.m not in g.cast:dialogue=false
    origins[w.m.root]=w.m.root.position
   for j in 20:life.tick(g,.05)
   var moved=0.
   for w in life.present:
    if not origins.has(w.m.root):continue
    var delta=w.m.root.position.distance_to(origins[w.m.root])
    if delta>1.9:travel=false
    moved+=delta
   if not after_dark and moved<1.:travel=false
 g.check(day>=6 and night>=1 and night<day and adults,"markets stay populated while schoolchildren head home in the evening")
 g.check(travel and dialogue,"walking neighbours can be greeted and carry rain gear in every settlement")
 g.mins=min0
 g.raining=rainy
 # Move the observer outside the district to release every resident.
 g.actor.position=Vector3(2400.,0.,2400.)
 life.tick(g,.03)
 g.check(life.present.is_empty() and life.pool.size()==life.ACTORS.size() and before==g.cast.size() and list==g.walker.size(),"all regional bodies return to the pool outside the district")
 g.actor.position=old
 life.tick(g,.03)
 print("Observer ",old," occupied before ",initial," after ",life.present.size()," free ",life.pool.size())
 g.check(unique and _balanced(g,life,before,list,original),"returning to Kadavu recycles every regional body without duplicates")
 print("DISTRICT ",drivers," drivers, ",paths.size()," services, ",life.records.size()," residents, ",life.visits.size()," frontages, ",count," path samples, min day ",day," min night ",night," active peak ",most)

static func _body_ids(life):
 var ids=[]
 for r in life.pool.values()+life.present:ids.append(r.m.root.get_instance_id())
 ids.sort()
 return ids

static func _balanced(g,life,base_cast,base_walk,original):
 var n=life.present.size()
 if base_cast+n!=g.cast.size() or base_walk+n!=g.walker.size():return false
 if _body_ids(life)!=original or life.ACTORS.size()!=n+life.pool.size():return false
 for w in life.present:
  if not w.active or w.slot in life.pool or g.cast.count(w.m)!=1 or g.walker.count(w)!=1:return false
 for w in life.pool.values():
  if w.m in g.cast or w.m.root.visible:return false
 return true
