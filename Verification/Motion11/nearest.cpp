#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <string>
using namespace std;
struct Pt{
 float x,y,z;
 Pt operator+(Pt q)const{return {x+q.x,y+q.y,z+q.z};}
 Pt operator-(Pt q)const{return {x-q.x,y-q.y,z-q.z};}
 Pt operator*(float q)const{return {x*q,y*q,z*q};}
 float dot(Pt q)const{return x*q.x+y*q.y+z*q.z;}
 float d2()const{return dot(*this);}
 Pt cross(Pt q)const{return {y*q.z-z*q.y,z*q.x-x*q.z,x*q.y-y*q.x};}
 float& operator[](int i){return i==0?x:i==1?y:z;}
};
Pt segment(Pt p,Pt a,Pt b){Pt v=b-a;return a+v*clamp(v.dot(p-a)/max(1e-20f,v.d2()),0.f,1.f);}
struct Tri{
 Pt a,b,c;
 Pt near(Pt p)const{
  Pt n=(b-a).cross(c-a);
  if(n.d2()>1e-24f && (b-a).cross(p-a).dot(n)>=0 && (c-b).cross(p-b).dot(n)>=0 && (a-c).cross(p-c).dot(n)>=0)
   return p-n*(n.dot(p-a)/n.d2());
  Pt u=segment(p,a,b),v=segment(p,b,c),w=segment(p,c,a);
  if((p-v).d2()<(p-u).d2())u=v;
  if((p-w).d2()<(p-u).d2())u=w;
  return u;
 }
};
struct Node{
 Pt low={10,10,10},high={-10,-10,-10};
 int l,r,j=-1;
};
struct Surface{
 string name;
 vector<Tri> faces;
 vector<Node> tree;
 int build(int l,int r){
  int idx=tree.size(); Node t;
  t.l=l;t.r=r;
  for(int f=l;f<r;f++){
   Tri s=faces[f];
   for(auto v:{s.a,s.b,s.c})for(int k=0;k<3;k++){t.low[k]=min(t.low[k],v[k]);t.high[k]=max(t.high[k],v[k]);}
  }
  tree.push_back(t);
  if(r-l>12){
   Pt sz=t.high-t.low;
   int d=sz.x>sz.y&&sz.x>sz.z?0:sz.y>sz.z?1:2;
   int m=(l+r)/2;
   nth_element(faces.begin()+l,faces.begin()+m,faces.begin()+r,[d](Tri a,Tri b){return (a.a+a.b+a.c)[d]<(b.a+b.b+b.c)[d];});
   build(l,m);
   int j=build(m,r);tree[idx].j=j;
  }
  return idx;
 }
 void query(int idx,Pt p,float& r2,Pt& pos){
  const auto& b=tree[idx];Pt x=p;
  for(int k=0;k<3;k++)x[k]=clamp(x[k],Pt(b.low)[k],Pt(b.high)[k]);
  if((x-p).d2()>=r2)return;
  if(b.j>=0){query(idx+1,p,r2,pos);query(b.j,p,r2,pos);return;}
  for(int i=b.l;i<b.r;i++){Pt v=faces[i].near(p);float d=(v-p).d2();if(d<r2){r2=d;pos=v;}}
 }
};
FILE* f;
template<typename T> T read(){T v;if(fread(&v,sizeof(v),1,f)!=1)exit(0);return v;}
int integer(){return read<int>();}
string word(){int n=integer();string s(n,' ');if(n&&!fread(s.data(),n,1,f))abort();return s;}
int main(int argc,char** argv){
 f=fopen(argv[1],"rb");if(!f)return 1;
 puts("vehicle,out,t,probe,surface,x,y,z,px,py,pz,depth");
 while(true){
  string key=word();
  vector<Surface> surfaces(integer());
  for(auto& s:surfaces){
   s.name=word();s.faces.resize(integer());
   if(!fread(s.faces.data(),sizeof(Tri)*s.faces.size(),1,f))return 1;
   s.build(0,s.faces.size());
  }
  int frames=integer();
  vector<string> labels(integer());
  for(auto& name:labels)name=word();
  for(int i=0;i<frames;i++){
   int out=integer();float t=read<float>();
   for(auto& label:labels){
    Pt p=read<Pt>();float r=read<float>();
    for(auto& s:surfaces){
     Pt x;float d=r*r;s.query(0,p,d,x);
     if(d<r*r) printf("%s,%d,%.4f,%s,%s,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.4f\n",key.c_str(),out,t,label.c_str(),s.name.c_str(),p.x,p.y,p.z,x.x,x.y,x.z,r-sqrt(d));
    }
   }
  }
 }
}
