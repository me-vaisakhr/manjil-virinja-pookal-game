extends RefCounted
# Field plan in metres. The central strip stays open for the road and
# both coach lay-bys. The river turns sharply after the last eastern bed.
const WIDTH=.16
const TOE=.39
const RIDGE=.125
const BEDS=[
 Rect2(-49.6,-76.6,12.1,12.4),Rect2(-36.5,-76.6,12.1,12.4),
 Rect2(-49.6,-63.1,12.1,12.4),Rect2(-36.5,-63.1,12.1,12.4),
 Rect2(9.5,-76.6,9.6,12.4),Rect2(9.5,-63.1,9.6,12.4),
 Rect2(-49.6,50.7,12.1,12.4),Rect2(-36.5,50.7,12.1,12.4),
 Rect2(-49.6,64.2,12.1,12.4),Rect2(-36.5,64.2,12.1,12.4),
 Rect2(9.5,50.7,9.6,12.4)]

static func bund(x:float,z:float)->float:
 # Horizontal distance to the perimeter, including mitred corners.
 var p=Vector2(x,z)
 for bed in BEDS:
  if not bed.grow(TOE).has_point(p):continue
  var gap=(p-bed.get_center()).abs()-bed.size*.5
  var d=absf(maxf(gap.x,gap.y))
  return RIDGE*clampf((TOE-d)/(TOE-WIDTH),0.,1.)
 return 0.
