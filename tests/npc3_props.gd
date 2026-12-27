extends SceneTree
# Verify contacts on the generated skin itself and the animated wrist sockets.
const Chaya=preload("res://chaya.gd")
const Cover=preload("res://umbrella.gd")
const Work=preload("res://family_work.gd")
const Identity=preload("res://identity.gd")
const U=Vector3.UP
const DT=1./30.
class Trial extends "res://cast.gd":
 var hero
 var game_time=0.
 func surface_height(x,z):return preload("res://paddy_beds.gd").bund(x,z)
 func building_y(_x,_z):return 0.

var failures=0
func check(ok,msg):
 if not ok:
  failures+=1
  if failures<12:printerr("FAIL ",msg)

# Measure in the object's own frame. Find contacts for each finger on
# one side and the thumb on the other, plus the deepest skin intrusion.
func contact(label,mesh,radius:float,side:float,heights:Array,tool=false):
 var data=mesh.surface_get_arrays(0)
 var v=data[Mesh.ARRAY_VERTEX]
 var ix=data[Mesh.ARRAY_INDEX]
 var samples=v.duplicate()
 for j in range(0,ix.size(),3):
  var a=v[ix[j]]
  var b=v[ix[j+1]]
  var c=v[ix[j+2]]
  samples.append((a+b+c)/3.)
  samples.append((a+b)*.5)
  samples.append((b+c)*.5)
  samples.append((a+c)*.5)
 var lowest=INF
 var thumb=INF
 var pads=[INF,INF,INF,INF]
 for p in samples:
  var at=p-Work.PALM if tool else p
  var z=at.z if tool else at.y
  var u=Vector2(side*at.x,at.y if tool else at.z)
  var gap=u.length()-radius
  lowest=minf(lowest,gap)
  if u.y<-.65*radius:
   for i in 4:
    if absf(heights[i]-z)<.008:pads[i]=minf(pads[i],gap)
  elif u.x<-.5*radius and u.y>=-.12*radius:
   thumb=minf(thumb,gap)
 print("%s signed clearance in mm, minimum %.2f, furthest finger pad %.2f, thumb %.2f"%[label,lowest*1000.,pads.max()*1000.,thumb*1000.])
 check(lowest>-.0015,label+" clipping through contact surface")
 for p in pads:check(p<.002,label+" floating finger")
 check(thumb<.0025,label+" thumb does not oppose grip")

func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=487
 for i in 2:
  var p=Identity.preset(i)
  g.person(Vector3(-6.34,.32,5.),p.shirt,p.cloth,p.hair,p.female,-PI*.5,p)
 g.hero=g.cast[0]
 var m=g.cast[1]
 var tea=Chaya.new()
 tea.setup(g)
 for i in 2:
  contact("cup "+str(i),tea.cups[i].grip.mesh,Chaya.RAD[i]+.002,2.*i-1.,[.079,.059,.040,.022])
 check(tea.begin(g,false),"tea pouring starts")
 var held=0
 for t in 235:
  g.pose(m,DT,0.)
  tea.tick(g,DT)
  if tea.cups[0].grip.visible and tea.cups[1].grip.visible:
   held+=1
   check(not m.hands[0].visible and not m.hands[1].visible,"duplicate hands while pouring")
 check(held>180 and tea.error<.004,"tea pull sockets")
 check(m.hands[0].visible and m.hands[1].visible,"hands released after serving")
 var cover=Cover.new()
 var shade=cover._build(m)
 contact("umbrella",shade.node.get_node("CurledFingers").mesh,.0173,1.,[.030,.010,-.008,-.025])
 var offset=0.
 for t in 65:
  g.game_time+=DT
  g.pose(m,DT,1.3)
  cover._step(m,DT,true,false)
  cover._place(g,m,shade,DT)
  offset=maxf(offset,shade.node.to_global(Cover.WRIST).distance_to(m.hands[1].global_position))
 check(offset<.0003 and cover.covered(m) and not m.hands[1].visible,"umbrella socket")
 cover._step(m,DT,false,true)
 check(m.hands[1].visible and not shade.node.visible,"umbrella release")
 m.root.position=Vector3(9.,0.,preload("res://paddy_beds.gd").work_z(false))
 m.root.rotation.y=0.
 var work=Work.new()
 var initial=[m.hands[0].mesh,m.hands[1].mesh]
 for spacing in [Work.GRIP,Work.PICK_GRIP]:
  var name0="hoe" if spacing==Work.GRIP else "pick"
  # Independent shaft radii at each hand's station on the tapered wood.
  var radii=[.0194,.0210] if spacing==Work.GRIP else [.0217,.02325]
  var tool=work._piece(m,0,"Field worker" if spacing==Work.GRIP else "Road worker")
  var a={"m":m,"greet":0.,"seed":5,"task":"Working"}
  var drift=0.
  for t in 90:
   g.pose(m,DT,0.)
   work._dig(g,a,tool,t*DT,DT,spacing==Work.GRIP)
   for i in 2:
    if t==0:
     check(m.hands[i].visible and initial[i]!=m.hands[i].mesh,name0+" fitted grip")
     contact(name0+" "+str(i),m.hands[i].mesh,radii[i],2.*i-1.,[-.030,-.010,.010,.029],true)
    var palm=m.hands[i].to_global(Work.PALM)
    drift=maxf(drift,palm.distance_to(tool.to_global(-U*spacing*i)))
  check(drift<.001,name0+" grip drift "+str(drift))
  print(name0," maximum grip drift in metres ",drift)
 work._open(m)
 for i in 2:check(initial[i]==m.hands[i].mesh,"restored open hand")
 print("H3 props, tea error ",tea.error,", umbrella error ",offset,", failures ",failures)
 g.free()
 quit(int(failures>0))
