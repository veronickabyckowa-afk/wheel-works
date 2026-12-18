import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
from matplotlib import rcParams
rcParams['font.family']='DejaVu Sans'
BG='#f5f6f7'; INK='#25313b'; EDGE='#63717d'; FILL='#d5dfe6'; DARK='#667985'; LITE='#e6ebee'; RES='#f5f6f7'

def make(limx,limy,size,title,subtitle):
 f,a=plt.subplots(figsize=size,dpi=180);f.patch.set_facecolor(BG);a.set_facecolor(BG);a.set_aspect('equal');a.set_xlim(*limx);a.set_ylim(*limy);a.axis('off');a.text(limx[0]+1,limy[1]-.3,title,fontsize=23,weight='bold',color=INK,va='top');a.text(limx[0]+1,limy[1]-2.1,subtitle,fontsize=10,color=EDGE,va='top');return f,a

def area(a,x,y,w,h,t=None,c=LITE):
 a.add_patch(Rectangle((x,y),w,h,facecolor=c,edgecolor=EDGE,lw=1.5))
 if t:a.text(x+w/2,y+h-.70,t,ha='center',va='top',fontsize=10,weight='bold',color=INK)

def machine(a,x,y,w,d,t,c=DARK,fs=8):
 a.add_patch(Rectangle((x-w/2,y-d/2),w,d,facecolor=c,edgecolor=EDGE,lw=.8));a.text(x,y,t,ha='center',va='center',fontsize=fs,color='white' if c==DARK else INK,linespacing=1.08)

def wall(a,x1,y1,x2,y2,lw=3):a.plot([x1,x2],[y1,y2],color=EDGE,lw=lw,solid_capstyle='butt')
def label(a,x,y,t,fs=10):a.text(x,y,t,ha='center',va='center',fontsize=fs,weight='bold',color=INK)
def gap(a,x,y,w):a.plot([x-w/2,x+w/2],[y,y],color=BG,lw=4.5,solid_capstyle='butt')
# Ground plan
f,a=make((-11,28),(-3.2,40.5),(13.8,15.2),'Первый этаж','Предложенная игровая планировка · расположение по описанию, масштаб и габариты условные')
area(a,-9,0,18,36);area(a,14,0,12,28);area(a,9,11,5,8)
label(a,0,37.1,'ОСНОВНОЙ ЦЕХ',12);label(a,20,29.3,'СОСЕДНЕЕ ПОМЕЩЕНИЕ / СКЛАД',11)
# separate rooms in right part, with door gaps
for y,d,top in [(0,8.3,'РУЧНАЯ ЗАЛИВКА'),(19,7.7,'БОЛЬШАЯ СТАНЦИЯ')]:
 a.add_patch(Rectangle((2.65,y),6.35,d,facecolor='#e0e6ea',edgecolor='none'))
 wall(a,2.65,y,9,y);wall(a,2.65,y+d,9,y+d)
 m=y+d/2
 wall(a,2.65,y,2.65,m-.95);wall(a,2.65,m+.95,2.65,y+d)
 label(a,5.8,y+d-.5,top,9.3)
# main left sequence
for yy in [2,4.2]:machine(a,-5.5,yy,3.8,.85,'К отправке',FILL,7.7)
for i,yy in enumerate([8,12,16]):machine(a,-5.25,yy,4.1,1.3,'Токарный '+str(i+1),DARK,8.3)
machine(a,-5.3,20.2,2.65,1.65,'Фрезерный',DARK,8.5)
machine(a,-5.4,24.3,3.15,1.45,'Шлифовка',DARK,8.8)
machine(a,-5.3,32,2.9,1.9,'Сварочный\nпост',DARK,8.6)
# aisle and stairs
for x in [-1.6,1.6]:a.plot([x,x],[.7,12.5],ls=(0,(4,4)),color='#a0a9af',lw=1);a.plot([x,x],[19,21],ls=(0,(4,4)),color='#a0a9af',lw=1)
machine(a,0,16,1.65,5.65,'Пила',FILL,8.5)
for j in range(22):
 a.add_patch(Rectangle((-.25-.76,21.8+j*.3),1.52,.3,facecolor='#c4ccd1',edgecolor='#909ba4',lw=.3))
