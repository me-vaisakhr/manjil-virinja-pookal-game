"""Kadavu fleet finishing pass, standard Python 3.

Run from the project folder after a fresh coachwork.py export.
    python3 wear.py --all --workshop ../Workshop13
    python3 wear.py bus scooter bullet
Each .kv is marked once. Re-run the mesh generator to start over. Optional
GLB companions are updated from the matching KV; no Blender dependency.
Body positions below use game metres. +Y is up. The contact plane differs
across suspension rigs. Turning wheels use radial wear rather than a world
'down' mask so tyre wear does not rotate upside down while driving.
"""
from pathlib import Path
from struct import unpack_from,pack_into
from math import sin,cos
import sys, argparse,json,array

# Contact plane, wheel radius, outer half width, roof height above road,
# relative level of road use. Keep private cars and bikes gently used.
ROAD={
 'jeep':(-.471,.356,.78,1.85,1.04),
 'taxi':(-.49,.338,.8,1.57,.81),
 'saloon':(-.49,.311,.725,1.49,.63),
 'auto':(-.49,.233,.61,1.77,.91),
 'pinkauto':(-.49,.233,.61,1.77,.90),
 'lorry':(-.49,.447,1.02,3.0,1.18),
 'classic':(-.49,.447,1.02,3.0,1.18),
 'privatebus':(0.,.481,1.17,3.11,1.15),
 'goods':(-.49,.447,1.02,3.0,1.18),
 'matador':(-.49,.342,.873,2.28,.99),
 'bus':(0.,.481,1.17,3.11,1.15),
 'bike':(0.,.357,.28,1.10,.48),
 'scooter':(0.,.214,.27,1.10,.66),
 'bullet':(0.,.328,.235,1.10,.62)
}
# The fourth coefficient in each KV colour is reserved. First coefficient
# at 1 minus one float32 ULP below 1 still rounds to opaque byte alpha.
MARK=1.-2.**-24

def each(data):
    at=0
    def take(n):
        nonlocal at
        at+=n
        if at>len(data):raise ValueError('truncated mesh')
        return at-n
    def number():return unpack_from('<I',data,take(4))[0]
    def word():
        n=number();i=take(n)
        return data[i:i+n].decode()
    for _ in range(number()):
        label=word();kind=word()
        p=unpack_from('<fff',data,take(12))
        n,idx=number(),number()
        pos=take(40*n);take(idx*4)
        yield label,kind,p,n,pos
    if at!=len(data):raise ValueError('unexpected bytes after mesh')

def clamp(f):return max(0.,min(1.,f))

def paint(raw,name,parts):
    ground,radius,half,height,use=ROAD[name]
    axles=sorted({p[2] for label,_,p,_,_ in parts if 'Wheel' in label})
    if not axles:raise ValueError('No wheel pivots in '+name)
    first=parts[0][-1]+36
    if unpack_from('<f',raw,first)[0]==MARK:return False
    if unpack_from('<f',raw,first)[0]!=1.:raise ValueError('Unexpected colour header')
    # Warm grey laterite film, rather than bright orange splashes. Restrict
    # all dust and paint ageing to machinery and bodywork, never occupants.
    for label,kind,(ox,oy,oz),n,base in parts:
        if label.startswith(('Rider','Driver','Conductor','Steering')):continue
        if kind not in ('paint','matte','tyre','alloy','wood','vinyl'):continue
        wheel='Wheel' in label
        enamel=kind=='paint'
        metal=kind=='alloy'
        rubber=kind=='tyre'
        for i in range(base,base+n*40,40):
            x,y,z,nx,ny,nz,r,g,b,_=unpack_from('<10f',raw,i)
            if wheel:
                rad=(y*y+z*z)**.5/radius
                # The rolling face is darker than the edges of the tread.
                # The tyre bead catches fine powder beside the rim.
                if rubber:
                    bead=max(0.,1.-abs(rad-.612)*12.)
                    shoulder=max(0.,1.-abs(rad-.887)*7.)
                    deposit=.031+.061*bead+.069*shoulder
                    factor=.94-.13*clamp((rad-.965)*32.)
                else:
                    # Grease, brake dust and oxidation inside wheel wells.
                    deposit=.044+.073*clamp((rad-.2)*2.)
                    factor=.90+.078*abs(nx)
                    if name in ('taxi','saloon','bullet'):
                        deposit*=.5;factor+=.021
                deposit*=use*(.84+.13*sin(43*y+18*z)+.12*cos(51*z+53*x))
            else:
                x+=ox;y+=oy-ground;z+=oz
                h=clamp(y/height)
                side=clamp((abs(x)/half-.41)*2.27)
                # An uneven wash line just above the rocker. Position and
                # wheel arch distance remain continuous over hinged panels.
                mottling=sin(11*x+7*z-16*y)*.43+cos(24*z+13*x+8*y)*.31+sin(59*z+26*x-22*y)*.26
                low=clamp(1.12-y/(radius*2.56)+.114*mottling)
                skirt=low*low
                splash=0.
                if y<radius*2.88:
                    d=min(abs(z-a) for a in axles)
                    distance=(d*d+(y-radius)*(y-radius))**.5/radius
                    splash=max(0.,1.-abs(distance-1.115)*1.40)
                    splash*=splash*(.38+.62*side)
                deposit=use*(.177*skirt+.126*splash)*(.90+mottling*.36)
                # Oxidation depends on exposure. The roof is paler, wheel
                # returns and underframe are darker. Keep lamps legible.
                factor=1.-use*(.069*skirt+.053*splash+.032*low)
                if metal:
                    deposit*=.78
                if enamel:
                    # Restrained change in hue for service vehicles.
                    factor-=use*.019
                    factor+=use*.014*mottling
                    chalk=use*h*h*(.020+.029*abs(ny))
                    grey=.65*(.249*r+.65*g+.101*b)+.35
                    r+=(grey-r)*chalk;g+=(grey-g)*chalk;b+=(grey-b)*chalk
                elif kind=='vinyl' or kind=='wood':
                    deposit*=.46
                    factor-=use*.014
                if y<radius*.85 and abs(x)<half*.81:factor*=.88
            f=factor*(1.-deposit)
            pack_into('<3f',raw,i+24,clamp(r*f+.454*deposit),clamp(g*f+.356*deposit),clamp(b*f+.274*deposit))
    pack_into('<f',raw,first,MARK)
    return True

