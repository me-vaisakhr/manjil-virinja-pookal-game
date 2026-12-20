"""Three Kerala Christmas soundscapes. 24s mono, exact cyclic wrap, synthesized from first principles."""
import numpy as np, subprocess as sp
from score import F, tau, r, hz, sec, fade, amp, clip, noise
from encode import ogg
D=24
t=sec(D)
def add(x,at,z):
 i=int(round(at*F))%len(x)
 n=min(len(z),len(x)-i)
 x[i:i+n]+=z[:n]; x[:len(z)-n]+=z[n:]
def roomify(x,rt,depth):
 q=sec(rt*1.08)
 ir=noise(q,76,11000)*np.exp(-q*6.91/rt)*clip((q-.026)/.049)
 ir*=depth/np.linalg.norm(ir)
 for i,k in [(0.023,.32),(.059,.22),(.11,.24),(.154,.14),(.23,.074)]:ir[round(i*F)]+=k*depth
 return x+np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(ir,len(x)))
def toll(x,at,m,g,bronze=False):
 q=sec(9.1)
 parts=([(.522,.41,3.85),(1,.86,2.42),(1.48,.46,2.54),(2.051,.49,1.6),(2.683,.47,1.15),(3.707,.43,.78),(4.736,.21,.42),(6.173,.19,.45),(7.17,.21,.23),(8.902,.19,.16),(11.65,.12,.17)] if bronze else
 [(.4991,.49,2.6),(1,.76,2.2),(1.194,.18,1.56),(1.501,.32,1.9),(2,1,1.48),(2.666,.19,.95),(3,.32,.69),(3.982,.25,.45),(4.186,.21,.31),(5.48,.155,.29),(6.734,.14,.18),(8.72,.09,.16)])
 y=np.zeros_like(q)
 for j,(ratio,level,d) in enumerate(parts):
  phi=hz(m)*ratio*tau*q
  y+=level*np.exp(-q/d)*(np.sin(phi)+.38*np.sin(phi*(1+.00129+.00028*np.sin(j*3.7))+2*j))
 y+=noise(q,390,11100)*(.41 if bronze else .52)*np.exp(-q*72)+noise(q,81,1150)*(.79 if bronze else 1.15)*np.exp(-q*50)
 add(x,at,g*y*fade(q,.0015,.47))
def write(name,y,target=.088):
 z=np.tanh(amp(y)*target/.79)*.79
 print(name,'peak',np.max(abs(z)),'RMS',np.std(z),'seam',z[-1]-z[0],flush=True)
 ogg(name+'.ogg',z)
 sp.run(['ffmpeg','-v','error','-ar','48000','-ac','1','-f','f32le','-i','pipe:0','-c:a','pcm_s24le','-y',name+'.wav'],input=z.astype('float32').tobytes(),check=True)
def wind():
 return noise(t,100,480)*(.64+.23*np.sin(tau*t/6.)+.12*np.cos(tau*t/8))+.34*noise(t,420,2300)
def temple():
 x=np.zeros_like(t)
 for at,g in [(.58,1.),(3.62,.74),(14.15,.95)]:toll(x,at,74,g,True)
 y=roomify(x,2.93,.57)+.019*wind()
 y+=.009*noise(t,340,6500)*(.94+.2*noise(t,2,10))
 for j in range(391):
  q=sec(.08)
  f=r.uniform(480,3800)
  z=fade(q,.00025)*np.exp(-q*r.uniform(89,620))*(np.sin(tau*q*f*(1-q*4))+.35*noise(q,1000,8900))
  add(y,r.uniform(0,24),r.uniform(.01,.072)*z)
 write('temple',y)
def church():
 x=np.zeros_like(t)
 for at,m,g in [(.26,55,.87),(1.33,59,.74),(2.3,62,.65),(3.11,67,.69),(4.58,62,.79),(6.1,55,1.),(13.07,62,.78),(14.28,59,.77),(15.58,55,.88),(17.6,50,1.),(19.01,55,.93)]:toll(x,at,m,g)
 write('church',roomify(x,3.61,.72)+.034*wind())
def mosque():
 stream=.073*noise(t,460,7200)+.101*noise(t,143,1140)+.042*noise(t,5000,12900)
 for j in range(14800):
  f=2**r.uniform(7.5,12.2)
  d=1./(69+f*.062)
  q=sec(d*7)
  y=np.exp(-q/d)*np.sin(tau*f*q*(1+r.uniform(.015,.103)*q/d))*fade(q,.00052,.003)
  add(stream,r.uniform(0,D),y*.55*r.uniform(.08,1.)**2)
 for j in range(178):
  f=r.uniform(338,1256)
  q=sec(.086)
  y=np.exp(-q*64)*np.sin(tau*f*q*(1+4*q))*fade(q,.0006,.003)
  add(stream,r.uniform(0,D),y*r.uniform(.15,.62))
 stream*=.91+.10*np.sin(tau*t/8.)+.061*noise(t,1,14)
 x=.55*stream+.055*wind()
 birds=np.zeros_like(t)
 for start,key in [(.73,1432),(3.32,1414),(9.49,1970),(15.62,1430),(18.35,1428),(21.84,1900)]:
  for offset,d,f1,f2,f3 in [(0,.172,1,1.4,1.23),(.235,.138,1.37,1.4,1.13),(.425,.29,1.15,1.27,.95),(.83,.151,1.,1.32,1.25)]:
   if key>1550 and offset>.25:continue
   q=sec(d)
   f=np.interp(q,[0,d*.47,d],[f1,f2,f3])*key*(1+.018*np.sin(q*141))
   phi=np.cumsum(f)*tau/F
   y=(np.sin(phi)+.093*np.sin(2*phi))*np.sin(q*np.pi/d)**1.47
   add(birds,start+offset+r.uniform(-.025,.025),r.uniform(.095,.184)*y)
 write('mosque',roomify(x,1.17,.32)+roomify(birds,1.89,.68),.078)
if __name__ == "__main__":
 temple()
 church()
 mosque()
