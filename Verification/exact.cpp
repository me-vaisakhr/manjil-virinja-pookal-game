#define main sphere_main
#include "nearest.cpp"
#undef main
struct Affine{
 Pt x,y,z,o;
 Pt apply(Pt p) const {return x*p.x+y*p.y+z*p.z+o;}
 Pt unapply(Pt p) const {Pt q=p-o;return {q.dot(x),q.dot(y),q.dot(z)};}
};
vector<Surface> loadset(){
 vector<Surface> v(integer());
 for(auto& s:v){
  s.name=word();s.faces.resize(integer());
  if(!fread(s.faces.data(),sizeof(Tri)*s.faces.size(),1,f))exit(1);
  s.build(0,s.faces.size());
 }
 return v;
}
bool test(Pt a,Pt b,Tri t,Pt& q){
 Pt u=t.b-t.a,v=t.c-t.a,n=u.cross(v);
 float side=n.dot(a-t.a),end=n.dot(b-t.a);
 if(side*end>=0)return false;
 Pt p=a+(b-a)*(side/(side-end));
 if(u.cross(p-t.a).dot(n)<0||(t.c-t.b).cross(p-t.b).dot(n)<0||(t.a-t.c).cross(p-t.c).dot(n)<0)return false;
 q=p;
 return true;
}
bool crossing(Tri a,Tri b,Pt& q){
 return test(a.a,a.b,b,q)||test(a.b,a.c,b,q)||test(a.c,a.a,b,q)||test(b.a,b.b,a,q)||test(b.b,b.c,a,q)||test(b.c,b.a,a,q);
}
inline bool overlap(Pt al,Pt ah,Pt bl,Pt bh){
 return al.x<bh.x&&al.y<bh.y&&al.z<bh.z&&ah.x>bl.x&&ah.y>bl.y&&ah.z>bl.z;
}
bool touches(const Surface& s,int i,Tri t,Pt lo,Pt hi,Pt& q){
 const auto& n=s.tree[i];
 if(!overlap(lo,hi,n.low,n.high))return false;
 if(n.j>=0)return touches(s,i+1,t,lo,hi,q)||touches(s,n.j,t,lo,hi,q);
 for(int f=n.l;f<n.r;f++)if(crossing(t,s.faces[f],q))return true;
 return false;
}
struct Object{
 vector<Tri> tris;
 Pt l={10,10,10},h={-10,-10,-10};
 Object(const Surface& s,Affine x,Affine y){
  auto tr=[&](Pt p){return y.unapply(x.apply(p));};
  auto b=s.tree[0];
  for(int i=0;i<8;i++){
   Pt p=tr({i&1?b.low.x:b.high.x,i&2?b.low.y:b.high.y,i&4?b.low.z:b.high.z});
   for(int j=0;j<3;j++){l[j]=min(l[j],p[j]);h[j]=max(h[j],p[j]);}
  }
 }
};
int main(int argc,char** argv){
 f=fopen(argv[1],"rb");if(!f)return 1;
 puts("vehicle,out,t,probe,surface,x,y,z,count");
 while(true){
  string key=word();
  auto blocks=loadset(),bones=loadset();
  int frames=integer();
  for(int i=0;i<frames;i++){
   int out=integer();float t=read<float>();
   vector<Affine> bases;
   for(int b=0;b<blocks.size();b++)bases.push_back(read<Affine>());
   for(auto& limb:bones){
    auto x=read<Affine>();
    for(int j=0;j<blocks.size();j++){
     auto& s=blocks[j];
     auto y=bases[j];
     Object bounds(limb,x,y);
     if(!overlap(bounds.l,bounds.h,s.tree[0].low,s.tree[0].high))continue;
     int n=0;Pt center={};
     auto tr=[&](Pt p){return y.unapply(x.apply(p));};
     for(auto& a:limb.faces){
      Tri v={tr(a.a),tr(a.b),tr(a.c)};
      Pt lo=v.a,hi=v.a,q;
      for(int k=0;k<3;k++){lo[k]=min({lo[k],v.b[k],v.c[k]});hi[k]=max({hi[k],v.b[k],v.c[k]});}
      if(touches(s,0,v,lo,hi,q)){n++;center=center+q;}
     }
     if(n){
      auto p=y.apply(center*(1.f/n));
      printf("%s,%d,%.4f,%s,%s,%.3f,%.3f,%.3f,%d\n",key.c_str(),out,t,limb.name.c_str(),s.name.c_str(),p.x,p.y,p.z,n);
     }
    }
   }
  }
 }
}