def sync(workshop,path,data,parts):
    """Maintain the GLB linear vertex colours at full precision."""
    file=workshop/(path.stem+'.glb')
    if not file.exists():
        print('No GLB companion:',file)
        return
    glb=bytearray(file.read_bytes())
    size=unpack_from('<I',glb,12)[0]
    meta=json.loads(glb[20:20+size])
    binary=20+size+8
    def block(a,n):
        acc=meta['accessors'][a]
        if acc['count']!=n or acc['type']!='VEC3' or acc['componentType']!=5126:
            raise ValueError('Mismatched companion '+str(file))
        return binary+meta['bufferViews'][acc['bufferView']]['byteOffset']+acc.get('byteOffset',0)
    attrs={}
    for mesh in meta['meshes']:
        for prim in mesh['primitives']:
            mat=meta['materials'][prim['material']]
            attrs[mesh['name'],mat['name']]=prim['attributes']
            # Companion viewers do not have the tiling Godot paint maps.
            if mat['name']=='paint':
                mat['pbrMetallicRoughness']['roughnessFactor']=.51 if path.stem in ('bus','lorry','goods','matador','privatebus','classic') else .39
            if mat['name']=='tyre':mat['pbrMetallicRoughness']['roughnessFactor']=.85
    def linear(x):return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
    for label,kind,_,n,base in parts:
        attr=attrs[label,kind]
        q=block(attr['POSITION'],n)
        if glb[q:q+12]!=data[base:base+12]:raise ValueError('Wrong model '+str(file))
        p=block(attr['COLOR_0'],n)
        values=array.array('f')
        for i in range(base+24,base+n*40,40):
            r,g,b=unpack_from('<3f',data,i)
            values.extend((linear(r),linear(g),linear(b)))
        glb[p:p+12*n]=values.tobytes()
    txt=json.dumps(meta,separators=(',',':')).encode()
    txt+=b' '*((-len(txt))%4)
    glb[20:20+size]=txt
    pack_into('<II',glb,8,len(glb),len(txt))
    commit(file,glb)

def commit(path,data):
    tmp=path.with_name(path.name+'.tmp')
    tmp.write_bytes(data)
    tmp.replace(path)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--all',action='store_true',help='process every available road model')
    parser.add_argument('--workshop',type=Path,help='also update matching .glb companions')
    parser.add_argument('--fleet',type=Path,default=Path('fleet'))
    parser.add_argument('models',nargs='*',metavar='MODEL')
    args=parser.parse_args()
    if sys.byteorder!='little':parser.error('requires a little-endian host')
    names=[k for k in ROAD if (args.fleet/(k+'.kv')).exists()] if args.all else args.models
    if not names or set(names)-ROAD.keys():parser.error('Specify --all or road model names')
    for name in names:
        file=args.fleet/(name+'.kv')
        data=bytearray(file.read_bytes())
        parts=list(each(data))
        changed=paint(data,name,parts)
        if args.workshop:sync(args.workshop,file,data,parts)
        if changed:commit(file,data)
        print(file,'finished' if changed else 'already finished',flush=True)
if __name__=='__main__':main()
