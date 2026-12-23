extends RefCounted
# A local mass-spring volume in contact coordinates. Layers run from the
# contact face to an anchored bulkhead. Each moving mass has a yielding
# mount to the frame, and elastic links to its neighbours. Lengths in m.
const NX=7
const NY=4
const NZ=5
const PLANE=NX*NY
const COUNT=PLANE*NZ
const STEP=1./120.
const STEPS=48
const YIELD=.019
const HEIGHT=NY*NZ
var field:Image
var texture:ImageTexture
var offset=PackedVector3Array()
var velocity=PackedVector3Array()
var set_point=PackedVector3Array()
var load_at=PackedVector3Array()
var pins=PackedInt32Array()
var elapsed=0.
var frame=0
var width=0.
var reach=0.
var spacing=0.
var movable=false

func _init():
 for z in NZ-1:
  for y in NY-1:
   for x in range(1,NX-1):
    pins.append(z*PLANE+y*NX+x)

# The input is the speed/energy-limited crush allowance for this chassis.
# A post loads the centre, a wide contact also drives the outer ribs.
func _strike(row):
 var radius=row[5]
 var depth=row[6]
 var post=row[9] if row.size()==10 else 0.
 var span=row[10] if row.size()==11 else 0.
 var face=post if post>0. else (span if span>0. else .30*radius)
 width=minf(1.8,face+radius*(.42 if post>0. else .64))
 reach=minf(1.14,.97*radius)
 spacing=.395*radius
 offset.resize(COUNT)
 velocity.resize(COUNT)
 set_point.resize(COUNT)
 load_at.resize(COUNT)
 offset.fill(Vector3.ZERO)
 velocity.fill(Vector3.ZERO)
 set_point.fill(Vector3.ZERO)
 load_at.fill(Vector3.ZERO)
 movable=depth>.0001
 frame=0
 elapsed=0.
 if not movable:return
 for i in pins:
  var y=(i%PLANE)/NX
  var z=i/PLANE
  var side=float(i%NX-3)/3.
  var pressure=1.-smoothstep(.72*face,width,absf(side)*width)
  var load=depth*pressure*[.76,1.,.82][y]
  # Imperfection of the folded sheet converts axial compression into
  # an upward buckle on the bonnet and a smaller downward apron fold.
  var axial=[1.,.70,.23,.025][z]
  var fold=[-.16,.08,.73][y]*[.0,1.,.36,.0][z]
  load_at[i]=Vector3(side*.17*axial,fold,axial)*load

func _step():
 var t=frame*STEP
 # Finite impact pulse. After separation only springs and damping act.
 var pulse=0. if t>=.08334 else 885.*sin(PI*t/.08334)
 for i in pins:
  var p=offset[i]
  var strain=p-set_point[i]
  var length=strain.length()
  if length>YIELD:
   # Plastic flow past yield changes the equilibrium of this mount.
   var flow=strain*((length-YIELD)/length)*.56
   set_point[i]+=flow
   strain-=flow
  var shear=offset[i+1]+offset[i-1]+offset[i+NX]+offset[i+PLANE]-4.*p
  if i%PLANE>=NX:shear+=offset[i-NX]-p
  if i>=PLANE:shear+=offset[i-PLANE]-p
  velocity[i]+=(load_at[i]*pulse+shear*90.-strain*850.-velocity[i]*27.)*STEP
 for i in pins:
  offset[i]+=velocity[i]*STEP
 frame+=1

func _write(layer):
 for i in COUNT:
  var v=offset[i]
  field.set_pixel(i%NX,layer*HEIGHT+i/NX,Color(v.x,v.y,v.z,1.))

func bind(sites,animate):
 field=Image.create(NX,HEIGHT*3,false,Image.FORMAT_RGBAH)
 var sizes=PackedVector3Array()
 sizes.resize(3)
 # Re-simulate settled dents from their compact saved contact descriptors.
 # Only the latest hit runs live. Undamaged vehicles allocate nothing.
 for layer in range(sites.size()-1,-1,-1):
  _strike(sites[layer])
  sizes[layer]=Vector3(width,spacing,reach)
  if movable and (layer!=0 or not animate):
   for i in STEPS:_step()
  _write(layer)
 texture=ImageTexture.create_from_image(field)
 return sizes

func tick(dt):
 if not movable or frame>=STEPS:return
 elapsed+=maxf(dt,0.)
 var target=mini(STEPS,floori((elapsed+.000001)/STEP))
 if frame>=target:return
 while frame<target:_step()
 _write(0)
 texture.update(field)
