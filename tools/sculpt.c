// Sculpts carved and painted toy pieces: sculpt <head|tail|pup> W H out.raw   (x right, y down, z to the viewer, in pixels)
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef struct {float x,y,z;} V;
static inline V v3(float x,float y,float z){V a={x,y,z};return a;}
static inline V add(V a,V b){return v3(a.x+b.x,a.y+b.y,a.z+b.z);} static inline V sub(V a,V b){return v3(a.x-b.x,a.y-b.y,a.z-b.z);}
static inline V mul(V a,float k){return v3(a.x*k,a.y*k,a.z*k);} static inline float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline float len(V a){return sqrtf(dot(a,a));} static inline V nrm(V a){float l=len(a);return mul(a,1/(l+1e-9f));}
static inline float cl(float x,float a,float b){return x<a?a:x>b?b:x;} static inline float mixf(float a,float b,float t){return a+(b-a)*t;}
static inline float ss(float a,float b,float x){float t=cl((x-a)/(b-a),0,1);return t*t*(3-2*t);}
static inline V mixv(V a,V b,float t){return v3(mixf(a.x,b.x,t),mixf(a.y,b.y,t),mixf(a.z,b.z,t));}
static inline float smin(float a,float b,float k){float h=fmaxf(k-fabsf(a-b),0)/k;return fminf(a,b)-h*h*k*.25f;}
static inline float hs(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u;h=(h^(h>>13))*1274126177u;h^=h>>16;return (h&0xffffff)/16777215.f;}
static float noise(V p){int x=floorf(p.x),y=floorf(p.y),z=floorf(p.z);float a=p.x-x,b=p.y-y,c=p.z-z;a=a*a*(3-2*a);b=b*b*(3-2*b);c=c*c*(3-2*c);
 #define H(i,j,k) hs(x+i,y+j,z+k)
 return mixf(mixf(mixf(H(0,0,0),H(1,0,0),a),mixf(H(0,1,0),H(1,1,0),a),b),mixf(mixf(H(0,0,1),H(1,0,1),a),mixf(H(0,1,1),H(1,1,1),a),b),c);}
static float fbm(V p){return .5f*noise(p)+.28f*noise(mul(p,2.1f))+.15f*noise(mul(p,4.3f))+.07f*noise(mul(p,8.7f));}
static V hex(unsigned c){float r=((c>>16)&255)/255.f,g=((c>>8)&255)/255.f,b=(c&255)/255.f;return v3(powf(r,2.2f),powf(g,2.2f),powf(b,2.2f));}
// a leaf of mane: ellipsoid whose far end is pointed
typedef struct{V c;V u,w,n;float L,W,D;V col;float seed;int mat;}P;
static P ps[400];static int np=0;static int act[400],na=0;static int mode;
static float ell(V p,V r){float a=len(v3(p.x/r.x,p.y/r.y,p.z/r.z)),b=len(v3(p.x/(r.x*r.x),p.y/(r.y*r.y),p.z/(r.z*r.z)));return a*(a-1)/(b+1e-9f);}
static float petal(const P*q,V p){V d=sub(p,q->c);float u=dot(d,q->u),w=dot(d,q->w),n=dot(d,q->n);float t=cl(u/q->L*.5f+.5f,0,1);float k=q->mat==9?1:mixf(1.14f,.46f,t*t*t);return ell(v3(u,w/k,n/mixf(k,1,.35f)),v3(q->L,q->W,q->D))*.62f;}
typedef struct{float d;int m;V col;V g;float rough;}Hit;   // g: direction of the grain
static int want=0;
static inline void put(Hit*h,float d,int m,V col,V g){if(d<h->d){h->d=d;h->m=m;if(want){h->col=col;h->g=g;}}}
static float cap(V p,V a,V b,float ra,float rb){V pa=sub(p,a),ba=sub(b,a);float h=cl(dot(pa,ba)/dot(ba,ba),0,1);return len(sub(pa,mul(ba,h)))-mixf(ra,rb,h);}
static V rotz(V p,V c,float a){float s=sinf(a),k=cosf(a);V d=sub(p,c);return v3(d.x*k+d.y*s,-d.x*s+d.y*k,d.z);}
static float tri2(float x,float y,float ax,float ay,float bx,float by,float cx,float cy){ // signed distance to a triangle
 float e0x=bx-ax,e0y=by-ay,e1x=cx-bx,e1y=cy-by,e2x=ax-cx,e2y=ay-cy;float v0x=x-ax,v0y=y-ay,v1x=x-bx,v1y=y-by,v2x=x-cx,v2y=y-cy;
 #define SEG(vx,vy,ex,ey) ({float h=cl((vx*ex+vy*ey)/(ex*ex+ey*ey),0,1);float qx=vx-ex*h,qy=vy-ey*h;qx*qx+qy*qy;})
 float d=fminf(SEG(v0x,v0y,e0x,e0y),fminf(SEG(v1x,v1y,e1x,e1y),SEG(v2x,v2y,e2x,e2y)));float s=e0x*e2y-e0y*e2x>0?1:-1;
 float a=s*(v0x*e0y-v0y*e0x),b=s*(v1x*e1y-v1y*e1x),c=s*(v2x*e2y-v2y*e2x);float in=fminf(a,fminf(b,c));return in>0?-sqrtf(d):sqrtf(d);}
