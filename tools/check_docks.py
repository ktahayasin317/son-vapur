import gzip,json,math
from shapely.geometry import Polygon,Point
from shapely.ops import unary_union
d=json.load(gzip.open('bosphorus_atlas/data/city_data.json.gz','rt',encoding='utf-8'))
w=unary_union([Polygon(r['outer'],r.get('holes',[])).buffer(0) for r in d['water']])
safe=w.buffer(-35)
def px(x,y): return ((x+7525)/15050*1800, (1-(y+7825)/15050)*1800)
pts={
'start':(-1340,-1600),'dock_eminonu':(-1440,-1620),'dock_eminonu_b':(-1320,-1680),
'dock_galata':(-1150,-1330),'dock_galata_b':(-1120,-1380),
'dock_ortakoy':(3000,1480),'dock_ortakoy_b':(3050,1380),'dock_ortakoy_c':(3200,1250),
'dock_uskudar':(1580,-980),'dock_uskudar_b':(1520,-1100),
'dock_kiz':(1400,-1460),'dock_kiz_b':(1330,-1430),'dock_kiz_c':(1380,-1580),
'beacon_eminonu':(-1500,-1860),'beacon_galata':(-1253,-1000),'beacon_ortakoy':(3220,1370),'beacon_uskudar':(1880,-1030),'beacon_kiz':(1270,-1499),
'bridge_mid':(3820,1210),'bridge_eu':(3340,1820)}
for k,(x,y) in pts.items():
    p=Point(x,y); print(f'{k:18s} km=({x/1000:6.2f},{y/1000:6.2f}) px=({px(x,y)[0]:6.1f},{px(x,y)[1]:6.1f}) water={w.contains(p)} safe={safe.contains(p)}')
