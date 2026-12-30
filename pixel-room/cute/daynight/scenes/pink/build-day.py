# The pink room in soft morning light, for light mode.
# Every material gets its own daylight colour along its real outline; pink is only light near the window.
# Makes day.png (top half: the lit room, bottom half: the video's own still, so the shader can tell what moved)
# and pose-day.png (her focus-mode pose in the same light). Run: python3 build-day.py [VIDEO]
# (cute-scene runs it by itself when day.png isn't there yet)
import json, os, subprocess, sys
import numpy as np
from PIL import Image
from collections import deque
hx=lambda s:np.array([int(s[i:i+2],16) for i in (1,3,5)],float)
H=os.path.expanduser('~')
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def ramp(stops,t):
    xs=[s[0] for s in stops]; cs=np.array([hx(s[1]) for s in stops])
    return np.dstack([np.interp(t,xs,cs[:,i]) for i in range(3)])
# ---------- the room, on its 400x225 grid ----------
A=H+"/.config/cute/daynight/"; HERE=os.path.dirname(os.path.abspath(__file__))
V=sys.argv[1] if len(sys.argv)>1 else next((p for p in (H+"/Pictures/Wallpapers/"+n for n in ("cat girl pink.mp4","wallpaper-wallsflow-com.mp4")) if os.path.exists(p)),"")
raw=subprocess.run(["ffmpeg","-nostdin","-v","error","-i",V,"-frames:v","1","-vf","scale=400:225:flags=neighbor","-f","rawvideo","-pix_fmt","rgb24","-"],check=True,capture_output=True).stdout
STILL=np.frombuffer(raw,np.uint8).reshape(225,400,3)
S=STILL.astype(float)
for k,v in json.load(open(HERE+"/spots.json"))["airPlain"].items():      # the air con without its painted 25 (the widget writes the real one)
    x,y=map(int,k.split(",")); S[y,x]=hx(v)
M=np.asarray(Image.open(A+'assets/dn-mask.png').convert('RGB'))
D=np.asarray(Image.open(A+'assets/dn-light.png').convert('RGB').resize((400,225),Image.BILINEAR)).astype(float)/255
def grade(c,L,red,other,cool=.22,warm=.35):
    """same brightness order, daylight colours: own hue kept, the sunset cast taken out, cool shadows, warm white highlights"""
    l=np.maximum((c@[.3,.59,.11]),1)[...,None]; n=c/l                                   # colour at brightness 1
    isred=((c[...,0]>c[...,1])&(c[...,0]>=c[...,2]*.9))[...,None]; k=np.where(isred,red,other)
    n=1+(np.clip(n,.2,2.4)-1)*k*np.clip(l/14,0,1)
    o=n*(L*255)[...,None]
    sh=np.clip(1-L*1.7,0,1)[...,None]*cool; o=o*(1-sh)+hx('#5b4f86')*sh
    hi=np.clip((L-.6)/.4,0,1)[...,None]*warm; return np.clip(o*(1-hi)+hx('#fffaf4')*hi,0,255)
def light(c,day):
    l=(c@[.3,.59,.11])/255; L=np.clip(1.42*np.power(l,.66)+.10*day+.03,0,1); return grade(c,L,.62,.95)
base=S.copy(); paper=np.zeros((225,400),bool)
R=light(base,D[...,0])
yy,xx=np.mgrid[0:225,0:400]
pl=(base@[.3,.59,.11])/255
pr=light(np.clip(base*1.55,0,255),D[...,0]); R[paper]=pr[paper]
yy,xx=np.mgrid[0:225,0:400]
# ---- materials, traced along their real outlines
from PIL import ImageDraw
lo=(S@[.3,.59,.11])/255; mx,mn=S.max(2),S.min(2); sat=(mx-mn)/np.maximum(mx,1)
rr,gg,bb=S[...,0],S[...,1],S[...,2]; warm=rr>=bb*1.0; blue=bb>rr*1.12; green=gg>rr*1.05
win=M[...,1]>128
net=np.zeros((225,400),bool)
def P(*p):
    i=Image.new('1',(400,225)); ImageDraw.Draw(i).polygon(p,fill=1); return np.asarray(i).copy()
B=lambda x0,y0,x1,y1:(xx>=x0)&(xx<x1)&(yy>=y0)&(yy<y1)
free=~win&~paper&~net
def paint(m,a,b,stops,k=.9):
    m=m&free; t=np.clip((lo-a)/(b-a),0,1); R[m]=(ramp(stops,t)*k+R*(1-k))[m]
