extends RefCounted

# Check the actual surveyed bank strips in addition to the analytical
# curves used for placement. No centre point alone proves the veranda dry.
static func ground_gap(g,at,half):
 var s=g.survey
 var a=s.rows.bsearch(at.z-half.y)-1
 var b=s.rows.bsearch(at.z+half.y)
 var result=INF
 for i in range(a,b+1):
  result=minf(result,maxf(s.rims[0][i]-at.x-half.x,at.x-half.x-s.rims[1][i]))
 return result

static func run(g):
 g.check(g.house_sites.size()==18 and g.house_radii.size()==18,"village plan retains all 18 buildings")
 var narrow=INF
 var error=0.
 var moved=0
 var clear=true
 for i in g.house_sites.size():
  var p=g.house_sites[i]
  var half=g.house_radii[i]
  narrow=minf(narrow,ground_gap(g,p,half))
  var landing=p+Basis(Vector3.UP,g.VILLAGE_PLAN[i][2]*PI*.5).z*3.86
  narrow=minf(narrow,ground_gap(g,landing,Vector2(1.07,1.07)))
  for a in 19:
   for b in 19:
    var x=p.x+lerpf(-half.x,half.x,a/18.)
    var z=p.z+lerpf(-half.y,half.y,b/18.)
    error=maxf(error,absf(g.survey.at(x,z)-p.y))
  for j in i:
   var other=g.house_sites[j]
   var separation=half+g.house_radii[j]
   if absf(p.x-other.x)<separation.x and absf(p.z-other.z)<separation.y:clear=false
  var exit=g.relocate_legacy(p)
  if exit!=p:
   moved+=1
   if g.near_building(exit.x,exit.z,.4) or exit!=g.relocate_legacy(exit):clear=false
   if absf(exit.y-g.survey.at(exit.x,exit.z)-.07)>.06:clear=false
 g.check(narrow>3.,"all foundations, verandas and approach steps clear the actual banks")
 g.check(error<.08,"surveyed terrain supports the entire village floor with no breakthrough")
 g.check(clear and moved==g.MOVED_HOUSES.size(),"separate footprints relocate just the legacy saves inside rebuilt properties")
 g.check(g.bank_clearance(37,-43,4.45,3.4)<-3. and g.bank_clearance(18,-18,4.45,3.4)<-1.,"site audit rejects the former underwater house and bridge overlap")
 var count=0
 var distance=INF
 for collider in g.walls.get_children():
  if not collider is CollisionShape3D or not collider.shape is BoxShape3D:continue
  var size=collider.shape.size
  if absf(maxf(size.x,size.z)-8.45)>.001 or absf(minf(size.x,size.z)-6.39)>.001:continue
  count+=1
  var roof=Vector2(4.77,3.65) if size.x>size.z else Vector2(3.65,4.77)
  distance=minf(distance,ground_gap(g,collider.position,roof))
 g.check(count>100 and distance>1.,"outlying village roofs and walls keep the channel open")
 print("SHORELINE   village gap %.3f m, largest floor error %.3f m, %d outer plots, gap %.3f m"%[narrow,error,count,distance])
