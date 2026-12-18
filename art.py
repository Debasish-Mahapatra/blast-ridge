# Original low-resolution game sprites & scenery
from PIL import Image,ImageDraw,ImageColor
import random,math,wave,struct
from math import sin,cos,sqrt,exp,pi
from random import randint as r,choice
def c(s):return ImageColor.getrgb('#'+s)
def mix(a,b,t):return tuple(round(x+(y-x)*t) for x,y in zip(a,b))
def rect(x,y,X,Y,col):d.rectangle((x,y,X,Y),fill=c(col) if isinstance(col,str) else col)
def poly(p,col):d.polygon(p,fill=c(col) if isinstance(col,str) else col)
def line(p,col,w=1):d.line(p,fill=c(col) if isinstance(col,str) else col,width=w)
def gradient(stops):
 for (y1,a),(y2,b) in zip(stops,stops[1:]):
  for y in range(y1,y2):rect(0,y,639,y,mix(c(a),c(b),(y-y1)/(y2-y1)))
def haze(x,y,R,col,alpha):
 global im,d
 for j in range(max(0,y-R),min(400,y+R)):
  for i in range(max(0,x-R),min(640,x+R)):
   t=max(0,1-math.hypot(i-x,j-y)/R)
   if t:im.putpixel((i,j),mix(im.getpixel((i,j)),c(col),t*t*alpha))