WALL=[(0,'#d3b7d6'),(.35,'#ecd3e2'),(.7,'#fbe9ee'),(1,'#fff6f4')]
WHITE=[(0,'#b9b3da'),(.4,'#dcdaf0'),(.75,'#f6f5fc'),(1,'#ffffff')]
WOOD=[(0,'#d98a68'),(.35,'#f2ab84'),(.7,'#ffcfa8'),(1,'#ffe8cf')]
CURT=[(0,'#cf6f8c'),(.4,'#ef94aa'),(.75,'#ffbccb'),(1,'#ffe0e5')]
CARD=[(0,'#cf8f70'),(.45,'#f0b48e'),(1,'#ffe0c2')]
acp=P((0,0),(109,0),(109,20),(100,28),(90,33),(80,30),(50,25),(0,17))
cal=P((8,31),(12,33),(50,41),(55,39),(54,90),(36,88),(38,128),(33,126),(0,127),(0,72),(10,72)); oj=B(50,94,75,119)
bed=P((0,160),(35,152),(80,183),(101,185),(115,186),(125,192),(128,199),(128,210),(95,218),(74,225),(0,225))
head=P((0,130),(65,130),(79,133),(79,183),(35,151),(0,159))
curL=P((109,0),(123,0),(123,45),(121,70),(119,112),(113,150),(108,165),(103,176),(103,187),(98,180),(90,180),(90,32),(100,28),(109,20))
wl=P((0,17),(90,32),(90,184),(79,184),(79,132),(0,130))&~cal&~oj&~acp&~head
under=P((105,176),(113,155),(146,153),(146,165),(142,166),(142,174),(150,174),(150,211),(128,211),(127,195),(115,187),(104,187))
post=B(334,41,350,58)|B(356,41,377,53)|B(352,53,378,81)|B(379,40,398,83)|B(328,60,347,78)|B(325,69,332,78)
toys=B(303,89,330,113)|B(320,97,333,114)
cardt=P((298,70),(300,58),(302,53),(309,54),(310,61),(324,62),(327,71),(324,81),(301,81)); bag=B(310,44,327,62)&~warm
wr=(P((297,36),(400,36),(400,150),(376,150),(376,81),(297,81))&~post&~cardt&~bag&(rr>gg*1.12)&~blue)
wpc=B(236,170,262,212)&(rr>gg*1.12)&(bb>gg)&(lo<.2)&(lo>.03)
paint(wl|under&(rr>gg*1.08),.055,.135,WALL); paint(wr,.09,.42,WALL); paint(wpc,.05,.13,WALL)
paint(P((165,0),(200,2),(250,16),(296,30),(312,36),(400,36),(400,0)),.03,.10,[(0,'#dcd6ee'),(.5,'#f0ecf8'),(1,'#ffffff')])
paint(P((123,0),(170,0),(200,3),(296,31),(298,38),(270,37),(200,20),(123,2)),.02,.40,[(0,'#b7a3cc'),(.3,'#d9cbe4'),(.6,'#f6ecf3'),(1,'#ffffff')])
frame=P((123,0),(271,36),(285,130),(270,148),(270,150),(113,157),(113,148),(121,60))&(rr>gg*1.35)&(lo<.45)&~B(205,111,250,152)&~curL
paint(frame,.10,.42,[(0,'#c9a6c0'),(.4,'#e6cddd'),(1,'#fff8f8')])
paint(acp&~((bb>rr+25)),.07,.26,WHITE)
paint(curL&(rr>gg),.07,.34,CURT)
paint(P((271,36),(292,33),(298,38),(298,155),(284,156),(281,130),(276,100),(272,58))&(rr>gg*1.1)&~B(287,140,298,156)&~B(262,120,286,158),.06,.42,CURT)
paint(head,.06,.16,WOOD); paint(bed&~(blue&(xx>66)&(yy>211)),.09,.30,WHITE)
table=P((128,211),(400,214),(400,225),(74,225),(95,218))&(rr>=bb*.99)&~(rr>gg*1.32)
paint(table,.12,.22,WOOD)
paint(P((142,166),(240,165),(312,157),(312,162),(290,164),(240,175),(142,175))&~blue,.07,.16,WOOD)
paint(P((146,151),(208,148),(268,147),(268,158),(222,164),(146,165))&~B(181,153,198,163)&(sat<.35)&~B(201,150,222,164)&~B(224,156,238,165),.06,.20,CARD)
shelf=B(299,81,361,211)
girl=P((331,95),(345,88),(357,86),(366,100),(372,112),(374,125),(355,150),(350,215),(240,215),(262,180),(290,165),(296,120),(303,134),(320,148),(335,134),(330,115))
paint(P((360,81),(377,84),(377,212),(360,207))&~girl&(sat<.4)&(lo>.03),.04,.09,[(0,'#d5a08c'),(1,'#f0bfa2')])
paint(shelf&~toys&~girl&(sat<.45)&(lo<.13)&~B(302,122,336,143),.005,.12,[(0,'#9a86b8'),(.5,'#b9a8d2'),(1,'#d8cbe8')])
paint(shelf&~toys&~girl&(rr>gg*1.12)&(lo>=.13)&~B(302,122,336,143),.10,.42,WOOD)
paint(cardt|P((373,150),(385,145),(400,145),(400,214),(366,211),(366,177),(373,177))&warm,.05,.30,CARD)
back=B(299,81,377,114)&~toys&(lo<.13)&(sat<.5)&~((xx>366)&(yy>108))          # shelf seen around her hair
paint(back&(xx<357),.005,.12,[(0,'#9a86b8'),(.5,'#b9a8d2'),(1,'#d8cbe8')]); paint(back&(xx>=360),.04,.09,[(0,'#d5a08c'),(1,'#f0bfa2')])
# printed things: same colours, just properly lit
edge=(rr>gg*1.12)&(bb>gg*1.02)&(lo<.13)          # wall showing beside a poster is wall
paint((cal|oj)&edge&~(cal&(xx>13)&(yy>43)&(xx<49)&(yy<84)),.055,.135,WALL); keep=(cal|oj)&edge&~(cal&(xx>13)&(yy>43)&(xx<49)&(yy<84))
lit=((cal&~keep)|(oj&~keep)|post|toys|(P((302,122),(333,122),(333,136),(322,143),(311,143),(303,130)))|B(378,97,400,131)|B(310,44,327,62)&~warm)&free
G=grade(S,np.clip(1.75*np.power(lo,.6)+.08,0,1),.62,.72,.15,.25); R[lit]=G[lit]
oo=oj&lit&(sat>.4)
pw=lit&(sat<.27)&(lo>.07); R[pw]=ramp([(0,'#c9c8e4'),(.4,'#eeeefa'),(1,'#ffffff')],np.clip((lo-.07)/.2,0,1))[pw]
# stray near-black specks along the ceiling beam and under the air con: take the lightest neighbour
g=R@[.3,.59,.11]; zone=(P((123,0),(210,0),(312,32),(312,40),(290,38),(200,14),(150,0))|P((0,10),(110,10),(100,34),(88,38),(0,24)))&free
for _ in range(3):
    g=R@[.3,.59,.11]; best=R.copy(); bg=g.copy()
    for dy,dx in ((-1,0),(1,0),(0,-1),(0,1),(-1,-1),(1,1)):
        q2=np.roll(R,(dy,dx),(0,1)); gg2=np.roll(g,(dy,dx),(0,1)); m2=gg2>bg; best[m2]=q2[m2]; bg[m2]=gg2[m2]
    m=zone&(g<135); R[m]=best[m]
