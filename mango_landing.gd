extends RefCounted
# World units are metres and seconds. Only airborne and rolling fruit tick.
const GRAVITY := 9.81
const STEP := 1.0 / 120.0
const UP := Vector3.UP
const SIDE := PI * .5
# A rebound below ~6 mm is lost in the grass and the skin of the fruit.
const MIN_REBOUND := .35

static func impulse(impact: Vector3, normal: Vector3) -> Vector3:
 # The stone transfers mostly normal momentum. A grazing hit carries very
 # little of the sideways velocity through to the much heavier mango.
 var approach := maxf(0., -impact.dot(normal))
 var tangent := impact + normal * approach
 return (-normal * (.17 * approach) + (tangent * .03).limit_length(.10 * approach)).limit_length(1.16)

static func drop(f, initial: Vector3, rng):
 f.state = "fall"
 f.v = initial
 f.age = 0.
 f.hits = 0
 f.angle = f.obj.rotation.z
 f.spin = rng.randf_range(-1., 1.) * (1.8 + 4.2 * initial.length())
 f.rolling = false

static func _support(angle: float) -> float:
 # Lowest point of the actual off-centre cross sections in groves.gd.
 # The broad side, tapered end and stem all have different clearances.
 var s := sin(angle)
 var c := cos(angle)
 var w := absf(s)
 var low := maxf(.147*c + .029*s + .003*w, .120*c + .014*s + .049*w)
 low = maxf(low, .066*c + .005*s + .086*w)
 low = maxf(low, -.018*c + .105*w)
 low = maxf(low, -.082*c - .005*s + .085*w)
 low = maxf(low, -.114*c - .005*s + .051*w)
 return maxf(low, -.164*c + .012*w) + .001

static func _roll(g, f, dt: float) -> bool:
 var left := minf(dt, f.roll_time - f.roll_age)
 var t: float = minf(1., (f.roll_age + left) / f.roll_time)
 var p: Vector3 = f.obj.position
 # Integrate a linearly decaying roll, then rock the fruit onto its side.
 p += f.v * left * (1. - (f.roll_age + .5 * left) / f.roll_time)
 f.roll_age += left
 f.angle = lerpf(f.start_angle, f.rest_angle, t*t*(3.-2.*t)) + f.spin * f.roll_time * t * (1.-t)*(1.-t)
 p.y = g.surface_height(p.x,p.z) + _support(f.angle)
 f.obj.position = p
 f.obj.rotation.z = f.angle
 if t < .99999: return false
 f.spin = 0.
 f.v = Vector3.ZERO
 f.state = "ground"
 return true

static func _step(g, f, dt: float) -> bool:
 if f.rolling: return _roll(g, f, dt)
 var p: Vector3 = f.obj.position
 var v: Vector3 = f.v
 var q := p + (v - UP * (.5 * GRAVITY * dt)) * dt
 var angle: float = f.angle + f.spin * dt
 var end_gap: float = q.y - g.surface_height(q.x,q.z) - _support(angle)
 if end_gap > 0.:
  f.v = v - UP * (GRAVITY * dt)
  f.angle = angle
  f.obj.rotation.z = angle
  f.obj.position = q
  return false

 # Resolve impact inside the step. A short hop must not disappear at 30 Hz.
 var gap: float = maxf(0., p.y - g.surface_height(p.x,p.z) - _support(f.angle))
 var hit_dt := dt * gap / maxf(.000001, gap - end_gap)
 p += (v - UP * (.5 * GRAVITY * hit_dt)) * hit_dt
 v.y -= GRAVITY * hit_dt
 f.angle += f.spin * hit_dt
 p.y = g.surface_height(p.x,p.z) + _support(f.angle)
 f.obj.position = p
 f.obj.rotation.z = f.angle
 # Sample the grade only at contact. The restitution depends on ripened
 # flesh vs tip, and on the wetness of the earth, not a bounce counter.
 var nx: float = g.surface_height(p.x-.08,p.z) - g.surface_height(p.x+.08,p.z)
 var nz: float = g.surface_height(p.x,p.z-.08) - g.surface_height(p.x,p.z+.08)
 var n := Vector3(nx,.16,nz).normalized()
 var speed := maxf(0., -v.dot(n))
 var rain: float = clampf(g.weather_amount, 0., 1.)
 var rebound := speed * (.182 + .091 * absf(sin(f.angle)) - .061 * rain)
 var tangent := (v + n * speed).limit_length(1.16) * (.57 - .13 * rain)
 if speed > .85 and p.distance_squared_to(g.pos) < 100.:
  g.sound(144.+speed*2.,.135,.37,clampf(speed*.022,.028,.19))
 f.spin *= .57
 if rebound >= MIN_REBOUND:
  f.hits += 1
  f.v = tangent + n * rebound
  # Carry the remaining fraction through the brief upward leg.
  var rest := dt - hit_dt
  p += (f.v - UP * (.5 * GRAVITY * rest)) * rest
  f.v.y -= GRAVITY * rest
  f.angle += f.spin * rest
  p.y = maxf(p.y, g.surface_height(p.x,p.z) + _support(f.angle))
  f.obj.position = p
  f.obj.rotation.z = f.angle
  return false
 f.rolling = true
 f.v = Vector3(tangent.x, 0., tangent.z)
 f.roll_age = 0.
 f.roll_time = .22 + f.v.length() * .34
 f.start_angle = f.angle
 f.rest_angle = SIDE + PI * roundf((f.angle + f.spin * .08 - SIDE) / PI)
 return _roll(g, f, dt - hit_dt)

static func update(g, f, dt: float) -> bool:
 # Bound the integration step while preserving elapsed time, including
 # when the game falls below 60 fps. No temporary nodes or arrays.
 while dt > .0000001:
  var elapsed := minf(STEP, dt)
  f.age += elapsed
  if _step(g, f, elapsed): return true
  dt -= elapsed
 return false
