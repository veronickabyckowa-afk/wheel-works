"""Generate an exact plan snapshot from runtime layout and traffic data."""
import json
from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Patch
from matplotlib.lines import Line2D
root=Path(__file__).resolve().parents[1]
layout=json.loads((root/'game/layout.json').read_text())
traffic=json.loads((root/'game/traffic_plan.json').read_text())
paper='#f2eee6'; ink='#242b38'; walls='#343d4a'; machine='#a5a9ae'; rack='#ba9f83'; cargo='#557fa0'; pedestrian='#b29c70'; service='#a35c51'
fig=plt.figure(figsize=(12,15),facecolor=paper)
ax=fig.add_axes([.075,.23,.87,.65],facecolor=paper)
ax.set_aspect('equal')
# floor footprints
for idx in (0,1,2):
 c=layout['colliders'][idx];x,y,z=c['p'];a,b,d=c['s']
 ax.add_patch(Rectangle((x-a/2,z-d/2),a,d,facecolor='#e2ddd2',edgecolor='none',zorder=0))
for i,c in enumerate(layout['colliders']):
 if i<3:continue
 x,y,z=c['p'];a,b,d=c['s']
 if y-b/2>2 or y+b/2<=0:continue
 if i==76:
  ax.add_patch(Rectangle((x-a/2,z-d/2),a,d,facecolor='#b4c0c8',edgecolor=walls,hatch='///',lw=.8,zorder=2));continue
 kind=walls if (3<=i<=24 or 33<=i<=35 or 44<=i<=47 or i>=89 and i<=95) else rack if i in [25,26,51,54,55,56,57] or 60<=i<=74 else machine
 ax.add_patch(Rectangle((x-a/2,z-d/2),a,d,facecolor=kind,edgecolor=walls,lw=.35,zorder=2))
# Procedural station occupied envelopes
for x,z,a,d in [(15.15,-25.58,.66,1.68),(16.40,-24.60,.51,.46),(16.45,-26.78,.90,.62),(18.25,-26.55,.66,.65),(23,-26.55,.66,.65),(19.8,-25.15,.69,1.01),(5.3,-6.69,2.08,.32),(5.50,-3.45,.34,.45)]:
 ax.add_patch(Rectangle((x-a/2,z-d/2),a,d,facecolor='#8a7779',edgecolor=ink,lw=.55,zorder=2))
for l in traffic['lanes']:
 x,z=l['a'];u,v=l['b'];w=l['width'];color=pedestrian if l['type']=='people' else cargo
 x0=min(x,u)-(w/2 if x==u else 0);z0=min(z,v)-(w/2 if z==v else 0)
 ax.add_patch(Rectangle((x0,z0),w if x==u else abs(x-u),w if z==v else abs(z-v),facecolor=color,alpha=.72,edgecolor=color,lw=1,zorder=3))
for x,z in traffic['crossings']:
 ax.add_patch(Rectangle((x-.6,z-.6),1.2,1.2,facecolor=paper,edgecolor=ink,hatch='////',lw=.7,zorder=4))
for a in traffic['maintenance']:
 x,z=a['p'];w=traffic['maintenance_pad']
 ax.add_patch(Rectangle((x-w/2,z-w/2),w,w,facecolor='none',edgecolor=service,lw=1.1,linestyle=(0,(3,1)),zorder=5))
 # numbered machine and its service pad link on drawing
 c=layout['colliders'][a['index']];X,Y,Z=c['p']
 ax.text(X,Z,str(traffic['maintenance'].index(a)+1),ha='center',va='center',fontsize=7.5,color=ink,fontweight='bold',zorder=6)
ax.set_xlim(-9.8,27);ax.set_ylim(-36.5,1.4)
ax.set_xticks([]);ax.set_yticks([])
for spine in ax.spines.values():spine.set_visible(False)
ax.text(0,.6,'ВХОД В ЦЕХ',ha='center',fontsize=9,color=ink,weight='bold')
ax.text(20,.6,'ВХОД НА СКЛАД',ha='center',fontsize=9,color=ink,weight='bold')
ax.text(17,-22.3,'Сборка / перевозки',fontsize=9,color=ink,weight='bold')
ax.text(-.25,-29.1,'Лестница → 2 этаж',ha='center',fontsize=8,color=ink)
ax.text(11.5,-13.55,'Перерыв',ha='center',fontsize=8,color=ink)
ax.text(11.5,-16.52,'Раздевалка',ha='center',fontsize=8,color=ink)
ax.plot([16,21],[-.65,-.65],color=ink,lw=1.2);ax.plot([16,16],[-.85,-.45],color=ink,lw=1.2);ax.plot([21,21],[-.85,-.45],color=ink,lw=1.2);ax.text(18.5,-.35,'5 м',ha='center',fontsize=8,color=ink)
fig.text(.08,.955,'WHEEL WORKS',fontsize=13,color=ink,weight='bold')
fig.text(.08,.922,'Логистика и доступ к оборудованию',fontsize=24,color=ink,weight='bold')
fig.text(.08,.894,'План текущей игровой сцены · 0.9.3 · первый этаж',fontsize=11,color='#5f6873')
legend=[Patch(facecolor=pedestrian,label='Пешеходный коридор'),Patch(facecolor=cargo,label='Грузовой коридор'),Patch(facecolor=paper,edgecolor=ink,hatch='////',label='Пересечение'),Patch(facecolor='none',edgecolor=service,linestyle='--',label='Место обслуживания')]
fig.legend(handles=legend,loc='lower center',bbox_to_anchor=(.5,.203),ncol=2,frameon=False,fontsize=10,labelcolor=ink)
for i,a in enumerate(traffic['maintenance']):
 col=i//7;row=i%7
 fig.text(.09+col*.30,.168-row*.0175,f"{i+1:02d}  {a['name']}",fontsize=10,color=ink)
fig.text(.08,.045,'21 зона обслуживания · 4 коридора · границы сверены с игровыми коллизиями.',fontsize=10,color=ink)
fig.text(.08,.026,'Игровая модель, не рабочий проект реального цеха. Размеры оборудования уточняются.',fontsize=9,color='#5f6873')
fig.savefig(root/'docs/traffic-plan-093.png',dpi=180,facecolor=paper)
