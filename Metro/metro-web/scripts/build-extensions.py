"""Register the supplied auxiliary railways in the original Shanghai SVG space.

Suzhou station order/locations come from the planning SVG, with current labels
transcribed from the user's Line 11 PNG. Tram routes/labels use the Dec 2018 SVG
and its note that T2 operates Chenta–Xinqiao via the northern loop.
"""
import json, math, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra
from skimage.morphology import skeletonize
from shapely.geometry import LineString, Point
from shapely.ops import substring
sys.stdout.reconfigure(encoding='utf8')
ref=json.loads(Path('.work/extension-reference-data.json').read_text(encoding='utf8'))
original=json.loads(Path('.work/network-raw.json').read_text(encoding='utf8'))

def centerline(name,start,end):
 meta=json.loads(Path(f'.work/extension-{name}-mask.json').read_text());v=meta['view'];scale=meta['scale']
 im=np.asarray(Image.open(f'.work/extension-{name}-mask.png').convert('L'))>110
 ys,xs=np.where(skeletonize(im));coords=np.c_[xs,ys];lookup={tuple(p):i for i,p in enumerate(coords)}
 rows=[];cols=[];weights=[]
 for i,(x,y) in enumerate(coords):
  for dx,dy in [(1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)]:
   j=lookup.get((x+dx,y+dy))
   if j is not None:rows.append(i);cols.append(j);weights.append(math.hypot(dx,dy))
 graph=csr_matrix((weights,(rows,cols)),shape=(len(coords),len(coords)))
 tree=cKDTree(coords);node=lambda p:tree.query([(p[0]-v[0])*scale-.5,(p[1]-v[1])*scale-.5])[1]
 a,b=node(start),node(end);dist,previous=dijkstra(graph,indices=a,return_predecessors=True)
 assert np.isfinite(dist[b]),name+' connected centerline'
 walk=[b]
 while walk[-1]!=a:walk.append(int(previous[walk[-1]]))
 points=coords[walk[::-1]]/scale+np.array(v[:2])+(.5/scale)
 return LineString(points).simplify(.25)

def pt(line,p):return line.interpolate(line.project(Point(p)))
def station(id,name,p,**extra):return {'id':id,'name':name,'x':round(p[0],2),'y':round(p[1],2),**extra}
def edges_for(id,stations,route):
 out=[]
 for a,b in zip(stations,stations[1:]):
  start=route.project(Point(a['x'],a['y']));end=route.project(Point(b['x'],b['y']))
  assert end>start,(id,a['name'],b['name'],start,end)
  shape=substring(route,start,end).simplify(.2)
  out.append({'id':f"{id}-{a['id']}-{b['id']}",'a':a['id'],'b':b['id'],'points':[[round(x,2),round(y,2)]for x,y in shape.coords],'length':round(shape.length,2)})
 return out

extra=[]
# Keep the original gray Suzhou railway silhouette exactly in place. Register
# reference coordinates to its horizontal section, eastern bend and Huaqiao.
szroute=centerline('suzhou',(-144,224),(701,674))
plan=LineString(ref['suzhou']['track'][::-1])
szpoints=sorted([s for s in ref['suzhou']['stations'] if plan.distance(Point(s['x'],s['y']))<5],key=lambda s:plan.project(Point(s['x'],s['y'])))
names='唯亭 草鞋山 阳澄湖东 正仪 莲湖公园 祖冲之公园 昆山文化艺术中心 共青 江浦 白马泾 玉山广场 绣衣 昆山城市广场 金浦大桥东 顺帆北路 鱼池泾 白河潭 兵希 夏驾河公园 盛庄 章基路南 夏桥 神童泾 菉葭 花桥博览中心 集善 花溪公园 花桥'.split()
assert len(szpoints)==len(names)==28
stations=[]
for i,(s,name)in enumerate(zip(szpoints,names)):
 x=-145+(s['x']-1622.46)*(584/1209.9) if s['x']<=2832.36 else 439+(s['x']-2832.36)*(262.25/255.3)
 y=209+(s['y']-342.98)*(464.75/459.54)
 p=pt(szroute,(x,y));st=station(f'SZ11-S{i+1:02}',name,(p.x,p.y),reference=[round(s['x'],2),round(s['y'],2)])
 if name=='花桥':st.update({'id':'s66','x':701.25,'y':673.75,'sharedLabel':True})
 st['labelPlacement']={'dx':5,'dy':-8,'angle':-55} if i<19 else {'dx':9,'dy':3,'angle':0}
 stations.append(st)
extra.append({'id':'SZ11','name':'苏州11号线','displayName':'蘇州11号線','short':'11','category':'regional','color':'#f1c6a6','artwork':'suzhou','stations':stations,'edges':edges_for('SZ11',stations,szroute),'source':'Suzhou_Metro_Planning.svg + Suzhou_Metro_Line_11.png'})

