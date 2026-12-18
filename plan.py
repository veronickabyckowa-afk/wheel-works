import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, FancyArrowPatch
from matplotlib import rcParams
rcParams['font.family']='DejaVu Sans'
fig,ax=plt.subplots(figsize=(8,10.6),dpi=170);fig.patch.set_facecolor('#f6f7f8');ax.set_facecolor('#f6f7f8');ax.set_aspect('equal');ax.set_xlim(-8.5,8.5);ax.set_ylim(-10.2,12.0);ax.axis('off')
line='#465461'; ink='#26313a'; light='#d8dfe3'; dark='#697b89'; blu='#c9d5de'
ax.text(-7,11.85,'Планировка цеха',fontsize=21,weight='bold',color=ink,va='top');ax.text(-7,10.65,'Рабочая схема 0.2 · условный габарит 14 × 18 м',fontsize=9.0,color='#68727b')
ax.add_patch(Rectangle((-7,-8),14,18,facecolor='#ecedef',edgecolor=line,lw=2.2));ax.add_patch(Rectangle((-7,-8),14,5.65,facecolor='#dfe6ea',edgecolor='none'))
# floor division; entrance gaps
for x,w in [(-7,5.67),(1.33,5.67)]:
 ax.plot([x,x+w],[-2.35,-2.35],color=line,lw=5,solid_capstyle='butt')
ax.plot([-1.45,1.45],[-8,-8],color='#f6f7f8',lw=6,solid_capstyle='butt')
ax.text(0,-8.25,'ВХОД',ha='center',va='top',fontsize=8,color=ink,weight='bold');ax.text(0,-2.35,'ПРОХОД',ha='center',va='center',fontsize=7.8,color=ink,weight='bold',bbox=dict(facecolor='#f6f7f8',edgecolor='none',pad=2))
# dashed central access route
ax.plot([0,0],[-7.6,-2.85],linestyle=(0,(4,4)),color='#a0a9af',lw=1.2);ax.plot([0,0],[-1.85,4.2],linestyle=(0,(4,4)),color='#a0a9af',lw=1.2)

def item(x,y,w,h,t,fill=dark,fs=8.2):
 ax.add_patch(Rectangle((x-w/2,y-h/2),w,h,facecolor=fill,edgecolor='#5b6872',lw=.8));ax.text(x,y,t,ha='center',va='center',fontsize=fs,color='white' if fill==dark else ink,linespacing=1.08)
# left/right groups
ax.text(-4.2,3.55,'ТОКАРНАЯ ГРУППА',ha='center',fontsize=10,weight='bold',color=ink)
item(-4.15,-.25,4.1,1.1,'16К20')
item(-4.15,2.25,4.1,1.1,'16К20')
item(-5.0,4.65,.90,.9,'СВ',blu,7.3);ax.text(-4.33,4.65,'Сверление',ha='left',va='center',fontsize=8,color=ink)
ax.text(4.35,4.5,'СВАРОЧНАЯ ГРУППА',ha='center',fontsize=10,weight='bold',color=ink)
item(4.45,.1,2.3,.96,'Пост 1');item(4.45,3.35,2.3,.96,'Пост 2')
ax.text(0,5.3,'СЛЕСАРКА / СБОРКА',fontsize=9.8,ha='center',weight='bold',color=ink)
item(0,6.25,2.65,.98,'Верстак',blu);item(0,8.35,2.65,.98,'Верстак',blu)
item(-4.75,7.,2.65,.80,'Стеллаж',light);item(-4.75,8.6,2.65,.80,'Стеллаж',light);ax.text(-4.75,9.52,'СКЛАД',fontsize=9.8,ha='center',weight='bold',color=ink)
item(4.7,7,2.6,.8,'Стеллаж',light);item(5,8.65,1.95,.85,'Компрессор',blu,7.4)
ax.text(-6.7,-2.85,'ОТДЕЛЬНАЯ КОМНАТА ЗАЛИВКИ',fontsize=11.2,weight='bold',color=ink,va='top')
item(-5.3,-5.7,2.2,1.3,'Большая\nстанция',dark,8.1);item(-2.9,-5.7,1.35,1.3,'Ручная\nстанция',dark,8.1);item(1.8,-5.45,1.5,.78,'Формы',blu);item(5,-6.25,1.35,1.,'Печь');item(5.15,-3.65,2.1,.75,'Стеллаж\nформ',light,7.5)
ax.text(-7,-9.25,'Склад, сверление, компрессор и размеры — предварительное размещение.',fontsize=8.1,color='#68727b',wrap=True)
ax.text(-7,-9.74,'Схема для игрового прототипа, не строительный проект.',fontsize=8,color='#68727b')
fig.savefig('workshop_v2/Workshop_Layout_v02.png',bbox_inches='tight',pad_inches=.22,facecolor=fig.get_facecolor())
