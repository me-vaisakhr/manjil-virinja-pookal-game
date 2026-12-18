extends RefCounted

# World-space wind strength, shared by grass, fabric and hair. Clock is in seconds.
static func sample(time:float,position:Vector3,rain_fraction:float)->Vector3:
 var phase=time-.035*position.x-.012*position.z
 var front=.5+.5*sin(phase*.67+.54*sin(phase*.21))
 var ripple=.5+.5*sin(phase*1.47+sin(phase*.43))
 var angle=.23+.36*sin(phase*.29)+.12*sin(phase*.94)
 var gust=.17+.29*front+.12*ripple+clampf(rain_fraction,0.,1.)*(.26+.16*front)
 return Vector3(cos(angle),0.,sin(angle))*gust

static func update(m,time:float,rain:float,exposure:float,dt:float,relative:Vector3=Vector3.ZERO):
 var root:Node3D=m.root
 var target=(sample(time,root.global_position,rain)-relative*.055).limit_length(1.)*exposure
 var previous:Vector3=m.get("wind_world",Vector3.ZERO)
 m.wind_world=previous.lerp(target,1.-exp(-maxf(dt,0.)*5.2))
 m.breeze=root.global_basis.orthonormalized().inverse()*m.wind_world
