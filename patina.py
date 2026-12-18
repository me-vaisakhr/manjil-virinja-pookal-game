"""Generate wraparound colour, normal and roughness tiles, plus a reflection
panorama for the independent vehicle inspection camera. Standard Python."""
from math import sin,cos,pi,tau,sqrt,exp
from pathlib import Path
from random import Random
rng=Random(2873)
def byte(v):return min(255,max(0,round(v)))
def noise(n):
 a=[rng.random()*2-1 for i in range(n*n)]
 def at(x,y):
  u,v=x*n/256,y*n/256
  i,j=int(u),int(v);s=u-i;t=v-j
  i%=n;j%=n
  s*=s*(3-2*s);t*=t*(3-2*t)
  ia=i+j*n;ib=(i+1)%n+j*n
  return (a[ia]*(1-s)+a[ib]*s)*(1-t)+(a[(ia+n)%(n*n)]*(1-s)+a[(ib+n)%(n*n)]*s)*t
 return at
grain=[noise(n) for n in (5,12,29,67,117)]
for kind in ('wood','tyre','paint','alloy','fabric','vinyl','matte','coach'):
 col=bytearray();d=bytearray()
 h=[]
 for j in range(256):
  for i in range(256):
   x,y=i*tau/256,j*tau/256
   a,b,c,e,k=(f(i,j) for f in grain)
   n=rng.random()-.5
   q=a*.46+b*.23+c*.166+e*.087+k*.057
   tint=(1,1,1)
   if kind=='wood':
    u=29*y+2*a+1.4*b+1.02*sin(8*y+sin(x))+c*.6
    grain0=sin(u)+.55*sin(u*3)+.37*sin(7*u)
    pits=abs(sin(u*.5))**28
    val=219+14*grain0-35*pits+39*q+14*n
    rough=185+32*q+20*pits
    elev=.15*grain0-.29*pits+.07*n
    tint=(1,.986,.943)
   elif kind in ('paint','coach'):
    # Weathered enamel. Runoff, broken rain tracks and a few dull pinholes.
    # All components have an integral number of periods on both axes.
    bus=(kind=='coach')
    patina=max(0,-q-.135)
    runoff=grain[1](i*5+5+3*b+1.7*c,j)
    drip=max(0,runoff-.32)**1.85*max(0,a+.64)
    grit=max(0,-k-.39)*max(0,-e+.23)*max(0,-b+.33)
    dots=max(0,n-.415)*max(0,c+.17)*max(0,runoff+.48)
    outer=1.0 if bus else .54
    dirt=outer*(patina*32+drip*49+grit*87+dots*312)
    val=249+q*(16 if bus else 10)+n*5-dirt
    tint=(1,1-.0007*dirt,1-.00165*dirt)
    rough=(183 if bus else 165)-q*37+1.72*dirt+10*n+11*e
    # Keep the orange peel shallow. Old panels reflect light in broad bands.
    elev=(.065 if bus else .028)*(e+.8*k+.61*n)+q*.74+runoff*.044-grit*.35
   elif kind=='fabric':
    u=sin(x*98)*sin(101*y)
    val=229+13*u+22*q+11*n
    rough=228+12*q+14*n
    elev=.267*u+.088*n+.041*e
   elif kind=='vinyl':
    val=238+13*e+13*n+9*a
    rough=177+54*e+32*n
    elev=.184*e+.154*n
   elif kind=='tyre':
    val=238+24*q+29*n+13*c
    rough=222+18*a+22*n
    tint=(1,.995,.98)
    elev=.138*e+.12*n
   elif kind=='alloy':
    scratch=cos(116*y+2*a)
    dull=max(0,-q-.12)*max(0,-c+.23)
    val=245+13*q+9*n+6*scratch-52*dull
    rough=153-23*a-29*b+21*n+12*scratch+118*dull
    tint=(1,1-.045*dull,1-.124*dull)
    elev=.042*n+.019*scratch+.052*dull
   else:
    val=243+12*q+10*n;rough=224+12*k;elev=.053*n
   col.extend(byte(v*val) for v in tint)
   d.append(byte(rough))
   h.append(elev)
 normal=bytearray()
 for j in range(256):
  for i in range(256):
   dx=h[j*256+(i-1)%256]-h[j*256+(i+1)%256]
   dy=h[((j-1)%256)*256+i]-h[((j+1)%256)*256+i]
   a=127/sqrt(dx*dx+dy*dy+1)
   normal.extend([byte(128+a*dx),byte(128+a*dy),byte(128+a)])
 Path('fleet',kind+'_grain.kv').write_bytes(col+normal+d)

# Float panorama, stored as raw RGBF for the shared studio environment.
import struct
tex=bytearray()
for j in range(256):
 elev=pi*(.5-(j+.5)/256)
 for i in range(512):
  angle=(i+.5)*tau/512
  y=sin(elev);x=cos(elev)*sin(angle);z=cos(elev)*cos(angle)
  sky=.13+max(0,y)*.49+max(0,-y)*.23
  if -.04<y<.09:sky*=.18
  soft=2.4*exp(-((y-.874)/.124)**4)
  if .13<y<.731 and (abs(x)>.825 or z<-.79):soft+=3.62
  if -.041<y<.43 and .393<x<.487:soft+=2.14
  tex.extend(struct.pack('<fff',sky+soft,sky*1.02+soft*.956,sky*1.055+soft*.92))
Path('fleet','lightbox.kv').write_bytes(tex)

