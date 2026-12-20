"""Mono Ogg Vorbis encoder using libogg and libvorbis."""
import ctypes as c, ctypes.util, numpy as np
def findlib(name):
 p=ctypes.util.find_library(name)
 if not p:raise RuntimeError('Install lib'+name+' or add its location to the library search path')
 return c.CDLL(str(p), mode=c.RTLD_GLOBAL)
og=findlib('ogg')
v=findlib('vorbis')
enc=v if hasattr(v,'vorbis_encode_init_vbr') else findlib('vorbisenc')
class Page(c.Structure):
 _fields_=[('header', c.c_void_p),('hl',c.c_long),('body',c.c_void_p),('bl',c.c_long)]
def ogg(path,a):
 a=np.asarray(a,dtype='float32',order='C')
 s,vi,vd,vb,vc,pk,p1,p2,p3=[c.create_string_buffer(8192) for i in range(9)]
 pg=Page()
 v.vorbis_info_init(vi)
 assert not enc.vorbis_encode_init_vbr(vi,1,48000,c.c_float(.56))
 v.vorbis_comment_init(vc)
 assert not v.vorbis_analysis_init(vd,vi)
 assert not v.vorbis_block_init(vd,vb)
 assert not og.ogg_stream_init(s,122525)
 assert not v.vorbis_analysis_headerout(vd,vc,p1,p2,p3)
 for p in [p1,p2,p3]:assert not og.ogg_stream_packetin(s,p)
 def pages(until):
  while until(s,c.byref(pg)):
   f.write(c.string_at(pg.header,pg.hl));f.write(c.string_at(pg.body,pg.bl))
 with open(path,'wb') as f:
  pages(og.ogg_stream_flush)
  v.vorbis_analysis_buffer.restype=c.POINTER(c.c_void_p)
  for j in range(0,len(a)+1024,1024):
   data=a[j:j+1024]
   if len(data):c.memmove(v.vorbis_analysis_buffer(vd,len(data))[0],data.ctypes.data,data.nbytes)
   v.vorbis_analysis_wrote(vd,len(data))
   while v.vorbis_analysis_blockout(vd,vb)==1:
    v.vorbis_analysis(vb,None);v.vorbis_bitrate_addblock(vb)
    while v.vorbis_bitrate_flushpacket(vd,pk):
     og.ogg_stream_packetin(s,pk);pages(og.ogg_stream_pageout)
  pages(og.ogg_stream_flush)
 og.ogg_stream_clear(s);v.vorbis_block_clear(vb);v.vorbis_dsp_clear(vd);v.vorbis_comment_clear(vc);v.vorbis_info_clear(vi)
if __name__=='__main__':ogg('mono.ogg',np.sin(np.arange(48000)*.03)*.3)
