# Run with godot --headless --script res://art/bake_finishes.gd
# Four seamless, independent material masks. R trowelled lime plaster,
# G rain tracks, B longitudinal timber grain, A weathering and stone pores.
extends SceneTree

const SIZE=256
var data=PackedFloat32Array()
var rng=RandomNumberGenerator.new()

func noise(x:float,y:float,w:int,h:int)->float:
 var px=x*w
 var py=y*h
 var i=floori(px)
 var j=floori(py)
 var a=smoothstep(0.,1.,px-i)
 var b=smoothstep(0.,1.,py-j)
 var l=posmod(i,w)
 var r=(l+1)%w
 var top=posmod(j,h)*SIZE
 var bottom=((top/SIZE+1)%h)*SIZE
 return lerpf(lerpf(data[top+l],data[top+r],a),lerpf(data[bottom+l],data[bottom+r],a),b)

func wood(x:float,y:float)->float:
 var u=x+.016*noise(x,y,6,3)+.005*noise(x,y,17,8)
 var knots=0.
 for centre in [Vector2(.18,.26),Vector2(.76,.77),Vector2(.43,.61)]:
  var d=Vector2(x-centre.x,y-centre.y)*Vector2(.85,1.47)
  var r=d.length()
  u+=d.x*.75*(1.-smoothstep(.017,.112,r))
  knots+=(1.-smoothstep(0.,.047,r))*(.32+.19*cos(320.*r))
 var rings=sin((u*27.+noise(u,y,16,2)*.38)*TAU)
 var pores=noise(u,y,157,18)
 return .54+.19*noise(u,y,46,3)+.13*pores-.20*pow(.5+.5*rings,4.)-.34*smoothstep(.64,.91,pores)-knots

func _initialize():
 rng.seed=24084
 data.resize(SIZE*SIZE)
 for i in data.size():data[i]=rng.randf_range(-1.,1.)
 var image=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 for j in SIZE:
  for i in SIZE:
   var x=float(i)/SIZE
   var y=float(j)/SIZE
   var grit=data[j*SIZE+i]
   var blob=noise(x,y,5,6)
   var wash=noise(x,y,13,11)
   var fine=noise(x,y,53,42)
   var warp=x+.009*wash+.004*fine
   var tracks=.50+.17*noise(x,y,15,3)+.23*noise(warp,y,57,4)+.12*noise(warp,y,113,9)+.05*grit
   var stone=.51+.22*blob+.22*wash+.12*noise(x,y,28,33)+.12*fine+.13*grit
   var pits=smoothstep(.68,.94,.65*noise(x,y,115,129)+.46*grit)
   var lime=.53+.12*wash+.12*fine+.08*noise(x,y,71,83)+.12*grit-.39*pits
   image.set_pixel(i,j,Color(lime,tracks,wood(x,y),stone-.25*pits))
 image.generate_mipmaps()
 quit(ResourceSaver.save(image,"res://art/finishes.res",ResourceSaver.FLAG_COMPRESS))
