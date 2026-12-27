# Rebuild the seamless canopy tile with godot --headless --script res://art/bake_leaves.gd
# Work offline so the web build only has to upload one small mipmapped texture.
extends SceneTree
const N=256
var image=Image.create(N,N,false,Image.FORMAT_RGBA8)
var rng=RandomNumberGenerator.new()

func leaf(base:Vector2,angle:float,span:float,width:float,shade:Color):
 var stem=Vector2.from_angle(angle)
 var lateral=stem.orthogonal()
 var curl=rng.randf_range(-.37,.37)
 var upper=rng.randf_range(.82,1.26)
 var end=base+stem*span
 var pad=ceil(width*1.4)
 for y in range(floor(minf(base.y,end.y))-pad,ceil(maxf(base.y,end.y))+pad+1):
  for x in range(floor(minf(base.x,end.x))-pad,ceil(maxf(base.x,end.x))+pad+1):
   var q=Vector2(x,y)-base
   var t=stem.dot(q)/span
   if t<=0. or t>=1.:continue
   var belly=sin(PI*pow(t,.87))
   var u=lateral.dot(q)/width+curl*belly
   if absf(u)>pow(belly,.76):continue
   var f=(upper if u<0 else 1.)*(.71+.44*t+.14*(1.-absf(u)))
   if absf(u)<.09:f+=.19*(1.-t)
   image.set_pixel(posmod(x,N),posmod(y,N),Color(shade*f,1.))

func _initialize():
 rng.seed=198412
 # Offset layers of twigs with alternating leaves and a paler terminal leaf.
 for i in 67:
  var p=Vector2(rng.randf(),rng.randf())*N
  var dir=rng.randf()*TAU
  var scale=rng.randf_range(.69,1.15)
  var c=Color("85ad55").lerp(Color("c3cc56"),rng.randf()*.64)
  c=c.lerp(Color("468754"),rng.randf()*.62)*(.54+.63*i/67.)
  leaf(p,dir,47.*scale,1.22,c*.71)
  for j in 8:
   var direction=dir+(1 if j%2 else -1)*rng.randf_range(.55,1.33)
   var root_pos=p+Vector2.from_angle(dir)*scale*(3.+5.*j)
   leaf(root_pos,direction,scale*rng.randf_range(16.,29.),scale*rng.randf_range(4.,6.2),c*rng.randf_range(.79,1.15))
  leaf(p+Vector2.from_angle(dir)*scale*39.,dir,scale*22.,scale*4.9,c*1.16)
 var opaque=0
 for y in N:
  for x in N:
   if image.get_pixel(x,y).a>.5:opaque+=1
 print("Leaf cover ",float(opaque)/(N*N))
 image.fix_alpha_edges()
 image.generate_mipmaps()
 var err=ResourceSaver.save(image,"res://art/canopy.res",ResourceSaver.FLAG_COMPRESS)
 quit(err)
