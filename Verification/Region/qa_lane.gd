extends "./qa_npc.gd"
const Contact=preload("res://wheel_contact.gd")
const Traffic=preload("res://traffic_brain.gd")
func go():
 setup()
 var lookup=Contact.new()
 lookup.g=g
 lookup._map()
 var tests=0
 for c in [g.traffic_brain.coach]+g.traffic:
  var p=c.path
  var length=p.get_baked_length()
  var e=Envelope[c.model]
  var offset=.5*(e.z-e.y)*(-1. if c.get("coach",false) else 1.)
  var step=.25 if c.lane<4 else .6
  var failures_here={}
  var lane=c.duplicate(false)
  lane.plan={}
  for i in ceili(length/step):
   tests+=1
   var t=Traffic.pose(lane,i*step)
   var side=Traffic.axis(t)
   var z=Vector2(-side.y,side.x)
   var pos=_point(t.origin)+z*offset
   var key=Vector2i(floori(pos.x*.125),floori(pos.y*.125))
   var f=[c.model,pos,z,e.x,.5*(e.z+e.y)]
   for wall in lookup.districts.get(key,[]):
    if wall[3] and wall[3].disabled:continue
    var impact=depth(f,[wall[2],wall[0],Vector2.DOWN,wall[1].x,wall[1].y])
    if impact<.001:continue
    var defect=wall[2]+str(wall[0])
    if not failures_here.has(defect):failures_here[defect]=[0.,0.,0]
    var meta=failures_here[defect]
    if impact>meta[0]:
     meta[0]=impact
     meta[1]=pos
    meta[2]+=1
  if not failures_here.is_empty():
   print("STATIC ",c.model," lane ",c.lane," ",failures_here)
   failures+=failures_here.size()
 print("STATIC QA sampled ",tests," positions, ",failures," faults")
 lookup.g=null
 g.free()
 quit(1 if failures else 0)
