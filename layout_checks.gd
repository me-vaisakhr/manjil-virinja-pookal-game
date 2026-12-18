extends RefCounted

# Survey placement and check the car and pedestrian obstacle source. Outside
# each settlement, reserve at least 5.5 m either side of all lane centrelines.
static func run(g):
 var houses={}
 for f in g.frontages:
  if f.kind=="house":houses[f.center]=true
 var correct=true
 var initial={}
 for row in g.gates.all:
  if not houses.has(row.plot.center) or initial.has(row.id):correct=false
  initial[row.id]=true
  houses.erase(row.plot.center)
  if row.panels.size()!=4 or row.open!=row.block.disabled:correct=false
 g.check(correct and houses.is_empty() and initial.size()==191,"all 191 houses have unique folding gates and matching collision states")
 var central=0
 var styles={}
 var clear=true
 var safe=true
 var coverage={}
 var gate_count=0
 var zone={}
 var least=INF
 var water=INF
 for h in g.plot_blockers:
  var p=h.position
  var size=h.shape.size*.5
  if not h.is_inside_tree() or h.disabled or h.get_parent()!=g.walls:safe=false
  if h.get_meta("property","")=="Gatepost":gate_count+=1
  for i in range(floori((p.x-size.x-.49)/8.),floori((p.x+size.x+.49)/8.)+1):
   for j in range(floori((p.z-size.z-.49)/8.),floori((p.z+size.z+.49)/8.)+1):
    var k=Vector2i(i,j)
    if not zone.has(k):zone[k]=[]
    zone[k].append(h)
  if absf(p.x)<91. and absf(p.z)<79.:continue
  for a in [-1.,1.]:
   for b in [-1.,1.]:least=minf(least,g.road_distance(p.x+size.x*a,p.z+size.z*b))
 for c in g.courts:
  if c.central:central+=1
  styles[c.style]=1
  # A full body can walk between the posts from outside to inside.
  for t in [-.39,.0,.49]:
   var p=c.gate+c.front*t
   for body in zone.get(Vector2i(floori(p.x/8.),floori(p.z/8.)),[]):
    var size=body.shape.size*.5
    if absf(p.x-body.position.x)<size.x+.342 and absf(p.z-body.position.z)<size.z+.342:clear=false
 for hut in g.hut_sites:
  var p=hut.center
  var size=hut.half
  water=minf(water,g.bank_clearance(p.x,p.z,size.x,size.z))
  if absf(p.x)<80. and absf(p.z)<65.:coverage[0]=true
  else:coverage[1]=true
  for j in range(-3,4):
   for k in range(-3,4):
    var y=g.survey.at(p.x+j*size.x*.28,p.z+k*size.z*.28)
    if y>p.y+.414 or y<p.y-1.07:safe=false
  var walk=g.clear_new_plot(p)
  if walk==p or walk!=g.clear_new_plot(walk):safe=false
 g.check(central>=10 and styles.size()==4 and g.courts.size()>90,"home compounds vary between laterite, plaster, palm weave and split bamboo")
 g.check(gate_count==2*g.courts.size() and clear,"gate openings remain clear for walking between solid posts")
 g.check(least>5.5,"regional compounds leave village through-roads and footpaths unobstructed")
 g.check(g.hut_sites.size()>=16 and coverage.size()==2 and water>1.,"field huts stand on dry ground in Kadavu and the outer district")
 g.check(safe,"solid compounds and hut plinths follow terrain, with clear exits for legacy saves")
 print("COURTYARDS   ",g.courts.size()," fenced / ",g.hut_sites.size()," huts / ",g.frontages.size()," sites / nearest rural road %.2f m, nearest hut to water %.2f m"%[least,water])
