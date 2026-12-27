extends RefCounted
# Signed displacement in metres on a patch carried by the local current.
# Keep the two time levels aligned with the water as the observer moves.
const WIDTH=16.
const SPEED=2.08
const LIFETIME=4.
const MAX_HEIGHT=.26
const MAX_EVENTS=48
var _events:=PackedVector4Array()
var _surface:=PackedFloat32Array()
var _previous:=PackedFloat32Array()
var _drag:=PackedFloat32Array()
var _bounds:=Rect2i()
var _texture:ImageTexture
var _origin:=Vector2.ZERO
var _size:=0
var _cell:=0.
var _step:=0.
var _laplace:=0.
var _elapsed:=0.
var _life:=0.

# A positive height raises a crest, a negative height makes a depression.
# Radius is the first zero of the displaced surface. Record world coordinates
# until tick() so contacts arriving before the first frame land correctly.
func hit(point:Vector3,height:float,radius:float):
 if absf(height)<.0001 or radius<=0. or _events.size()>=MAX_EVENTS:return
 _events.append(Vector4(point.x,point.z,clampf(height,-MAX_HEIGHT,MAX_HEIGHT),minf(radius,1.)))

func reset(g):
 _life=0.
 _events.clear()
 g.water_mat.set_shader_parameter("reactive_rect",Vector4.ZERO)

func _allocate(n:int):
 _size=n
 _cell=WIDTH/n
 _step=1./(20. if n==64 else 30.)
 # c*dt/dx = 0.416 on both tiers, below the 2D stability limit.
 _laplace=(SPEED*_step/_cell)**2
 _surface.resize(n*n)
 _previous.resize(n*n)
 _drag.resize(n*n)
 _texture=null
 # A velocity sponge progressively absorbs waves in the last two metres.
 var drag:=PackedFloat32Array()
 for i in n:
  var edge:=mini(i,n-1-i)*_cell
  var shore:=1.-smoothstep(0.,2.,edge)
  drag.append(exp(-(1.72+74.*shore)*_step))
 for j in n:
  for i in n:
   _drag[j*n+i]=minf(drag[i],drag[j])

func _shift(a:PackedFloat32Array,x:int,z:int)->PackedFloat32Array:
 var n:=_size
 var result:=PackedFloat32Array()
 # Copy the contiguous interior, clearing the columns that would wrap
 # from a neighbouring row. Retain a one-cell zero border on all sides.
 var offset:=x+z*n
 var start:=1+maxi(0,-z)
 var end:=n-1-maxi(0,z)
 var left:=1+maxi(0,-x)
 var right:=n-1-maxi(0,x)
 result.resize(start*n)
 result.append_array(a.slice(start*n+offset,end*n+offset))
 result.resize(n*n)
 for row in range(start,end):
  for i in range(row*n,row*n+left):result[i]=0.
  for i in range(row*n+right,row*n+n):result[i]=0.
 return result

func _inject(event:Vector4)->bool:
 var n:=_size
 var p:=(Vector2(event.x,event.y)-_origin)/_cell-Vector2(.5,.5)
 if p.x<1. or p.y<1. or p.x>n-2 or p.y>n-2:return false
 # A compact displacement and compensating annulus. The integral of
 # (1-q)^3*(1-5q) over the disk is zero for q = squared relative radius.
 # Resolve even a narrow blade on at least three cells across its core.
 var r:=sqrt(5.)*maxf(1.5,event.w/_cell)
 var scale:=1./(r*r)
 var area:=Rect2i(floori(p.x-r),floori(p.y-r),ceili(2.*r)+2,ceili(2.*r)+2)
 area=area.intersection(Rect2i(1,1,n-2,n-2))
 _bounds=_bounds.merge(area) if _bounds.has_area() else area
 for j in range(area.position.y,area.end.y):
  var dz:=j-p.y
  for i in range(area.position.x,area.end.x):
   var dx:=i-p.x
   var q:=(dx*dx+dz*dz)*scale
   if q>=1.:continue
   var a:=1.-q
   var h:=event.z*a*a*a*(1.-5.*q)
   var k:=j*n+i
   _surface[k]=clampf(_surface[k]+h,-MAX_HEIGHT,MAX_HEIGHT)
   _previous[k]=clampf(_previous[k]+h*.72,-MAX_HEIGHT,MAX_HEIGHT)
 return true

