#include <cstdio>
#include <algorithm>
#include <cmath>
#include <vector>
#include <string>
#include <thread>
#include <atomic>
using namespace std;
struct V{
 float x,y,z;
 float& operator[](int k){return (&x)[k];}
 V operator+(V b)const{return {x+b.x,y+b.y,z+b.z};}
 V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
 V operator*(V b)const{return {x*b.x,y*b.y,z*b.z};}
 V operator*(float s)const{return {x*s,y*s,z*s};}
 float dot(V b)const{return x*b.x+y*b.y+z*b.z;}
 V cross(V b)const{return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x};}
 V unit(){return *this*(1/sqrtf(max(1e-17f,dot(*this))));}
};
V lo(V a,V b){return {min(a.x,b.x),min(a.y,b.y),min(a.z,b.z)};}
V hi(V a,V b){return {max(a.x,b.x),max(a.y,b.y),max(a.z,b.z)};}
struct Tri{V a,u,v,center,A,B,C,c;int k;};
struct Node{V a,b;int start,end,next;};
vector<Node> tree;vector<Tri> t;
int build(int a,int b){
 V l={1e6,1e6,1e6},r=l*(-1);
 for(int i=a;i<b;i++){
  auto &p=t[i]; l=lo(l,lo(p.a,lo(p.a+p.u,p.a+p.v)));r=hi(r,hi(p.a,hi(p.a+p.u,p.a+p.v)));
 }
 int at=tree.size();tree.push_back({l,r,a,b,0});
 if(b-a>5){
  V e=r-l;int k=e.x>max(e.y,e.z)?0:e.y>e.z?1:2,m=(a+b)/2;
  nth_element(t.begin()+a,t.begin()+m,t.begin()+b,[k](Tri&p,Tri&q){return p.center[k]<q.center[k];});
  tree[at].start=-1;
  build(a,m);build(m,b);
 }
 tree[at].next=tree.size();return at;
}
struct Hit{int i;float d,u,v;};
Hit trace(V o,V d,float maxd,bool shadow=false){
 Hit hit={-1,maxd,0,0};V inv={1/d.x,1/d.y,1/d.z};
 for(int j=0;j<tree.size();){
  auto &node=tree[j];V x=(node.a-o)*inv,y=(node.b-o)*inv,l=lo(x,y),h=hi(x,y);
  if(max(max(l.x,l.y),max(l.z,0.f))>min(min(h.x,h.y),min(h.z,hit.d))){j=node.next;continue;}
  j++;if(node.start<0)continue;
  for(int i=node.start;i<node.end;i++){
   auto &p=t[i];if(shadow && p.k==2)continue;
   V w=o-p.a,a=d.cross(p.v);float det=a.dot(p.u);
   if(fabsf(det)<1e-12f)continue;
   float f=1/det,u=w.dot(a)*f;
   if(u<0||u>1)continue;V b=w.cross(p.u);float v=b.dot(d)*f;
   if(v<0||v+u>1)continue;
   float z=b.dot(p.v)*f;if(z>.00024f && z<hit.d){hit={i,z,u,v};if(shadow)return hit;}
  }
 }
 return hit;
}
// Bake a short, cosine-weighted visibility term into *both* exports.
// No light direction or cast shadows. Skip glass and don't assume a ground plane.
int main(int argc,char**argv){
 FILE*f=fopen(argv[1],"rb");if(!f)return 1;
 auto word=[&](){int a;fread(&a,4,1,f);return a;};
 vector<V> points,normals;vector<float> strengths;
 int count=word();
 for(int g=0;g<count;g++){
  string l(word(),' ');fread(l.data(),1,l.size(),f);
  string name(word(),' ');fread(name.data(),1,name.size(),f);
  V pivot;fread(&pivot,12,1,f);
  int nv=word(),ni=word(),base=points.size();
  vector<float> buf(10*nv);
  fread(buf.data(),4,10*nv,f);
  vector<int> ix(ni);
  fread(ix.data(),4,ni,f);
  for(int j=0;j<nv;j++){
   float *v=&buf[10*j];
   points.push_back(V{v[0],v[1],v[2]}+pivot);normals.push_back(V{v[3],v[4],v[5]}.unit());
   strengths.push_back(name=="glass"?0.f:name=="alloy"||name=="lens"?.16f:.36f);
  }
  if(name=="glass")continue;
  for(int j=0;j<ni;j+=3){
   V a=points[base+ix[j]],b=points[base+ix[j+1]],c=points[base+ix[j+2]];
   t.push_back({a,b-a,c-a,(a+b+c)*(1.f/3)});
  }
 }
 fclose(f);
 build(0,t.size());
 vector<float> values(points.size());vector<thread>pool;atomic<size_t> counter{0};
 for(int th=0;th<6;th++)pool.emplace_back([&](){
  for(;;){
   size_t offset=counter.fetch_add(64);if(offset>=points.size())break;
   for(int i=offset;i<min(offset+64,points.size());i++){
    V n=normals[i],p=points[i]+n*.0021;
    V u=n.cross(fabsf(n.y)<.9f?V{0,1,0}:V{1,0,0}).unit(),v=n.cross(u);
    float shade=0;
    if(strengths[i])for(int k=0;k<24;k++){
     float radial=(k+.5f)/24,a=k*2.39996323f;
     V ray=n*sqrtf(1-radial)+(u*cosf(a)+v*sinf(a))*sqrtf(radial);
     if(trace(p,ray,.203f,true).i>=0)shade+=1;
    }
    values[i]=1.f-strengths[i]*shade/24.f;
   }
  }
 });
 for(auto &th:pool)th.join();
 fwrite(values.data(),4,values.size(),stdout);
}
