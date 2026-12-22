extends RefCounted
# Field plan in metres. The central strip stays open for the road and
# both coach lay-bys. The river turns sharply after the last eastern bed.
const WIDTH=.16
const TOE=.39
const RIDGE=.125
const WORK_SETBACK=.80
const WORK_X=[6.,9.,12.,15.,18.]
const VILLAGE_BEDS=[
 Rect2(5.24,2.1,7.12,8.7),Rect2(12.94,2.1,7.12,8.7),
 Rect2(5.24,13.2,7.12,8.7),Rect2(12.94,13.2,7.12,8.7)]
const BEDS=[
 Rect2(-77.6,-76.6,12.1,12.4),Rect2(-64.5,-76.6,12.1,12.4),
 Rect2(-77.6,-63.1,12.1,12.4),Rect2(-64.5,-63.1,12.1,12.4),
 Rect2(9.5,-76.6,9.6,12.4),Rect2(9.5,-63.1,9.6,12.4),
 Rect2(-49.6,50.7,12.1,12.4),Rect2(-36.5,50.7,12.1,12.4),
 Rect2(-49.6,64.2,12.1,12.4),Rect2(-36.5,64.2,12.1,12.4),
 Rect2(9.5,50.7,9.6,12.4)]

static func work_z(north:bool)->float:
 return VILLAGE_BEDS[0].position.y-WORK_SETBACK if north else VILLAGE_BEDS[2].end.y+WORK_SETBACK

static func bund(x:float,z:float)->float:
 # Horizontal distance to the perimeter, including mitred corners.
 var p=Vector2(x,z)
 for bed in (VILLAGE_BEDS if absf(z)<25. else BEDS):
  if not bed.grow(TOE).has_point(p):continue
  var gap=(p-bed.get_center()).abs()-bed.size*.5
  var d=absf(maxf(gap.x,gap.y))
  return RIDGE*clampf((TOE-d)/(TOE-WIDTH),0.,1.)
 return 0.

# Mitred strips meet at the corners. The worn centre stays level while
# the two shoulders wander a little, with damp clay at the waterline.
static func bank(b,r,faces):
 var rng=RandomNumberGenerator.new()
 rng.seed=roundi(r.position.x*4167.+r.position.y*179.)
 var c=r.get_center()
 var corners=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
 for k in 4:
  var a=corners[k]
  var z=corners[(k+1)%4]
  var count=ceili((r.size.x if k%2==0 else r.size.y)/.43)
  var prev=[]
  for j in count+1:
   var t=float(j)/count
   var dir=a.lerp(z,t)
   var sway=(.059*sin(t*11.+k)+rng.randf_range(-.034,.034))*sin(PI*t)
   var row=[]
   for d in [-TOE,-WIDTH,-.085,.085,WIDTH,TOE]:
    var p=c+dir*(r.size*.5+Vector2.ONE*(d+sway))
    var y=0. if absf(d)>.2 else RIDGE
    if absf(d)<.1:y-=.012*sin(PI*t)
    row.append(Vector3(p.x,y,p.y))
   if j>0:
    var dry=rng.randf_range(.81,1.11)
    var turf=Color("53612c").lerp(Color("91713e"),rng.randf())
    for n in 5:
     var shade=[Color("624629"),turf,Color("946439"),turf,Color("75542f")][n]
     b.face(prev[n],row[n],row[n+1],prev[n+1],shade*dry)
    for n in [0,1,4]:
     var end=4 if n==1 else n+1
     faces.append_array(PackedVector3Array([prev[n],row[end],row[n],prev[n],prev[end],row[end]]))
    for n in [1,4]:
     if rng.randf()>.61:continue
     var root=row[n].lerp(prev[n],rng.randf())
     for blade in 4:
      var rad=Vector3(cos(blade*2.),0,sin(blade*2.))
      var w=Vector3(-rad.z,0,rad.x)*.013
      var tip=root+rad*.07+Vector3.UP*rng.randf_range(.054,.165)
      b.face(root-w,root+w,tip,tip,Color("718038")*rng.randf_range(.55,1.15))
   prev=row
