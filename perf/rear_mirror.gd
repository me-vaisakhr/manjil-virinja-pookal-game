extends "res://original_rear_mirror.gd"

# Avoid stacking a new driver view, render-target allocation, shader setup
# and the first rear-camera pass on one mobile frame.
var chase_time=0.
var previous_cabin=false
var last_stage=-1
func tick(g,dt):
 var lod=g.distance_lod
 if not (lod.get("phone") or lod.get("safe")):
  super.tick(g,dt)
  return
 var art=_vehicle(g)
 if art!=vehicle:chase_time=0.
 _select(art)
 var changed=previous_cabin!=g.travel_view
 previous_cabin=g.travel_view
 if not art or not FIT.has(key) or g.loan.detail!=0:
  _disable()
  return
 var wanted=g.travel_view if requested<0 else requested==1
 if not wanted:_disable()
 var frame=Engine.get_frames_drawn()
 # A second physics step can take place before the first draw.
 if frame==last_stage:return
 if changed:
  last_stage=frame
  return
 # Prepare after settling into chase view. Neither camera renders while
 # hidden. Entering the cabin immediately follows the same staged path.
 chase_time+=dt
 if not wanted and chase_time<.30:return
 if views.is_empty():
  _build(g)
  last_stage=frame
  return
 if lenses.is_empty():
  _bind()
  last_stage=frame
  return
 if not wanted:return
 # When late, cull the far background in the small rear feeds only.
 var tier=lod.get("tier")
 var distance=32. if tier==2 else (42. if tier==1 else 57.)
 if cameras[0].far!=distance:
  for camera in cameras:camera.far=distance
 if enabled and ready==BOTH and (tier==2 or lod.average>.04):dt*=.68
 super.tick(g,dt)
