extends RefCounted

# Small-angle flotation for a six metre vallam. Each boat keeps its own
# velocity and waterline even when the ferry route replaces its transform.
# The spring damping and added mass are tuned for the game hull.
const STATION=1.76
const BEAM=.445
const END_BEAM=.24
const HELM=68.
const PASSENGER=58.
const THWART=1.122
var state=Vector3.ZERO # elevation, pitch, roll
var velocity=Vector3.ZERO
var ready=false

func reset():
 ready=false
 velocity=Vector3.ZERO

# (Hull origin above water in m, second moment of waterplane in m⁴).
# Integrating the immersed station widths in handcraft.py over the
# keel in fresh water gives the following equilibria at the crew loads.
# More of the flared sides enter the water as each passenger boards.
static func hydrostatics(kg):
 if kg<=HELM:return Vector2(.14729,1.884).lerp(Vector2(.117,2.887),kg/HELM)
 if kg<=HELM+PASSENGER:return Vector2(.117,2.887).lerp(Vector2(.09494,3.532),(kg-HELM)/PASSENGER)
 return Vector2(.09494,3.532).lerp(Vector2(.07499,4.069),(kg-HELM-PASSENGER)/PASSENGER)

static func purchase(u):
 return smoothstep(.132,.19,u)*(1.-smoothstep(.432,.49,u))

static func transfer(progress):
 # Share crossing.gd's interval between planting the inside foot and sitting.
 return smoothstep(.493,.742,progress)

static func _water(g,ripples,p):
 var surface=g.wave_height(p,g.water_clock)
 if ripples:surface+=.45*clampf(ripples.height_at(p),-.07,.07)
 return surface

# Crew fractions on the centre, aft and forward seats, respectively.
# The dock, travel and boarding paths share this integrator. Only the
# navigators determine horizontal position and heading.
func step(g,hull,yaw,dt,crew:Vector3,edge=0.,speed=0.,turn=0.,blade=0.,thrust=0.):
 if dt<=0.:return
 var p=hull.position
 if not ready:
  state=Vector3(p.y,hull.rotation.x,hull.rotation.z)
  ready=true
 var axes=Basis(Vector3.UP,yaw)
 var aft=axes.z*STATION
 var beam=axes.x*BEAM
 var ripples=g.get("disturbance")
 var edge_offset=axes.x*END_BEAM
 var fore_l=_water(g,ripples,p-aft-edge_offset)
 var fore_r=_water(g,ripples,p-aft+edge_offset)
 var rear_l=_water(g,ripples,p+aft-edge_offset)
 var rear_r=_water(g,ripples,p+aft+edge_offset)
 var fore=(fore_l+fore_r)*.5
 var rear=(rear_l+rear_r)*.5
 var port=_water(g,ripples,p-beam)
 var starboard=_water(g,ripples,p+beam)
 var centre=_water(g,ripples,p)
 var level=(fore+rear)*.22+(port+starboard)*.14+centre*.28
 var pitch=atan((fore-rear)/(2.*STATION))
 var roll=atan((starboard-port)/(2.*BEAM))
 # Positive trim raises the bow. Reserve 5 mm at the waterline for the
 # coarser rendered surface between sampling stations.
 var load_kg=HELM*crew.x+PASSENGER*(crew.y+crew.z)
 var balance=hydrostatics(load_kg)
 var y=level+balance.x+.005
 pitch+=THWART*PASSENGER*(crew.y-crew.z)/(1000.*balance.y)
 # Pressure lifts the leading end at speed. The paddler leans over the
 # right rail on the power stroke. A turn shifts weight to the outside.
 pitch+=.00052*speed*absf(speed)-.000014*thrust
 roll-=.094*edge+.035*blade+.011*speed*turn
 var target=Vector3(y,clampf(pitch,-.06,.06),clampf(roll,-.138,.138))
 # Damped restoring forces. Added passengers slow the response. Bound
 # catch-up and substep the springs independently of the render rate.
 var inertia=270./(202.+load_kg)
 var stiffness=Vector3(96.,72.,52.)*inertia
 var damping=Vector3(13.,10.,7.5)*sqrt(inertia)
 var elapsed=minf(dt,.25)
 var n=ceili(elapsed*100.)
 var tick=elapsed/n
 for i in n:
  velocity+=((target-state)*stiffness-velocity*damping)*tick
  state+=velocity*tick
 # Slats extend 43 mm below the origin, about 240 mm either side.
 # At the limit of a heavy roll the low side immerses more hull volume.
 # Stop downward travel before a sampled crest reaches those slats.
 var front=maxf(fore_l+END_BEAM*state.z,fore_r-END_BEAM*state.z)-STATION*state.y
 var back=maxf(rear_l+END_BEAM*state.z,rear_r-END_BEAM*state.z)+STATION*state.y
 var mid=centre+END_BEAM*absf((starboard-port)/(2.*BEAM)-state.z)
 var floor_level=maxf(mid,maxf(front,back))+.048
 if state.x<floor_level:
  state.x=floor_level
  velocity.x=maxf(0.,velocity.x)
 hull.position.y=state.x
 hull.rotation=Vector3(state.y,yaw,state.z)