# the paper widgets: white paper, plum ink, a little of their own colour
tp=np.clip((pl-.09)/.26,0,1); own=R.copy(); q=ramp([(0,'#54264f'),(.35,'#93597f'),(.6,'#ffdbe4'),(1,'#fffaf8')],tp); R[paper]=(q*.8+own*.2)[paper]
# sun coming in: two window-pane patches falling over the bed and the desk front
inside=M[...,1]<128
for x0,w in ((62,30),(98,26)):
    u=xx-(x0-(yy-150)*.75); b=inside&(bed|wl|head)&(yy>150)&(yy<186)&(u>0)&(u<w)&(xx<128)&(pl>.13)&~paper
    R[b]=R[b]*.72+hx('#fff1dc')*.28
sky=M[...,0]>128; out=(M[...,1]>128)&~sky
t=np.clip((S[...,0]/255-.40)/.47,0,1); gy=np.floor(np.clip((yy/225-.04)/.45,0,1)*7)/6
sk=ramp([(0,'#79c3ff'),(.5,'#a9dcff'),(1,'#e6f5ff')],gy); cl=ss(.35,.8,t)[...,None]; cl=np.floor(cl*3+.5)/3
sk=sk*(1-cl*.9)+hx('#ffffff')*cl*.9
l=(S@[.3,.59,.11])/255; ct=grade(S,np.clip(1.15*l**.62,0,1),.34,.6,.3,.5)
R[sky]=sk[sky]; R[out]=ct[out]
def soft(R,floor,top,sat):
    g=(R@[.3,.59,.11])[...,None]/255; c=(g*255)+(R-g*255)*sat
    lift=np.clip(1-g/.5,0,1)**1.5; c=c*(1-lift*floor)+hx('#6f6499')*lift*floor          # blacks become soft violet, not grey
    hi=np.clip((g-.72)/.28,0,1); return c*(1-hi*top)+hx('#f7ecec')*hi*top                # whites become warm cream-white
