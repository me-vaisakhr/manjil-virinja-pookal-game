extends RefCounted
# A laden trip from the grain stand, across Kadavu bridge, via the school
# and the south road and back to the market. All distances are metres.
# The steering frame is -Z forward. Bank and slope come from the tyre bed.
const U=Vector3.UP
const BAY=3.
var line=Curve3D.new()
var length=0.
var stops=[]
var turns=[]

func _point(x,z):
 var p=Vector3(x,0.,z)
 if line.point_count and line.get_point_position(line.point_count-1).distance_squared_to(p)<.000001:return
 line.add_point(p)

func _bend(a,b,c):
 var start=line.get_point_position(line.point_count-1)
 for j in range(1,37):
  var p=Vector2(start.x,start.z).bezier_interpolate(a,b,c,j/36.)
  _point(p.x,p.y)

func _turn(centre,heading,radius,hand=1.):
 var side=Vector2(heading.y,-heading.x)*hand
 turns.append(line.get_baked_length())
 for j in range(49):
  var a=PI*j/48.
  var p=centre+radius*(heading*sin(a)+side*cos(a))
  _point(p.x,p.y)
 turns.append(line.get_baked_length())

func _stop(label):
 stops.append([line.get_baked_length(),label])

func _road(g,z,d):
 # Smooth the school and home bends across the wheelbase.
 var x=(g.road(z-3.)+2.*g.road(z)+g.road(z+3.))*.25
 var lane=lerpf(1.63,BAY,smoothstep(40.,49.,absf(z)))
 _point(x+d*lane,z)

func build(g):
 if length>0.:return
 line.bake_interval=.25
 # Exit the stand facing west, cross the apron and join the left lane.
 _point(-57.,-3.45)
 _turn(Vector2(-57.,-8.),Vector2.LEFT,4.55)
 for j in range(-113,131):
  var x=j*.5
  _point(x,g.path_z(x)-lerpf(1.55,BAY,smoothstep(56.,65.,x)))
 _turn(Vector2(65.,g.path_z(65.)),Vector2.RIGHT,BAY)
 _stop("East bank")
 for j in range(129,15,-1):
  var x=j*.5
  _point(x,g.path_z(x)+lerpf(1.55,BAY,smoothstep(56.,65.,x)))
 _bend(Vector2(2.05,-9.35),Vector2(-2.06,-12.2),Vector2(g.road(-19.)-1.63,-19.))
 for j in range(-39,-99,-1):_road(g,j*.5,-1.)
 _turn(Vector2(g.road(-49.),-49.),Vector2.UP,BAY)
 _stop("School road")
 for j in range(-97,99):_road(g,j*.5,1.)
 _turn(Vector2(g.road(49.),49.),Vector2.DOWN,BAY)
 _stop("Kadavu South")
 for j in range(97,-6,-1):_road(g,j*.5,-1.)
 _bend(Vector2(-2.17,-7.5),Vector2(-4.6,-9.67),Vector2(-9.,g.path_z(-9.)+1.55))
 for j in range(-19,-119,-1):
  var x=j*.5
  _point(x,g.path_z(x)+1.55)
 _turn(Vector2(-59.25,-3.45),Vector2.LEFT,6.,-1.)
 length=line.get_baked_length()

func _sample(s):
 return line.sample_baked(clampf(s,0.,length),true)

func pose(g,s):
 var p=_sample(s)
 var d=(_sample(s+.65)-_sample(s-.65)).normalized()
 var side=d.cross(U)
 var fore=p+1.34*d
 var aft=p-1.52*d
 var y1=g.tyre_height(fore.x,fore.z)
 var left=aft-.814*side
 var right=aft+.814*side
 var yl=g.tyre_height(left.x,left.z)
 var yr=g.tyre_height(right.x,right.z)
 var y2=(yl+yr)*.5
 p.y=lerpf(y2,y1,1.52/2.86)
 d.y=(y1-y2)/2.86
 side.y=(yr-yl)/1.628
 return Transform3D(Basis.looking_at(d,side.cross(d).normalized()),p)

func turning(s):
 for i in range(0,turns.size(),2):
  if s>=turns[i]-2. and s<=turns[i+1]+1.:return true
 return false
