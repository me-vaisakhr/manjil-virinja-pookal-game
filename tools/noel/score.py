"""Thaaraka Raavu. An original instrumental setting of the traditional Welsh melody Nos Galan.
120 BPM in G, ascending to A. All tones generated here. No pre-recorded stems or samples.
Run with Python 3 + numpy + ffmpeg in an empty working directory."""
import numpy as np, subprocess as sp
from functools import lru_cache
F=48000; tau=np.pi*2
r=np.random.default_rng(25252026)
def hz(n):return 440*2**((n-69)/12)
def sec(n):return np.arange(round(F*n))/F
def clip(s):return np.clip(s,0,1)
def fade(t,attack=.003,rel=.025):return clip(t/attack)*clip((t[-1]-t)/rel)
def amp(x):return x/(np.std(x)+.000001)
def noise(t,a,b):
 f=np.fft.rfftfreq(len(t),1/F)
 return amp(np.fft.irfft(np.fft.rfft(r.normal(size=len(t)))*clip((f-a)/max(a*.24,20))*clip((b-f)/(.16*b)),n=len(t)))
def mix(st,x,g,pan=0,wet=.28):
 j=round(F*st)+F
 if j<0:raise ValueError(st)
 z=x[:,None]*np.sqrt([1-pan,1+pan])*g
 dry[j:j+len(x)]+=z
 room[j:j+len(x)]+=z*wet
def bell(st,m,g,pan=.0,deep=False):
 t=sec(3.6 if deep else 1.95);a=np.zeros_like(t)
 for n,(ratio,powr) in enumerate([(1,1.),(2.001,.28),(3.96,.074),(5.43,.051),(6.28,.025)] if not deep else [(.5,.25),(1.,.64),(1.2,.18),(1.504,.265),(2.,1.),(2.74,.22),(3.99,.135),(4.11,.087)]):
  if ratio*hz(m)>16900:continue
  ph=tau*t*ratio*hz(m)
  a+=powr*np.exp(-t*((.94+n*.34) if deep else (3.38+2.06*n)))*(np.sin(ph)+.42*np.sin(ph*1.00157))
 mix(st,a*fade(t,.0028,.18),g,pan,.56)
def plectrum(st,m,g,p,d=1.1,length=1.12):
 t=sec(length);y=np.zeros_like(t);f=hz(m)
 for h in range(1,12):
  phase=tau*f*h*t*(1+h*h*.000047+.003*np.exp(-t*37.))
  y+=np.sin(phase)*np.cos(.28*h)*np.sin(.88*h)*np.exp(-t*d*(3.22+.106*h*h))*h**-.827
 y+=noise(t,900,5500)*.044*np.exp(-t*62.)
 mix(st,y*fade(t,.002,.088),g,p,.24)
def arco(st,m,g,p,l,artic=0):
 t=sec(l+.086 if artic else l+.32)
 for j in range(2):
  f=hz(m+r.uniform(-.068,.068))
  phi=tau*f*t+r.uniform(0,tau)+.074*np.sin(tau*r.uniform(4.3,5.71)*t+j*2)+.19*np.sin(t*7)
  v=np.zeros_like(t)
  for n in range(1,12):
   v+=np.sin(phi*n+.7*n*n)*n**-1.05*(.55+.55*np.exp(-((n*f-730.)/615.)**2)+.47*np.exp(-((n*f-2660)/440.)**2))
  v*=fade(t,.034 if artic else min(.26,l*.38),.14 if artic else .33)**.91
  v*=.84+.12*np.sin(9*t+j)+.085*np.sin(tau*t/l)
  mix(st+r.uniform(-.005,.008),v,g*.71,p if j==0 else -.83*p,.51)
def flute(st,m,l,g,p,bend=-.43):
 t=sec(l+.058)
 freq=hz(m)*2.**((bend*np.exp(-t*34)+.075*np.sin(tau*5.21*t)*clip((t-.1)/.12)-.041*clip((t-l+.056)/.103))/12)
 phi=np.cumsum(freq)*(tau/F)
 v=np.sin(phi)+.32*np.sin(2*phi+.14)+.155*np.sin(3*phi+.17)+.045*np.sin(4*phi)
 v+=noise(t,1290,6980)*(.029+.046*np.exp(-t*26))
 v*=fade(t,.038,min(.125,.46*l))*(.89+.09*np.sin(17*t))
 mix(st,v,g,p,.42)