far=sky|out; A1=soft(R,.62,.6,.86); A2=soft(R,.55,.45,.8); A2=A2*.84+hx('#dfe6fa')*.16    # the city sits back in light haze
R=np.where(far[...,None],A2,A1); R[oo]=ramp([(0,'#e8845f'),(1,'#f7ab84')],np.clip((lo-.05)/.12,0,1))[oo]; R[paper]=(A1*.7+soft(R,.2,.3,.95)*.3)[paper]
# pink that belongs to the light: strongest by the window and curtains, fading into the room, in flat pixel-art steps
dx=np.maximum(np.maximum(108-xx,xx-292),0); dy=np.maximum(yy-150,0); near=np.exp(-np.hypot(dx,dy*1.1)/62.)
v=(R@[.3,.59,.11])/255; ch=(R.max(2)-R.min(2))/np.maximum(R.max(2),1)
pale=np.clip(1-ch/.30,0,1)*ss(.42,.75,v)                                    # only pale, colourless surfaces pick it up
def mul(R,w,c): return R*(1-w[...,None])+R*hx(c)/255*w[...,None]
room_=~far
her=girl|P((288,118),(303,118),(306,138),(290,138))
ceil=P((165,0),(200,2),(250,16),(296,30),(312,36),(400,36),(400,0))|frame|P((123,0),(170,0),(200,3),(296,31),(298,38),(270,37),(200,20),(123,2))
w=np.where(room_&~her,pale*(.10+.60*near),0); w[paper]*=.3; w[ceil]*=.42; w[acp]*=.5; R=mul(R,w,'#ffc6d3')
fold=room_&(bed|P((0,0),(109,0),(109,20),(90,33),(0,17)))&~paper            # soft shadows on the sheets lean rosy instead of blue
w=np.where(fold,np.clip((.95-v)/.22,0,1)*.55,0); R=R*(1-w[...,None])+ramp([(0,'#dcb4dc'),(.6,'#f3cfe2'),(1,'#ffe6ee')],np.clip((v-.62)/.33,0,1))*w[...,None]
w=np.where(table&(v>.6),.22*near+.06,0); R=mul(R,w,'#ffb9c4')                 # a little on the wood nearest the window
# outside: blue above, a blush low on the horizon and under the clouds
h=np.floor(np.clip((yy-50)/75.,0,1)*6)/6
w=np.where(sky,h*.55,0); R=R*(1-w[...,None])+hx('#ffd3df')*w[...,None]
cloud=np.where(sky,ss(.45,.8,t)*np.clip((yy-20)/60.,0,1)*.4,0); R=R*(1-cloud[...,None])+hx('#ffdbe4')*cloud[...,None]
w=np.where(out,np.clip(1-(yy-60)/110.,0,1)*.22*(v>.45),0); R=R*(1-w[...,None])+hx('#ffc9d8')*w[...,None]
R=np.clip(R,0,255)
# exposure: the window is the brightest thing, the room falls off softly toward its corners
v=(R@[.3,.59,.11])/255
d2=np.maximum(np.maximum(112-xx,xx-285),0)/115.; e2=np.maximum(yy-140,0)/120.; c2=np.maximum(26-yy,0)/60.
fall=np.clip(np.hypot(np.hypot(d2,e2),c2),0,1)      # smooth, no dither: the fine checks shimmered
e=np.where(far,.985,.945-.085*fall); e=np.where(her,.975,e); e=1-(1-e)*ss(.12,.55,v)                    # darks stay where they are
shade=hx('#ffd9e6')/255; shade=shade/ (shade@[.3,.59,.11])
R2=R*e[...,None]; k=(np.clip((1-e)*3.2,0,.42)*np.clip(1-ch/.35,0,1)*(~her))[...,None]; R2=R2*(1-k)+R2*shade*k
g=(R2@[.3,.59,.11])[...,None]; R=np.clip(g+(R2-g)*1.2,0,255)                 # keep the colour as it dims, so it never turns dusty
# contrast ("it lacks contrast", but never harsh, dusty or washed): things part from each other by depth and colour, no black, no pure white
def deepen(m,c,k):                         # a deeper, cleaner version of its own colour
    global R
    v=(R@[.3,.59,.11])[...,None]/255; w=(m&free)[...,None]*k; R=R*(1-w)+(R*hx(c)/255)*w