static V T[64];static int nt=0;
static void head(V p,Hit*h){V tan=hex(0xd99a48),lite=hex(0xf0d3a0),cream=hex(0xfbeccb),dark=hex(0x3a2218),nose=hex(0x6b3527),pink=hex(0xc98070);
 for(int i=0;i<na;i++){P*q=&ps[act[i]];put(h,petal(q,p),2,q->col,q->u);}
 V c=v3(0,-98,0);float f=ell(sub(p,c),v3(106,97,80))*.8f;
 float ax=fabsf(p.x);V s=v3(ax,p.y,p.z);
 float brow=ell(sub(s,v3(46,-126,56)),v3(38,20,26))*.7f;f=smin(f,brow,24);
 float cheek=ell(sub(s,v3(58,-50,42)),v3(40,34,36))*.8f;f=smin(f,cheek,26);
 float bridge=cap(p,v3(0,-118,70),v3(0,-64,92),15,19);f=smin(f,bridge,20);
 // room for the eyes
 float sock=len(sub(s,v3(48.5f,-81,92)))-28;f=fmaxf(f,-sock);
 f=smin(f,ell(sub(s,v3(48.5f,-81,66)),v3(30,29,17))*.7f,4);   // lids, seen when the eyes close
 if(want){float e=len(v3(ax-48.5f,p.y+81,0));V col=tan;col=mixv(col,lite,ss(-150,-40,p.y+ax*.18f)*.45f);float ring=ss(52,34,len(v3((ax-50)*.92f,p.y+79,0)));col=mixv(col,cream,ring*.85f);col=mixv(col,hex(0xd49a55),ss(30.f,26.f,e));
  // three soft marks on the forehead
  for(int i=-1;i<=1;i++){float m=fabsf(p.x-i*20-(i*4*(p.y+170)/30.f));col=mixv(col,hex(0xb06a28),ss(4.5f,1.5f,m)*ss(-190,-178,p.y)*ss(-146,-156,p.y)*.8f);}
  put(h,f,1,col,nrm(v3(p.x*.55f,(p.y+75),0)));}else put(h,f,1,tan,c);
 float mz=ell(sub(s,v3(24,-28,84)),v3(34,25,28))*.8f;mz=smin(mz,ell(sub(p,v3(0,0,70)),v3(30,20,28))*.8f,10);
 if(want){V col=cream;for(int i=0;i<3;i++){float dx=ax-(30+i*8.f-(i==1?2:0)),dy=p.y+(30-(i%2)*11.f);col=mixv(col,hex(0x8a5a3a),ss(3,1.6f,sqrtf(dx*dx+dy*dy)));}float line=ss(2.4f,.8f,ax)*ss(-46,-40,p.y)*ss(-14,-20,p.y);col=mixv(col,dark,line*.9f);put(h,mz,3,col,nrm(v3(p.x>0?1:-1,.35f,0)));}else put(h,mz,3,cream,c);
 V np_=sub(p,v3(0,-56,106));float nd=ell(v3(np_.x/(1.08f-np_.y*.018f),np_.y,np_.z),v3(20,14,14))*.6f;float nos=len(sub(s,v3(10,-51,119)))-4.2f;nd=fmaxf(nd,-nos);put(h,nd,4,nose,v3(1,0,0));
 // round ears
 V e=sub(s,v3(92,-196,-6));V er=v3(e.x*.8f+e.y*-.6f,e.x*.6f+e.y*.8f,e.z);float ear=ell(er,v3(35,37,17))*.8f;float in=ell(sub(er,v3(0,3,16)),v3(23,25,13))*.8f;ear=fmaxf(ear,-in);
 if(want){float r=sqrtf(er.x*er.x+(er.y-3)*(er.y-3));V col=mixv(pink,tan,ss(19,25,r));put(h,ear,5,col,nrm(v3(er.x,er.y,0)));}else put(h,ear,5,tan,c);
}
static void tail(V p,Hit*h){float d=1e9;float at=0;for(int i=0;i<nt-1;i++){float r0=mixf(17,14.5f,i/(float)nt),r1=mixf(17,14.5f,(i+1)/(float)nt);float k=cap(p,T[i],T[i+1],r0,r1);if(k<d){d=k;at=i/(float)nt;}}
 V g=v3(0,1,0);if(want){int i=(int)(at*nt);g=nrm(sub(T[i+1<nt?i+1:i],T[i]));}put(h,d,1,mixv(hex(0xd99a48),hex(0xb8742e),ss(0,.7f,at)*.35f),g);for(int i=0;i<na;i++){P*q=&ps[act[i]];put(h,petal(q,p),2,q->col,q->u);}}
