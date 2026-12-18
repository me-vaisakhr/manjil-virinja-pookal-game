"""Build an index of moving faces for the original .kv coachwork.

Run with Python 3 from this directory after changing a vehicle master.
The exporter only reads meshes. Actual vertex colours remain on the
vehicle so each released bonnet follows the selected hand-painted finish.
"""
import collections, json, math, pathlib, struct, sys
import meshio4
from pathlib import Path

# Map small coherent groups in the workshop sources. Preserve glass,
# brake hoses, steering pivots and the seals around each opening.
TAGS = {
 'coachwork.py': [(301,301,'needle'), (341,341,'needle'), (361,361,'stick'),(363,363,'knob')],
 'cars.py': [(228,229,'top'), (251,252,'top'), (255,256,'top')],
 'trucks.py': [(314,314,'top'),(317,317,'top'),(323,325,'top'),(331,332,'top'),(336,336,'top')],
 'heritage.py': [(127,127,'cowl'),(146,146,'top'),(468,470,'top'),(472,472,'top')],
 'autorickshaw.py': [(133,133,'sheet'),(135,137,'top'),(142,145,'top')],
 'pinkauto.py': [(161,161,'sheet'),(163,165,'top'),(170,173,'top')],
 'matador.py': [(134,135,'top')],
 'coach.py': [(257,266,'top')],
 'scooter.py': [(321,321,'needle')],
 'bullet.py': [(490,490,'needle')],
}
def tag(f):
 while f:
  source=f.f_code.co_filename
  if source=='cars.py' and f.f_locals.get('nose') is False:
   # Leave the parcel shelf, hinge pins, rear wings and bottom valance fixed.
   if f.f_lineno==228:return 'deck'
   if f.f_lineno==234:return 'apron'
   if f.f_lineno in (241,242) or 445<=f.f_lineno<=478:return 'boot'
   if f.f_lineno==252 and f.f_locals.get('a',0)>0:return 'boot'
  if source in TAGS:
   for a,b,label in TAGS[source]:
    if a<=f.f_lineno<=b:
     if source=='cars.py' and (not f.f_locals.get('nose') or (a==251 and f.f_locals.get('a',0)<0)):return
     if source=='coachwork.py' and a==301 and f.f_locals['r']<.05:return
     return label
  f=f.f_back

running=collections.defaultdict(int)
batches=collections.defaultdict(list)
def note(key,kind,faces):
 d=(key,kind)
 mark=tag(sys._getframe(1))
 start=running[d]
 for poly in faces:
  end=running[d]+(len(poly)-2)*3
  if mark:
   if batches[d] and batches[d][-1][0]==mark and batches[d][-1][-1]==running[d]:
    batches[d][-1][-1]=end
   else:batches[d].append([mark,running[d],end])
  running[d]=end

def store(name,data,pivots,*args):
 f=open('fleet/'+name+'.kv','rb')
 def n():return int.from_bytes(f.read(4),'little')
 def word():return f.read(n()).decode()
 out={}
 for i in range(n()):
  d=word(),word()
  pivot=struct.unpack('<3f',f.read(12))
  count=n(); total=n()
  assert running[d]==total,(name,d,total,running[d])
  if not batches[d]:
   f.seek(count*40+total*4,1);continue
  verts=[tuple(x+y for x,y in zip(v[:3],pivot)) for v in struct.iter_unpack('<10f',f.read(count*40))]
  idx=struct.unpack('<%dI'%total,f.read(total*4))
  def pt(i):return verts[idx[i]]
  def store_chunk(mark,a,b):
   nd='/'.join(d)
   info=out.setdefault(nd,[total,[]])
   if info[1] and info[1][-1][0]==mark and info[1][-1][-1]==a:
    info[1][-1][-1]=b
   else:info[1].append([mark,a,b])
  for mark,a,b in batches[d]:
   if mark=='deck':
    # Both panels are lofted in rows. Keep the first rows below the glass.
    assert b-a==32*26*6
    store_chunk('boot',a+32*6*(7 if name=='taxi' else 5),b)
    continue
   if mark=='apron':
    assert b-a==36*22*6
    store_chunk('boot',a,a+36*6*(16 if name=='taxi' else 17))
    continue
   if mark!='cowl':store_chunk(mark,a,b);continue
   # Only the crown opens on the pressed metal cab.
   for j in range(a,b,3):
    if min(pt(j+k)[1] for k in range(3))>.84:store_chunk('top',j,j+3)
  for label in sorted({row[0] for row in out['/'.join(d)][1]}):
   pts=[pt(j) for m,a,b in out['/'.join(d)][1] if m==label for j in range(a,b)]
   print(name,d,label,len(pts),[[round(v,4) for v in extreme] for extreme in zip(map(min,zip(*pts)),map(max,zip(*pts)))])
 assert out
 registry[name]=out
 running.clear();batches.clear()

if __name__=='__main__':
 registry={}
 meshio4.store=store
 src=Path('coachwork.py').read_text().replace(' verts,polys,col,shade=data[key,kind]',' note(key,kind,faces);verts,polys,col,shade=data[key,kind]')
 sys.argv[:]=['coachwork.py','taxi','saloon','lorry','goods','bus','privatebus','classic','auto','pinkauto','matador','bullet','scooter','jeep']
 exec(compile(src,'coachwork.py','exec'),{'note':note})
 assert len(registry)==13
 Path('fleet/tooling.kv').write_text(json.dumps(registry,separators=(',',':')))
