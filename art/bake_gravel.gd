# Rebuild with godot --headless --script res://art/bake_gravel.gd
# Linear laterite data for metre-scale tiling. Bake at double resolution for fine grit.
extends SceneTree

const SIZE = 256
const N = SIZE * 2
const OUTPUT = "res://art/gravel.res"
const DEPTH_OUTPUT = "res://art/gravel_depth.res"
# One source texel is 1.29 / 512 metres on the main gravel layer.
const SOIL_LEVEL = .26
const HEIGHT_RANGE = 11.
const RAY_COUNT = 16

var rng := RandomNumberGenerator.new()
var lattice := PackedFloat32Array()
var relief := PackedFloat32Array()
var grit := PackedFloat32Array()
var value := PackedFloat32Array()
var roughness := PackedFloat32Array()
var rim := PackedFloat32Array()
var rays: Array[PackedVector3Array] = []

func index(x: int, y: int) -> int:
 return posmod(y, N) * N + posmod(x, N)

# Periodic value noise for the underlying soil and patches of exposed stone.
func field(p: Vector2, cells: int) -> float:
 var q := p * (float(cells) / N)
 var x := floori(q.x)
 var y := floori(q.y)
 var u := smoothstep(0., 1., q.x - x)
 var v := smoothstep(0., 1., q.y - y)
 var x1 := (x + 1) % cells
 var row := y * cells
 var next := ((y + 1) % cells) * cells
 return lerpf(lerpf(lattice[row+x], lattice[row+x1], u),
   lerpf(lattice[next+x], lattice[next+x1], u), v)

func pebble(center: Vector2, radius: float):
 var axis := Vector2.from_angle(rng.randf() * TAU)
 var width := radius * rng.randf_range(.48, 1.)
 var rise := width * rng.randf_range(.37, .86)
 var angular := rng.randf() < .38
 var cut := rng.randf_range(.55, .86) if angular else rng.randf_range(.82, .99)
 var split := Vector2.from_angle(rng.randf() * TAU)
 var tilt := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(.05, .32)
 var shade := clampf(rng.randfn(.56, .19), .14, .94)
 var finish := rng.randf_range(.48, .70)
 var pad := radius + 2.
 for y in range(floori(center.y-pad), ceili(center.y+pad)+1):
  for x in range(floori(center.x-pad), ceili(center.x+pad)+1):
   var p := Vector2(x, y) - center
   var q := Vector2(p.dot(axis)/radius, p.dot(axis.orthogonal())/width)
   # Clip the worn dome with two chipped edges and a tilted top face.
   var d := maxf(q.length(), maxf(q.dot(split)/cut, (.36*q.y-q.x)/.91))
   var i := index(x,y)
   d += grit[i] * .038
   if d >= 1.:
    rim[i] = maxf(rim[i], maxf(0., 1. - (d-1.)*width*.62))
    continue
   var top := minf(sqrt(1.-d*d), (.69 if angular else .90) + tilt.dot(q))
   var height := rise * top
   if height <= relief[i]:
    continue
   relief[i] = height
   var cover := smoothstep(0., 1., (1.-d)*width)
   value[i] = lerpf(.39, shade, cover) + .045*grit[i]
   roughness[i] = lerpf(.88, finish, cover) + .027*grit[i]

# Cache the wrapped horizon search pattern. Z holds inverse distance so
# rounded offsets on the diagonal have the same slope scale as axial taps.
func prepare_rays():
 for j in RAY_COUNT:
  var direction := Vector2.from_angle(TAU * j / RAY_COUNT)
  var ray := PackedVector3Array()
  for distance: float in [1., 2., 3., 5., 8., 12., 18.]:
   var offset := (direction * distance).round()
   ray.append(Vector3(offset.x, offset.y, 1. / offset.length()))
  rays.append(ray)

func visibility(x: int, y: int, height: float) -> float:
 var light := 0.
 for ray in rays:
  var slope := 0.
  for tap in ray:
   var rise := relief[index(x + int(tap.x), y + int(tap.y))] - height
   slope = maxf(slope, rise * tap.z)
  # Cosine-weighted sky above the highest obstruction in this direction.
  light += 1. / (1. + slope * slope)
 return light / rays.size()

func _initialize():
 rng.seed = 809213
 for layer in [lattice, relief, grit, value, roughness, rim]:
  layer.resize(N*N)
 for i in N*N:
  lattice[i] = rng.randf_range(-1., 1.)
 for y in N:
  for x in N:
   var i := index(x,y)
   var p := Vector2(x,y)
   grit[i] = field(p, 237)*.88 + lattice[i]*.76
   value[i] = .504 + .12*grit[i] + .071*field(p, 51)
   roughness[i] = .942 + .039*grit[i]
 # Projected diameters from about 5 mm to 70 mm. Small fragments dominate.
 for j in 9000:
  var p := Vector2(rng.randf(), rng.randf()) * N
  var density := .55 + .82*field(p, 6) + .41*field(p, 19)
  if rng.randf() < density:
   pebble(p, .76 + 9.75*pow(rng.randf(), 2.5))

 var mean := 0.
 for y in N:
  for x in N:
   var i := index(x,y)
   var p := Vector2(x,y)
   var soil := smoothstep(.66, .93, roughness[i])
   relief[i] += field(p, 37)*1.17 + field(p, 121)*.47 + grit[i]*(.15+.30*soil)
   if roughness[i] > .87:
    value[i] -= .12*rim[i]
   mean += value[i]/(N*N)
 prepare_rays()
 var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
 var depth := Image.create(SIZE, SIZE, false, Image.FORMAT_RG8)
 for y in SIZE:
  for x in SIZE:
   var texel := Color(0., 0., 0., 0.)
   var height := 0.
   var light := 0.
   for oy in 2:
    for ox in 2:
     var u := x*2 + ox
     var v := y*2 + oy
     var i := index(u,v)
     height += relief[i]
     light += visibility(u, v, relief[i])
     var dx := relief[index(u-1,v)] - relief[index(u+1,v)]
     var dz := relief[index(u,v-1)] - relief[index(u,v+1)]
     var n := Vector3(dx, 2., dz).normalized()
     texel += Color(n.x*.5+.5, n.z*.5+.5, value[i]-mean+.5, roughness[i])
   image.set_pixel(x, y, texel*.25)
   # Match the normal map footprint. R rises above soil, G is sky visibility.
   depth.set_pixel(x, y, Color(SOIL_LEVEL + height*.25/HEIGHT_RANGE, light*.25, 0.))
 # B and A are independent data channels, so filter the packed values directly.
 image.generate_mipmaps()
 depth.generate_mipmaps()
 var error := ResourceSaver.save(image, OUTPUT, ResourceSaver.FLAG_COMPRESS)
 if error == OK:
  error = ResourceSaver.save(depth, DEPTH_OUTPUT, ResourceSaver.FLAG_COMPRESS)
 quit(error)