def bass(st,m,l,g):
 t=sec(l+.085);p=tau*hz(m)*t*(1+.021*np.exp(-t*41))
 v=(np.sin(p)+.51*np.sin(2*p)-.181*np.sin(3*p)+.116*np.sin(4*p)+.052*np.sin(6*p))*np.exp(-t*1.34)*fade(t,.009,.095)
 mix(st,v,g,0,.09)
def choir(st,m,l,g,p,aa=0):
 t=sec(l+.229)
 for j in range(2):
  f=hz(m+r.uniform(-.081,.081))
  phi=tau*f*t+.094*np.sin(tau*r.uniform(4.4,5.6)*t+j)+r.uniform(-3,3)
  w=np.zeros_like(t)
  for i in range(1,12):
   formant=.43*np.exp(-((i*f-(726 if aa else 500))/179)**2)+.32*np.exp(-((i*f-(1195 if aa else 908))/242)**2)+.12*np.exp(-((i*f-2680)/320)**2)
   w+=np.sin(phi*i+.3*i)*(.86/i**2+formant)
  mix(st+r.uniform(.0,.017),w*fade(t,.11,.233),g*.69,p if j else -.78*p,.63)
def drum(st,k,g,p=.0):
 t=sec(.425);f=[91,208,295,151,261][k]*r.uniform(.974,1.026)
 a=np.zeros_like(t)
 for n,(freq,vol) in enumerate([(1,1.),(1.485,.53),(1.975,.39),(2.48,.20),(2.91,.11),(4.18,.15),(5.41,.087)]):
  ph=tau*f*freq*t*(1+(.41 if k==0 else .11)*np.exp(-t*63.))
  a+=vol*np.sin(ph)*np.exp(-(14+k*2.95+n*4.2)*t)
 v=(.53 if k else .17)*noise(t,520 if k in (0,1) else 1522,6420)*np.exp(-t*(37.+6*k))
 v+=noise(t,3213,8990)*np.exp(-t*175.)*.31
 mix(st,(a+v)*fade(t,.001,.035),g,p,.235)
def shake(st,g,p,heavy):
 t=sec(.212);y=np.zeros_like(t)
 for i in range(19):
  f=r.uniform(3210,11300)
  u=(t-r.uniform(0,.032 if heavy else .018)).clip(0)
  y+=np.sin(tau*f*u)*np.exp(-u*r.uniform(19.,62.))
 y+=noise(t,5900,14500)*np.exp(-t*23.1)*3.26
 mix(st,y*fade(t,.008,.03),g,p,.30)
def snap(st,g):
 t=sec(.19)
 for j in range(4):
  v=noise(t,882,7500)*np.exp(-t*36)+noise(t,896,2430)*np.exp(-t*33)*1.61+np.sin(859*t*tau)*np.exp(-t*35)
  mix(st+r.uniform(-.015,.025),v*fade(t,.0016,.028),g,(-.5,.23,-.21,.48)[j],.35)
def cym(st,g,rev=False):
 t=sec(1.1)
 v=(noise(t,3900,16200)*.85+noise(t,6700,17200)*.45+noise(t,1780,8100)*.28)*np.exp(-t*4.15)*fade(t,.012,.12)
 mix(st-1.1 if rev else st,v[::-1] if rev else v,g,-.31 if rev else .26,.38)
def musicbox(st,k,g,octave=0):
 for i,n in enumerate(k):
  bell(st+i*.125,n+octave,g*(1. if i%2==0 else .77),np.sin(i*2.)*.44)
