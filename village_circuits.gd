extends RefCounted
# Each service uses a continuous circuit. The sampled stops on a straight
# section belong to the same lane as the centre of the opposing return.
static func circuit(world,idx:int,coach=false,outer_trip=false):
 var path=Curve3D.new()
 path.bake_interval=.34
 var turns=[]
 var wide=1.46 if coach else (1.55 if idx<2 else 1.66)
 var east=idx<2
 var bay=2.7
 var high=65. if east else 49.
 var low=-44. if east else -49.
 # The market and east-bank riders continue past the bridge and bazaar.
 # Keep the original routes for service starts and the school shuttle.
 if outer_trip and east:
  high=150.
  low=-150.
 var start=[-34.,58.,-49.,48.][idx]
 var sign0=1 if idx%2==0 else -1
 var h=.034 if coach else .49
 for j in 3:
  var s=sign0 if j!=1 else -sign0
  var a=start if j==0 else (low if s>0 else high)
  var b=start if j==2 else (high if s>0 else low)
  for k in roundi(absf(a-b)*2.):
   var t=a+.5*k*s
   var apron=minf(high-t,t-low)
   var offset=lerpf(bay,wide,smoothstep(0.,8.8,apron))
   var r=world.path_z(t)-s*offset if east else world.road(t)+s*offset
   # Large front and rear overhangs cut across the tight centre line.
   # Blend the crossfall into a longer lane tangent through both kinks.
   if not east:
    var outer=smoothstep(14.,25.,absf(t))*(1.-smoothstep(35.,43.,absf(t)))
    var curve=(world.road(t-6.)+world.road(t)+world.road(t+6.))/3.
    var bay_width=1.94 if s<0 else 1.66
    # Shift both carriageways as a pair by the school, leaving the
    # pedestrian verge and the oncoming bus envelope clear on the bend.
    if t<0.:
     outer=smoothstep(12.,22.,-t)*(1.-smoothstep(32.,44.,-t))
     bay_width=2.18-.50*smoothstep(30.,41.,-t) if s<0 else 1.06+.53*smoothstep(30.,40.,-t)
    r=lerpf(r,curve+s*bay_width,outer)
   add(world,path,Vector2(t,r) if east else Vector2(r,t),h)
  if j==2:break
  var mid=world.path_z(b) if east else world.road(b)
  if not coach:
   # Only two-wheelers make local U-turns. The old bus apron crossed
   # the through lanes twice and fed riders back in beside other cars.
   var centre=Vector2(b,mid) if east else Vector2(mid,b)
   var forward=(Vector2.RIGHT if east else Vector2.DOWN)*s
   var side=Vector2(forward.y,-forward.x)
   for i in 48:
    var angle=PI*i/48.
    add(world,path,centre+bay*(forward*sin(angle)+side*cos(angle)),h)
    if i==0:turns.append({"d":path.get_baked_length(),"centre":centre,"forward":forward,"radius":bay})
   continue
  var arc=[]
  # Two opposing arcs fan one lane out, then the continuous terminal
  # semicircle. Its minimum rear-axle radius is 8.35 m.
  var radius=8.35
  var phi=acos(bay/radius)
  var reach=2.*radius*sin(phi)
  var out=bay-2.*radius
  for i in 36:arc.append(Vector2(bay,reach*i/36.))
  for i in 65:
   var phase=PI*i/64.
   arc.append(Vector2(bay+radius*(cos(phase)-1.),reach+radius*sin(phase)))
  for i in range(1,33):
   var phase=phi*i/32.
   arc.append(Vector2(out+radius*(1.-cos(phase)),reach-radius*sin(phase)))
  for i in range(1,33):
   var phase=phi*(32-i)/32.
   arc.append(Vector2(-bay-radius*(1.-cos(phase)),radius*sin(phase)))
  if s<0:arc.reverse()
  for i in arc.size()-1:
   var r=arc[i]
   var p=Vector2(b+s*r.y,mid-r.x) if east else Vector2(mid+r.x,b+s*r.y)
   add(world,path,p,h)
 var end=path.get_point_position(0)
 if path.get_point_position(path.point_count-1).distance_to(end)>.001:path.add_point(end)
 path.set_meta("turns",turns)
 return path

static func add(world,path,p,h):
 path.add_point(Vector3(p.x,world.surface_height(p.x,p.y)+h,p.y))