func _advance():
 # Five-point Laplacian of the damped wave equation. Reuse the older
 # buffer for the new time level. The stencil only reads its own old value.
 var n:=_size
 var k:=_laplace
 var centre:=1.-4.*k
 var y:=_surface
 var d:=_drag
 var next:=_previous
 _previous=y
 # The stencil can reach at most one new cell per step.
 _bounds=_bounds.grow(1).intersection(Rect2i(1,1,n-2,n-2))
 for row in range(_bounds.position.y,_bounds.end.y):
  for i in range(row*n+_bounds.position.x,row*n+_bounds.end.x):
   var v:=y[i]
   next[i]=centre*v+k*(y[i-1]+y[i+1]+y[i-n]+y[i+n])+d[i]*(v-next[i])
 _surface=next

func _publish(material:ShaderMaterial):
 # WebGL 2 can filter half floats without the optional float32 extension.
 var image:=Image.create_from_data(_size,_size,false,Image.FORMAT_RF,_surface.to_byte_array())
 image.convert(Image.FORMAT_RH)
 if _texture==null:
  _texture=ImageTexture.create_from_image(image)
  material.set_shader_parameter("reactive_map",_texture)
 else:_texture.update(image)

func tick(g,center:Vector3,dt:float,small:bool):
 if _life<=0. and _events.is_empty():return
 var n:=64 if small else 96
 var focus:=Vector2(center.x,center.z)-Vector2.ONE*(WIDTH*.5)
 var active:=_life>0.
 var dirty:=false
 if n!=_size:
  _allocate(n)
  _life=0.
 if _life>0.:
  var current:Vector3=g.current_at(center)
  _origin+=Vector2(current.x,current.z)*dt
  var delta:=focus-_origin
  if delta.length_squared()>WIDTH*WIDTH*.25:
   _life=0.
  elif maxf(absf(delta.x),absf(delta.y))>1.:
   var move:=Vector2i((delta/_cell).round())
   _surface=_shift(_surface,move.x,move.y)
   _previous=_shift(_previous,move.x,move.y)
   _origin+=Vector2(move)*_cell
   _bounds.position-=move
   _bounds=_bounds.intersection(Rect2i(1,1,n-2,n-2))
   if not _bounds.has_area():_life=0.
   dirty=true
 if _life<=0.:
  _origin=focus
  _surface.fill(0.)
  _previous.fill(0.)
  _elapsed=0.
  _bounds=Rect2i()
 for event in _events:
  if _inject(event):
   _life=LIFETIME
   dirty=true
 _events.clear()
 _life=maxf(0.,_life-dt)
 if _life<1.e-8:_life=0.
 if _life<=0.:
  if active:g.water_mat.set_shader_parameter("reactive_rect",Vector4.ZERO)
  return
 _elapsed+=minf(dt,3.*_step)
 while _elapsed+1.e-8>=_step:
  _elapsed-=_step
  _advance()
  dirty=true
 if dirty:_publish(g.water_mat)
 g.water_mat.set_shader_parameter("reactive_rect",Vector4(_origin.x,_origin.y,1./WIDTH,1./n))

func height_at(p:Vector3)->float:
 if _life<=0.:return 0.
 var uv:=(Vector2(p.x,p.z)-_origin)/_cell-Vector2(.5,.5)
 var n:=_size
 if uv.x<0. or uv.y<0. or uv.x>=n-1 or uv.y>=n-1:return 0.
 var index:=floori(uv.y)*n+floori(uv.x)
 var f:=uv-uv.floor()
 return lerpf(lerpf(_surface[index],_surface[index+1],f.x),
  lerpf(_surface[index+n],_surface[index+n+1],f.x),f.y)
