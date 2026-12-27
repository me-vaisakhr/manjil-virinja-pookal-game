# Rebuild the 8 m asphalt wear tile with godot --headless --script res://art/bake_road.gd
# Linear RGBA data. R is intact bitumen, G is depth below grade, BA is the XZ normal.
extends SceneTree

const N = 512
const TILE_M = 8.
const DEPTH_M = .024
const LIP_PX = 1.7
var image = Image.create(N, N, false, Image.FORMAT_RGBA8)
var rng = RandomNumberGenerator.new()
var grit := PackedFloat32Array()

# Keep paths continuous in unwrapped coordinates. Wrap only the final texels.
func dab(p: Vector2, radius: float, strength: float) -> void:
 var pad = ceili(radius + LIP_PX)
 # Small pits and the tips of hairline fractures barely dent the surface.
 var depth = strength * strength * minf(1., .57 + .52 * radius)
 for y in range(roundi(p.y) - pad, roundi(p.y) + pad + 1):
  for x in range(roundi(p.x) - pad, roundi(p.x) + pad + 1):
   var dist = p.distance_to(Vector2(x, y))
   if dist >= radius + LIP_PX: continue
   var u = posmod(x, N)
   var v = posmod(y, N)
   var coverage = clampf(radius + .5 - dist, 0., 1.)
   # Vary the width of the broken lip independently of the dark core.
   # Overlapping cuts share the deepest recess, even where paths join.
   var width = strength * lerpf(.58, LIP_PX, grit[v*N+u])
   var bevel = 1. - smoothstep(-.25, width, dist - radius)
   var c = image.get_pixel(u, v)
   c.r = minf(c.r, 1. - coverage * strength)
   c.g = maxf(c.g, depth * (.70 * coverage + .30 * bevel))
   image.set_pixel(u, v, c)

func bake_normals() -> void:
 # Height is negative depth. Difference the quantized depths across the
 # repeat boundary so the normals agree with the actual parallax surface.
 var step_m = TILE_M / N
 for y in N:
  for x in N:
   var dx = image.get_pixel((x+1)%N, y).g - image.get_pixel(posmod(x-1,N), y).g
   var dz = image.get_pixel(x, (y+1)%N).g - image.get_pixel(x, posmod(y-1,N)).g
   if dx == 0. and dz == 0.: continue
   var n = Vector3(dx * DEPTH_M, 2. * step_m, dz * DEPTH_M).normalized()
   var c = image.get_pixel(x, y)
   c.b = n.x * .5 + .5
   c.a = n.z * .5 + .5
   image.set_pixel(x, y, c)

# Split at irregular bends. Vary the width at each scale down to loose stones.
func crack(a: Vector2, b: Vector2, ra: float, rb: float, branches := true) -> void:
 var span = a.distance_to(b)
 if span < 3.:
  var steps = maxi(1, ceili(span * 1.6))
  for i in steps + 1:
   var t = float(i) / steps
   dab(a.lerp(b, t), lerpf(ra, rb, t), 1.)
  if rng.randf() < ra * .41:
   var chip = a + Vector2.from_angle(rng.randf() * TAU) * (ra + rng.randf_range(.2, 2.2))
   dab(chip, rng.randf_range(.4, 1.3), rng.randf_range(.28, .82))
  return
 var side = (b - a).orthogonal()
 var mid = a.lerp(b, rng.randf_range(.38, .62)) + side * rng.randf_range(-.18, .18)
 var radius = clampf((ra + rb) * rng.randf_range(.355, .63), .15, 2.)
 crack(a, mid, ra, radius, branches)
 crack(mid, b, radius, rb, branches)
 if not branches: return
 # A few short fissures fork and taper. Others rejoin around broken flakes.
 if span > 37. and span < 88. and rng.randf() < .72:
  var fork = side.rotated(rng.randf_range(-.86, .86)) * rng.randf_range(.35, 1.)
  crack(mid, mid + (fork if rng.randf() < .5 else -fork), radius * .74, .12, false)
 elif span > 13. and span < 39. and radius > .6 and rng.randf() < .21:
  var rim = mid + side * (.42 if rng.randf() < .5 else -.42)
  crack(a, rim, ra * .58, radius * .67, false)
  crack(rim, b, radius * .67, rb * .6, false)

func _initialize() -> void:
 # A separate seed leaves the original coverage and fracture paths intact.
 rng.seed = 31617
 grit.resize(N*N)
 for i in N*N:
  grit[i] = rng.randf()
 rng.seed = 50719
 image.fill(Color(1., 0., .5, .5))
 # Breaks along the length of the road and across it, with quiet areas between.
 var a = Vector2(108, 161)
 var b = Vector2(166, 219)
 var c = Vector2(241, 167)
 crack(Vector2(-54, 102), a, .12, 1.45)
 crack(a, b, 1.45, 1.2)
 crack(a, c, 1.25, .85)
 crack(b, c, 1.15, .85)
 crack(b, Vector2(193, 369), 1.2, .12)
 crack(c, Vector2(345, 97), .85, .12)
 var d = Vector2(408, 349)
 var e = Vector2(355, 426)
 crack(Vector2(456, 202), d, .12, 1.58)
 crack(d, e, 1.58, 1.34)
 crack(e, Vector2(398, 554), 1.34, .12)
 crack(e, Vector2(288, 388), 1., .15)
 crack(d, Vector2(554, 316), 1.32, .12)
 for i in 9:
  var p = Vector2(rng.randf(), rng.randf()) * N
  var offset = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30., 69.)
  crack(p - offset, p, .12, .82)
  crack(p, p + offset.rotated(rng.randf_range(-.8, .8)), .82, .12)
 # Clusters of shallow pits where the aggregate has worked loose.
 for i in 58:
  var center = Vector2(rng.randf(), rng.randf()) * N
  var spread = rng.randf_range(3., 13.)
  for j in rng.randi_range(9, 50):
   var pit = center + Vector2(rng.randfn(), rng.randfn()) * spread
   dab(pit, rng.randf_range(.21, 1.24), rng.randf_range(.13, .47))
 bake_normals()
 var err = image.generate_mipmaps()
 if err == OK:
  err = ResourceSaver.save(image, "res://art/road_wear.res", ResourceSaver.FLAG_COMPRESS)
 if err != OK:
  push_error("Asphalt wear bake failed with error %s" % error_string(err))
 quit(err)
