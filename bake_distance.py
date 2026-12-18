"""Rebuild distance meshes from the current Fleet geometry and enamel masks.
Run in the project directory with Python 3. No external packages required."""
import struct as s, json, math
from pathlib import Path
root=Path('fleet')
def n(f):return s.unpack('<I',f.read(4))[0]
def name(f):return f.read(n(f)).decode()
with (root/'enamel.kv').open('rb') as f:
    mask=json.loads(f.read(n(f)));response=f.read()
models='auto pinkauto taxi saloon matador goods classic lorry bus privatebus'.split()
for key in models:
    size=.069 if 'bus' in key or key in ('lorry','classic','goods') else .051
    pos=[];tri=[];touch=[];seen=set();full=0
    with (root/(key+'.kv')).open('rb') as f:
        for _ in range(n(f)):
            label,kind=name(f),name(f)
            x,y,z=s.unpack('<3f',f.read(12));v=n(f);k=n(f)
            vertices=f.read(40*v);indices=f.read(k*4);full+=k//3
            pts={};codes={};points=[]
            tags=mask.get(key,{}).get('layers',{}).get(label+'/'+kind,[0,[]])[1]
            paint={}
            for zone,lo,hi,off in tags:
                for j in range(lo,hi):paint[j]=(zone,response[off+2*(j-lo)])
            # Snap only for topology. Keep original positions and first-order
            # normals on the surviving vertices for a smooth silhouette.
            for i,(a,b,c,nx,ny,nz,r,g,h,_) in enumerate(s.iter_unpack('<10f',vertices)):
                a+=x;b+=y;c+=z
                cell=(round(a/size),round(b/size),round(c/size))
                if kind=='glass':r,g,h=.20,.26,.285
                if cell not in pts:pts[cell]=(a,b,c)
                code=(cell,round(nx),round(ny),round(nz),round(r*4),round(g*4),round(h*4),paint.get(i,('',0))[0])
                token=codes.setdefault(code,(pts[cell]+(nx,ny,nz,r,g,h,1.),paint.get(i)))
                points.append((cell,code,token))
            out={}
            for t in s.iter_unpack('<III',indices):
                p,q,r=(points[j] for j in t)
                if p[0]==q[0] or q[0]==r[0] or r[0]==p[0]:continue
                sig=tuple(sorted((p[0],q[0],r[0])))
                if sig in seen:continue
                seen.add(sig)
                for cell,code,(data,tag) in (p,q,r):
                    if code not in out:
                        out[code]=len(pos)
                        if tag:touch.append((len(pos),*tag))
                        pos.append(s.pack('<10f',*data))
                    tri.append(out[code])
    print(key,full,'->',len(tri)//3,flush=True)
    with (root/('far_'+key+'.kv')).open('wb') as f:
        f.write(s.pack('<II',1,4)+b'Body'+s.pack('<I',3)+b'far'+s.pack('<3fII',0,0,0,len(pos),len(tri)))
        f.writelines(pos);f.write(s.pack('<%dI'%len(tri),*tri))
        f.write(s.pack('<I',len(touch)))
        for j,zone,weight in touch:f.write(s.pack('<IBB',j,['body','roof','rims','seat','trim'].index(zone),weight))
