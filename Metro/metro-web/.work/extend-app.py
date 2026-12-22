from pathlib import Path
p=Path('dist/app.js');s=p.read_text(encoding='utf8')
s=s.replace("const validIds=new Set(allEdges.keys());", """const validIds=new Set(allEdges.keys());
 const stationEntries=lines.flatMap(l=>l.stations.map(st=>({...st,line:l.id,key:st.place||st.name})));
 const places=new Map(stationEntries.map(st=>[st.key,st])),validPlaces=new Set(places.keys());
 const record=()=>({version:1,network:network.version,segments:[...ridden],stations:[...boarded],updatedAt:new Date().toISOString()});""")
s=s.replace("let ridden=new Set(), selected=lines[0],", "let ridden=new Set(), boarded=new Set(), selected=null, mode='ride', nextEndpoint='start',")
s=s.replace("ridden=new Set(saved.segments.filter(id=>validIds.has(id)));", "{ridden=new Set(saved.segments.filter(id=>validIds.has(id)));boarded=new Set((saved.stations||[]).filter(key=>validPlaces.has(key)));}")
s=s.replace("JSON.stringify({version:1,segments:[...ridden],updatedAt:new Date().toISOString()})", "JSON.stringify(record())")
s=s.replace("const badge=l=>l.id==='19'?'PJ':l.id==='20'?'AJ':l.id;", "const badge=l=>l.short||(l.id==='19'?'PJ':l.id==='20'?'AJ':l.id);")
s=s.replace("const fills=new Map(lines.map(l=>[colorRGB(l.color),l.id]));", "const fills=new Map(lines.map(l=>[colorRGB(l.color),l.id]));fills.set('rgb(245, 167, 78)','MG');")
start=s.index(' for(const l of lines){');end=s.index(' const lineLabels=[];',start)
s=s[:start]+''' // Register auxiliary tracks in the same coordinates as the source map.
 svg.getElementById('_有轨电车').replaceChildren();
 for(const l of lines){
  const bounds=network.viewBox,cp=make('mask',{id:`visited-${l.id}`,maskUnits:'userSpaceOnUse',maskContentUnits:'userSpaceOnUse',x:bounds[0],y:bounds[1],width:bounds[2],height:bounds[3],style:'mask-type:luminance'},defs);
  const group=make('g',{mask:`url(#visited-${l.id})`,'data-color-line':l.id}),hint=make('g',{'data-selection-line':l.id,'data-export-omit':'',opacity:.24,style:'display:none;pointer-events:none'});
  let parent=metro,originals;
  if(l.artwork==='generated'){
   parent=svg.getElementById('_有轨电车');const base=make('g',{'data-base-line':l.id},parent);
   originals=l.edges.map(e=>make('path',{d:pathD(e.points),fill:'none',stroke:gray,'stroke-width':2.5,'stroke-linecap':'round','stroke-linejoin':'round'},base));
  }else if(l.artwork==='suzhou'){parent=svg.getElementById('_苏州地铁');originals=[...parent.querySelectorAll('path')].filter(p=>p.getBBox().width>150);}
  else if(l.artwork==='jinshan'){parent=svg.getElementById('_金山');originals=[parent.querySelector('path')];}
  else if(l.artwork==='maglev'){parent=svg.getElementById('_磁浮');originals=[...parent.querySelectorAll('path')];}
  else originals=l.id==='20'?[airportPath]:originalMetroPaths.filter(p=>getComputedStyle(p).fill===colorRGB(l.color));
  for(const path of originals){if(!path)continue;const clone=path.cloneNode(true);clone.removeAttribute('class');
   if(l.artwork==='generated'||l.artwork==='maglev'){const stroke=l.artwork==='maglev'?getComputedStyle(path).stroke:l.color;clone.setAttribute('fill','none');clone.setAttribute('stroke',stroke);clone.setAttribute('stroke-width',l.artwork==='maglev'?getComputedStyle(path).strokeWidth:2.5);path.style.stroke=gray;}
   else{clone.setAttribute('fill',l.color);path.style.fill=gray;}
   clone.removeAttribute('style');group.append(clone);hint.append(clone.cloneNode(true));
  }
  if(l.id==='20'){airportPath.after(hint,group);}else{parent.append(hint,group);}
  renderers.set(l.id,{clip:cp,group,hint});
 }
''' +s[end:]
s=s.replace("'font-size':9.2,class:'jp-station',lang:'ja'", "'font-size':9.2,class:'jp-station',lang:'ja','data-place':label.stationKey||label.name,...(label.angle?{transform:`rotate(${label.angle} ${x} ${y+Math.min(h,10)})`}:{})")
s=s.replace("legend('昆山市'", "legend('崑山市'")
s=s.replace("legend('11号線',400,367,12,'#adadad',{style:'fill:#adadad;stroke:none'});", "legend('11号線',400,367,12,'#adadad',{style:'fill:#adadad;stroke:none'});")
s=s.replace("const stationColors=make('g',{'aria-hidden':'true'},svg)", "const selectionStations=make('g',{'aria-hidden':'true','data-export-omit':'',id:'selected-station-hints'},svg),stationColors=make('g',{'aria-hidden':'true'},svg)")
insert=s.index(" const previewLayer=")
s=s[:insert]+''' const extraBadges=make('g',{'aria-hidden':'true',id:'auxiliary-terminal-badges'},svg);
 for(const l of lines.filter(l=>l.artwork))for(const [i,st]of [l.stations[0],l.stations.at(-1)].entries()){
  const offset=l.id==='T2'?30:14,x=st.x+(i?12:-34),y=st.y+offset,g=make('g',{'data-terminal-line':l.id},extraBadges);
  make('rect',{x,y,width:30,height:15,rx:1,fill:gray},g);const text=make('text',{x:x+15,y:y+11,'text-anchor':'middle','font-size':8.5,fill:'white','font-family':'Yu Gothic,Yu Gothic UI,MS Gothic,sans-serif','font-weight':'bold'},g);text.textContent=badge(l);
 }
 const boardingLayer=make('g',{'aria-hidden':'true',id:'boarding-stations'},svg);
''' +s[insert:]
s=s.replace('  stationColors.replaceChildren();','  stationColors.replaceChildren();boardingLayer.replaceChildren();selectionStations.replaceChildren();')
s=s.replace("const renderer=renderers.get(l.id);renderer.clip.replaceChildren();", "const renderer=renderers.get(l.id);renderer.hint.style.display=selected?.id===l.id?'':'none';renderer.clip.replaceChildren();")
insert=s.index("  for(const {p,line,original}of lineLabels)")
s=s[:insert]+'''  for(const st of selected?.stations||[])make('circle',{cx:st.x,cy:st.y,r:4.4,fill:'white',stroke:selected.color,'stroke-width':2.1,opacity:.5},selectionStations);
  for(const l of lines.filter(l=>l.artwork))extraBadges.querySelectorAll(`[data-terminal-line="${l.id}"] rect`).forEach(rect=>rect.setAttribute('fill',stats(l).done?l.color:gray));
  const drawn=[];
  for(const st of stationEntries){if(!boarded.has(st.key)||drawn.some(p=>p.key===st.key&&Math.hypot(p.x-st.x,p.y-st.y)<12))continue;drawn.push(st);
   const g=make('g',{'data-boarded-place':st.key},boardingLayer);make('circle',{cx:st.x,cy:st.y,r:7.2,fill:'white',stroke:'white','stroke-width':3},g);make('circle',{cx:st.x,cy:st.y,r:6.4,fill:'white',stroke:'#087447','stroke-width':2.2},g);make('circle',{cx:st.x,cy:st.y,r:2.4,fill:'#087447'},g);
  }
  labelLayer.querySelectorAll('text').forEach(text=>text.classList.toggle('boarded',boarded.has(text.dataset.place)));
''' +s[insert:]
s=s.replace("const shown=filter==='ridden'", "const shown=filter==='ridden'")
s=s.replace('selected.id===l.id','selected?.id===l.id')
s=s.replace("if(l.id==='20'){", "if(l.id==='20'){")
s=s.replace("cat.textContent='空港アクセス'", "cat.textContent='市域鉄道・周辺路線'")
s=s.replace("(Number(l.id)>18?' special':'')", "(!/^([1-9]|1[0-8])$/.test(l.id)?' special':'')")
start=s.index('  const st=stats(selected);');end=s.index(' function station(',start)
s=s[:start]+'''  $('total-stations').innerHTML=`${boarded.size}<small> / ${places.size}</small>`;
  const st=selected?stats(selected):{done:0,total:0,percent:0};$('line-percent').innerHTML=`${percent(st.percent)}<small>%</small>`;$('line-count').textContent=`${st.done} / ${st.total} 区間`;$('segment-tally').textContent=`${st.done} / ${st.total}`;$('line-progress').style.width=st.percent+'%';
  const listed=selected?new Set(selected.stations.map(st=>st.place||st.name)):validPlaces;const count=[...listed].filter(key=>boarded.has(key)).length;$('station-tally').textContent=`${count} / ${listed.size} 駅`;
 }
''' +s[end:]
s=s.replace('for(const e of selected.edges){const label=', 'for(const e of selected?.edges||[]){const label=')
start=s.index(' function renderHits()');end=s.index(' function findPaths(',start)
s=s[:start]+''' function attachTip(element,message){element.addEventListener('pointermove',event=>{if(dragging)return;const rect=$('map-viewport').getBoundingClientRect(),tip=$('map-tooltip');tip.textContent=message();tip.hidden=false;tip.style.left=Math.max(8,Math.min(event.clientX-rect.left+12,rect.width-290))+'px';tip.style.top=Math.max(8,Math.min(event.clientY-rect.top+15,rect.height-70))+'px';});element.addEventListener('pointerleave',()=>$('map-tooltip').hidden=true);}
 function renderHits(){
  hitLayer.replaceChildren();
  if(mode==='ride')for(const l of lines)if(l.id!==selected?.id)for(const e of l.edges){const path=make('path',{d:pathD(e.points),fill:'none',stroke:'transparent','stroke-width':12,class:'map-line-hit','data-pick-line':l.id},hitLayer);attachTip(path,()=>`${l.displayName}・クリックで選択`);}
  if(mode==='ride')for(const e of selected?.edges||[]){const path=make('path',{d:pathD(e.points),fill:'none',stroke:'transparent','stroke-width':15,'stroke-linecap':'round',class:'map-segment','data-edge':e.id},hitLayer);attachTip(path,()=>`${station(selected,e.a).jp} — ${station(selected,e.b).jp}・${ridden.has(e.id)?'乗車済み・クリックで解除':'未乗車・クリックで記録'}`);}
  const nodes=mode==='station'?(selected?selected.stations:stationEntries):(selected?.stations||[]);
  for(const st of nodes){const key=st.place||st.name,path=make('circle',{cx:st.x,cy:st.y,r:8,fill:'transparent',class:'map-station-hit',...(mode==='station'?{'data-boarding-key':key}:{'data-station-id':st.id})},hitLayer);attachTip(path,()=>`${st.jp}・${mode==='station'?(boarded.has(key)?'乗降済み・クリックで解除':'クリックで乗降駅に記録'):'クリックで出発駅・到着駅を選択'}`);}
 }
 function renderBoardingList(){
  const list=$('boarding-list'),query=$('station-search').value.trim().toLocaleLowerCase('ja');list.replaceChildren();
  const keys=selected?[...new Set(selected.stations.map(st=>st.place||st.name))]:[...validPlaces];
  for(const key of keys){const st=places.get(key);if(query&&!`${st.jp} ${st.name} ${key}`.toLocaleLowerCase('ja').includes(query))continue;const label=document.createElement('label');label.className='boarding-row';const input=document.createElement('input');input.type='checkbox';input.checked=boarded.has(key);input.dataset.place=key;input.onchange=()=>{if(input.checked)boarded.add(key);else boarded.delete(key);changed();};const text=document.createElement('span');text.textContent=st.jp;label.append(input,text);list.append(label);}
  if(!list.childElementCount){const empty=document.createElement('p');empty.className='empty-list';empty.textContent='該当する駅がありません。';list.append(empty);}
 }
 function setMode(value){mode=value;document.querySelectorAll('[data-mode]').forEach(button=>{button.classList.toggle('active',button.dataset.mode===mode);button.setAttribute('aria-pressed',String(button.dataset.mode===mode));});$('boarding-section').hidden=mode!=='station';$('ride-details').hidden=mode!=='ride'||!selected;$('selection-empty').hidden=mode!=='ride'||!!selected;$('mode-hint').textContent=mode==='station'?'駅をクリックして、乗降済みの印を付けます。':'駅をクリックして出発駅・到着駅を選びます。';previewLayer.replaceChildren();if(mode==='ride'&&selected)renderPathPreview();renderHits();renderBoardingList();}
''' +s[end:]
s=s.replace("if(from===to)return [];", "if(!selected||from===to)return [];")
s=s.replace("function updatePath(){\n  choices=", "function updatePath(){\n  choices=")
s=s.replace("for(const id of path)make('path'", "if(mode==='ride')for(const id of path)make('path'")
s=s.replace("renderSegments();renderPathPreview();}", "renderSegments();renderPathPreview();renderBoardingList();}")
start=s.index(' function selectLine(l){');end=s.index(' // A viewBox',start)
s=s[:start]+''' function selectLine(l){
  selected=l;nextEndpoint='start';$('map-tooltip').hidden=true;$('station-search').value='';const color=l?.color||'#bfc6c3';document.documentElement.style.setProperty('--line',color);document.querySelector('.record-panel').style.setProperty('--line',color);
  $('selected-badge').textContent=l?badge(l):'—';$('selected-badge').className='route-badge'+(l&&light(l)?' light':'')+(l&&!/^([1-9]|1[0-8])$/.test(l.id)?' special':'');$('selected-title').textContent=l?.displayName||'路線未選択';$('selected-subtitle').textContent=l?(l.category?l.category.toUpperCase():l.id==='20'?'AIRPORT LINK':l.id==='19'?'PUJIANG LINE':`LINE ${l.id.padStart(2,'0')}`):'MAP VIEW';
  $('line-note').textContent=l?.note||'';$('select-none').classList.toggle('active',!l);$('select-none').setAttribute('aria-pressed',String(!l));$('focus-line').disabled=!l;
  for(const id of ['start-station','end-station']){$(id).replaceChildren();for(const st of l?.stations||[]){const option=document.createElement('option');option.value=st.id;option.textContent=st.jp;$(id).append(option);}}
  if(l)$('end-station').selectedIndex=Math.min(1,l.stations.length-1);$('path-choice').value='0';renderMap();renderStats();renderLineList();renderSegments();updatePath();setMode(mode);
 }
''' +s[end:]
s=s.replace('const originalView=[0,0,4600.74,2843.75]', 'const originalView=network.viewBox')
s=s.replace("const edge=g.target.getAttribute?.('data-edge');if(edge)", """const key=g.target.getAttribute?.('data-boarding-key'),stationId=g.target.getAttribute?.('data-station-id'),lineId=g.target.getAttribute?.('data-pick-line');
   if(key){if(boarded.has(key))boarded.delete(key);else boarded.add(key);changed();toast(boarded.has(key)?'乗降駅として記録しました':'乗降駅の印を解除しました');}
   else if(stationId&&selected){$(nextEndpoint==='start'?'start-station':'end-station').value=stationId;nextEndpoint=nextEndpoint==='start'?'end':'start';updatePath();toast(nextEndpoint==='end'?'到着駅をクリックしてください':'区間を確認して「乗車済みにする」で記録します');}
   else if(lineId)selectLine(lines.find(l=>l.id===lineId));
   const edge=g.target.getAttribute?.('data-edge');if(edge)""")
