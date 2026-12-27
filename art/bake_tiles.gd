# Rebuild with godot --headless --script res://art/bake_tiles.gd
# Moulded interlocking clay. R is fired value and cavity shade (neutral .68),
# GB is the tangent normal, A is accumulated stain. All channels are linear.
extends SceneTree

const OUTPUT = "res://art/roof_tiles.res"
const SIZE = 512
const N = SIZE * 2
const COLS = 8
const ROWS = 6
# Millimetres per sample across the eaves and uphill along the pitch.
const DX = 224. * COLS / N
const DY = 345. * ROWS / N

var lattice := PackedFloat32Array()
var height := PackedFloat32Array()
var value := PackedFloat32Array()
var stain := PackedFloat32Array()
var tiles: Array[Vector4] = []

func index(x: int, y: int) -> int:
 return posmod(y, N) * N + posmod(x, N)

func field(p: Vector2, cells: int) -> float:
 var q := p * (float(cells) / N)
 var x := floori(q.x)
 var y := floori(q.y)
 var u := smoothstep(0., 1., q.x - x)
 var v := smoothstep(0., 1., q.y - y)
 var a := posmod(x, cells)
 var b := (a + 1) % cells
 var row := posmod(y, cells) * cells
 var next := (row + cells) % (cells * cells)
 return lerpf(lerpf(lattice[row+a], lattice[row+b], u),
   lerpf(lattice[next+a], lattice[next+b], u), v)

func mould(x: int, y: int) -> void:
 var i := index(x, y)
 var p := Vector2(x+.5, y+.5)
 var broad := field(p, 7)
 var streak := field(p * Vector2(3., 1.), 23)
 var patina := field(p, 33)
 var speckle := field(p, 105)
 var clay := field(p, 237)
 var chips := smoothstep(.54, .94, speckle + .38*clay + .26*streak)
 var rise := (p.y * ROWS / N) + .013*broad - .015*chips
 var row := floori(rise)
 var across := (p.x * COLS / N) + .03125*sin(row*TAU/ROWS)
 var col := floori(across)
 var tile := tiles[posmod(row, ROWS)*COLS + posmod(col, COLS)]
 var u := across - col
 var v := rise - row

 # The side lock of the next tile sits over the open gutter of this one.
 # A shorter central rib divides two pans which drain over the bevelled toe.
 var seam := minf(u, 1.-u)
 var lock := 1. - smoothstep(.01, .127, absf(u-.071))
 var end := maxf(.145 - v, 0.) * 1.53
 var mid := 1. - smoothstep(.009, .098, Vector2(u-.523, end).length())
 var pan := sin((u-.067) * TAU / .92)
 var flutes := pan*pan * smoothstep(.02, .105, v)
 var toe := smoothstep(.0, .035, v)
 var gap := 1. - smoothstep(.0, .059, seam)
 var lap := smoothstep(.88, 1., v)
 var edge := 1. - smoothstep(.003, .058, v)
 var shade := .49*lap + .55*gap + .16*flutes + .075*chips*edge
 height[i] = tile.z + (1.-v)*16. + 14.5*lock + 8.*mid - 5.*flutes \
   - 4.*gap - (1.-toe)*(4. + chips*5.)

 # Dark kiln-fired tiles and sun-bleached replacements share the same
 # profile. Dirt collects under the next lip and along both drain channels.
 var pores := .022*speckle + .006*clay + .035*patina
 var damp := .37*broad + .32*streak + .34*patina + .22*speckle + .17*clay
 var bloom := smoothstep(.37, .84, damp + tile.w + .22*lap + .12*flutes)
 stain[i] = clampf(.047 + .18*lap + .16*gap + .095*flutes + .79*bloom + .037*damp, 0., 1.)
 var fired := tile.x + tile.y*(v-.5) + pores + .032*broad + .034*streak
 value[i] = clampf(fired * (1.-shade) + .049*edge + .04*lock + .026*mid, .18, .97)

func _initialize() -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 73418
 for layer in [height, value, stain]:
  layer.resize(N*N)
 for i in 237*237:
  lattice.append(rng.randf_range(-1., 1.))
 for i in COLS*ROWS:
  tiles.append(Vector4(clampf(rng.randfn(.753, .091), .535, .91),
    rng.randf_range(-.068, .068), rng.randf_range(-1.7, 1.7), rng.randf_range(-.13, .13)))
 for y in N:
  for x in N:
   mould(x,y)

 var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
 for y in SIZE:
  for x in SIZE:
   var pixel := Color(0., 0., 0., 0.)
   for oy in 2:
    for ox in 2:
     var u := x*2 + ox
     var v := y*2 + oy
     var i := index(u,v)
     var dx := (height[index(u-1,v)] - height[index(u+1,v)]) / (2.*DX)
     var dy := (height[index(u,v-1)] - height[index(u,v+1)]) / (2.*DY)
     var n := Vector3(dx, dy, 1.).normalized()
     pixel += Color(value[i], n.x*.5+.5, n.y*.5+.5, stain[i]) * .25
   # Quantise in the linear bake to keep the web pack compact.
   image.set_pixel(x, y, Color(roundf(pixel.r*28.)/28., roundf(pixel.g*24.)/24.,
     roundf(pixel.b*16.)/16., roundf(pixel.a*7.)/7.))
 var err := image.generate_mipmaps()
 if err == OK:
  err = ResourceSaver.save(image, OUTPUT, ResourceSaver.FLAG_COMPRESS)
 if err != OK:
  push_error("Clay tile bake failed with error %s" % error_string(err))
 quit(err)
