import json
for i,c in enumerate(json.load(open('game/layout.json'))['colliders']):
 x,h,z=c['p'];a,b,e=c['s']
 if h+b/2<=0 or h-b/2>2:continue
 assert not (abs(x-1.42)<a/2+.6 and -27-e/2-.6<z<-1+e/2+.6 or abs(z+15)<e/2+.6 and 1.42-a/2-.6<x<21.1+a/2+.6),i
print("Clear 1.2 m square, main and transfer axes")
