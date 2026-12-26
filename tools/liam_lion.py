"""Puts Liam Lion and his puppy together: new head, tail and pumpkin mask, golden fur, and the still picture, into the folder /tmp/liam.
First sculpt the three new pieces in this folder:
  gcc -O3 -ffast-math -o sculpt tools/sculpt.c -lm
  ./sculpt head 440 400 head.raw -220 -315; ./sculpt tail 394 591 tail.raw 0 0; ./sculpt pup 231 309 pup.raw 0 0"""
import re, sys, numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
ROOT=Path(__file__).resolve().parents[1]; R=ROOT/'blocky/crew/Liam'; O=Path('/tmp/liam'); O.mkdir(exist_ok=True)
import subprocess, io
BASE='881b6d92'   # the last version with the lemur and the corgi
def OLD(n): return Image.open(io.BytesIO(subprocess.run(['git','-C',str(ROOT),'show',f'{BASE}:{n}'],capture_output=True).stdout)).convert('RGBA')
def raw(n,w,h): return Image.frombytes('RGBA',(w,h),open(f'{n}.raw','rb').read())
def ramp(l,stops):
    xs=[a for a,_ in stops]; return np.stack([np.interp(l,xs,[int(c[i:i+2],16) for _,c in stops]) for i in (0,2,4)],-1)
GOLD=[(0,'2a1408'),(50,'7a431a'),(95,'b8742e'),(130,'d99a48'),(170,'efc07a'),(215,'f8dfae'),(255,'fff2d8')]
def fur(im,keep=None,gain=1.0):
    a=np.asarray(im).astype(float); l=a[...,:3]@[.3,.59,.11]; c=ramp(np.clip(l*gain,0,255),GOLD)
    k=np.zeros(l.shape) if keep is None else keep(a,l); out=a.copy(); out[...,:3]=c*(1-k[...,None])+a[...,:3]*k[...,None]
    return Image.fromarray(out.clip(0,255).astype('uint8'))
def arm(n):
    im=OLD(f'blocky/crew/Liam/{n}.png'); a=np.asarray(im).astype(float); h,w=a.shape[:2]; l=a[...,:3]@[.3,.59,.11]
    yy=np.arange(h)[:,None]+np.zeros((1,w)); xx=np.arange(w)[None]+np.zeros((h,1))
    # the knitted cuff is a leaning band
    lean=(xx-w/2)*(.10 if n=='ArmL' else -.10); y=yy+lean
    if n=='ArmR': y=yy-(-(xx-w/2)*.10)*0+lean
    cuff=np.clip(np.minimum((y-163)/3,(206-y)/3),0,1); hand=np.clip((y-203)/4,0,1)
    top=ramp(np.clip(l*1.05,0,255),GOLD); paw=ramp(np.clip(l*2.0,0,255),GOLD)
    c=top*(1-hand[...,None])+paw*hand[...,None]; c=c*(1-cuff[...,None])+a[...,:3]*cuff[...,None]
    # fur that shows next to the cuff turns gold as well
    sat=(a[...,:3].max(-1)-a[...,:3].min(-1))/(a[...,:3].max(-1)+1); peek=np.clip((135-l)/12,0,1)*np.clip((.36-sat)/.06,0,1)*cuff
    c=c*(1-peek[...,None])+np.where((yy<186)[...,None],top,paw*.8)*peek[...,None]
    out=a.copy(); out[...,:3]=c; return Image.fromarray(out.clip(0,255).astype('uint8'))
arm('ArmL').save(O/'ArmL.png'); arm('ArmR').save(O/'ArmR.png'); fur(OLD('blocky/crew/Liam/Neck.png')).save(O/'Neck.png')
raw('head',440,400).save(O/'Head.png'); raw('tail',394,591).save(O/'Tail.png')
# the eyes bring their own dark rim, because the lids behind them are golden
for n in ('EyeL','EyeR'):
    e=OLD(f'blocky/crew/Liam/{n}.png'); big=Image.new('RGBA',(57*4,57*4)); ImageDraw.Draw(big).ellipse((3,3,57*4-4,57*4-4),fill=(42,22,14,255)); big=big.resize((57,57),Image.LANCZOS); big.alpha_composite(e,(5,5)); big.save(O/f'{n}.png')
# mouths: drawn lines become dark, open mouths stay
for p in R.glob('M_*.png'):
    im=OLD(f'blocky/crew/Liam/{p.name}'); a=np.asarray(im).astype(float)
    if a[a[...,3]>128][:,:3].mean()>150: a[...,:3]=[74,38,24]
    Image.fromarray(a.astype('uint8')).save(O/p.name)
