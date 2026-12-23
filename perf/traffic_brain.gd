extends "res://shared_traffic_brain.gd"

# Keep the per-step sweep in advance(). Spread the more costly forward
# planning passes for distant traffic without delaying scans near the player.
var mobile_phase=0
func scan(g,c,me:Hull,dir:Vector2,range0:float):
 super.scan(g,c,me,dir,range0)
 var lod=g.get("distance_lod")
 if not lod or not (lod.web or lod.phone or lod.safe):return
 if c.get("coach",false) or c==g.ride or c==g.hailed or c.has("bay") or c.next_scan<=0.:return
 if c.body.position.distance_squared_to(g.actor.position)<54.*54.:return
 if c.first_scan:
  mobile_phase=(mobile_phase+1)%4
  c.next_scan=minf(c.next_scan,.031+mobile_phase*.033)
 elif c.reason=="" and c.plan.is_empty() and c.rollback<=0.:
  c.next_scan=maxf(c.next_scan,.24)
