"""Rebuild fleet/enamel.kv after changing the coachwork geometry.
Run from the game directory with standard CPython. The unshaded colours
and component names come from the model builders. Traversing their faces
in export order preserves the exact per-vertex material assignments, even
across duplicate locations at seams. Never writes over the original meshes.
"""
import sys,struct,json,meshio4
from collections import defaultdict
from pathlib import Path as P
from wear import each

calls = defaultdict(list)
parts = {}
def audit(label, kind, h, faces):
    f = sys._getframe(2)
    while f.f_code.co_name in ('loft','patch','panel','box','blob','stack','tube','line','ring','welt','quad','lathe','rectside','arch_panel','mudguard','window','outline','pull_bar','frame','tyres'):
        f = f.f_back
    fun=f.f_code.co_name
    line=f.f_lineno
    calls[label,kind].append((sum((len(poly)-2)*3 for poly in faces), fun,line,h,len(faces)))

def store(name,data,pivots,togame,clr,linear):
    if name=='paddle':
        calls.clear()
        return
    raw=P('fleet/'+name+'.kv').read_bytes()
    parts[name]=[]
    for label,kind,p,n,pos in each(raw):
        segments=calls[label,kind]
        count=struct.unpack_from('<I',raw,pos-4)[0]
        assert count==sum(x[0] for x in segments),(name,label,kind)
        triangles=memoryview(raw)[pos+n*40:pos+n*40+count*4].cast('I')
        start,idx,fi=0,0,0
        rows=[]
        for length,fn,line,c,nf in segments:
            c=data[label,kind][2][fi];fi+=nf
            seg=triangles[idx:idx+length]
            end=max(seg)+1
            assert min(seg)==start,(name,label,kind,fn,line)
            rows.append((start,end,fn,line,c))
            start=end;idx+=length
        assert start==n
        parts[name].append((label,kind,n,rows))
    calls.clear()
    print(name,'faces checked',flush=True)

def run():
    meshio4.store=store
    src=P('coachwork.py').read_text()
    src=src.replace(' verts,polys,col,shade=data[key,kind]',' audit(key,kind,h,faces);verts,polys,col,shade=data[key,kind]')
    exec(compile(src,'coachwork.py','exec'),dict(audit=audit))


# Factory pigments by part. Accent refers to a visibly distinct physical part:
# saloon brightwork, bus waist band, lorry slats, motorcycle pinstripes, etc.
from math import sin,cos
import wear
codes={
 'taxi':'151d21 e6ab27 d6cebb 956244 c1c5bc',
 'saloon':'92b3c2 92b3c2 d6cebb 643229 c1c5bc',
 'auto':'f9be17 c79462 1c1e20 d8a163 111518',
 'pinkauto':'ec99bd 51303b 964345 482b32 17171e',
 'jeep':'315e73 968466 acb6ac 695842 2b4850',
 'bus':'d3261c f9d584 a7794c 176667 f9d584',
 'privatebus':'82333e 82333e 60302a 176667 e7d7b6',
 'lorry':'ff9d08 ff9d08 503b2c 202e2c 213d62',
 'goods':'ffdc25 ffdc25 c23a21 202e2c b3291b',
 'classic':'e89c25 e89c25 304737 202e2c 174c44',
 'matador':'ecaa19 f1b428 777364 583f32 b47a19',
 'bullet':'11171a - d3d1cc 292727 d7aa50',
 'scooter':'1996be - 999e99 282426 166788',
 'bike':'17191b - c1c5bc 443630 deb268',
 'canoe':'2b302d - - 9d9079 887962'
}
channels='body roof rims seat trim'.split()
def match(name,label,kind,fn,line,c,colors):
    body,roof,rims,seat,trim=colors
    if label.startswith(('Driver','Rider','Conductor','Steering','Passenger')) or kind in ('skin','tyre','glass','lens'):return
    if fn in ('script','marking','plate','registration','sign','dial','occupant','headlight'):return
    # Keep contrasting data plates and decals readable even on white/black paint.
    if fn=='lorry' and line in (422,423):return
    if fn=='bullet' and line==88:return
    if name in ('auto','pinkauto') and label=='Body' and kind in ('matte','alloy'):return
    if name=='scooter' and fn=='spin' and c==rims:return 'rims'
    if name=='jeep' and c==rims:return 'rims'
    if 'Wheel' in label:
        if name=='bike':return 'rims' if c==rims and fn=='roadster' and line in (200,203) else None
        if c==rims:return 'rims'
        return
    if fn=='cushion' and c!='596160':
        if name in ('bus','privatebus') and c not in ('176667','1f8889','0f4243','135556','1d7e80','1d7f80'):return
        return 'seat'
    if name in ('taxi','saloon'):
        if fn=='saloon' and line in (39,151):return 'roof'
        if c==body:return 'body'
        if fn=='saloon' and c==trim and line in (70,84,149,153,399,406,468,487,495,499,500,503,506,509):return 'trim'
        if fn=='saloon' and (c==seat or line in (73,78,144,551)):return 'seat'
    if name in ('auto','pinkauto'):
        if c in (body,'d47e9e','c69024'):return 'body'
        if c in (roof,'95582f','a67049','49332f','9a7662'):return 'roof'
        if c==trim and line not in (227,228,242):return 'trim'
    if name=='jeep':
        if c in (body,'3e6d82'):return 'body'
        if c in (roof,'67583f','b3a184','bca685'):return 'roof'
        if c==trim:return 'trim'
    if name in ('bus','privatebus'):
        if fn in ('bus','privatebus') and line in (203,208,212,427,432,436):return 'roof'
        if c in (body,'962119'):return 'body'
        if c==trim and fn in ('bus','privatebus') and line not in (235,345,459,461,467,497,529):return 'trim'
    if name in ('lorry','goods','classic'):
        if fn=='lorry' and line in (571,574) or fn=='classic' and line in (246,249):return 'roof'
        if c==body or name=='lorry' and c=='f8950c':return 'body'
        if fn in ('lorry','plamp') and line in (325,334,335,336,353,354,441,466,480) or fn=='classic' and line==197:return 'body'
        if (name=='lorry' and c in ('365783','2d4672','324e7a','304569','2e3e63','33497e','344c79')) or c==trim:return 'trim'
    if name=='matador':
        if c==body or c=='ffc11c':return 'body'
        if c==roof:return 'roof'
        if c==trim:return 'trim'
        if c==seat:return 'seat'
    if name=='canoe':
        if line in (25,32,33) or c=='30332c':return 'body'
        if c in ('887962','786953','a69173','645743','4f483b','4b473b'):return 'trim'
        if line in (85,90):return 'seat'
    if name in ('scooter','bullet','bike'):
        if c==body or name=='scooter' and c=='39b4da':return 'body'
        if c in (trim,'e4c465','963d2c'):return 'trim'
        if c in (seat,'3c3838'):return 'seat'