# Transform the reference tram coordinates using the three Line 9 interchange
# landmarks. The original Shanghai metro coordinates are never changed.
tx=lambda x:x*.445+813.9015
ty=lambda y:y*.4312+1979.3
tram=ref['tram'];tracks={t['cls']:LineString(t['points'])for t in tram['tracks']}
route_names={
 'T1':'辰塔路 仓华路 三新北路 仓汇路 玉树路 荣乐路西林北路 人民北路 松江体育中心 谷阳北路 荣乐路通波路 方塔北路 松东路 松卫公路 宝胜路 东兴路 联阳路 锦昔路 曹农路 新庙三路 漕河路 新车公路 新镇街 新站路 新桥火车站'.split(),
 'T2':'辰塔路 仓华路 三新北路 思贤路 文诚路 泰晤士小镇西 泰晤士小镇北 龙源路 江学路 新松江路西林北路 人民北路新松江路 文汇路 梅家浜 广富林路（东华大学） 龙马路 广富林路谷阳北路 光新路 茸兴路 茸惠路 中辰路 徐塘路 明南路 江田东路 锦昔路 曹农路 新庙三路 漕河路 新车公路 新镇街 新站路 新桥火车站'.split()
}
for id,cls,color in [('T1','st4','#ee7a1b'),('T2','st1','#4b3919')]:
 route=tracks[cls];candidates=[]
 for s in tram['stations']:
  if 'st16'==s['cls']:continue
  if id=='T1' and not(s['cls']=='st5' or s['cls'].startswith('st2') and s['cls'] not in ['st2','st26'] or s['cls']=='st19'):continue
  if id=='T2' and s['cls']=='st5':continue
  p=Point(s['x'],s['y']);distance=route.distance(p)
  if distance<14:candidates.append({**s,'along':route.project(p)})
 candidates.sort(key=lambda s:s['along'])
 # Gradient nodes mark the shared station platforms; suppress placeholder
 # ellipses at effectively the same position if a reference contains both.
 unique=[]
 for s in candidates:
  if not unique or s['along']-unique[-1]['along']>18:unique.append(s)
 names=route_names[id];assert len(unique)==len(names),(id,len(unique),len(names),[(round(s['x']),round(s['y']))for s in unique])
 registered=LineString([(tx(x),ty(y))for x,y in route.coords]).simplify(.2)
 stations=[]
 for i,(s,name)in enumerate(zip(unique,names)):
  p=route.interpolate(s['along']);st=station(f'{id}-S{i+1:02}',name,(tx(p.x),ty(p.y)),reference=[round(s['x'],2),round(s['y'],2)])
  if name=='新桥火车站':st['place']='新桥'
  if name in ['松江大学城','松江体育中心']:st['sharedLabel']=True
  st['labelPlacement']={'dx':4,'dy':-7 if i%2==0 else 13,'angle':-45 if i<12 and id=='T1' else 0}
  if id=='T2' and 13<=i<=19:st['labelPlacement']={'dx':4,'dy':-8,'angle':-55}
  stations.append(st)
 extra.append({'id':id,'name':'松江有轨电车'+id,'displayName':'松江路面電車 '+id,'short':id,'category':'tram','color':color,'artwork':'generated','stations':stations,'edges':edges_for(id,stations,registered),'source':'Songjiang_Tram_Network_Map_(Dec_2018).svg','note':'T2 は参考図の運行区間（辰塔路〜新橋駅）を収録しています。'if id=='T2'else'2018年12月の参考図に基づきます。'})

jsroute=centerline('jinshan',(2211,1464),(1916,3132))
labels={l['name']:l['box']for l in json.loads(Path('.work/chinese-labels.json').read_text(encoding='utf8'))}
stations=[]
for i,name in enumerate('上海南站 春申 新桥 车墩 叶榭 亭林 金山园区 金山卫'.split()):
 if i==0:p=jsroute.interpolate(0)
 elif name in labels:
  x,y,w,h=labels[name];p=pt(jsroute,(x+w/2,y+h/2))
 else:p=pt(jsroute,{'亭林':(1840,2820),'金山园区':(1900,3000),'金山卫':(1916,3132)}[name])
 st=station('JS-S'+str(i+1),name,(p.x,p.y));st['sharedLabel']=name in labels
 st['labelPlacement']={'dx':10,'dy':3,'angle':0};stations.append(st)
extra.append({'id':'JS','name':'金山铁路','displayName':'金山鉄道','short':'金','category':'rail','color':'#4f6b8a','artwork':'jinshan','stations':stations,'edges':edges_for('JS',stations,jsroute),'source':'Shanghai_Metro_Linemap.svg','note':'原図で省略されていた南端の駅も、既存の線形に沿って表示します。'})

mag=LineString(ref['source']['maglev'][0]['points']);stations=[]
# The SVG path runs from the airport towards Longyang Road; normalize order.
if mag.coords[0][0]>mag.coords[-1][0]:mag=LineString(list(mag.coords)[::-1])
for i,(name,pos)in enumerate([('龙阳路',(2808.75,1195.5)),('浦东1号2号航站楼',(3958,1478))]):
 p=pt(mag,pos);stations.append(station('MG-S'+str(i+1),name,(p.x,p.y),sharedLabel=True))
extra.append({'id':'MG','name':'磁浮','displayName':'上海リニア','short':'MG','category':'rail','color':'#008b9a','artwork':'maglev','stations':stations,'edges':edges_for('MG',stations,mag),'source':'Shanghai_Metro_Linemap.svg'})
for line in extra:
 if line['id'] in ['SZ11','T1','T2']:
  for i,st in enumerate(line['stations']):st['labelPlacement']={'dx':0,'dy':-14 if i%2==0 else 21,'angle':0}
 if line['id']=='T2':
  campus=next(s for l in original['lines'] if l['id']=='9' for s in l['stations'] if s['name']=='松江大学城')
  st=station('T2-S32','松江大学城',(campus['x'],campus['y']),sharedLabel=True)
  line['stations'].insert(16,st);a=next(s for s in line['stations'] if s['name']=='广富林路谷阳北路')
  points=[[a['x'],a['y']],[st['x'],1984],[st['x'],st['y']]]
  line['edges'].append({'id':'T2-T2-S16-T2-S32','a':a['id'],'b':st['id'],'points':points,'length':sum(math.dist(a,b)for a,b in zip(points,points[1:]))})
Path('scripts/extra-lines.json').write_text(json.dumps(extra,ensure_ascii=False,indent=2),encoding='utf8')
for l in extra:print(l['id'],len(l['stations']),'stations,',len(l['edges']),'edges')
