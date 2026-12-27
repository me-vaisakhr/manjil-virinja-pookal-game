# Run godot --headless --script res://art/bake_patina.gd
# Linear material masks at roughly two metres per repeat. R flaking paint,
# G rain tracks, B hairline cracks, A grit and cavities (low values are pits).
extends SceneTree

const SIZE := 256
const OUTPUT := "res://art/patina.res"
var rng := RandomNumberGenerator.new()
var cells := PackedFloat32Array()
var tracks := PackedFloat32Array()
var cracks := PackedFloat32Array()

func index(x:int, y:int) -> int:
 return posmod(y,SIZE)*SIZE + posmod(x,SIZE)

# Each octave closes on the same square, even after domain warping.
func noise(p:Vector2, count:int) -> float:
 var q := p * (float(count)/SIZE)
 var i := floori(q.x)
 var j := floori(q.y)
 var a := smoothstep(0.,1.,q.x-i)
 var b := smoothstep(0.,1.,q.y-j)
 var l := posmod(i,count)
 var r := (l+1)%count
 var top := posmod(j,count)*count
 var bottom := (top+count)%(count*count)
 return lerpf(lerpf(cells[top+l],cells[top+r],a),lerpf(cells[bottom+l],cells[bottom+r],a),b)

# Water leaves a broad stain behind a narrower core. The drip wanders,
# loses water on the way down the wall, then fades out. +Y is up.
func runoff(x:float, y:int, length:int, radius:float, amount:float) -> void:
 var drift := 0.
 for j in length:
  var v := float(j)/length
  drift = .94*drift + rng.randf_range(-.15,.15)
  var mid := x + drift
  var width := radius*(1.-.64*v) * rng.randf_range(.92,1.08)
  var flow := amount*smoothstep(0.,.15,v)*(1.-smoothstep(.30,1.,v))
  var spread := ceili(3.6*width)
  for k in range(floori(mid)-spread,ceili(mid)+spread+1):
   var u := absf(k-mid)/width
   var halo := 1.-smoothstep(0.,3.6,u)
   var stain := .73*(1.-smoothstep(0.,1.26,u)) + .27*halo
   var i := index(k,y-j)
   tracks[i] = lerpf(tracks[i],1.,flow*stain)

# Fork an occasional shorter fracture directly from a point on the parent
# line. Subdivide to irregular 2-4 pixel segments before antialiasing.
func fissure(a:Vector2, b:Vector2, radius:float, width_end:float, split:bool) -> void:
 var d := b-a
 var length := d.length()
 if length>4.:
  var m := (a+b)*.5 + d.orthogonal()*rng.randf_range(-.18,.18)
  var width := (radius+width_end)*rng.randf_range(.43,.56)
  if split and length>12. and rng.randf()<.36:
   var turn := rng.randf_range(.58,1.29)*(-1. if rng.randf()<.5 else 1.)
   fissure(m,m+d.rotated(turn)*rng.randf_range(.29,.67),width*.73,.06,false)
  fissure(a,m,radius,width,split)
  fissure(m,b,width,width_end,split)
  return
 for y in range(floori(minf(a.y,b.y))-1,ceili(maxf(a.y,b.y))+2):
  for x in range(floori(minf(a.x,b.x))-1,ceili(maxf(a.x,b.x))+2):
   var p := Vector2(x,y)-a
   var t := clampf(p.dot(d)/d.length_squared(),0.,1.)
   var w := lerpf(radius,width_end,t)
   var dist := (p-d*t).length()
   var mask := minf(1.,2.*w)*(1.-smoothstep(w-.44,w+.61,dist))
   var i := index(x,y)
   cracks[i] = maxf(cracks[i],mask)

func patina(x:int,y:int) -> Color:
 var i := index(x,y)
 var p := Vector2(x,y)
 var sand := cells[i]
 var fine := noise(p,115)
 var grit := .69*fine + .48*sand
 var warp := Vector2(noise(p,17),noise(p+Vector2(71,25),17))*4.
 warp += Vector2(noise(p,44),noise(p+Vector2(85,50),44))*1.4
 var q := p+warp
 var mottling := .48*noise(q,4) + .37*noise(q,9) + .24*noise(q,19)
 var flake := .20*noise(q,40) + .16*noise(p,82) + .14*grit
 var skin := mottling+flake-.077
 # Some larger exposed patches, with sharp edges and islands of paint.
 var lift := smoothstep(.16,.27,skin) - smoothstep(.16,.27,-skin)
 var wear := .5 + .42*skin + .095*lift
 var rain := tracks[i]*(1.+.11*grit+.15*flake)
 var pit := smoothstep(.55,.99,grit+.28*noise(p,69))
 var surface := .526+.126*sand+.11*noise(p,147)+.071*noise(q,59)-.53*pit
 # Keep the channels linear. A is independent height data, never opacity.
 return Color(roundf(wear*63.)/63.,roundf(rain*31.)/31.,
   roundf(cracks[i]*31.)/31.,roundf(surface*31.)/31.).clamp()

func _initialize() -> void:
 rng.seed = 894271
 tracks.resize(SIZE*SIZE)
 cracks.resize(SIZE*SIZE)
 for i in SIZE*SIZE:
  cells.append(rng.randf_range(-1.,1.))
 for j in 12:
  var x := (j+rng.randf_range(-.18,1.18))*SIZE/12.
  var y := rng.randi_range(0,SIZE-1)
  runoff(x,y,rng.randi_range(70,178),rng.randf_range(3.5,8.),rng.randf_range(.14,.33))
  for k in rng.randi_range(3,7):
   runoff(x+rng.randfn(0.,6.),y+rng.randi_range(-25,24),rng.randi_range(23,153),
     rng.randf_range(.69,2.3),rng.randf_range(.51,1.))
 for j in 6:
  var p := Vector2(rng.randf_range(0.,SIZE),rng.randf_range(0.,SIZE))
  var d := Vector2.UP.rotated(rng.randf_range(-1.42,1.42))
  fissure(p,p+d*rng.randf_range(47.,110.),rng.randf_range(.55,.79),.12,true)
  fissure(p,p-d.rotated(rng.randf_range(-.5,.5))*rng.randf_range(14.,30.),.47,.08,false)
 var image := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 for y in SIZE:
  for x in SIZE:
   image.set_pixel(x,y,patina(x,y))
 var err := image.generate_mipmaps()
 if err==OK:
  err = ResourceSaver.save(image,OUTPUT,ResourceSaver.FLAG_COMPRESS)
 if err!=OK:
  push_error("Could not bake patina masks, %s" % error_string(err))
 quit(err)
