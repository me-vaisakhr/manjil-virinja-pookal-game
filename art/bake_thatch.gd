# Rebuild with godot --headless --script res://art/bake_thatch.gd
# Linear grass detail over 1.35 m. The brightest stalks double as straw on dirt.
extends SceneTree

const SIZE = 256
const SCALE = 3
const N = SIZE * SCALE
const OUTPUT = "res://art/thatch.res"

var tone := PackedFloat32Array()
var rng := RandomNumberGenerator.new()

# Bend the blade away from its chord. A crease catches light on one side.
# Draw across tile boundaries in continuous space before wrapping each sample.
func blade(root: Vector2, angle: float, span: float, width: float, shade: float, straw := false):
 var axis := Vector2.from_angle(angle)
 var side := axis.orthogonal()
 var tip := root + span * axis
 var bend := span * rng.randf_range(-.21, .21) * (.25 if straw else 1.)
 var pad := width + absf(bend) + .6
 var glint := 1. if rng.randf() > .5 else -1.
 for y in range(floori(minf(root.y, tip.y)-pad), ceili(maxf(root.y, tip.y)+pad)+1):
  for x in range(floori(minf(root.x, tip.x)-pad), ceili(maxf(root.x, tip.x)+pad)+1):
   var p := Vector2(x, y) - root
   var t := p.dot(axis)/span
   if t < 0. or t > 1.:
    continue
   var half_width := width * (.94-.18*t if straw else (.68+.54*t)*(1.-t*t))
   var d := (p.dot(side) - 4.*bend*t*(1.-t)) * glint
   if absf(d) > half_width + 1.:
    continue
   var i := posmod(y, N)*N + posmod(x, N)
   if absf(d) > half_width:
    tone[i] *= .82 if d < 0. else .96
    continue
   var face := d / maxf(half_width, .01)
   if straw:
    tone[i] = shade + .045*face - (.15 if absf(t-.38) < .035 else 0.)
   else:
    var fold := .14 if face > .0 and face < .56 else .0
    tone[i] = clampf(shade + fold + .095*face + .19*(t-.5), .06, .79)

func _initialize():
 rng.seed = 485882
 tone.resize(N*N)
 for i in N*N:
  tone[i] = rng.randf_range(.34, .64)
 # Tufts fan from common roots. Nearby patches lean in related directions.
 for j in 1420:
  var p := Vector2(rng.randf(), rng.randf()) * N
  var q := p * (TAU / N)
  var lean := 1.9*sin(q.x*2.+q.y) + 1.4*cos(q.y*3.-q.x)
  var angle := lean + rng.randfn(0., 1.03)
  var spread := rng.randf_range(.54, 2.63)
  var span := rng.randf_range(5., 14.) * SCALE
  var shade := rng.randf_range(.31, .68)
  for k in rng.randi_range(5, 11):
   var root := p + Vector2(rng.randfn(), rng.randfn()) * SCALE
   var heading := angle + rng.randf_range(-spread, spread)
   blade(root, heading, span*rng.randf_range(.44, 1.43),
     rng.randf_range(.39, 1.16)*SCALE, shade+rng.randfn(0., .105))
 # Fallen stems are straighter, with broken ends and an occasional side shoot.
 for j in 77:
  var p := Vector2(rng.randf(), rng.randf()) * N
  var angle := rng.randf() * TAU
  var span := rng.randf_range(6., 22.) * SCALE
  blade(p, angle, span, rng.randf_range(.66, 1.16)*SCALE, rng.randf_range(.91, .99), true)
  if rng.randf() < .36:
   var node := p + Vector2.from_angle(angle)*span*.38
   blade(node, angle + rng.randf_range(-.8, .8), span*.46, .58*SCALE, .91, true)

 var bytes := PackedByteArray()
 bytes.resize(SIZE*SIZE)
 for y in SIZE:
  for x in SIZE:
   var total := 0.
   for oy in SCALE:
    for ox in SCALE:
     total += tone[(y*SCALE+oy)*N + x*SCALE+ox]
   bytes[y*SIZE+x] = roundi(clampf(total/(SCALE*SCALE), 0., 1.) * 255.)
 var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_L8, bytes)
 var err := image.generate_mipmaps()
 if err == OK:
  err = ResourceSaver.save(image, OUTPUT, ResourceSaver.FLAG_COMPRESS)
 quit(err)