s=s.replace("$('focus-line').onclick=()=>{const pts=selected.stations;", "$('focus-line').onclick=()=>{if(!selected)return;const pts=selected.stations;")
s=s.replace("$('mark-line').onclick=()=>{selected.edges", "$('mark-line').onclick=()=>{if(!selected)return;selected.edges")
s=s.replace("$('clear-line').onclick=()=>{if(!stats(selected).done)", "$('clear-line').onclick=()=>{if(!selected)return;if(!stats(selected).done)")
s=s.replace("if($('confirm-dialog').returnValue==='clear'){selected.edges", "if($('confirm-dialog').returnValue==='clear'&&selected){selected.edges")
s=s.replace(" const record=()=>({version:1,network:network.version,segments:[...ridden],updatedAt:new Date().toISOString()});\n",'')
s=s.replace("copy.setAttribute('width','4601');copy.setAttribute('height','2844');", "copy.setAttribute('width',String(Math.ceil(originalView[2])));copy.setAttribute('height',String(Math.ceil(originalView[3])));")
s=s.replace("font-weight:500}';", "font-weight:500}.jp-station.boarded{font-weight:700;fill:#07543c}';")
s=s.replace("canvas.width=4601;canvas.height=2844;", "canvas.width=Math.ceil(originalView[2]);canvas.height=Math.ceil(originalView[3]);")
s=s.replace("!data.segments.every(id=>typeof id==='string'&&validIds.has(id)))", "!data.segments.every(id=>typeof id==='string'&&validIds.has(id))||(data.stations!==undefined&&(!Array.isArray(data.stations)||!data.stations.every(key=>typeof key==='string'&&validPlaces.has(key)))))")
s=s.replace("ridden=new Set(data.segments);changed();toast(`${ridden.size} 区間を読み込みました`)", "ridden=new Set(data.segments);boarded=new Set(data.stations||[]);changed();toast(`${ridden.size} 区間・乗降 ${boarded.size} 駅を読み込みました`)")
s=s.replace(" renderMap();selectLine(selected);applyView();", " $('select-none').onclick=()=>selectLine(null);$('station-search').oninput=renderBoardingList;document.querySelectorAll('[data-mode]').forEach(button=>button.onclick=()=>setMode(button.dataset.mode));\n renderMap();selectLine(selected);applyView();")
p.write_text(s,encoding='utf8')
