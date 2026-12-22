/* Local-only. The SVG and network are embedded; no requests or accounts. */
(() => {
 'use strict';
 const network=window.RAIL_NETWORK, lines=network.lines;
 const $=id=>document.getElementById(id), ns='http://www.w3.org/2000/svg';
 const storageKey='shanghai-rail-journal:v1';
 const allEdges=new Map(lines.flatMap(l=>l.edges.map(e=>[e.id,{...e,line:l.id}])));
 const validIds=new Set(allEdges.keys());
 const stationEntries=lines.flatMap(l=>l.stations.map(st=>({...st,line:l.id,key:st.place||st.name})));
 const places=new Map(stationEntries.map(st=>[st.key,st])),validPlaces=new Set(places.keys());
 const record=()=>({version:1,network:network.version,segments:[...ridden],stations:[...boarded],updatedAt:new Date().toISOString()});
 let ridden=new Set(), boarded=new Set(), selected=null, focusedStation=null, sort='default', toastTimer, storageAvailable=true;
 try{const saved=JSON.parse(localStorage.getItem(storageKey)||'null');if(saved?.version===1&&Array.isArray(saved.segments)){ridden=new Set(saved.segments.filter(id=>validIds.has(id)));boarded=new Set((saved.stations||[]).filter(key=>validPlaces.has(key)));}}catch{storageAvailable=false;}
 const svg=$('map-artwork').querySelector('svg');
 svg.removeAttribute('width');svg.removeAttribute('height');svg.setAttribute('aria-label','上海乗車記録地図');svg.setAttribute('role','img');
 const make=(tag,attrs={},parent)=>{const e=document.createElementNS(ns,tag);for(const [k,v]of Object.entries(attrs))e.setAttribute(k,v);if(parent)parent.append(e);return e;};
 const colorRGB=hex=>`rgb(${hex.slice(1).match(/../g).map(v=>parseInt(v,16)).join(', ')})`;
 const gray='#bfc6c3';
 const pathD=points=>points.map((p,i)=>(i?'L':'M')+p.join(',')).join(' ');
 const stats=l=>{const done=l.edges.reduce((n,e)=>n+(ridden.has(e.id)?1:0),0);return {done,total:l.edges.length,percent:l.edges.length?done/l.edges.length*100:0};};
 const percent=n=>n===100?'100':n===0?'0':n.toFixed(1);
 const badge=l=>l.short||(l.id==='19'?'PJ':l.id==='20'?'AJ':l.id);
 const light=l=>['2','3','9','10','13','15','16','19','SZ11','T1'].includes(l.id);
 function toast(message){clearTimeout(toastTimer);$('toast').textContent=message;$('toast').classList.add('visible');toastTimer=setTimeout(()=>$('toast').classList.remove('visible'),2600);}
 function save(){try{localStorage.setItem(storageKey,JSON.stringify(record()));storageAvailable=true;$('save-status').textContent='自動保存';}catch{storageAvailable=false;$('save-status').textContent='画像保存必要';toast('自動保存不可。SVG・記録保存必要。');}}
 const metro=svg.getElementById('_地铁'), airport=svg.getElementById('_城际铁路');
 const originalMetroPaths=[...metro.querySelectorAll('path')];
 const airportPath=[...airport.querySelectorAll('path')].find(e=>getComputedStyle(e).fill==='rgb(119, 119, 119)'&&e.getBBox().width>2000);
 const fills=new Map(lines.map(l=>[colorRGB(l.color),l.id]));fills.set('rgb(245, 167, 78)','MG');
 const defs=svg.querySelector('defs'), renderers=new Map();
 // Register auxiliary tracks in the same coordinates as the source map.
 svg.getElementById('_有轨电车').replaceChildren();
 const tramBase=make('g',{},svg.getElementById('_有轨电车')),tramHints=make('g',{'data-export-omit':''},svg.getElementById('_有轨电车')),tramRidden=make('g',{},svg.getElementById('_有轨电车'));
 const background=make('rect',{x:network.viewBox[0],y:network.viewBox[1],width:network.viewBox[2],height:network.viewBox[3],fill:'white'});svg.insertBefore(background,svg.getElementById('_图层_12'));
 for(const l of lines){
  const bounds=network.viewBox,cp=make('mask',{id:`visited-${l.id}`,maskUnits:'userSpaceOnUse',maskContentUnits:'userSpaceOnUse',x:bounds[0],y:bounds[1],width:bounds[2],height:bounds[3],style:'mask-type:luminance'},defs);
  const group=make('g',{mask:`url(#visited-${l.id})`,'data-color-line':l.id}),hint=make('g',{'data-selection-line':l.id,'data-export-omit':'',opacity:.24,style:'display:none;pointer-events:none'});
  let parent=metro,originals;
  if(l.artwork==='generated'){
   parent=tramRidden;const base=make('g',{'data-base-line':l.id},tramBase);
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
  if(l.id==='20'||l.artwork==='jinshan'){originals[0].after(hint,group);}else if(l.artwork==='generated'){tramHints.append(hint);tramRidden.append(group);}else{parent.append(hint,group);}
  renderers.set(l.id,{clip:cp,group,hint});
 }
 const lineLabels=[];
 for(const p of svg.getElementById('_图层_14').querySelectorAll('path,rect')){
  const original=getComputedStyle(p).fill,line=fills.get(original);
  if(line){lineLabels.push({p,line,original});p.style.fill=gray;}
 }
 const stationBackground=svg.getElementById('_车站底色');for(const p of stationBackground.children)p.style.stroke=gray;
 const airportSymbols=[...airport.querySelectorAll('rect,path')].filter(e=>getComputedStyle(e).fill==='rgb(119, 119, 119)'&&e.getBBox().width<30&&e.getBBox().height<30);airportSymbols.forEach(e=>e.style.fill=gray);
 // Replace outlined station lettering and its halo with editable Japanese text.
 svg.getElementById('_站名').remove();svg.getElementById('_图层_43').remove();
 for(const e of [...airport.children]){
  if(e.tagName==='g'&&!e.id&&!e.hasAttribute('data-color-line')&&!e.hasAttribute('data-selection-line'))e.remove();
  if(e.tagName==='path'&&getComputedStyle(e).fill==='rgb(0, 0, 0)')e.remove();
  if(e.tagName==='path'&&getComputedStyle(e).fill==='rgb(173, 173, 173)')e.remove();
 }
 const auxiliaryStations=make('g',{'aria-hidden':'true',id:'auxiliary-station-nodes'},svg),auxiliaryPoints=[];
 for(const l of lines.filter(l=>l.artwork))for(const st of l.stations){if(auxiliaryPoints.some(p=>p.name===st.name&&Math.hypot(p.x-st.x,p.y-st.y)<3))continue;auxiliaryPoints.push(st);make('circle',{cx:st.x,cy:st.y,r:2.85,fill:'white',stroke:gray,'stroke-width':1.1},auxiliaryStations);}
 const labelLayer=make('g',{'aria-hidden':'true',id:'japanese-station-names'},svg);
 for(const label of network.labels){const [x,y,w,h]=label.box;const text=make('text',{x,y:y+Math.min(h,10),'font-size':9.2,class:'jp-station',lang:'ja','data-place':label.stationKey||label.name,...(label.angle?{transform:`rotate(${label.angle} ${x} ${y+Math.min(h,10)})`}:{})},labelLayer);text.textContent=label.jp;if(label.extra){text.dataset.extra='true';text.dataset.name=label.name;}}
 // The source title and railway legends are outlined Chinese lettering too.
 // Replace only lettering; retain the original colored symbols and border.
 const legendLayer=make('g',{'aria-hidden':'true',id:'japanese-map-legends'},svg);
 const originalLegend=[...svg.getElementById('_图层_14').querySelectorAll('path,rect')];
 for(const index of [99,100,101,102,118,119,120,121,122,123,124,125,126,127,128,129,130,131,132,133,111,112,113,114,115,96,97,98,103,104,105])originalLegend[index]?.remove();
 const legend=(text,x,y,size,fill='#000',extra={})=>{const t=make('text',{x,y,'font-size':size,class:'jp-legend',lang:'ja',style:`fill:${fill};stroke-width:${size>40?12:2}`, ...extra},legendLayer);t.textContent=text;};


 legend('空港連絡線',2678,1582,10.5);
 legend('崑山市',245,728,44,'#fff',{style:'fill:#fff;stroke:none;letter-spacing:18px'});
 for(const [i,ch]of [...'嘉善県'].entries())legend(ch,76,2455+i*71,44,'#fff',{style:'fill:#fff;stroke:none'});
 const secondary=svg.getElementById('_苏州地铁');for(const p of [...secondary.querySelectorAll('path')])if(p.getBBox().width<150)p.remove();
 legend('松江路面電車',1429,2138,10,'#adadad',{style:'fill:#adadad;stroke:none'});
 legend('金山鉄道',1621,2144,12,'#adadad',{style:'fill:#adadad;stroke:none'});


 make('image',{href:network.assets.suzhouMetro,x:110,y:260,width:130,height:28},legendLayer);
 const selectionStations=make('g',{'aria-hidden':'true','data-export-omit':'',id:'selected-station-hints'},svg),stationColors=make('g',{'aria-hidden':'true'},svg), airportBadges=make('g',{'aria-hidden':'true'},svg);
 for(const [x,y]of [[1760,1230],[3980,1500]]){const g=make('g',{class:'line-terminal'},airportBadges);make('rect',{x,y,width:20,height:15,fill:gray},g);const t=make('text',{x:x+10,y:y+11,'text-anchor':'middle',fill:'white','font-family':'Arial,sans-serif','font-size':9,'font-weight':'bold'},g);t.textContent='AJ';}
 const extraBadges=make('g',{'aria-hidden':'true',id:'auxiliary-terminal-badges'},svg);
 for(const l of lines.filter(l=>l.artwork))for(const [i,st]of [l.stations[0],l.stations.at(-1)].entries()){
  const offset=l.id==='T2'?38:l.id==='MG'?44:l.id==='SZ11'?28:14,x=st.x+(i?12:-34),y=st.y+offset,g=make('g',{'data-terminal-line':l.id},extraBadges);
  if(l.id==='SZ11'){make('image',{href:network.assets.suzhou11,x,y:y+2.04,width:24.48,height:18.13,preserveAspectRatio:'none'},g);continue;}
  make('rect',{x,y,width:30,height:15,rx:1,fill:gray},g);const text=make('text',{x:x+15,y:y+11,'text-anchor':'middle','font-size':8.5,fill:'white','font-family':'Yu Gothic,Yu Gothic UI,MS Gothic,sans-serif','font-weight':'bold'},g);text.textContent=badge(l);
 }
 const boardingLayer=make('g',{'aria-hidden':'true',id:'boarding-stations'},svg);
 const hitLayer=make('g',{'aria-hidden':'true','data-export-omit':''},svg);
 function renderMap(){
  stationColors.replaceChildren();boardingLayer.replaceChildren();selectionStations.replaceChildren();
  for(const l of lines){
   const renderer=renderers.get(l.id);renderer.hint.style.display=selected?.id===l.id?'':'none';renderer.clip.replaceChildren();const done=l.edges.filter(e=>ridden.has(e.id));
   for(const e of done)make('polygon',{points:e.mask,fill:'white'},renderer.clip);
   const used=new Set(done.flatMap(e=>[e.a,e.b]));
   for(const s of l.stations.filter(s=>used.has(s.id))){if(l.id==='20')continue;make('circle',{cx:s.x,cy:s.y,r:2.85,fill:'white',stroke:l.color,'stroke-width':1.25,class:'active-station'},stationColors);}
  }
  for(const st of selected?.stations||[])make('circle',{cx:st.x,cy:st.y,r:4.4,fill:'white',stroke:selected.color,'stroke-width':2.1,opacity:.5},selectionStations);
  for(const l of lines.filter(l=>l.artwork)){const done=stats(l).done>0;extraBadges.querySelectorAll(`[data-terminal-line="${l.id}"] rect`).forEach(rect=>rect.setAttribute('fill',done?l.color:gray));extraBadges.querySelectorAll(`[data-terminal-line="${l.id}"] text`).forEach(text=>text.setAttribute('fill',done&&light(l)?'#243d2f':'white'));}
  const drawn=[];
  for(const st of stationEntries){if(!boarded.has(st.key)||drawn.some(p=>p.key===st.key&&Math.hypot(p.x-st.x,p.y-st.y)<12))continue;drawn.push(st);
   const g=make('g',{'data-boarded-place':st.key},boardingLayer);make('circle',{cx:st.x,cy:st.y,r:7.2,fill:'white',stroke:'white','stroke-width':3},g);make('circle',{cx:st.x,cy:st.y,r:6.4,fill:'white',stroke:'#111111','stroke-width':2.2},g);make('circle',{cx:st.x,cy:st.y,r:2.4,fill:'#111111'},g);
  }
  labelLayer.querySelectorAll('text').forEach(text=>text.classList.toggle('boarded',boarded.has(text.dataset.place)));
  for(const {p,line,original}of lineLabels)p.style.fill=stats(lines.find(l=>l.id===line)).done?original:gray;
  const airportDone=stats(lines[19]).done>0;for(const p of airportBadges.querySelectorAll('rect'))p.setAttribute('fill',airportDone?lines[19].color:gray);
  const usedAirport=new Set(lines[19].edges.filter(e=>ridden.has(e.id)).flatMap(e=>[e.a,e.b]));
  airportSymbols.forEach(symbol=>{const b=symbol.getBBox(),x=b.x+b.width/2,y=b.y+b.height/2;const st=lines[19].stations.reduce((best,s)=>Math.hypot(s.x-x,s.y-y)<Math.hypot(best.x-x,best.y-y)?s:best);symbol.style.fill=usedAirport.has(st.id)?lines[19].color:gray;});
 }
 let overviewClick=null;
 const history=[],redoHistory=[];
 function commit(change){const before={segments:[...ridden],stations:[...boarded]};change();if(before.segments.join()!==[...ridden].join()||before.stations.join()!==[...boarded].join()){history.push(before);redoHistory.length=0;changed();}}
 function undo(redo=false){const source=redo?redoHistory:history,target=redo?history:redoHistory;if(!source.length)return;target.push({segments:[...ridden],stations:[...boarded]});const before=source.pop();ridden=new Set(before.segments);boarded=new Set(before.stations);changed();toast(redo?'記録復元':'記録撤消');}
 function toggleEdge(id){commit(()=>ridden.add(id));toast('区間記録完了　Ctrl + Z 撤消');}
 function markStation(st){commit(()=>boarded.add(st.place||st.name));toast('使用駅記録完了　Ctrl + Z 撤消');}
 function station(line,id){return line.stations.find(s=>s.id===id);}
 function transferLines(st,line=selected){return lines.filter(l=>l.id!==line?.id&&l.stations.some(s=>(s.place||s.name)===(st.place||st.name)));}
 function fillBadge(el,l){el.style.setProperty('--badge',l.color);el.classList.toggle('light',light(l));if(l.id==='SZ11'){const im=document.createElement('img');im.src=network.assets.suzhou11;im.alt='11';el.replaceChildren(im);}else el.textContent=badge(l);el.title=l.displayName;}
 function transferBadges(st,parent){parent.replaceChildren();for(const l of transferLines(st)){const b=document.createElement('span');b.className='transfer-badge';fillBadge(b,l);b.setAttribute('aria-label',l.displayName);parent.append(b);}}
 function renderLineList(){const list=$('line-list');list.replaceChildren();const shown=[...lines];if(sort==='descending')shown.sort((a,b)=>stats(b).percent-stats(a).percent);
  for(const l of shown){const st=stats(l),button=document.createElement('button');button.className='line-row'+(selected?.id===l.id?' active':'');button.style.setProperty('--badge',l.color);button.dataset.line=l.id;button.setAttribute('aria-pressed',String(selected?.id===l.id));
   const b=document.createElement('span');b.className='route-badge'+(!/^([1-9]|1[0-8])$/.test(l.id)?' special':'');fillBadge(b,l);
   const name=document.createElement('span');name.className='route-name';name.textContent=l.displayName;const small=document.createElement('small');small.textContent=`${st.done} / ${st.total} 区間`;name.append(small);
   const p=document.createElement('span');p.className='row-percent';p.textContent=percent(st.percent)+'%';const bar=document.createElement('span');bar.className='row-progress';const fill=document.createElement('i');fill.style.width=st.percent+'%';bar.append(fill);button.append(b,name,p,bar);button.onclick=()=>{selectLine(l);pulse(l,l.stations[0]);};list.append(button);}
 }
 function renderStats(){const total=allEdges.size,ratio=ridden.size/total*100;$('total-lines').innerHTML=`${lines.filter(l=>stats(l).done>0).length}<small> / ${lines.length}</small>`;$('total-edges').innerHTML=`${ridden.size}<small> / ${total}</small>`;$('total-percent').innerHTML=`${percent(ratio)}<small>%</small>`;$('total-progress').style.width=ratio+'%';$('total-stations').innerHTML=`${boarded.size}<small> / ${places.size}</small>`;}
 function lineTrails(line){const graph=new Map(line.stations.map(s=>[s.id,[]])),used=new Set(),trails=[];for(const e of line.edges){graph.get(e.a).push(e);graph.get(e.b).push(e);}const walk=(start,first)=>{const nodes=[start],edges=[];let at=start,e=first;while(e&&!used.has(e.id)){used.add(e.id);edges.push(e);at=e.a===at?e.b:e.a;nodes.push(at);if(graph.get(at).length!==2)break;e=graph.get(at).find(x=>!used.has(x.id));}trails.push({nodes,edges,ring:nodes[0]===nodes.at(-1)});};for(const s of line.stations)if(graph.get(s.id).length!==2)for(const e of graph.get(s.id))if(!used.has(e.id))walk(s.id,e);for(const e of line.edges)if(!used.has(e.id))walk(e.a,e);return trails;}
 function renderOverview(){const strip=$('route-strip'),scroll=strip.scrollTop;$('line-overview').hidden=!selected;$('selection-empty').hidden=!!selected;strip.replaceChildren();if(!selected)return;const data=stats(selected);$('overview-count').textContent=`${selected.stations.length} 駅・${percent(data.percent)}%`;$('overview-focus').textContent=routeStart?`起点：${station(selected,routeStart.id).jp}　右撃で終点指定`:focusedStation?`${focusedStation.jp}　${boarded.has(focusedStation.place||focusedStation.name)?'使用済':'未記録'}`:`乗車 ${data.done} / ${data.total} 区間`;
  for(const [index,trail]of lineTrails(selected).entries()){const group=document.createElement('div');group.className='strip-trail';if(index||trail.ring){const t=document.createElement('div');t.className='strip-branch';t.textContent=trail.ring?'環状・一周':`分岐 ${index}　${station(selected,trail.nodes[0]).jp} 接続`;group.append(t);}for(const [i,id]of trail.nodes.entries()){const st=station(selected,id),row=document.createElement('div');row.className='strip-row'+(focusedStation?.id===id?' current':'');row.dataset.overviewStation=id;const node=document.createElement('button');node.className='strip-station'+(boarded.has(st.place||st.name)?' boarded':'');node.setAttribute('aria-label',st.jp+' 駅名標');const dot=document.createElement('i');dot.className='strip-dot';const name=document.createElement('span');name.className='station-title';name.textContent=st.jp;const transfers=document.createElement('span');transfers.className='transfer-badges';transferBadges(st,transfers);node.append(dot,name,transfers);node.onclick=()=>{const now=performance.now(),key=selected.id+':'+st.id;if(overviewClick?.key===key&&now-overviewClick.time<420){markStation(st);overviewClick=null;}else{overviewClick={key,time:now};focusStation(st,{center:true});}};node.oncontextmenu=e=>openStationMenu(e,selected,st);row.append(node);const edge=trail.edges[i];if(edge){const track=document.createElement('button');track.className='strip-edge'+(ridden.has(edge.id)?' ridden':'');track.dataset.overviewEdge=edge.id;track.setAttribute('aria-label',`${st.jp} — ${station(selected,trail.nodes[i+1]).jp}`);track.setAttribute('aria-pressed',String(ridden.has(edge.id)));track.ondblclick=()=>toggleEdge(edge.id);row.append(track);}group.append(row);}strip.append(group);}strip.scrollTop=scroll;
 }
 let signPinned=false,hoverStation=null,signTimer,signLine=null;
 function showSign(){clearTimeout(signTimer);$('station-sign-zone').classList.add('visible');$('station-sign-zone').setAttribute('aria-hidden','false');}
 function hideSign(){if(signPinned)return;$('station-sign-zone').classList.remove('visible');$('station-sign-zone').setAttribute('aria-hidden','true');}
 function focusStation(st,{center=false,pin=true}={}){focusedStation=st;hoverStation=null;signPinned=pin;renderStationSign(st,selected);showSign();renderOverview();if(center)centerStation(st);}
 function renderStationSign(st=hoverStation||focusedStation,line=selected){if(!st||!line){signPinned=false;hideSign();return;}signLine=line;const zone=$('station-sign-zone'),index=line.stations.findIndex(s=>s.id===st.id);zone.style.setProperty('--sign-line',line.color);zone.style.setProperty('--sign-ink',light(line)?'#20252b':'#fff');$('sign-kanji').textContent=st.jp;$('sign-kanji').style.fontSize=`${Math.max(20,Math.min(36,400/([...st.jp].length+.8)))}px`;$('sign-romaji').textContent=st.romaji;$('sign-code').replaceChildren();for(const value of [badge(line),String(index+1).padStart(2,'0')]){const span=document.createElement('span');span.textContent=value;$('sign-code').append(span);}
  const adjacent=line.edges.filter(e=>e.a===st.id||e.b===st.id).map(e=>station(line,e.a===st.id?e.b:e.a)),previous=adjacent.filter(s=>line.stations.indexOf(s)<index),next=adjacent.filter(s=>line.stations.indexOf(s)>index),cycle=lineTrails(line).find(t=>t.ring);
  if(cycle&&adjacent.length===2){const nodes=cycle.nodes.slice(0,-1),at=nodes.indexOf(st.id);previous.splice(0,previous.length,station(line,nodes[(at-1+nodes.length)%nodes.length]));next.splice(0,next.length,station(line,nodes[(at+1)%nodes.length]));}
  const bands=$('sign-band-art');bands.replaceChildren();const leftBranch=previous.length>1,rightBranch=next.length>1,branch=leftBranch||rightBranch;document.querySelector('.sign-route').classList.toggle('branch',branch);bands.setAttribute('viewBox',`0 0 640 ${branch?80:40}`);
  // Forked strips join at the centre; each neighbor's kanji sits inside its strip.
  const bandSide=(items,left)=>{const count=Math.max(items.length,1),rows=Array.from({length:count},(_,i)=>count===1?(branch?20:0):i*42);for(const y of rows){const center=branch?20:0,d=left?`M 0 ${y+12} L 12 ${y} L 246 ${y} L 294 ${center} L 322 ${center} L 322 ${center+24} L 288 ${center+24} L 240 ${y+24} L 12 ${y+24} Z`:`M 318 ${center} L 346 ${center} L 394 ${y} L 628 ${y} L 640 ${y+12} L 628 ${y+24} L 400 ${y+24} L 352 ${center+24} L 318 ${center+24} Z`;make('path',{d,fill:'currentColor'},bands);}};bandSide(previous,true);bandSide(next,false);
  const side=(el,items,left)=>{el.replaceChildren();el.classList.toggle('single',items.length<=1);if(!items.length){const end=document.createElement('span');end.className='sign-terminus';end.textContent='起終点';el.append(end);return;}for(const s of items){const b=document.createElement('button'),kanji=document.createElement('strong'),romaji=document.createElement('small');kanji.textContent=left?'← '+s.jp:s.jp+' →';romaji.textContent=s.romaji;b.append(kanji,romaji);b.onclick=()=>{if(selected!==line)selectLine(line);focusStation(s,{center:true});};el.append(b);}};side($('sign-previous'),previous,true);side($('sign-next'),next,false);
  $('sign-transfers').replaceChildren();for(const l of transferLines(st,line)){const b=document.createElement('span');b.className='transfer-badge';fillBadge(b,l);$('sign-transfers').append(b);}
 }
 const glowLayer=make('g',{'data-export-omit':'',id:'line-glows','pointer-events':'none'},svg),pulseLayer=make('g',{'data-export-omit':'',id:'selection-pulse','pointer-events':'none'},svg),glows=new Map();
 svg.insertBefore(glowLayer,labelLayer);
 for(const l of lines){const g=make('g',{'data-glow-line':l.id,class:'line-glow'},glowLayer);for(const e of l.edges){make('path',{d:pathD(e.points),fill:'none',stroke:l.color,'stroke-width':10,'stroke-linejoin':'round','stroke-linecap':'round'},g);}glows.set(l.id,g);}
 function highlight(lineId=null){for(const [id,g]of glows){g.classList.toggle('selected',selected?.id===id);g.classList.toggle('hovered',!selected&&lineId===id);}}
 function pulse(line,origin,clickedEdge=null){pulseLayer.replaceChildren();if(matchMedia('(prefers-reduced-motion: reduce)').matches)return;const dist=new Map(line.stations.map(s=>[s.id,Infinity])),pending=new Set(dist.keys()),pieces=[];
  if(clickedEdge){let best={distance:Infinity};let along=0;for(let i=1;i<clickedEdge.points.length;i++){const a=clickedEdge.points[i-1],b=clickedEdge.points[i],dx=b[0]-a[0],dy=b[1]-a[1],length=Math.hypot(dx,dy),t=Math.max(0,Math.min(1,((origin.x-a[0])*dx+(origin.y-a[1])*dy)/(length*length||1))),p=[a[0]+t*dx,a[1]+t*dy],distance=Math.hypot(origin.x-p[0],origin.y-p[1]);if(distance<best.distance)best={distance,i,p,along:along+t*length};along+=length;}dist.set(clickedEdge.a,best.along);dist.set(clickedEdge.b,along-best.along);pieces.push({points:[best.p,...clickedEdge.points.slice(0,best.i).reverse()],distance:0},{points:[best.p,...clickedEdge.points.slice(best.i)],distance:0});}
  else dist.set(origin.id,0);
  while(pending.size){let id=null;for(const s of pending)if(id===null||dist.get(s)<dist.get(id))id=s;pending.delete(id);for(const e of line.edges.filter(e=>e.a===id||e.b===id)){const to=e.a===id?e.b:e.a,length=e.length||polyLength(e.points);if(dist.get(to)>dist.get(id)+length)dist.set(to,dist.get(id)+length);}}
  for(const e of line.edges){if(e===clickedEdge)continue;const forward=dist.get(e.a)<=dist.get(e.b);pieces.push({points:forward?e.points:[...e.points].reverse(),distance:Math.min(dist.get(e.a),dist.get(e.b))});}
  const speed=Math.max(...dist.values())/1400||1;
  for(const piece of pieces){const length=polyLength(piece.points);if(!length)continue;const p=make('path',{d:pathD(piece.points),fill:'none',stroke:line.color,'stroke-width':5,'stroke-linecap':'round','stroke-dasharray':`16 ${length+18}`,'stroke-dashoffset':16},pulseLayer);p.style.opacity=0;const anim=p.animate([{strokeDashoffset:'16',opacity:1},{strokeDashoffset:String(-length),opacity:1}],{delay:piece.distance/speed,duration:Math.max(70,length/speed),easing:'linear',fill:'none'});anim.onfinish=()=>p.remove();}
 }
 function polyLength(points){return points.slice(1).reduce((n,p,i)=>n+Math.hypot(p[0]-points[i][0],p[1]-points[i][1]),0);}
 function renderHits(){hitLayer.replaceChildren();const ordered=selected?[...lines.filter(l=>l!==selected),selected]:lines;
  for(const l of ordered)for(const e of l.edges){const p=make('path',{d:pathD(e.points),fill:'none',stroke:'transparent','stroke-width':selected?.id===l.id?15:12,'stroke-linecap':'round',class:selected?.id===l.id?'map-segment':'map-line-hit','data-pick-line':l.id,'data-edge':e.id},hitLayer);p.addEventListener('pointerenter',()=>{if(!dragging)highlight(l.id);});p.addEventListener('pointerleave',()=>highlight());}
  for(const l of ordered)for(const st of l.stations){const p=make('circle',{cx:st.x,cy:st.y,r:8,fill:'transparent',class:'map-station-hit','data-station-id':st.id,'data-station-line':l.id},hitLayer);p.addEventListener('pointerenter',()=>{if(dragging)return;hoverStation=st;renderStationSign(st,l);showSign();highlight(l.id);});p.addEventListener('pointerleave',()=>{highlight();hoverStation=null;clearTimeout(signTimer);signTimer=setTimeout(()=>{if(signPinned&&focusedStation)renderStationSign();else hideSign();},220);});}
 }
 function changed(){save();renderMap();layoutAuxiliaryLabels();renderStats();renderLineList();renderOverview();renderStationSign();}
 function selectLine(l){lastClick=null;selected=l;focusedStation=null;hoverStation=null;signPinned=false;routeStart=null;hideSign();$('route-strip').scrollTop=0;$('station-menu').hidden=true;$('route-choice').hidden=true;pulseLayer?.replaceChildren();const color=l?.color||'#bfc6c3';document.documentElement.style.setProperty('--line',color);document.documentElement.style.setProperty('--theme',l?.color||'transparent');$('selected-badge').className='route-badge'+(l&&!/^([1-9]|1[0-8])$/.test(l.id)?' special':'');if(l)fillBadge($('selected-badge'),l);else $('selected-badge').textContent='—';$('selected-title').textContent=l?.displayName||'路線未選択';$('selected-subtitle').textContent=l?({regional:'都市間鉄道',tram:'路面電車',rail:'都市圏鉄道'}[l.category]||'都市鉄道'):'全体表示';$('line-note').textContent=l?.note||'';$('select-none').classList.toggle('active',!l);$('select-none').setAttribute('aria-pressed',String(!l));renderMap();renderStats();renderLineList();renderOverview();renderHits();highlight();}
 const originalView=network.viewBox;let view=[...originalView],dragging=false,gesture=null,pointers=new Map();const viewport=$('map-viewport');
 function applyView(){svg.setAttribute('viewBox',view.join(' '));$('zoom-label').value=Math.round(originalView[2]/view[2]*100);}
 function svgPoint(event){const p=svg.createSVGPoint();p.x=event.clientX;p.y=event.clientY;return p.matrixTransform(svg.getScreenCTM().inverse());}
 function centerStation(st){view=[st.x-view[2]/2,st.y-view[3]/2,view[2],view[3]];applyView();}
 function zoom(factor,x=view[0]+view[2]/2,y=view[1]+view[3]/2){const w=Math.min(6500,Math.max(220,view[2]*factor)),ratio=w/view[2];view=[x+(view[0]-x)*ratio,y+(view[1]-y)*ratio,w,view[3]*ratio];applyView();}
 $('zoom-label').onchange=()=>{const value=Number($('zoom-label').value);if(value>0)zoom(originalView[2]/value*100/view[2]);else applyView();};
 viewport.addEventListener('wheel',event=>{event.preventDefault();const p=svgPoint(event);zoom(Math.exp(event.deltaY*.0013),p.x,p.y);},{passive:false});
 let lastClick=null;
 viewport.addEventListener('pointerdown',event=>{if(event.pointerType==='mouse'&&event.button!==0&&event.button!==1)return;event.preventDefault();viewport.focus({preventScroll:true});closeMenus();pointers.set(event.pointerId,{x:event.clientX,y:event.clientY});viewport.setPointerCapture(event.pointerId);if(pointers.size===1)gesture={x:event.clientX,y:event.clientY,view:[...view],target:event.target,moved:false,button:event.button,selectedAtDown:selected?.id};else if(pointers.size===2){const[a,b]=[...pointers.values()];gesture={pinch:true,distance:Math.hypot(a.x-b.x,a.y-b.y),view:[...view]};}});
 viewport.addEventListener('pointermove',event=>{if(!pointers.has(event.pointerId)||!gesture)return;pointers.set(event.pointerId,{x:event.clientX,y:event.clientY});if(gesture.pinch&&pointers.size===2){const[a,b]=[...pointers.values()];view=[...gesture.view];zoom(gesture.distance/Math.max(Math.hypot(a.x-b.x,a.y-b.y),1));dragging=true;return;}if(pointers.size!==1||gesture.pinch)return;const dx=event.clientX-gesture.x,dy=event.clientY-gesture.y;if(Math.hypot(dx,dy)>4){gesture.moved=true;dragging=true;lastClick=null;viewport.classList.add('dragging');hideSign();}if(!gesture.moved)return;const matrix=svg.getScreenCTM();view=[gesture.view[0]-dx/matrix.a,gesture.view[1]-dy/matrix.d,gesture.view[2],gesture.view[3]];applyView();});
 function mapClick(g,event){const target=g.target,lineId=target.getAttribute?.('data-station-line')||target.getAttribute?.('data-pick-line'),stationId=target.getAttribute?.('data-station-id'),edgeId=target.getAttribute?.('data-edge'),key=stationId?`s:${lineId}:${stationId}`:edgeId?`e:${edgeId}`:'blank',now=performance.now();const double=lastClick&&lastClick.key===key&&now-lastClick.time<420&&Math.hypot(event.clientX-lastClick.x,event.clientY-lastClick.y)<7,alreadySelected=double?lastClick.selected===lineId:g.selectedAtDown===lineId;
  if(!lineId){if(double)selectLine(null);lastClick={key,time:now,x:event.clientX,y:event.clientY};return;}
  const l=lines.find(l=>l.id===lineId),st=stationId?station(l,stationId):null,edge=edgeId?allEdges.get(edgeId):null;if(selected!==l)selectLine(l);
  if(double&&alreadySelected){if(st)markStation(st);else if(edge)toggleEdge(edge.id);lastClick=null;return;}
  if(st)focusStation(st);pulse(l,st||svgPoint(event),edge?l.edges.find(e=>e.id===edge.id):null);lastClick={key,time:now,x:event.clientX,y:event.clientY,selected:g.selectedAtDown};
 }
 function endPointer(event){if(!pointers.has(event.pointerId))return;const g=gesture;pointers.delete(event.pointerId);if(!pointers.size){gesture=null;dragging=false;viewport.classList.remove('dragging');if(event.type==='pointerup'&&g&&!g.moved&&!g.pinch&&g.button!==1)mapClick(g,event);}else if(pointers.size===1){const a=[...pointers.values()][0];gesture={x:a.x,y:a.y,view:[...view],moved:true,target:null};}}
 viewport.addEventListener('pointerup',endPointer);viewport.addEventListener('pointercancel',endPointer);viewport.addEventListener('auxclick',e=>{if(e.button===1)e.preventDefault();});
 viewport.addEventListener('contextmenu',e=>{const id=e.target.getAttribute?.('data-station-id'),lineId=e.target.getAttribute?.('data-station-line');if(id){const l=lines.find(l=>l.id===lineId);openStationMenu(e,l,station(l,id));}});
 let menuStation=null,routeStart=null;
 function closeMenus(){$('station-menu').hidden=true;}
 function openStationMenu(event,line,st){event.preventDefault();event.stopPropagation();if(selected!==line)selectLine(line);focusStation(st);menuStation={line,st};$('menu-station').textContent=st.jp;$('station-menu').hidden=false;$('station-menu').style.left=Math.max(8,Math.min(event.clientX,innerWidth-210))+'px';$('station-menu').style.top=Math.max(8,Math.min(event.clientY,innerHeight-140))+'px';}
 function findPaths(line,from,to){if(from===to)return[];const graph=new Map(line.stations.map(s=>[s.id,[]]));for(const e of line.edges){graph.get(e.a).push({to:e.b,id:e.id});graph.get(e.b).push({to:e.a,id:e.id});}const paths=[];function visit(at,seen,path){if(at===to){paths.push(path);return;}for(const next of graph.get(at))if(!seen.has(next.to)){const s=new Set(seen);s.add(next.to);visit(next.to,s,[...path,next.id]);}}visit(from,new Set([from]),[]);return paths.sort((a,b)=>a.length-b.length);}
 function recordPath(path){commit(()=>path.forEach(id=>ridden.add(id)));$('route-choice').hidden=true;toast(`${path.length} 区間記録完了　Ctrl + Z 撤消`);}
 $('set-start').onclick=()=>{routeStart={line:menuStation.line.id,id:menuStation.st.id};closeMenus();renderOverview();selectionStations.querySelectorAll('.route-origin').forEach(e=>e.remove());make('circle',{cx:menuStation.st.x,cy:menuStation.st.y,r:9,class:'route-origin'},selectionStations);toast('起点指定完了　右撃で終点指定');};
 $('set-end').onclick=()=>{closeMenus();if(!routeStart||routeStart.line!==selected.id){toast('先に起点指定');return;}const paths=findPaths(selected,routeStart.id,menuStation.st.id);if(!paths.length){toast('異なる終点選択');return;}if(paths.length===1)recordPath(paths[0]);else{$('route-options').replaceChildren();for(const path of paths){const e=allEdges.get(path[0]),next=e.a===routeStart.id?e.b:e.a,b=document.createElement('button');b.textContent=`${station(selected,next).jp} 経由 · ${path.length} 区間`;b.onclick=()=>recordPath(path);$('route-options').append(b);}$('route-choice').hidden=false;}};
 $('cancel-route').onclick=()=>$('route-choice').hidden=true;
 document.addEventListener('pointerdown',e=>{if(!e.target.closest('#station-menu'))closeMenus();});
 document.addEventListener('keydown',e=>{const editing=e.target.closest('input,textarea,select,[contenteditable=true]');if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='z'&&!editing){e.preventDefault();undo(e.shiftKey);return;}if(e.key==='Tab')document.body.classList.add('keyboard-mode');if(e.key==='Escape'){closeMenus();$('route-choice').hidden=true;selectLine(null);document.querySelectorAll('.dock-zone.open').forEach(z=>z.classList.remove('open'));return;}if(!editing&&['ArrowLeft','ArrowRight'].includes(e.key)&&$('station-sign-zone').classList.contains('visible')){e.preventDefault();if(signLine&&signLine!==selected){const l=signLine,st=hoverStation||focusedStation;selectLine(l);focusStation(st);}const st=hoverStation||focusedStation;if(!st||!selected)return;const ids=selected.edges.filter(x=>x.a===st.id||x.b===st.id).map(x=>x.a===st.id?x.b:x.a);const i=selected.stations.indexOf(st);const side=ids.map(id=>station(selected,id)).filter(s=>e.key==='ArrowLeft'?selected.stations.indexOf(s)<i:selected.stations.indexOf(s)>i);let next=side[0];if(selected.id==='4'){const t=lineTrails(selected).find(t=>t.ring),nodes=t.nodes.slice(0,-1),at=nodes.indexOf(st.id);next=station(selected,nodes[(at+(e.key==='ArrowLeft'?-1:1)+nodes.length)%nodes.length]);}if(next)focusStation(next,{center:true});}});
 document.addEventListener('pointerdown',()=>document.body.classList.remove('keyboard-mode'));
 document.querySelectorAll('[data-toggle-dock]').forEach(b=>b.onclick=()=>{const zone=b.closest('.dock-zone'),open=zone.classList.toggle('open');b.setAttribute('aria-expanded',String(open));});
 document.querySelectorAll('[data-sort]').forEach(b=>b.onclick=()=>{sort=b.dataset.sort;document.querySelectorAll('[data-sort]').forEach(x=>{x.classList.toggle('active',x===b);x.setAttribute('aria-pressed',String(x===b));});renderLineList();});
 $('select-none').onclick=()=>selectLine(null);$('close-sign').onclick=()=>{focusedStation=null;hoverStation=null;signPinned=false;hideSign();renderOverview();};$('station-sign-zone').addEventListener('pointerenter',()=>clearTimeout(signTimer));$('station-sign-zone').addEventListener('pointerleave',()=>{if(!signPinned)hideSign();});

 // Export the complete map, independent of the current pan and zoom.
 function mapDocument(){
  const copy=svg.cloneNode(true);copy.setAttribute('xmlns',ns);copy.setAttribute('width',String(Math.ceil(originalView[2])));copy.setAttribute('height',String(Math.ceil(originalView[3])));copy.setAttribute('viewBox',originalView.join(' '));
  copy.querySelectorAll('[data-export-omit]').forEach(e=>e.remove());
  const style=make('style',{},copy.querySelector('defs'));style.textContent='.jp-station,.jp-legend{font-family:"Yu Gothic","Yu Gothic UI","MS Gothic",sans-serif;fill:#26342c;stroke:#fff;stroke-width:2;paint-order:stroke;stroke-linejoin:round;font-weight:500}.jp-station.boarded{font-weight:700;fill:#111}';
  const metadata=make('metadata',{id:'rail-record'},copy);metadata.textContent=JSON.stringify(record());
  return new XMLSerializer().serializeToString(copy);
 }
 function download(blob,extension){const url=URL.createObjectURL(blob),a=document.createElement('a');a.href=url;a.download=`上海乗車地図-${new Date().toISOString().slice(0,10)}.${extension}`;a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);}
 $('export-svg').onclick=()=>{download(new Blob([mapDocument()],{type:'image/svg+xml;charset=utf-8'}),'svg');toast('染色地図 SVG 保存完了');};
 $('export-png').onclick=async()=>{
  const button=$('export-png');button.disabled=true;button.setAttribute('aria-busy','true');let url;
  try{await document.fonts.ready;url=URL.createObjectURL(new Blob([mapDocument()],{type:'image/svg+xml;charset=utf-8'}));const image=new Image();image.src=url;await image.decode();const canvas=document.createElement('canvas');canvas.width=Math.ceil(originalView[2]);canvas.height=Math.ceil(originalView[3]);const context=canvas.getContext('2d');context.fillStyle='white';context.fillRect(0,0,canvas.width,canvas.height);context.drawImage(image,0,0,canvas.width,canvas.height);const blob=await new Promise(resolve=>canvas.toBlob(resolve,'image/png'));if(!blob)throw Error('PNG encoding failed');download(blob,'png');toast('染色地図 PNG 保存完了');}catch{toast('PNG 作成失敗。SVG 保存可能。');}finally{if(url)URL.revokeObjectURL(url);button.disabled=false;button.removeAttribute('aria-busy');}
 };
 $('backup-data').onclick=()=>{download(new Blob([JSON.stringify(record(),null,2)],{type:'application/json'}),'json');toast('乗車記録保存完了');};
 $('import').onclick=()=>$('import-file').click();$('import-file').onchange=async event=>{const file=event.target.files[0];if(!file)return;try{const content=await file.text();const data=content.trimStart().startsWith('<')?JSON.parse(new DOMParser().parseFromString(content,'image/svg+xml').getElementById('rail-record')?.textContent||'null'):JSON.parse(content);if(data?.version!==1||!Array.isArray(data.segments)||!data.segments.every(id=>typeof id==='string'&&validIds.has(id))||(data.stations!==undefined&&(!Array.isArray(data.stations)||!data.stations.every(key=>typeof key==='string'&&validPlaces.has(key)))))throw Error();commit(()=>{ridden=new Set(data.segments);boarded=new Set(data.stations||[]);});toast(`${ridden.size} 区間・乗降 ${boarded.size} 駅読込完了`);}catch{toast('読込失敗。本地図保存済 SVG・JSON 対応。');}finally{event.target.value='';}};

 // Only auxiliary labels move; all Shanghai station and river geometry is retained.
 function layoutAuxiliaryLabels(){svg.getElementById('label-leaders')?.remove();const all=[...labelLayer.querySelectorAll('text')],extras=all.filter(t=>t.dataset.extra),fixed=all.filter(t=>!t.dataset.extra),occupied=fixed.map(t=>t.getBBox());const leaders=make('g',{'aria-hidden':'true',id:'label-leaders','pointer-events':'none'},svg);svg.insertBefore(leaders,labelLayer);
  const intersects=(a,b,p=3)=>a.x<b.x+b.width+p&&a.x+a.width+p>b.x&&a.y<b.y+b.height+p&&a.y+a.height+p>b.y;
  const bound=network.viewBox;
  for(const [i,t]of extras.entries()){const st=stationEntries.find(s=>s.name===t.dataset.name);if(!st)continue;t.removeAttribute('transform');t.setAttribute('text-anchor','middle');t.setAttribute('x',st.x);let result=null;
   for(let tier=0;tier<22&&!result;tier++)for(const direction of i%2? [1,-1]:[-1,1]){const y=st.y+direction*(15+tier*15),b={x:st.x-t.getBBox().width/2,y:y-9,width:t.getBBox().width,height:10};if(b.x<bound[0]+5||b.x+b.width>bound[0]+bound[2]-5||b.y<5)continue;if(occupied.some(o=>intersects(b,o)))continue;if(stationEntries.some(s=>intersects(b,{x:s.x-5,y:s.y-5,width:10,height:10},1)))continue;result={y,b};break;}
   if(result){t.setAttribute('y',result.y);occupied.push(result.b);if(Math.abs(result.y-st.y)>26)make('path',{d:`M${st.x},${st.y} L${st.x},${result.y+(result.y<st.y?3:-12)}`,fill:'none',stroke:'#a8afb9','stroke-width':.6},leaders);}
  }
 }
 renderMap();selectLine(null);applyView();layoutAuxiliaryLabels();$('map-loading').remove();if(!storageAvailable)$('save-status').textContent='画像保存必要';
})();