static void pup(V p,Hit*h){V blk=hex(0x2b2a30),org=hex(0xe8782a),deep=hex(0x9a4212),in=hex(0x120a0a);
 float C=115.5f;float x=p.x-C,ax=fabsf(x);V s=v3(ax,p.y,p.z);
 // the puppy's own head, black, behind the mask
 float hd=ell(sub(s,v3(0,112,-6)),v3(82,70,56))*.8f;put(h,hd,6,blk,nrm(v3(x,p.y-60,0)));
 // perky ears whose tips fold over
 V a=v3(48,62,-4),b=v3(72,22,2),c=v3(98,40,12);
 float ear=1e9;{float t;V ab=sub(b,a);V pa=sub(s,a);t=cl(dot(pa,ab)/dot(ab,ab),0,1);V q=sub(pa,mul(ab,t));V u=nrm(ab);V w=v3(-u.y,u.x,0);float W=mixf(29,19,t);float qw=dot(q,w),qz=q.z,qu=dot(q,u);ear=ell(v3(qw,qz,qu),v3(W,10,W))*.6f;
  V bc=sub(c,b);pa=sub(s,b);t=cl(dot(pa,bc)/dot(bc,bc),0,1);q=sub(pa,mul(bc,t));u=nrm(bc);w=v3(-u.y,u.x,0);W=mixf(18,7,t);float fold=ell(v3(dot(q,w),q.z,dot(q,u)),v3(W,8,W))*.6f;
  float inner=ell(sub(s,v3(62,46,12)),v3(12,20,7))*.7f;ear=smin(ear,fold,7);if(want){V col=mixv(blk,hex(0x6a4650),ss(3,-1,inner));put(h,ear,6,col,nrm(v3(.5f*(x>0?1:-1),-1,0)));}else put(h,ear,6,blk,a);}
 // the pumpkin: ribs all around, hollow behind the face
 V o=sub(p,v3(C,116,14));float ang=atan2f(o.x*1.05f,fmaxf(o.z+40,1));float rib=fabsf(cosf(ang*5.2f));float bulge=mixf(.945f,1.0f,powf(rib,.55f));float dimple=1-.12f*expf(-(o.x*o.x+o.z*o.z)/900.f);
 float sh=ell(v3(o.x/bulge,o.y/(dimple),o.z/bulge),v3(80,64,58));float shell=sh*.62f;
 // cut out: two triangle eyes, a nose and a jagged grin
 float X=ax,Y=p.y;float eye=tri2(X,Y,17,118,50,118,36,88)-2;float nz=tri2(X,Y,-9,136,9,136,0,122)-1.5f;
 float y0=140+(-.0065f)*X*X,y1=166-.0095f*X*X;  // a grin that curves up at the ends
 float grin=fmaxf(y0+1-Y,Y-y1)*.8f;grin=fmaxf(grin,X-51);float tooth=fmaxf(fabsf(X-14)-6,Y-(y0+9));float tooth2=fmaxf(fabsf(X-0)-6.5f,(y1-10)-Y);float tooth3=fmaxf(fabsf(X-30)-5.5f,(y1-8.5f)-Y);grin=fmaxf(grin,-fminf(tooth,fminf(tooth2,tooth3)));
 float cut=fminf(eye,fminf(nz,grin));float hole=fmaxf(cut,-(o.z-6));float body=fmaxf(shell,-hole);float hollow=(sh+9)*.62f;
 if(want){V col=mixv(deep,org,ss(.12f,.75f,rib));col=mixv(col,hex(0xf6a04a),ss(.6f,1,rib)*.4f*ss(170,90,p.y));float edge=ss(5,1,cut);V rim=hex(0xf4c06a);col=mixv(col,rim,edge*.85f*(cut>-.5f&&sh>-1.6f));if(sh<-1.6f)col=mixv(hex(0xf0b45a),hex(0x8a4a18),ss(-1.6f,-8,sh));put(h,fmaxf(body,-hollow*(o.z>-10?1:-1e3f)),7,col,v3(0,1,0));}else put(h,fmaxf(body,-hollow*(o.z>-10?1:-1e3f)),7,org,a);
 // inside it is dark, and the puppy looks out
 float dk=ell(sub(p,v3(C,118,4)),v3(66,52,52))*.8f;put(h,dk,8,in,a);
 float ey=len(sub(s,v3(34,109,47)))-12.5f;if(want){float g=len(v3(ax-33.5f,p.y-109.5f,0));V col=mixv(hex(0x150c0a),hex(0xc98224),ss(6.2f,7.4f,g));put(h,ey,10,col,a);}else put(h,ey,10,in,a);
 // stem and leaf
 V q0=v3(C,58,10),q1=v3(C+4,40,12),q2=v3(C+15,27,14);float st=smin(cap(p,q0,q1,11,7.5f),cap(p,q1,q2,7.5f,6.5f),5);float gr=.7f*sinf(atan2f(p.z-12,p.x-C)*6);put(h,(st+gr)*.7f,11,hex(0x5f7a3c),v3(.3f,-1,0));
 V lf=rotz(p,v3(C-20,54,24),-.35f);float leaf=ell(v3(lf.x,lf.y/(1-.012f*fabsf(lf.x)),lf.z+.012f*lf.x*lf.x*.6f),v3(22,11,5))*.5f;put(h,leaf,11,hex(0x6f8f45),v3(1,.35f,0));
}
static float scene(V p,Hit*h){h->d=1e9;h->m=0;if(mode==0)head(p,h);else if(mode==1)tail(p,h);else pup(p,h);return h->d;}
static float dist(V p){Hit h;return scene(p,&h);}
static float R(float a,float b){return a+(b-a)*(rand()/(float)RAND_MAX);}
int main(int c,char**a){mode=!strcmp(a[1],"head")?0:!strcmp(a[1],"tail")?1:2;int W=atoi(a[2]),H=atoi(a[3]);float ox=atof(a[5]),oy=atof(a[6]);int S=3;srand(7);
 if(mode==0){unsigned cs[3][3]={{0x7a3f1c,0x8a4a20,0x6b3518},{0x9c5524,0xa9602a,0x8c4a20},{0xbd7430,0xb0682a,0xc9803a}};int N[3]={21,20,19};float r0[3]={132,112,97},L[3]={62,54,42},Wd[3]={27,24,21};
  for(int k=0;k<3;k++)for(int i=0;i<N[k];i++){float th=(i+.5f*(k%2)+R(-.12f,.12f))/N[k]*6.28318f;float up=-cosf(th);P q;float l=L[k]*R(.9f,1.1f)*(up>.6f?.9f:1);q.u=v3(sinf(th),cosf(th)*-1,0);
   float rx=r0[k]*1.04f,ry=r0[k]*.98f;q.c=v3(q.u.x*rx,-98+q.u.y*ry,-34+k*17+R(-3,3));V u=nrm(v3(q.u.x,q.u.y,-.18f));float tw=R(-.12f,.12f);u=nrm(v3(u.x-u.y*tw,u.y+u.x*tw,u.z));q.u=u;q.w=nrm(v3(-u.y,u.x,0));q.n=v3(q.u.y*q.w.z-q.u.z*q.w.y,q.u.z*q.w.x-q.u.x*q.w.z,q.u.x*q.w.y-q.u.y*q.w.x);q.L=l;q.W=Wd[k]*R(.92f,1.1f);q.D=13;q.col=hex(cs[k][rand()%3]);q.mat=0;q.seed=i;ps[np++]=q;}
  for(int i=-2;i<=2;i++){P q;q.u=nrm(v3(i*.32f,-1,.35f));q.c=v3(i*15,-196+fabsf(i)*5,34);q.w=nrm(v3(1,i*.32f,0));q.n=v3(q.u.y*q.w.z-q.u.z*q.w.y,q.u.z*q.w.x-q.u.x*q.w.z,q.u.x*q.w.y-q.u.y*q.w.x);q.L=30;q.W=14;q.D=11;q.col=hex(cs[2][(i+2)%3]);q.mat=0;ps[np++]=q;}}
 if(mode==1){float K[][2]={{353,556},{270,560},{176,539},{122,492},{100,440},{88,372},{104,300},{122,236},{100,176},{62,128},{66,86}};int n=11;for(int i=0;i<n-1;i++)for(int j=0;j<6;j++){float t=j/6.f;float*p0=K[i?i-1:0],*p1=K[i],*p2=K[i+1],*p3=K[i+2<n?i+2:n-1];float q[2];for(int z=0;z<2;z++)q[z]=.5f*(2*p1[z]+(p2[z]-p0[z])*t+(2*p0[z]-5*p1[z]+4*p2[z]-p3[z])*t*t+(3*p1[z]-p0[z]-3*p2[z]+p3[z])*t*t*t);T[nt++]=v3(q[0],q[1],0);}
  for(int i=0;i<11;i++){P q;float th=(i-5)*.17f;q.u=nrm(v3(sinf(th)+.08f,-cosf(th),R(-.1f,.1f)));q.c=v3(64+q.u.x*34,96+q.u.y*36,(i%3-1)*9);q.w=nrm(v3(-q.u.y,q.u.x,0));q.n=v3(q.u.y*q.w.z-q.u.z*q.w.y,q.u.z*q.w.x-q.u.x*q.w.z,q.u.x*q.w.y-q.u.y*q.w.x);q.L=43-fabsf(i-5)*2.2f;q.W=14;q.D=12;q.col=hex(i%2?0x7a3f1c:0x8f4e22);q.mat=0;ps[np++]=q;}}
 unsigned char*out=calloc(W*H*4,1);V L=nrm(v3(-.5f,-.72f,.72f)),F=nrm(v3(.7f,-.1f,.6f));
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){float r=0,g=0,b=0,al=0;
  float cx=x+.5f+ox,cy=y+.5f+oy;na=0;for(int i=0;i<np;i++){float dx=cx-ps[i].c.x,dy=cy-ps[i].c.y;float R_=ps[i].L+16;if(dx*dx+dy*dy<R_*R_)act[na++]=i;}
  for(int j=0;j<S*S;j++){V p=v3(x+ox+(j%S+.5f)/S,y+oy+(j/S+.5f)/S,150);int ok=0;for(int i=0;i<150;i++){float d=dist(p);if(d<.12f){ok=1;break;}p.z-=fminf(d*.85f+.02f,30);if(p.z<-140)break;}
   if(!ok)continue;Hit h;want=1;scene(p,&h);want=0;float e=.7f;
   V n=nrm(v3(dist(v3(p.x+e,p.y,p.z))-dist(v3(p.x-e,p.y,p.z)),dist(v3(p.x,p.y+e,p.z))-dist(v3(p.x,p.y-e,p.z)),dist(v3(p.x,p.y,p.z+e))-dist(v3(p.x,p.y,p.z-e))));
   // strokes of the knife along the grain, and a little wood fiber
   V gd=h.g;V gw=v3(-gd.y,gd.x,0);float U=p.x*gd.x+p.y*gd.y,Wv=p.x*gw.x+p.y*gw.y;int fur=h.m==1||h.m==2||h.m==3||h.m==5||h.m==6;float amt=fur?.34f:h.m==7?.12f:h.m==11?.25f:.03f;
   float k1=noise(v3(U*.055f,Wv*.30f,h.m*7+p.z*.02f))-.5f,k2=noise(v3(U*.14f,Wv*.85f,h.m*3))-.5f;float bump=(k1*1.3f+k2*.8f)*amt*2;n=nrm(add(n,mul(gw,bump)));
   V fw=mul(p,.09f);n=nrm(add(n,mul(v3(noise(fw)-.5f,noise(add(fw,v3(9,3,1)))-.5f,0),fur||h.m==7?.35f:.08f)));
   float ao=1;{float s=0,w=1;for(int i=1;i<=5;i++){float d=i*4.5f;s+=w*(d-fmaxf(0,dist(add(p,mul(n,d)))));w*=.7f;}ao=cl(1-s*.042f,0.12f,1);}
   float sh=1;{float t=3;for(int i=0;i<22&&t<90;i++){float d=dist(add(p,mul(L,t)));sh=fminf(sh,9*d/t+.15f);if(d<.05f)break;t+=fmaxf(d*.9f,1.8f);}sh=cl(sh,0,1);}
   float dl=fmaxf(0,dot(n,L)),df=fmaxf(0,dot(n,F));float sky=.5f-.5f*n.y;V hv=nrm(add(L,v3(0,0,1)));float sp=powf(fmaxf(0,dot(n,hv)),h.m==4?34:h.m==10?90:h.m==8?1:16)*(h.m==10?1.5f:h.m==4?.5f:h.m==7?.16f:h.m==8?0:.07f);
   V col=h.col;float gr=noise(v3(U*.03f,Wv*1.1f,2))*.7f+noise(v3(U*.2f,Wv*2.2f,5))*.3f;float am=fur?.42f:.16f;if(h.m==10||h.m==8||h.m==4)am=.04f;if(h.m==3||h.m==1)am*=.6f;col=mul(col,1-am*.5f+am*gr*1.1f);float ch=fbm(mul(p,.12f));if(fur||h.m==7)col=mul(col,.86f+.3f*ch);
   // paint worn thin on a few edges
   if(h.m==2||h.m==7||h.m==1){float wear=ss(.66f,.76f,fbm(add(mul(p,.2f),v3(40,0,0))));col=mixv(col,hex(0xe6bd84),wear*.35f);}
   V lit=v3((.23f*sky+.13f)*ao+1.02f*dl*sh+.2f*df*ao,(.23f*sky+.125f)*ao+.93f*dl*sh+.19f*df*ao,(.25f*sky+.125f)*ao+.8f*dl*sh+.2f*df*ao);
   float rim=powf(1-fmaxf(0,n.z),3)*.10f*ao;if(h.m==6)rim*=2.6f;
   r+=col.x*lit.x*1.08f+sp*sh+rim;g+=col.y*lit.y*1.08f+sp*sh*.95f+rim*.9f;b+=col.z*lit.z*1.08f+sp*sh*.85f+rim*.85f;al+=1;}
  if(al>0){unsigned char*o=out+(y*W+x)*4;float q[3]={r/al,g/al,b/al};for(int z=0;z<3;z++)o[z]=(unsigned char)(255*powf(cl(q[z],0,1),1/2.2f)+.5f);o[3]=(unsigned char)(255*al/(S*S)+.5f);}}
 FILE*f=fopen(a[4],"wb");fwrite(out,1,W*H*4,f);fclose(f);return 0;}
