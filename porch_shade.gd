extends RefCounted
# All measurements are local to the building. Bake only the occlusion from
# fixed masonry and timber, so moving light and open doors still work.

static func walls(batch,start:int,floor_y:float,eaves:float):
 for i in range(start,batch.vertices.size()):
  var p:Vector3=batch.vertices[i]
  var above=smoothstep(eaves-1.,eaves,p.y)
  var below=1.-smoothstep(floor_y,floor_y+.45,p.y)
  # The front wall is recessed much further under the tiles.
  var porch=smoothstep(1.,1.5,p.z)
  batch.colors[i]=batch.colors[i].darkened(.11*below+.16*above+porch*(.055+.10*above))

static func step_box(batch,p:Vector3,size:Vector3,col:Color):
 var start=batch.vertices.size()
 batch.box(p,size,col)
 for i in range(start,batch.vertices.size()):
  var corner:Vector3=batch.vertices[i]
  # Shade the inside angle of each tread and keep the nosing exposed.
  if corner.y<p.y or corner.z<p.z:
   batch.colors[i]=col.darkened(.22)

static func slab(batch,p:Vector3,size:Vector3,col:Color,posts:Array,post_z:float,wall_z:float):
 var u=Vector3.RIGHT*size.x*.5
 var v=Vector3.UP*size.y*.5
 var w=Vector3.BACK*size.z*.5
 # Same footprint as a Craft box. Only its top needs more than four
 # vertices. Build that surface once so there are no depth overlaps.
 batch.face(p-u-v+w,p+u-v+w,p+u+v+w,p-u+v+w,col)
 batch.face(p+u-v-w,p-u-v-w,p-u+v-w,p+u+v-w,col)
 batch.face(p-u-v-w,p+u-v-w,p+u-v+w,p-u-v+w,col)
 batch.face(p+u-v+w,p+u-v-w,p+u+v-w,p+u+v+w,col)
 batch.face(p-u-v-w,p-u-v+w,p-u+v+w,p-u+v-w,col)
 var xs=[-u.x,u.x]
 for post in posts:
  for offset in [-.48,-.13,.13,.48]:
   var x=post+offset
   if absf(x)<u.x:xs.append(x)
 xs.sort()
 var rows=[-w.z,wall_z-.35,wall_z,wall_z+.24,post_z-.48,post_z-.13,post_z+.13,w.z]
 var stride=xs.size()
 for z in rows:
  var recess=.10*(1.-smoothstep(wall_z,w.z,z))
  var sill=.19*(1.-smoothstep(0.,.45,absf(z-wall_z)))
  for x in xs:
   var nearest=INF
   for post in posts:nearest=minf(nearest,absf(x-post))
   var r=Vector2(nearest,z-post_z).length()
   var contact=.34*(1.-smoothstep(.15,.52,r))
   var k=batch.vertices.size()
   batch.vertices.append(p+Vector3(x,v.y,z))
   batch.normals.append(Vector3.UP)
   batch.colors.append(col.darkened(recess+sill+contact))
   if x==xs[0] or z==rows[0]:continue
   batch.indices.append(k-1)
   batch.indices.append(k-stride)
   batch.indices.append(k)
   batch.indices.append(k-1)
   batch.indices.append(k-stride-1)
   batch.indices.append(k-stride)