walls=(wl|under|wr|wpc)&(R.min(2)>95)
deepen(walls,'#cdb8e6',.62)
deepen(ceil&~frame&~far,'#f3e9fb',.5)
deepen((curL|P((271,36),(292,33),(298,38),(298,155),(284,156),(281,130),(276,100),(272,58)))&(rr>gg*1.05),'#f3a3bb',.30)
m=ceil&~frame&~far&free; g=(R@[.3,.59,.11])[...,None]; R=np.where(m[...,None],(R*.55+(g/255*hx('#fff2f6')*1.08)*.45),R)      # the ceiling is painted white, not pink
deepen(head|table,'#f0b894',.42)
v=(R@[.3,.59,.11])/255; up=(bed|acp)&free                      # sheets and air con: light tops, clear lilac folds
R[up]=ramp([(0,'#8d78bb'),(.35,'#bfa3d6'),(.62,'#e9cfe6'),(.82,'#fdebf1'),(1,'#fff8f6')],np.clip((v-.60)/.27,0,1))[up]*.75+R[up]*.25
v=(R@[.3,.59,.11])[...,None]/255                                # a gentle S over everything: middle tones spread, both ends stay soft
n=v+.42*(v-.60)*np.clip(1-np.abs(v-.60)/.42,0,1); n=np.where(v<.36,n*.90,n)
g=v*255; R=(g+(R-g)*1.16)*(n/np.maximum(v,.02))
R=np.minimum(R,hx('#fffaf8'))
# easy on the eyes ("the wallpaper still hurts my eyes"): no glare, no near-black, a quiet city, softer loud colours.
# whites blush as they come down (they would go grey). The widgets get the same curve in meter/room.frag: calm()
from PIL import ImageFilter
box=lambda R,k: np.asarray(Image.fromarray(np.clip(R,0,255).astype('uint8')).filter(ImageFilter.MedianFilter(k)),float)
m5=box(R,5); R=np.where(out[...,None],(m5+(R-m5)*.32)*.52+hx('#d9c3e2')*.48,R)
m5=box(R,5); R=np.where(sky[...,None],(m5+(R-m5)*.55)*.86+hx('#d8d8f2')*.14,R)
W3=np.array([.3,.59,.11]); v=(R@W3)[...,None]/255; n=np.interp(v[...,0],(0,.12,.3,.6,.85,1),(.165,.235,.37,.585,.785,.83))[...,None]
mx3=R.max(2,keepdims=True); s3=(mx3-R.min(2,keepdims=True))/np.maximum(mx3,1); g=v*255
R=g+(R-g)*np.where(s3>.30,1-(s3-.30)*.80,1)
rose=((curL|P((271,36),(292,33),(298,38),(298,155),(284,156),(281,130),(276,100),(272,58)))&free&(S[...,0]>S[...,1]*1.1))[...,None]
n=np.where(rose&(n<.62),n+(.62-n)*.42,n); R=R*(n/np.maximum(v,.03))
bl=np.clip(1-s3/.26,0,1)*ss(.55,.82,v)*.8; blush=hx('#ffd2dc'); R=R*(1-bl)+n*255*blush/(blush@W3)*bl
R=np.clip(R,0,255).round().astype('uint8')
Image.fromarray(np.concatenate([R,STILL])).save(HERE+'/day.png',optimize=True)
# the focus pose: each of its pixels takes the light of the most alike pixel of the room nearby
p=np.asarray(Image.open(A+'assets/dn-focus.png').convert('RGBA')); o=p.copy(); F=STILL.astype(float); memo={}
for y,x in zip(*np.nonzero(p[...,3]>127)):
    c=p[y,x,:3].astype(float); yy0=y%225; key=(yy0//6,x//6,*p[y,x,:3])
    if key not in memo:
        y0,y1,x0,x1=max(0,yy0-40),min(225,yy0+41),max(0,x-60),min(400,x+61)
        d=np.abs(F[y0:y1,x0:x1]-c).sum(2)+.12*np.hypot(*(np.mgrid[y0:y1,x0:x1]-np.array([yy0,x])[:,None,None])); j=np.unravel_index(d.argmin(),d.shape)
        memo[key]=R[y0+j[0],x0+j[1]]
    o[y,x,:3]=memo[key]
Image.fromarray(o).save(HERE+'/pose-day.png',optimize=True)
print('day room',R.shape,'pose colours',len(memo))
