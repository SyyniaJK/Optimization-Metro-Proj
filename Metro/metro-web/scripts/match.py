import json,sys,re,math
sys.stdout.reconfigure(encoding='utf8')
network=json.load(open('.work/network-raw.json',encoding='utf8'))
names=json.load(open('.work/names-read.json',encoding='utf8'))
names[296]['name']='一大会址·新天地';names[437]['name']='虹桥2号航站楼'
names.append({'name':'呼兰路','box':[2211.5,428.1,28,9],'confidence':1})
names=[n for n in names if re.search('[\u4e00-\u9fff]',n['name'])]
def distance(st,n):
 x,y,w,h=n['box'];px,py=st['x'],st['y']
 return math.hypot(max(x-px,0,px-x-w),max(y-py,0,py-y-h))
for line in network['lines']:
 for st in line['stations']:
  if st.get('name'):continue
  ns=sorted(names,key=lambda n:distance(st,n))
  st['name']=ns[0]['name'];st['label']=ns[0]['box'];st['alternates']=[(n['name'],round(distance(st,n),1)) for n in ns[:3]]
 print('\n',line['id'],line['name'])
 for st in sorted(line['stations'],key=lambda s:s['y']):print(st['id'],st['name'],st['offset'],st.get('alternates'))
json.dump(network,open('.work/network-names.json','w',encoding='utf8'),ensure_ascii=False,indent=2)
json.dump(names,open('.work/chinese-labels.json','w',encoding='utf8'),ensure_ascii=False)