C={'G':(43,[55,59,62,67]),'B':(35,[55,59,62,67]),'D':(38,[54,57,62,66]),'F':(42,[54,57,62,66]),'D7':(38,[54,60,62,69]),
'C':(36,[55,60,64,67]),'E':(40,[55,59,62,64]),'Am':(33,[52,57,60,64]),'Bm':(35,[54,59,62,66]),'A7':(33,[55,57,61,64]),'Ds':(38,[55,57,62,67]),'G9':(43,[55,59,62,69])}
A=[[(74,3),(72,1),(71,2),(69,2)],[(67,2),(69,2),(71,2),(67,2)],[(69,1),(71,1),(72,1),(69,1),(71,3),(69,1)],[(67,2),(66,2),(67,4)]]
B=[[(69,3),(71,1),(72,2),(69,2)],[(71,3),(72,1),(74,2),(71,2)],[(72,1),(74,1),(76,2),(78,1),(79,1),(81,2)],[(79,1),(78,1),(76,1),(78,1),(74,4)]]
D=A[:2]+[[(76,1),(76,1),(76,1),(76,1),(74,3),(72,1)],[(71,2),(69,2),(67,4)]]
chords=[('G','F'),('E','G'),('D7','B'),('Ds','G'),('G','D'),('C','B'),('Am','G'),('D7','G'),('D7','D7'),('B','G'),('C','D'),('C','D'),('G','Bm'),('E','G'),('C','G'),('B','G')]
def section(start,i,transpose=0,final=False,loop=False):
 st=start+i*2;ix=i%16;intro=ix<4 and not final;br=8<=ix<12;strong=final or ix>=12
 k=(A+A+B+D)[ix] if not final else (A+D)[ix]
 cs=chords[ix] if not final else chords[ix if i<4 else ix+8]
 if not loop and ix==15:cs=('B','A7')
 if not loop and ix==15:k=[(71,2),(69,2),(69,4)]
 for j,sym in enumerate(cs):
  root,ns=C[sym];root+=transpose;ns=[n+transpose for n in ns];at=st+j
  for h,m in enumerate(ns[:3]):
   if j==0 and (br or strong):arco(at-.038,m,.038 if strong else .032,.44+.08*h,1.62 if cs[0]==cs[1] else .82)
   if j==1 and (br or strong) and cs[0]!=cs[1]:arco(at-.02,m,.035,.62,.75)
   if strong and (i%4>=2 or ix==0):choir(at,m,.86,.029,.64,i%2)
  for h,b in enumerate([0,.25,.50,.756]):
   for j2,m in enumerate(ns[:3] if h in (1,3) else ns[:2]):
    if h==2 and j2==0:continue
    plectrum(at+b+.009*j2+r.uniform(-.008,.006),m+(12 if j2==h%3 and h in (1,3) else 0),(.062 if h==1 else .046)*(1.25 if intro else 1.),-.42,1.8,.55)
  for n,m in enumerate(ns[1:]):arco(at+.222+n*.005,m,.041 if strong else .033,.61,.116,True)
  bass(at,root,.392,.203);bass(at+.50,root+7 if i%2==0 else root,.225,.153)
  if i%2:bass(at+.753,root+12,.17,.118)
 pos=0
 for j,(m,dur) in enumerate(k):
  at=st+pos*.25;nn=m+transpose;lvl=.94 if dur<2 else 1.0
  flute(at,nn,dur*.25*.91,.169*lvl,-.085,-.58 if j==0 else -.22)
  if not br or dur>=2:bell(at+.006,nn+12,.062*lvl,.31 if j%2==0 else -.21)
  if not intro:
   arco(at+.009,nn-12,.08,.31,dur*.25*.86,True)
   if strong or i%4==2:
    harmony={66:62,67:62,69:66,71:67,72:69,74:71,76:72,78:74,79:76,81:78}[m]
    if nn==69 and ix==15 and not loop:harmony=64
    flute(at+.016,harmony+transpose,dur*.214,.081,.26,-.16)
  if strong:plectrum(at+.027,nn,.063,.32,1.35,.65)
  pos+=dur
 if ix in (3,7,11,15) and not(final and i==7):
  notes=([79,78,76,74] if ix!=11 else [81,79,78,76])
  if ix==15 and not loop:notes=[73,76,81,85]
  musicbox(st+1.415,notes,.079,transpose)
 for j in range(8):
  at=st+.25*j+r.uniform(-.006,.007)
  shake(at-.012,.0104*(1.33 if j%2 else .72),.46 if j%2 else -.46,j%2)
  if j in [0,4] or (j==3 and not intro):drum(at,0,.219 if j==0 else .163,-.01)
  if j%4==2:snap(at,.027 if strong else .020)
  if j in [2,6]:drum(at,1,.113,-.18)
  if not br and j in (1,3,5,7):drum(at,4 if j in (1,7) else 3,.049 if intro else .074,.31)
  if j in [5,1] and (strong or i%2):drum(at+.119,2,.048,-.33)
 if ix%4==3 and not(final and i==7):
  for j in range(6):drum(st+1.252+j*.125,(2,1,2,3,2,1)[j],.069+.011*j,.31-.11*j)
 if ix%4==0:cym(st,.056)
 if ix in [7,11,15]:cym(st+1.994,.044,True)
