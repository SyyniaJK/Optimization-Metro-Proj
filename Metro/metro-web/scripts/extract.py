"""Extract station-to-station geometry from the supplied outlined SVG.
Rendering is retained verbatim; sampled centerlines are only used as color masks.
"""
import json,sys,math
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra,connected_components
from scipy.optimize import linear_sum_assignment
from skimage.morphology import skeletonize
sys.stdout.reconfigure(encoding='utf-8')
Image.MAX_IMAGE_PIXELS=None
S=2
im=np.asarray(Image.open('.work/stations.png').convert('L'))>127
dist=ndi.distance_transform_edt(im)
peaks=(dist==ndi.maximum_filter(dist,size=9))&(dist>4.1)
labs,n=ndi.label(peaks)
centers=ndi.center_of_mass(peaks,labs,range(1,n+1))
stations=[{'id':f's{i}','x':round((x+.5)/S,2),'y':round((y+.5)/S,2)} for i,(y,x) in enumerate(centers)]
del im,dist,peaks,labs
print('station centers',len(stations),flush=True)
airport=[(1724,1241.08,'虹桥2号航站楼'),(1771.12,1482.39,'中春路'),(2283.9,1698.75,'景洪路'),(2477.2,1610.74,'三林南'),(3075.66,1496.2,'康桥东'),(3375.5,1445.24,'上海国际旅游度假区'),(3956.67,1479.63,'浦东1号2号航站楼')]
for i,(x,y,name) in enumerate(airport):stations.append({'id':f'a{i}','x':x,'y':y,'name':name})
colors=['#e3002b','#82bf25','#fcd600','#461d84','#964d9a','#d40068','#ed6f00','#0094d8','#87caed','#c6afd4','#871c2b','#007a60','#e999c0','#626020','#bca886','#98d1c0','#bc796f','#c4984f','#b5b5b6','#777777']
lines=[]
routes=json.load(open('scripts/routes.json',encoding='utf8'))
labels=json.load(open('.work/chinese-labels.json',encoding='utf8'))
labels.append({'name':'蟠祥路','box':[1547.1,1317.1,28.3,9]})
by_name={n['name']:n for n in labels}
def label_distance(st,box):
 x,y,w,h=box;px,py=st['x'],st['y']
 return math.hypot(max(x-px,0,px-x-w),max(y-py,0,py-y-h))
for number in range(1,21):
 im=np.asarray(Image.open(f'.work/line-{number}.png').convert('L'))>120
 yy,xx=np.where(im);x0,x1=xx.min()-2,xx.max()+3;y0,y1=yy.min()-2,yy.max()+3
 sk=skeletonize(im[y0:y1,x0:x1]);del im
 y,x=np.where(sk);coords=np.c_[x+x0,y+y0];lookup={tuple(p):i for i,p in enumerate(coords)}
 rows=[];cols=[];weights=[]
 for i,(px,py) in enumerate(coords):
  for dx,dy in [(1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)]:
   j=lookup.get((px+dx,py+dy))
   if j is not None:rows.append(i);cols.append(j);weights.append(math.hypot(dx,dy))
 graph=csr_matrix((weights,(rows,cols)),shape=(len(coords),len(coords)))
 nc,cc=connected_components(graph)
 # Bridge the deliberate tiny breaks where the original drawing crosses tracks.
 ends=np.where(np.bincount(rows,minlength=len(coords))<=2)[0]
 tree=cKDTree(coords)
 if nc>1:
  candidates={}
  for i in ends:
   for j in tree.query_ball_point(coords[i],40):
    if cc[i]==cc[j]:continue
    key=tuple(sorted([int(cc[i]),int(cc[j])]))
    d=float(np.linalg.norm(coords[i]-coords[j]))
    if key not in candidates or candidates[key][0]>d:candidates[key]=(d,int(i),int(j))
  for d,i,j in candidates.values():
   rows.extend([i,j]);cols.extend([j,i]);weights.extend([d,d])
  graph=csr_matrix((weights,(rows,cols)),shape=(len(coords),len(coords)))
 line_st=[]
 for st in stations:
  if (number==20)!=(st['id'].startswith('a')):continue
  dd,idx=tree.query([st['x']*S-.5,st['y']*S-.5])
  if dd<20:line_st.append({**st,'node':int(idx),'offset':round(dd/S,2)})
 branches=[s.split() for s in routes[str(number)]]
 wanted=list(dict.fromkeys(n for branch in branches for n in branch))
 costs=[]
 for name in wanted:
  box=by_name[name]['box']
  costs.append([label_distance(st,box)+st['offset']*12 for st in line_st])
 rr,cc=linear_sum_assignment(costs)
 selected=[]
 for row,col in zip(rr,cc):
  st=line_st[col];st['name']=wanted[row]
  st['label']=by_name[st['name']]['box']
  st['matchCost']=round(costs[row][col],1)
  if costs[row][col]>35:print('CHECK',number,st['name'],st['x'],st['y'],'cost',st['matchCost'],flush=True)
  selected.append(st)
 line_st=selected
 nodes=[s['node'] for s in line_st]
 D,P=dijkstra(graph,indices=nodes,return_predecessors=True)
 edges=[]
 pairs=set()
 name_index={s['name']:i for i,s in enumerate(line_st)}
 for branch in branches:
  for a,b in zip(branch,branch[1:]):pairs.add(tuple(sorted((name_index[a],name_index[b]))))
 # The source's actual line order defines adjacency, including forks and the ring.
 for i in range(len(nodes)):
  for j in range(i+1,len(nodes)):
   if (i,j) not in pairs:continue
   length=D[i,nodes[j]]
   if not np.isfinite(length) or length<8:continue
   walk=[nodes[j]]
   while walk[-1]!=nodes[i]:
    p=int(P[i,walk[-1]])
    if p<0:break
    walk.append(p)
   walk.reverse()
   points=coords[walk].astype(float)/S+.25
   # Douglas–Peucker only simplifies the invisible mask, never the artwork.
   from shapely.geometry import LineString
   pts=list(LineString(points).simplify(.3).coords)
   edges.append({'id':f'L{number}-{line_st[i]["id"]}-{line_st[j]["id"]}','a':line_st[i]['id'],'b':line_st[j]['id'],'points':[[round(x,2),round(y,2)] for x,y in pts],'length':round(length/S,1)})
 line={'id':str(number),'name':f'{number}号线' if number<19 else ('浦江线' if number==19 else '机场联络线'),'color':colors[number-1],'routes':branches,'stations':[{k:v for k,v in s.items() if k!='node'} for s in line_st],'edges':edges}
 lines.append(line)
 print(number,'stations',len(line_st),'edges',len(edges),'components',nc,'offset',max([s['offset'] for s in line_st] or [0]),flush=True)
 json.dump({'stations':stations,'lines':lines},open('.work/network-raw.json','w',encoding='utf8'),ensure_ascii=False)
