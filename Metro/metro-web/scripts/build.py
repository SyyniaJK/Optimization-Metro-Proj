import json,re,sys,base64,xml.etree.ElementTree as ET
from pathlib import Path
from opencc import OpenCC
from shapely.geometry import LineString
from readings import station_reading
sys.stdout.reconfigure(encoding='utf8')
trad=OpenCC('s2t')
variants={
'龍':'竜','廣':'広','澤':'沢','國':'国','學':'学','區':'区','體':'体','藝':'芸','營':'営','驛':'駅','灣':'湾','濱':'浜','邊':'辺','會':'会','樂':'楽','廳':'庁','畫':'画','臺':'台','鐵':'鉄','圖':'図','圓':'円','醫':'医','齊':'斉','濟':'済','櫻':'桜','總':'総','擴':'拡','參':'参','黨':'党','覽':'覧','歲':'歳','變':'変','獨':'独','獻':'献','豐':'豊','萬':'万','當':'当','壽':'寿','雙':'双','實':'実','發':'発','權':'権','將':'将','關':'関','傳':'伝','舊':'旧','稱':'称','點':'点','德':'徳','惠':'恵','榮':'栄','祕':'秘','產':'産','曉':'暁','尙':'尚','絕':'絶','絲':'糸','兩':'両','兒':'児','濤':'涛','嚴':'厳','團':'団','寶':'宝','眞':'真','顯':'顕','應':'応','縣':'県','禮':'礼','氣':'気','處':'処','號':'号','壓':'圧','興':'興','稅':'税','廢':'廃','勞':'労','證':'証','帶':'帯','專':'専','處':'処','斷':'断','戰':'戦','壞':'壊','剩':'剰','窮':'窮','歡':'歓','鄉':'郷','賓':'賓','燈':'灯','檢':'検','變':'変','觀':'観','讀':'読','賣':'売','續':'続','紀':'紀','蘇':'蘇','園':'園','橋':'橋','寧':'寧'}
overrides={
'徐家汇':'徐家匯','汇金路':'匯金路','汇臻路':'匯臻路',
'迪士尼':'ディズニー','上海火车站':'上海駅','虹桥火车站':'虹橋駅','上海南站':'上海南駅','上海西站':'上海西駅','上海松江站':'上海松江駅',
'虹桥1号航站楼':'虹橋第1ターミナル','虹桥2号航站楼':'虹橋第2ターミナル','浦东1号2号航站楼':'浦東第1・第2ターミナル',
'上海科技馆':'上海科学技術館','上海马戏城':'上海サーカス城','上海儿童医学中心':'上海児童医療センター','虹口足球场':'虹口サッカー場','浦东足球场':'浦東サッカー場',
'上海国际旅游度假区':'上海国際観光リゾート','国际客运中心':'国際旅客センター','国家会展中心':'国家会展センター',
'新桥火车站':'新橋駅','昆山文化艺术中心':'崑山文化芸術センター','昆山城市广场':'崑山都市広場','花桥博览中心':'花橋博覧センター','泰晤士小镇西':'テムズタウン西','泰晤士小镇北':'テムズタウン北',
'一大会址·黄陂南路':'一大会跡・黄陂南路','一大会址·新天地':'一大会跡・新天地','外高桥保税区北':'外高橋保税区北','外高桥保税区南':'外高橋保税区南'}
def japanese(name):
 if name in overrides:result=overrides[name]
 else:result=trad.convert(name).translate(str.maketrans({**variants,'劍':'剣','莊':'荘','靈':'霊','溪':'渓','皋':'皐','粵':'粤','繡':'繍','瀆':'涜','恆':'恒','隱':'隠','歷':'歴','數':'数','禪':'禅','與':'与','龜':'亀','亞':'亜','叢':'叢'}))
 for old,new in {'ディズニー':'迪士尼','ターミナル':'航站楼','サーカス':'馬戯','サッカー':'足球','センター':'中心','リゾート':'休暇区','テムズタウン':'泰晤士鎮','第1':'第一','第2':'第二'}.items():result=result.replace(old,new)
 return result.replace('吳','呉').replace('靜','静').replace('步','歩')
