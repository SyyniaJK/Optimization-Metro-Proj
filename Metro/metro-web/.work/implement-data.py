from pathlib import Path
import json, math, base64, xml.etree.ElementTree as ET
root=Path('metro-web')
p=root/'scripts/extra-lines.json'; extra=json.loads(p.read_text(encoding='utf8'))
for l in extra:
 if l['id']=='SZ11': l['short']='11'
 for i,s in enumerate(l['stations']):
  if l['id'] in ['SZ11','T1','T2']: s['labelPlacement']={'dx':0,'dy':-14 if i%2==0 else 21,'angle':0}
t=next(l for l in extra if l['id']=='T2')
if not any(s['name']=='松江大学城' for s in t['stations']):
 s={'id':'T2-S32','name':'松江大学城','x':1297.75,'y':2000.0,'sharedLabel':True}
 t['stations'].insert(16,s); a=next(s for s in t['stations'] if s['name']=='广富林路谷阳北路')
 points=[[a['x'],a['y']],[1297.75,1984],[s['x'],s['y']]]
 t['edges'].append({'id':'T2-T2-S16-T2-S32','a':a['id'],'b':s['id'],'points':points,'length':sum(math.dist(a,b) for a,b in zip(points,points[1:]))})
p.write_text(json.dumps(extra,ensure_ascii=False,indent=2),encoding='utf8')
p=root/'scripts/build.py'; text=p.read_text(encoding='utf8'); text=text.replace('import json,re,sys','import json,re,sys,base64,xml.etree.ElementTree as ET')
insert='''# Embed supplied SVG assets so the page and exports stay fully offline.
icon=ET.parse('../SZRT_Line_11_icon.svg').getroot()
ns='{http://www.w3.org/2000/svg}'
crop=ET.Element(ns+'svg',{'viewBox':'0 0 113 113','width':'113','height':'113'})
for item in icon:
 if item.get('id') in ['path20','path24','path24-7']:
  item.set('fill','#f1c6a6' if item.get('id')=='path20' else '#fff');crop.append(item)
network['assets']={'suzhou11':'data:image/svg+xml;base64,'+base64.b64encode(ET.tostring(crop)).decode(),
 'suzhouMetro':'data:image/svg+xml;base64,'+base64.b64encode(Path('../Suzhou_Metro_logo.svg').read_bytes()).decode()}
'''
text=text.replace("network.pop('stations',None)",insert+"network.pop('stations',None)")
p.write_text(text,encoding='utf8')
# Also preserve the requested station/layout on source regeneration.
p=root/'scripts/build-extensions.py';text=p.read_text(encoding='utf8');text=text.replace("'short':'蘇11'","'short':'11'")
text=text.replace("Path('scripts/extra-lines.json').write_text",'''for line in extra:
 if line['id'] in ['SZ11','T1','T2']:
  for i,st in enumerate(line['stations']):st['labelPlacement']={'dx':0,'dy':-14 if i%2==0 else 21,'angle':0}
 if line['id']=='T2':
  campus=next(s for l in original['lines'] if l['id']=='9' for s in l['stations'] if s['name']=='松江大学城')
  st=station('T2-S32','松江大学城',(campus['x'],campus['y']),sharedLabel=True)
  line['stations'].insert(16,st);a=next(s for s in line['stations'] if s['name']=='广富林路谷阳北路')
  points=[[a['x'],a['y']],[st['x'],1984],[st['x'],st['y']]]
  line['edges'].append({'id':'T2-T2-S16-T2-S32','a':a['id'],'b':st['id'],'points':points,'length':sum(math.dist(a,b)for a,b in zip(points,points[1:]))})
Path('scripts/extra-lines.json').write_text''')
p.write_text(text,encoding='utf8')