def bake():
    # A byte pair per selected vertex. Reconstruct local occlusion by comparing a
    # zero-light and full-light bake, preserving baked-in grime as an additive
    # pigment independent of the user's colour. The second byte is the road
    # exposure used for additional fading and laterite dust on older vehicles.
    data=bytearray()
    metadata={}
    rgb=lambda h:tuple(x/255 for x in bytes.fromhex(h))
    for key,surfaces in parts.items():
        base=codes[key].split()
        defaults={s:h for s,h in zip(channels,base) if h!='-'}
        meta={'defaults':defaults,'layers':{}}
        metadata[key]=meta
        raw=P('fleet/'+key+'.kv').read_bytes()
        blocks=list(each(raw))
        compact=[]
        original=bytearray()
        groups=[]
        stats=defaultdict(int)
        for index,(label,kind,n,rows) in enumerate(surfaces):
            sel=[]
            lab,k,pivot,count,pos=blocks[index]
            assert (label,kind,n)==(lab,k,count)
            for start,end,fn,line,c in rows:
                token=match(key,label,kind,fn,line,c,base)
                if token is None:continue
                if sel and sel[-1][0]==token and sel[-1][1]==c and sel[-1][3]==start:
                    sel[-1][3]=end
                else:sel.append([token,c,start,end])
            if not sel:continue
            layers=[]
            meta['layers'][label+'/'+kind]=[n,layers]
            for zone,c,a,b in sel:
                compact.append((label,kind,pivot,b-a,len(original)))
                original+=raw[pos+40*a:pos+40*b]
                groups.append((zone,c))
                stats[zone]+=b-a
                row=[zone,a,b,len(data)+(len(original)//40-(b-a))*2]
                if layers and layers[-1][0]==zone and layers[-1][2]==a:layers[-1][2]=b
                else:layers.append(row)
        print(key,dict(stats),flush=True)
        assert set(stats)==set(defaults),(key,set(defaults)-set(stats))
        dark=bytearray(original)
        high=bytearray(original)
        white=bytearray(original)
        low=bytearray(original)
        for (label,kind,pivot,n,start),(zone,c) in zip(compact,groups):
            for i in range(start,start+40*n,40):
                p=tuple(a+b for a,b in zip(struct.unpack_from('<3f',original,i),pivot))
                for buf,tint in ((dark,(0.,)*3),(high,meshio4.pigment(rgb(c),p,kind,key,label)),(low,meshio4.pigment((0.,)*3,p,kind,key,label)),(white,meshio4.pigment((1.,)*3,p,kind,key,label))):
                    struct.pack_into('<4f',buf,i+24,*tint,1.)
        if key in wear.ROAD:
            for buf in (dark,high,low,white):wear.paint(buf,key,compact)
        for (label,kind,pivot,n,start),(zone,c) in zip(compact,groups):
            tint=rgb(defaults[zone])
            # Include relative contrast from welt lines, plank shading and beads.
            tone=max(.35,min(1.38,sum(rgb(c))/sum(tint)))
            for i in range(start,start+40*n,40):
                x,y,z=struct.unpack_from('<3f',original,i)
                x+=pivot[0];y+=pivot[1];z+=pivot[2]
                ref,under,full,bottom,top=[struct.unpack_from('<3f',buf,i+24) for buf in (original,dark,high,low,white)]
                ao=sum((a-b)*(d-b) for a,b,d in zip(ref,under,full))/max(.00001,sum((d-b)**2 for d,b in zip(full,under)))
                gain=ao*sum(a-b for a,b in zip(top,bottom))/3
                level=wear.ROAD.get(key,(-.22,))[0]
                patch=.48+.21*sin(12*x+4*y+8*z)+.16*cos(13*z-4*x+9*y)+.08*sin(88*z+2*y)
                dirt=.35 if zone=='rims' else max(0.,1-(y-level)/1.18)
                e=(.075+.35*patch+.59*dirt*dirt)*(.35 if zone=='seat' else 1.)
                data.extend((round(173*max(0,min(1.47,gain*tone))),round(255*wear.clamp(e))))
    meta=json.dumps(metadata,separators=(',',':')).encode()
    out=P('fleet/enamel.kv')
    temp=out.with_suffix('.tmp')
    temp.write_bytes(struct.pack('<I',len(meta))+meta+data)
    temp.replace(out)

if __name__=='__main__':
    if len(sys.argv)!=1:raise SystemExit('Usage: python3 enamel_bake.py')
    run()
    bake()