network=json.load(open('.work/network-raw.json',encoding='utf8'))
network['lines'].extend(json.load(open('scripts/extra-lines.json',encoding='utf8')))
labels=json.load(open('.work/chinese-labels.json',encoding='utf8'))
labels.append({'name':'蟠祥路','box':[1547.1,1317.1,28.3,9]})
for label in labels:label['jp']=japanese(label['name'])
network['labels']=[{'name':x['name'],'jp':x['jp'],'box':x['box']}for x in labels]
network['version']='supplied-shanghai-svg-2'
network['viewBox']=[-220,0,4820.74,3220]
for line in network['lines']:
 if line['id']=='T1':line['note']='参考図：2018年12月。'
 if line['id']=='T2':line['note']='参考図運行区間：辰塔路〜新橋駅。'
 if line['id']=='JS':line['note']='南端三駅：原図線形上概略位置。'
 if line['id']=='MG':line['displayName']='磁浮'
 line.setdefault('displayName','空港連絡線' if line['id']=='20' else '浦江線' if line['id']=='19' else line['id']+'号線')
 for edge in line['edges']:
  # SVG clipPath ignores strokes: use a real filled corridor as the mask.
  corridor=LineString(edge['points']).buffer(6,cap_style=2,join_style=1)
  edge['mask']=' '.join(f'{x:.2f},{y:.2f}' for x,y in corridor.exterior.coords)
 for st in line['stations']:
  st['jp']=japanese(st['name']);st['romaji']=station_reading(st['jp']);st.pop('alternates',None);st.pop('matchCost',None);st.pop('offset',None)
  st['place']=st.get('place',st['name'])
  if line.get('artwork') and not st.get('sharedLabel'):
   placement=st.get('labelPlacement',{'dx':7,'dy':3,'angle':0})
   network['labels'].append({'name':st['name'],'jp':st['jp'],'box':[st['x']+placement['dx'],st['y']+placement['dy']-9,0,9],'angle':placement['angle'],'stationKey':st['place'],'extra':True,'anchor':[st['x'],st['y']]})
# Embed supplied SVG assets so the page and exports stay fully offline.
icon=ET.parse('../SZRT_Line_11_icon.svg').getroot()
ns='{http://www.w3.org/2000/svg}'
crop=ET.Element(ns+'svg',{'viewBox':'0 0 113 113','width':'113','height':'113'})
for item in icon:
 if item.get('id') in ['path20','path24','path24-7']:
  item.set('fill','#f1c6a6' if item.get('id')=='path20' else '#fff');crop.append(item)
network['assets']={'suzhou11':'data:image/svg+xml;base64,'+base64.b64encode(ET.tostring(crop)).decode(),
 'suzhouMetro':'data:image/svg+xml;base64,'+base64.b64encode(Path('../Suzhou_Metro_logo.svg').read_bytes()).decode()}
network.pop('stations',None)
unique_labels=[]
for label in network['labels']:
 if label.get('extra') and any(previous['name']==label['name'] and sum((a-b)**2 for a,b in zip(previous.get('anchor',previous['box'][:2]),label.get('anchor',label['box'][:2])))**.5<25 for previous in unique_labels):continue
 unique_labels.append(label)
network['labels']=unique_labels
Path('dist/network.json').write_text(json.dumps(network,ensure_ascii=False,indent=2),encoding='utf8')
template=Path('dist/index.template.html').read_text(encoding='utf8')
source=Path('dist/map.svg').read_text(encoding='utf8')
source=re.sub(r'<\?xml[^>]*>','',source)
template=template.replace('__MAP__',source).replace('__DATA__',json.dumps(network,ensure_ascii=False,separators=(',',':')))
Path('dist/index.html').write_text(template,encoding='utf8')
print('Built local page:',len(network['lines']),'lines,',sum(len(l['edges'])for l in network['lines']),'segments,',len(network['labels']),'Japanese labels')