def trailer():
 bell(.03,55,.159,-.36,True)
 bell(1.04,62,.129,.27,True)
 musicbox(.008,[79,83,86,91,86,83],.081)
 for start,sy in [(0.,'G'),(1.,'C'),(2.,'Ds'),(3.,'D')]:
  root,ns=C[sy]
  for j,n in enumerate(ns):arco(start-.014,n,.039,.54,.94);plectrum(start+.036*j,n,.086,-.22)
  bass(start,root,.82,.146)
  for j in range(4):shake(start+.25*j,.009,.33-j*.18,True)
 for t,m,l in [(.08,71,.62),(.81,72,.19),(1.,74,.66),(1.765,76,.19),(2.,79,.57),(2.58,81,.2),(2.81,79,.16),(3.,78,.49)]:
  flute(t,m,l,.171,-.19);bell(t,m+12,.051,.26)
 for j in range(8):drum(3.+.125*j,[0,3,1,2,3,2,1,2][j],.085+j*.010,.45-.10*j)
 cym(3.99,.067,True)
 for j in range(16):section(4,j)
 for j in range(8):section(36,j,2,True)
 for idx,(at,n) in enumerate([(35.985,57),(37.0,64),(47.973,64),(50.973,69)]):bell(at,n,.092,-.39+idx*.22,True)
 root,ns=C['G'];ns=[n+2 for n in ns]
 for i,n in enumerate(ns):
  arco(51.05,n,.051,.54,2.45);choir(51.09,n,2.56,.043,.51,1)
  plectrum(51.018+.03*i,n,.083,-.36,1.02,1.66)
 musicbox(51.44,[69,73,76,81,85,88,93],.085)
 flute(51.08,81,1.41,.125,-.12)
 bass(51.02,33,1.54,.18)
 cym(51.02,.061);bell(52.46,81,.089,.21)
 for j in range(7):shake(51.+j*.25,.009*(1-j/7),.34-.1*j,True)
def finalise(length,loop):
 net=dry.copy()
 for j in range(2):
  t=sec(1.48)
  ir=noise(t,125,6700)*np.exp(-4.24*t)*fade(t,.038,.091)
  ir*=.72/np.linalg.norm(ir)
  n=1<<int(np.ceil(np.log2(len(ir)+len(room))))
  net[:,j]+=np.fft.irfft(np.fft.rfft(ir,n)*np.fft.rfft(room[:,j]*.81+room[:,1-j]*.19,n),n)[:len(room)]
  net[round(F*.161):,j]+=.19*room[:-round(F*.161),1-j]
 if loop:
  y=net[F:F+length*F].copy()
  y[-F:]+=net[:F]
  y[:len(net)-(1+length)*F]+=net[(1+length)*F:]
 else:
  y=net[F:F+length*F]
  y*=np.interp(sec(length),[0,.055,2,3.8,4.,18,20,25,35,35.88,36,48,51,52.6,55.1,55.89],[.65,1.22,1.22,1.15,1.15,1.12,1.03,1.01,.94,.84,1.005,.985,.97,1.04,.62,0.])[:,None]
 z=np.tanh(amp(y)*.19)*.815
 print('peak',np.max(abs(z)),'RMS',np.std(z),'stereo correlation',np.corrcoef(z.T)[0,1],flush=True)
 return z.astype(np.float32)
def output(path,z,args):
 sp.run(['ffmpeg','-v','error','-ar','48000','-ac','2','-f','f32le','-i','pipe:0',*args,'-y',path],input=z.tobytes(),check=True)
if __name__ == "__main__":
 for loop in (True,False):
  d=32 if loop else 56
  dry=np.zeros((F*(d+7),2));room=np.zeros_like(dry)
  if loop:
   for i in range(16):section(0,i,loop=True)
   z=finalise(d,loop)
   output('carol.wav',z,['-c:a','pcm_s24le'])
   output('carol.ogg',z,['-c:a','vorbis','-strict','experimental','-b:a','192k'])
  else:
   trailer()
   output('score.wav',finalise(d,False),['-c:a','pcm_s24le'])