# the puppy: the old body dyed black, the new head on top, a leather collar in pumpkin orange
c=np.asarray(OLD('blocky/crew/Liam/Corgi.png')).astype(float); h,w=c.shape[:2]; l=c[...,:3]@[.3,.59,.11]; yy=np.arange(h)[:,None]+np.zeros((1,w))
r,g,b=c[...,0],c[...,1],c[...,2]; blue=(b>r+8)&(yy<205); gold=(np.abs(np.arange(w)[None]-124)<22)&(yy>176)&(yy<242)&(r>g+14)&(l<128)
gm=np.asarray(Image.fromarray((gold*255).astype('uint8')).filter(ImageFilter.MedianFilter(3)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.6)))/255.
star=Image.new('L',(w,h),0); ImageDraw.Draw(star).rectangle((102,182,146,240),fill=255); sm=np.asarray(star)/255.
tone=np.clip((l-60)/170,0,1); blk=ramp(tone*255,[(0,'08070a'),(70,'1b1a1f'),(150,'313037'),(215,'4a4850'),(255,'66636b')])
org=ramp(np.clip(l*1.9,0,255),[(0,'3a1206'),(80,'a8481a'),(150,'e8782a'),(255,'ffc27a')])
bm=np.asarray(Image.fromarray((blue*255).astype('uint8')).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.7)))/255.
out=c.copy(); rgb=blk*(1-bm[...,None])+org*bm[...,None]; out[...,:3]=rgb
import math
big=Image.new('L',(w*4,h*4),0); ImageDraw.Draw(big).polygon([(4*(126+math.sin(i*math.pi/5)*(19.6 if i%2==0 else 11.2)),4*(217-math.cos(i*math.pi/5)*(19.6 if i%2==0 else 11.2))) for i in range(10)],fill=255)
poly=np.asarray(big.resize((w,h),Image.LANCZOS))/255.; ring=np.zeros((h,w)); ring[180:206,117:135]=1
S=np.maximum(poly,gm*ring)[...,None]; out[...,:3]=out[...,:3]*(1-S)+c[...,:3]*S
out[...,3]*=np.clip((yy-158)/6,0,1)
pup=Image.fromarray(out.clip(0,255).astype('uint8'))
head=raw('pup',231,309); shade=Image.new('RGBA',(w,h)); m=head.split()[3].filter(ImageFilter.GaussianBlur(5)); shade.paste((8,5,8,130),(0,7),m)
sh=np.asarray(shade).copy(); sh[...,3]=np.minimum(sh[...,3],np.asarray(pup)[...,3]); pup.alpha_composite(Image.fromarray(sh)); pup.alpha_composite(head); pup.save(O/'Puppy.png')
# ---- the whole figure, from the numbers in the scene
def figure(scene,where,edits={}):
    W,H,ox,oy=1100,1000,420,900; im=Image.new('RGBA',(W,H)); ab={'.':(0,0)}; layers=[]
    for m in re.finditer(r'\[node name="(\w+)" type="(\w+)"(?: parent="([^"]+)")?\](.*?)(?=\n\[node|\Z)',scene,re.S):
        n,t,par,body=m.groups()
        if par is None: continue
        v=lambda k:(lambda q:tuple(float(x) for x in q[1].split(',')) if q else (0,0))(re.search(k+r' = Vector2\(([^)]*)\)',body))
        base=ab['.'] if par=='.' else ab[par]; p=(base[0]+v('position')[0],base[1]+v('position')[1]); ab[n if par=='.' else par+'/'+n]=p
        if t!='Sprite2D' or 'visible = false' in body: continue
        z=int(re.search(r'z_index = (\d+)',body)[1]); f=re.search(r'ExtResource\("(\w+)"\)',body)[1]; o=v('offset'); layers.append((z,f,(p[0]+o[0],p[1]+o[1])))
    d=Image.new('RGBA',(W,H)); dd=ImageDraw.Draw(d)
    dogx=(ab.get('Corgi') or ab['Puppy'])[0]
    for cx,cy,rx,ry,al in ((0,8,210,36,92),(dogx,12,92,22,87)): dd.ellipse((ox+cx-rx,oy+cy-ry,ox+cx+rx,oy+cy+ry),fill=(10,13,20,al))
    im.alpha_composite(d)
    for z,f,(x,y) in sorted(layers):
        a=where(f); im.alpha_composite(a,(round(ox+x-a.width/2),round(oy+y-a.height/2)))
    return im
if __name__=='__main__':
    scene=subprocess.run(['git','-C',str(ROOT),'show',BASE+':blocky/crew/Liam/Liam.tscn'],capture_output=True,text=True).stdout
    a=figure(scene,lambda f:OLD(f'blocky/crew/Liam/{f}.png')); print('old figure',a.getbbox(),'pilot',OLD('blocky/assets/art/pilot_0.png').getbbox())
    new=scene.replace('Corgi','Puppy')
    new=re.sub(r'(\[node name="Head".*?offset = )Vector2\([^)]*\)',r'\1Vector2(0, -115)',new,flags=re.S)
    new=re.sub(r'(\[node name="M_\w+".*?position = )Vector2\([^)]*\)',r'\1Vector2(0, -8)',new,flags=re.S)
    open(O/'Liam.tscn','w').write(new)
    b=figure(new,lambda f:Image.open((O if (O/f'{f}.png').exists() else R)/f'{f}.png').convert('RGBA')); print('new',b.getbbox()); pass
    k=.425; q=b.resize((round(b.width*k),round(b.height*k)),Image.LANCZOS); still=Image.new('RGBA',(512,512)); still.alpha_composite(q,(35,78)); still.save(O/'pilot_0.png'); print('still',still.getbbox())
