extends RefCounted
# Rigid-foot contact on the local ground tangent. +X pitch lifts the toes.
# In this cross-section a point is (z, -y) in metres from the ankle.
# Ordered toe to heel, only the vertices on the lower convex hull matter.
class SoleCurve:
 var boundary=PackedFloat64Array()
 var points=PackedVector2Array()
 var offset=PackedFloat64Array()

 func _init(contour:PackedVector2Array):
  points=contour
  var bias=0.
  offset.append(bias)
  for i in range(1,points.size()):
   var delta=points[i]-points[i-1]
   var angle=atan2(-delta.y,delta.x)
   boundary.append(angle)
   # Integrate height with respect to pitch. At each change of contact
   # the world-space position of the newly planted vertex stays continuous.
   bias+=delta.x*cos(angle)-delta.y*sin(angle)
   offset.append(bias)
  var flat=boundary.bsearch(0.)
  var origin=offset[flat]-points[flat].x
  for i in offset.size():offset[i]-=origin

 func sample(angle:float)->Vector2:
  var i=boundary.bsearch(angle)
  var point=points[i]
  var c=cos(angle)
  var s=sin(angle)
  return Vector2(point.y*c+point.x*s,offset[i]+point.y*s-point.x*c)

static func _bare()->SoleCurve:
 # The big toe is a seven-band oval. Heel and ball come from the
 # plantar rows in anatomy.bare_foot. Width and arch vary off-axis.
 var points=PackedVector2Array()
 for i in [3,2,1]:
  var a=PI*i/7.
  points.append(Vector2(-.155-.025*sin(a),.0425+.0125*cos(a)))
 points.append_array(PackedVector2Array([Vector2(-.124,.060),Vector2(-.110,.061),
  Vector2(.028,.061),Vector2(.045,.058),Vector2(.056,.049),Vector2(.060,.039)]))
 return SoleCurve.new(points)

static func _shod()->SoleCurve:
 # Chappals, sandals and lace-ups share the two nine-band soles in
 # cast.cobble. Include the slightly longer upper lip at extreme pitch.
 var points=PackedVector2Array()
 for side in [-1.,1.]:
  if side<0.:points.append(Vector2(-.051-.1365*sin(4.*PI/9.),.029+.018*cos(4.*PI/9.)))
  for i in (range(4,0,-1) if side<0. else range(5)):
   var a=PI*i/9.
   points.append(Vector2(-.051+side*.136*sin(a),.035+.026*cos(a)))
  if side>0.:points.append(Vector2(-.051+.1365*sin(4.*PI/9.),.029+.018*cos(4.*PI/9.)))
 return SoleCurve.new(points)

static var bare=_bare()
static var shod=_shod()

# Returns ankle height and signed local +Z travel from flat, before
# character scaling. For slopes pass the pitch relative to the surface.
static func sample(p,angle:float)->Vector2:
 return (bare if p.footwear==2 else shod).sample(angle)

static func support(p,angle:float)->float:
 return sample(p,angle).x

static func roll(p,angle:float)->float:
 return sample(p,angle).y