def clouds(y,x,w,h,col,a,b):
 # horizontal sunlit cloud banks
 lumps=[(x+w*.51,h,w*.2)]
 for i in range(15):lumps.append((x+r(0,w),r(1,h),r(3,w//6)))
 for i in range(x-22,x+w+24):
  t=max([0]+[round(h1*sqrt(max(0,1-((i-m)/s)**2))) for m,h1,s in lumps])
  if t>0:
   rect(i,y-t,i,y,col)
   if t>2:rect(i,y-t,i,y-t+min(1,t-2),a)
   if t>5:rect(i,y-t+4,i,y-t+4,b)
 for i in range(12):
  j=r(x-12,x+w-10);k=y+r(1,5);rect(j,k,j+r(3,w//3),k,choice([col,b]))
def mesa(x,y,w,h,base,light,shadow,glint):
 z=y+h
 p=[(x-w*.65,z),(x-6,z-h*.18),(x,y+h*.24),(x+w*.08,y+2),(x+w*.26,y+1),(x+w*.28,y),(x+w*.76,y),(x+w*.77,y+2),(x+w*.95,y+3),(x+w,y+h*.27),(x+w+4,z-h*.24),(x+w*1.72,z)]
 left=x+w/2<360
 if not left:p=[(2*x+w-X,Y) for X,Y in p]
 poly(p,base)
 def f(a):return int(x+w*a) if left else int(x+w*(1-a))
 def g(a):return int(y+h*a)
 poly([(f(i),g(j)) for i,j in [(.66,.035),(.95,.055),(1,.27),(1.12,.75),(1.72,1),(.61,1),(.78,.79),(.74,.78),(.79,.49),(.68,.47)]],light)
 for a in range(max(2,w//3)):
  t=r(6,93)/100;v=g(r(7,39)/100);l=g(r(48,95)/100)
  line([(f(t),v),(f(t),l)],choice([shadow,shadow,light]) if t<.68 else choice([base,glint]),r(1,3))
 for i in range(9):
  b=r(12,85)/100;t=r(5,70)/100
  line([(f(t),g(b)),(f(t+.19),g(b))],choice([shadow,base,light]))
 line([(f(.3),y),(f(.76),y),(f(.77),y+2),(f(.94),y+3),(f(1),g(.27)),(f(1.02),g(.43))],glint)
 for i in range(16):
  t=r(-40,115)/100
  poly([(f(t),z),(f(t+.24),g(r(80,96)/100)),(f(t+.4),z)],choice([shadow,base,light if t>.7 else base]))
def ridge(y,col,amp=8):
 a=0
 for i in range(640):
  a=min(7,max(-7,a+choice([-1,0,0,0,1])))
  j=y+int(amp*sin(i*.049)+amp*.54*cos(i*.096))+a
  rect(i,j,i,399,col)
def pine(x,y,h,col):
 line([(x,y),(x,y-h)],col)
 for a in [.24,.41,.57,.75,.9]:
  w=h*a*.24
  poly([(x-w,y-h+h*a),(x,y-h+h*(a-.4)),(x+w,y-h+h*a)],col)
def cactus(x,y,h,col):
 w=max(1,h//7)
 rect(x,y-h,x+w,y,col)
 for s in [-1,1]:
  v=y-r(h//4,h//2);k=x+w//2+s*int(h*.24)
  line([(x+w//2,v),(k,v),(k,v-r(h//5,h//2))],col,w)
def scenery(ice):
 global d,im
 random.seed(216 if ice else 737)
 im=Image.new('RGB',(640,400));d=ImageDraw.Draw(im)
 if ice:
  gradient([(0,'15163c'),(65,'292263'),(139,'3758ac'),(195,'35caba'),(235,'bbe8ed'),(400,'97ccff')])
  for i in range(640):
   y=int(141+26*sin(i*.015)+20*cos(i*.023)+r(-2,2))
   for k in range(85):
    j=y-k;im.putpixel((i,j),mix(im.getpixel((i,j)),c('51ffc5'),(.32+.26*sin(i*.045))*(1-k/85)**2))
  haze(275,141,119,'8dfaff',.84)
  d.ellipse((248,114,302,168),fill=c('edffff'))
  for i in range(16):
   j=r(256,293);k=r(125,157)
   if (j-275)**2+(k-141)**2<380:d.ellipse((j,k,j+4,k+3),fill=c('cef4fc'))
  for i in range(140):
   x=r(0,639);y=r(40,164);rect(x,y,x,y,choice(['90bdf4','ffffff','d3daff']))
   if i%11==1:
    line([(x-1,y),(x+1,y)],'abf7ff');line([(x,y-1),(x,y+1)],'abf7ff')
  for j in range(2):
   base=['568fc2','475da3'][j];lit=['a4ebe6','80bedf'][j]
   for x in range(-60,720,75):
    y=r(127,180)+j*23;z=260+j*15
    a=[(x,y)]
    for k in range(1,36):a.append((x-k*3,y+int(k*2.6)+r(-3,3)))
    b=[(x+k*3,y+int(k*2.36)+r(-3,3)) for k in range(1,36)]
    poly(a[::-1]+b+[(x+120,300),(x-120,300)],base)
    poly(a+[(x-35,y+56),(x-12,y+29),(x-18,y+48),(x+3,y+20),(x-4,y+16)],lit)
    poly([(x,y),(x+31,y+25),(x+21,y+21),(x+15,y+22)],lit)
  ridge(223,'364887')
  for x in range(0,640,3):pine(x,247,r(12,28)+int(9*sin(x*.08)),'364887')
  ridge(250,'263366')
  for x in range(0,640,4):pine(x,275,r(20,40)+int(12*cos(x*.04)),'263366')
  ridge(284,'1b224e')
  for x in range(0,640,7):pine(x,302,r(18,54),'1b224e')
 else:
  gradient([(0,'362769'),(45,'604199'),(85,'bd589a'),(125,'ff827c'),(166,'ffb35f'),(203,'ffdb81'),(240,'ffa655'),(400,'fe675b')])
  haze(367,170,177,'fff159',.89)
  for i in range(63):
   x=r(0,639);y=r(39,104);rect(x,y,x,y,'ffbdba')
   if i%12==1:line([(x-1,y),(x+1,y)],'ffdbbc');line([(x,y-1),(x,y+1)],'fff2cf')
  for x,y,w,h in [(-19,112,114,19),(72,119,81,8),(159,93,52,5),(457,121,73,9),(495,112,163,28),(576,79,70,9),(228,134,70,5),(-10,137,87,11),(88,156,55,5),(402,148,77,5),(550,145,119,13)]:
   if y<118:clouds(y,x,w,h,'d46093','f97a92','ed7093')
   else:clouds(y,x,w,h,'ff947a','ffbf84','ffad7a')
  for y in range(-39,40):
   w=int(sqrt(39**2-y*y))
   if y not in [9,17,18,25,26,32,33,34]:rect(367-w,169+y,367+w,169+y,mix(c('fffee0'),c('ffdd70'),(y+39)/78))
  for x,y in [(190,131),(203,124),(214,129),(187,139),(442,99),(451,96)]:
   line([(x-3,y-1),(x-1,y),(x,y+1),(x+2,y-1),(x+3,y-1)],'89446c')
  ridge(198,'f88c61',4)
  for x,y,w in [(0,160,55),(109,170,42),(162,153,20),(190,178,10),(269,176,38),(315,186,6),(410,172,19),(471,159,38),(533,175,75)]:
   mesa(x,y,w,208-y,'f58e68','ffa661','e88369','ffc461')
  ridge(211,'db6864',5)
  for x,y,w in [(14,127,41),(62,160,12),(87,181,40),(213,148,35),(252,157,6),(273,196,23),(390,194,13),(451,147,46),(506,137,13),(568,159,49)]:
   mesa(x,y,w,225-y,'bf5167','f37859','aa4769','ff9c58')
  ridge(230,'a94564',4)
  # glowing river
  for j in range(218,287):
   t=(j-218);x=int(347+sin(t*.172)*(.97*t+4));w=int(4+t*.52)
   rect(x-w,j,x+w,j,mix(c('ffbf70'),c('c85778'),t/69))
   for i in range(3):
    k=r(x-w,x+w);rect(k,j,k+r(1,8),j,'ffdc86' if j<241 else 'fe9065')
  for x,y,w in [(-20,137,52),(45,194,28),(126,194,61),(183,178,12),(530,169,29),(572,119,50),(628,152,14)]:
   mesa(x,y,w,251-y,'753563','bc5264','622d5c','f27256')
  for i in range(640):
   j=round(276-40*abs(i-340)/300+7*cos(i*.039)+r(-2,1))
   rect(i,j,i,399,'53295b')
   if r(0,20)==1:cactus(i,j,r(4,17),'53295b')
  ridge(296,'392147')
 im.save('art/'+('peak' if ice else 'canyon')+'.png')
scenery(False);scenery(True)
def sprite(w,h):
 global d,im
 im=Image.new('RGBA',(w,h));d=ImageDraw.Draw(im)
ink='17152f'
for team,pal in enumerate([['075480','088fbc','13d5ee','94ffff'],['9e263e','e33643','ff644c','ffbf7d'],['33661d','67af23','b3ea43','efff94'],['a65c12', 'df9512', 'ffce49', 'fffaac'], ['503085', '9343d6', 'c997ff', 'f0d8ff'], ['93275e', 'e54790', 'ff8ecb', 'ffe4e7'], ['13654f', '1eae74', '64f7ae', 'c2ffe4'], ['30368a', '5665d6', '94acff', 'e7eeff']]):
 a,b,e,f=pal
 sprite(40,24)
 # antenna
 rect(7,1,7,14,ink);rect(6,0,8,2,ink);rect(7,0,7,1,f)
 # hatch and turret
 rect(13,3,21,6,ink);rect(14,4,20,5,e)
 poly([(9,9),(13,5),(25,5),(29,9),(29,14),(9,14)],ink)
 poly([(11,9),(14,6),(24,6),(27,9),(27,13),(11,13)],b)
 rect(14,6,24,6,f);rect(13,7,25,8,e);rect(12,8,16,11,e)
 rect(11,11,27,12,a)
 rect(18,7,20,11,'ffffff');rect(18,11,20,11,'b2c7ea')
 rect(22,8,26,10,ink);rect(23,8,25,8,'faf0ab')
 # tracks
 poly([(1,15),(38,15),(38,20),(34,23),(6,23),(1,19)],ink)
 poly([(3,16),(36,16),(36,19),(33,22),(7,22),(3,19)],'6a6788')
 poly([(4,17),(35,17),(35,19),(32,21),(7,21),(4,19)],'302844')
 for x in range(8,34,6):
  d.ellipse((x-2,17,x+2,21),fill=c(ink));rect(x-1,18,x+1,20,'787594');rect(x-1,18,x,18,'b1b7ce');rect(x,19,x,19,'393452')
 # hull
 poly([(0,14),(4,11),(32,11),(39,15),(39,17),(0,17)],ink)
 poly([(2,15),(5,12),(31,12),(36,15),(36,16),(2,16)],b)
 rect(5,12,31,12,f);rect(4,13,32,14,e);rect(2,16,36,16,a)
 rect(6,14,12,15,ink);rect(7,14,7,15,a);rect(10,14,10,15,a)
 rect(30,14,34,15,'fff09e');rect(31,14,33,14,'ffffff')
 rect(18,12,20,15,'ffffff');rect(21,12,21,15,a)
 im.save('art/tank%d.png'%team)
 if team==0:tank=im
 sprite(23,8);rect(0,1,20,6,ink);rect(1,2,18,4,b);rect(1,2,18,2,f);rect(5,3,18,3,e);rect(16,0,22,7,ink);rect(17,1,21,5,b);rect(17,1,21,2,f);rect(17,3,21,4,e);rect(0,0,4,7,ink);rect(1,1,3,5,b);rect(1,1,3,2,e)
 im.save('art/gun%d.png'%team)
 if not team:gun=im
for i in range(6):
 sprite(32,28)
 def bullet(x,y,L,t,a,b,e,f):
  for j in range(L):
   w=min(t,L-j+1)
   rect(x+j,y-w,x+j,y+w,ink)
   if j==0 or j==L-1:continue
   rect(x+j,y-w+1,x+j,y+w-1,a)
   rect(x+j,y-w+1,x+j,y+1,b)
   rect(x+j,y-w+1,x+j,y-w+2,e)
   if j in [L-7,L-6,L-5]:rect(x+j,y-w+1,x+j,y+w-1,f)
  rect(x-2,y-t-1,x+1,y+t+1,ink);rect(x-1,y-t,x,y+t,'ffb438');rect(x-1,y-t,x,y-t+2,'fff7a1')
 if i in [0,1,4,5]:
  bullet(6,14,22,7 if i==1 else 6,*[('656287','acaad3','fffaff','ff6f48'),('bf3836','fc643a','ffd868','fff6c5'),(),(),('15827b','51db83','b2ffac','fffdce'),('7340ab','a669fd','e5aeff','fffa80')][i])
  if i==1:rect(10,10,12,18,ink)
  if i==4:rect(10,11,12,17,'ecfff6')
  if i==5:line([(15,9),(10,14),(15,14),(10,19)],'fff37d',2)
 else:
  for j in range(3):bullet(4+7*(j%2),6+j*8,15,4,*[('287090','41bdec','adebff','fff8c7'),('af4e28','ffbc24','ffef91','fffbd4')][i-2])
 im.rotate(38,resample=Image.Resampling.NEAREST).save('art/ammo%d.png'%i)
# icon
base=Image.open('art/canyon.png').crop((245,82,429,266)).resize((128,128),0).convert('RGBA')
im=base;d=ImageDraw.Draw(im)
poly([(0,88),(64,84),(127,104),(127,127),(0,127)],'342042')
poly([(0,88),(64,84),(127,104),(127,112),(60,91),(0,96)],'ff9746')
im.alpha_composite(gun.resize((54,20),0).rotate(37,expand=True,resample=0),(61,35))
im.alpha_composite(tank.resize((94,56),0),(12,39))
mask=Image.new('L',(1024,1024));ImageDraw.Draw(mask).rounded_rectangle((80,80,943,943),radius=195,fill=255)
icon=Image.new('RGBA',(1024,1024));icon.paste(im.resize((864,864),0),(80,80));icon.putalpha(mask)
import os
os.makedirs('Launcher.iconset',exist_ok=True)
for n in (16,32,128,256,512):
 for scale in (1,2):icon.resize((n*scale,n*scale),1).save('Launcher.iconset/icon_%dx%d%s.png'%(n,n,'@2x' if scale==2 else ''))
# synth audio
random.seed(7)
for name,duration in [('fire',.46),('blast',.62),('tick',.085),('win',1.2),('hit',.29),('bounce',.25),('ready',.21)]:
 with wave.open('art/'+name+'.wav','wb') as out:
  out.setparams((1,2,22050,0,'NONE','NONE'))
  buf=[];noise=0
  for j in range(int(duration*22050)):
   t=j/22050;u=t/duration;noise=.77*noise+.23*random.uniform(-1,1)
   def s(f):return sin(2*pi*f*t)
   if name=='fire':y=(.53*s(168-210*t)+noise*1.4)*exp(-7*u)
   if name=='blast':y=(.32*s(72-34*t)+noise*2)*exp(-4*u)
   if name=='tick':y=.16*s(640)*exp(-5*u)
   if name=='hit':y=.26*s(587 if t<.09 else 880)*exp(-2*u)
   if name=='ready':y=.16*s(330 if t<.1 else 494)*(1-u)
   if name=='win':y=(.23*s([392,494,587,784,988,1175,1568,1568][int(u*8)])+.08*s(392))*(1-u)
   if name=='bounce':y=.33*s(240+980*t)*exp(-4*u)
   buf.append(round(max(-1,min(1,y))*26000))
  out.writeframes(struct.pack('<%dh'%len(buf),*buf))
def circle(x,y,radius,n):
 d.ellipse((x-radius,y-radius,x+radius,y+radius),fill=c(n))
for i,(a,b,e,f) in enumerate([('075480','088fbc','13d5ee','94ffff'),('9e263e','e33643','ff644c','ffbf7d'),('33661d','67af23','b3ea43','efff94'),['a65c12', 'df9512', 'ffce49', 'fffaac'], ['503085', '9343d6', 'c997ff', 'f0d8ff'], ['93275e', 'e54790', 'ff8ecb', 'ffe4e7'], ['13654f', '1eae74', '64f7ae', 'c2ffe4'], ['30368a', '5665d6', '94acff', 'e7eeff']]):
 sprite(56,32)
 rect(14,0,15,20,ink);rect(6,1,13,5,ink);rect(7,2,13,4,e)
 rect(10,10,20,20,ink);rect(11,11,19,15,f);rect(11,12,19,13,a)
 rect(5,15,32,23,ink);rect(6,16,31,20,b);rect(7,16,30,16,f)
 rect(23,13,33,20,ink);rect(24,14,32,18,e);rect(25,14,31,14,f)
 poly([(0,19),(40,19),(43,17),(55,17),(54,20),(44,31),(8,31),(1,23)],ink)
 poly([(2,20),(42,20),(44,18),(53,18),(44,29),(9,29)],b)
 rect(4,21,49,22,f);rect(9,27,44,29,a);rect(8,26,46,26,e)
 for x in range(10,45,5):rect(x,23,x+2,24,ink)
 rect(21,20,23,28,'fbffff')
 im.save('art/ship%d.png'%i)
for k in range(6,16):
 sprite(32,28)
 if k==6:
  circle(16,14,13,ink);circle(16,14,11,'ffc526')
  for a in range(0,360,120):d.pieslice((7,5,25,23),a+30,a+90,fill=c(ink))
  circle(16,14,4,'ffc526');circle(16,14,2,ink)
 elif k==7:
  poly([(16,1),(27,1),(18,11),(26,11),(7,27),(13,16),(5,16)],'41caff')
  poly([(17,3),(23,3),(14,13),(20,13),(11,21),(16,14),(9,14)],'dcffff')
 elif k in [8,12]:
  for x in ([16] if k==8 else [10,22]):
   for j,n in enumerate(['470d66','ce6aff','8939ed','fdbaff','fffefa']):
    circle(x,14,(12 if k==8 else 8)-2*j,n)
 elif k==9:
  for a in range(0,360,45):line([(16,14),(16+int(13*cos(a*pi/180)),14+int(13*sin(a*pi/180)))],'fff089',2)
  circle(16,14,9,'ff862e');circle(16,14,6,'ffdd46');circle(15,13,4,'ffffd2')
 elif k in [10,11]:
  for x,y,v in ([(12,17,9)] if k==10 else [(5,15,4),(15,20,5),(25,13,4)]):
   poly([(x-v,y),(x+v+6,y-v-6),(x+v,y)],'ff4132')
   circle(x,y,v,'ff6436');circle(x,y,v-2,'ffae20');circle(x-1,y+1,v-4,'fff7af')
 else:
  for x,y in ([(16,16),(9,13),(23,12),(14,9)] if k==13 else [(7,19),(16,19),(25,19),(16,10)]):
   circle(x,y,6,'592c36');circle(x,y-1,5,'bf6531');circle(x-1,y-3,2,'ffaf55')
  if k==14:line([(10,5),(23,13),(10,21)],'fff9ba',4)
  if k==15:rect(3,4,28,8,'65b632');rect(4,3,26,5,'bfff56')
 im.save('art/ammo%d.png'%k)
random.seed(121)
for which in ['meadow','city','lava','ocean']:
 im=Image.new('RGB',(640,400));d=ImageDraw.Draw(im)
 if which in ['meadow','ocean']:
  gradient([(0,'284797'),(86,'367ed9'),(154,'46c5e5'),(210,'bbf9eb'),(400,'feeb99')])
  haze(404,130,85,'ffffaf',.76);circle(404,130,26,'fff8bc')
  for x,y,w,h in [(-12,138,120,36),(128,111,85,15),(216,142,95,23),(485,125,168,33),(360,163,120,7),(23,171,138,13)]:
   clouds(y,x,w,h,'d7f9ff','fffef9','f3faff')
  if which=='meadow':
   for j,n in enumerate(['69bfd1','46aaa3','359881','227966']):
    for x in range(640):
     y=int(185+j*20+19*sin(x*.018+j)+8*sin(x*.044-j))
     rect(x,y,x,399,n)
     if j>=2 and r(0,9)==3:pine(x,y+3,r(6,14),n)
   for x,y,L in [(225,202,32),(289,223,21),(481,197,27),(128,200,19)]:
    poly([(x-9,y+8),(x-4,y-L),(x+4,y-L),(x+9,y+8)],'fbe2b7')
    poly([(x-8,y-L),(x,y-L-11),(x+8,y-L)],'d44932')
    rect(x-1,y-8,x+2,y,'65586b')
    for a in [.35,1.92,3.49,5.06]:
     line([(x,y-L),(x+round(L*cos(a)),y-L+round(L*sin(a)))],'744852',2)
     line([(x+round(L*.44*cos(a)),y-L+round(L*.44*sin(a))),(x+round(L*cos(a)),y-L+round(L*sin(a)))],'fff5cf',4)
    circle(x,y-L,3,'79474d')
   ridge(249,'7aba51');ridge(260,'26774d')
  else:
   for x in [30,183,453,530,597]:
    y=r(151,179);poly([(x-54,192),(x-15,y+6),(x,y),(x+22,y+7),(x+60,192)],'418da5')
   x=456;rect(x,137,x+10,184,'fffaf3');rect(x,151,x+10,158,'ef5447');rect(x-3,136,x+13,140,'224066')
   poly([(x-3,136),(x+5,129),(x+13,136)],'dd4654')
   gradient([(190,'51e7df'),(235,'2288ca'),(300,'17438e'),(400,'121e56')])
   for j in range(1150):
    x=r(0,639);y=r(190,310)
    rect(x,y,x+r(2,19),y,choice(['53c6df','228ac2','99f2ec'] if y<232 else ['2976bc','1a579c','3288c2']))
   for j in range(62):
    x=r(380,438);y=r(190,248);rect(x,y,x+r(3,22),y,'fff6c4')
   for x,y in [(247,136),(230,130),(342,106),(349,102),(358,107)]:line([(x-4,y-2),(x,y),(x+4,y-2)],'346197')
 elif which=='city':
  gradient([(0,'121338'),(100,'3f206f'),(158,'bf388b'),(202,'fc868c'),(320,'502154'),(400,'100e38')])
  for i in range(132):
   x=r(0,639);y=r(42,165);rect(x,y,x,y,'ffc6fb')
  haze(316,147,113,'ff716f',.9)
  for j in range(-49,50):
   w=int(sqrt(49**2-j*j))
   if j<0 or j%7>1:rect(316-w,j+147,316+w,j+147,mix(c('fff66c'),c('ff336f'),(j+49)/98))
  for i,col in enumerate(['77307d','452468','21184b','141232']):
   x=0
   while x<640:
    w=r(9,32);y=r(106,180)+i*26+int(62*exp(-((x-314)/104)**2))
    rect(x,y,x+w,350,col)
    if r(0,2)==1:
     rect(x+4,y-6,x+8,y,col);line([(x+6,y),(x+6,y-18)],col)
     rect(x+6,y-18,x+7,y-17,'ff4389')
    neon=choice(['fc48bb','33e3ee','9c72ff','ff939e'])
    if i and r(0,1):rect(x+1,y,x+1,y+r(4,34),neon)
    for xx in range(x+3,x+w-2,4):
     for yy in range(y+4,274,5):
      if r(0,4)==0:rect(xx,yy,xx+1,yy+1,choice([neon,'7343a9']))
    x+=w+r(0,4)
  gradient([(253,'56318d'),(294,'191438'),(400,'111229')])
  for j in range(330):
   x=r(0,639);y=r(253,289);rect(x,y,x+r(2,11),y,choice(['219cca','b942a9','a766cc','43205c']))
 else:
  gradient([(0,'211438'),(80,'562343'),(174,'e35040'),(223,'ffb033'),(400,'6b2437')])
  haze(332,181,137,'ff9031',1)
  for i in range(65):
   x=r(272,366);y=r(40,121);circle(x,y,r(8,26),choice(['52223c','65233a','762944']))
  ridge(204,'ae3136',12)
  for x,y,w in [(80,145,164),(544,159,190),(329,126,172)]:
   poly([(x-w,248),(x-w*.48,y+59),(x-22,y),(x+19,y),(x+w*.43,y+58),(x+w,248)],'532339')
   for j in range(13):
    a=x+r(-18,18);b=a
    for h in range(0,r(46,106),5):
     b=a+r(-3,3)+round((a-x)/11)
     line([(a,y+h),(b,y+h+5)],choice(['ff5832','ffab32','b23a31']),r(2,5));a=b
   rect(x-21,y,x+19,y+3,'fff356')
   for j in range(32):
    a=x+r(-26,26);b=y-r(0,28);rect(a,b,a+1,b+2,'ff9824')
  ridge(243,'371a34');ridge(266,'261530')
  for i in range(210):
   x=r(0,639);y=r(48,255);rect(x,y,x,y+r(0,2),'ffb83e')
 im.save('art/'+which+'.png')
with wave.open('art/boom.wav','wb') as out:
 out.setparams((1,2,22050,0,'NONE','NONE'))
 v=0;buf=[]
 for j in range(29000):
  t=j/22050;v=v*.91+random.uniform(-.09,.09)
  buf.append(int(26500*max(-1,min(1,(v*2+.44*sin(2*pi*(84-37*t)*t))*exp(-2.9*t)))))
 out.writeframes(struct.pack('<%dh'%len(buf),*buf))