a.text(-.25,25.1,'Лестница',rotation=90,ha='center',va='center',fontsize=8,color=INK)
a.annotate('',xy=(-.25,28.2),xytext=(-.25,22.0),arrowprops=dict(arrowstyle='->',color=EDGE,lw=1.5))
# right sequence; compact labels beside blocks where needed
machine(a,4.75,3.45,1.5,1.6,'Ручная\nстанция',DARK,6.8)
for y,t,w in [(1.25,'Малая 1',1.25),(3.1,'Малая 2',1.25),(5.1,'Средняя',1.55)]:machine(a,7.5,y,w,1.05,t,FILL,6.2)
machine(a,5.3,7.02,2.0,.68,'Формы',FILL,7.2)
machine(a,6.7,10.5,2.9,1.65,'Большая\nпечь',DARK,8.3)
machine(a,6.8,13.8,2.9,1.55,'Дробеструй',DARK,8.3)
machine(a,7.6,17,1.3,.80,'Мойка',FILL,7.5)
machine(a,6.55,22.3,3.2,2.15,'Большая\nзаливочная\nстанция',DARK,8.5)
label(a,5.6,27.3,'СЛЕСАРКА / СБОРКА',9.0)
machine(a,5.1,29.3,2.7,1.1,'Верстак',DARK,8.0);machine(a,4.2,32.1,1.55,1.1,'Пресс',FILL,7.5);machine(a,7.4,31.7,1.55,1.1,'Сверл.\nстанок',FILL,6.9);machine(a,6.2,34.2,3.5,.75,'Инструменты',FILL,7.5)
# connector rooms separated from aisle
area(a,9,11,5,3,'ПЕРЕРЫВЫ','#e0e6ea');area(a,9,16,5,3,'РАЗДЕВАЛКА','#e0e6ea');machine(a,11.5,12.2,1.9,.75,'Стол',FILL,7);machine(a,11.5,17.1,2.7,.45,'Скамья',FILL,7);machine(a,11.5,18.55,4.6,.45,'Шкафчики',FILL,7)
a.plot([9.15,13.85],[15,15],ls=(0,(3,3)),color=EDGE,lw=1)
# warehouse
for xx,t in [(17.2,'Эрозия'),(23.0,'Супердрель')]:machine(a,xx,3.1,2.25,1.6,t,DARK,7.0)
label(a,20,5.6,'ПЕРЕСЧЁТ ПРОДУКЦИИ',9.7)
for i,yy in enumerate([7.4,10.5,14.2,17.4,20.7]):
 for j,xx in enumerate([16.65,19.,23.5]):
  if xx==16.65 and yy==14.2:continue
  machine(a,xx,yy,1.5,1.35,'Ящики',FILL,6.8)
machine(a,23.25,24,3.1,.95,'Ремонт\nящиков',DARK,7.6)
for xx,yy,w,d,t in [(16.7,24.5,2.6,2.4,'Токарный\nЧПУ'),(19.9,24.5,2.6,2.4,'Фрезерный\nЧПУ'),(20,26.8,7.3,1.5,'Лазерный станок')]:
 a.add_patch(Rectangle((xx-w/2,yy-d/2),w,d,edgecolor=EDGE,facecolor=RES,lw=1.2,linestyle='--'));a.text(xx,yy,t,ha='center',va='center',fontsize=7.6,color=INK)
label(a,20,22.5,'РЕЗЕРВ / БУДУЩИЕ СТАНКИ',8.8)
for xx in [0,20]:gap(a,xx,0,3.6);a.text(xx,-.55,'ВХОД',ha='center',color=INK,weight='bold',fontsize=9)
# show passages cut through connector walls
for xx in [9,14]:a.plot([xx,xx],[14,16],color=LITE,lw=4,solid_capstyle='butt')
a.text(-9,-1.7,'Размеры, лестница, форма зданий и расположение бытового блока — проектные допущения.',fontsize=9,color=EDGE)
a.text(-9,-2.35,'Резерв под будущее оборудование обозначен пунктиром. Это не план реального объекта.',fontsize=9,color=EDGE)
f.savefig('workshop_v3/Workshop_Ground_v03.png',bbox_inches='tight',pad_inches=.25,facecolor=BG);plt.close(f)
# Upper plan; orientation follows ground floor. 18x7.6 partial upper floor.
f,a=make((-10.5,10.5),(20,40.5),(9.5,9.2),'Второй этаж','Условная антресоль над задней частью основного цеха')
area(a,-9,28.4,18,7.6)
area(a,-9,28.65,6,7.35,'КАБИНЕТ','#e0e6ea');wall(a,-3,28.4,-3,31.7);wall(a,-3,32.6,-3,36)
machine(a,-6.1,33.2,2.1,.85,'Рабочий\nстол',DARK,7.6);machine(a,-6.1,31.95,.7,.7,'Стул',FILL,7)
label(a,.8,35.65,'МАТЕРИАЛЫ ДЛЯ ЗАЛИВКИ',9.1);machine(a,-.7,34.8,3.0,.73,'Банки и сырьё',FILL,7.2);machine(a,2.5,34.8,2.5,.73,'Стеллаж',FILL,7.6)
label(a,5.8,32.0,'СТУПИЦЫ / ЗАПЧАСТИ',8.5)
for xx,yy in [(4.8,30.8),(6.9,30.8),(4.8,33.2),(6.9,33.2)]:machine(a,xx,yy,1.35,1.12,'Ящик',FILL,7.5)
for j in range(22):a.add_patch(Rectangle((-.25-.76,21.8+j*.30),1.52,.3,facecolor='#c4ccd1',edgecolor='#909ba4',lw=.3))
a.annotate('',xy=(-.25,28.15),xytext=(-.25,22),arrowprops=dict(arrowstyle='->',color=EDGE,lw=1.5));a.text(1.0,24.8,'Лестница с первого этажа',fontsize=9,color=INK,va='center')
a.text(-9,20.6,'Форма и положение второго этажа предварительные; реальная геометрия неизвестна.',fontsize=8.5,color=EDGE)
f.savefig('workshop_v3/Workshop_Upper_v03.png',bbox_inches='tight',pad_inches=.25,facecolor=BG);plt.close(f)
