from pathlib import Path
p=Path('metro-web/dist/app.js');old=p.read_text(encoding='utf8')
prefix=old[:old.index(' function renderLineList()')]
prefix=prefix.replace("mode='ride', nextEndpoint='start', filter='all', choices=[]", "sort='default'")
prefix=prefix.replace(" legend('上海地下鉄',3849,346,70,'#000',{'letter-spacing':15});",'').replace(" legend('上海都市圏鉄道',3849,472,55,'#000',{'letter-spacing':5});",'')
prefix=prefix.replace(" legend('蘇州地下鉄',364,351,12,'#adadad',{style:'fill:#adadad;stroke:none'});",'').replace(" legend('11号線',400,367,12,'#adadad',{style:'fill:#adadad;stroke:none'});",'')
prefix=prefix.replace(" const selectionStations=", " make('image',{href:network.assets.suzhouMetro,x:110,y:260,width:130,height:28},legendLayer);\n const selectionStations=")
prefix=prefix.replace("const offset=l.id==='T2'?30:14,x=st.x+(i?12:-34),y=st.y+offset", "const offset=l.id==='T2'?38:l.id==='MG'?44:l.id==='SZ11'?28:14,x=st.x+(i?12:-34),y=st.y+offset")
prefix=prefix.replace("  make('rect',{x,y,width:30,height:15,rx:1,fill:gray},g);", "  if(l.id==='SZ11'){make('image',{href:network.assets.suzhou11,x,y,width:24,height:24},g);continue;}\n  make('rect',{x,y,width:30,height:15,rx:1,fill:gray},g);")
prefix=prefix.replace("'#087447'","'#111111'")
# Prevent auxiliary labels from covering any existing label, and preserve their horizontal text.
prefix=prefix.replace("for(const label of network.labels){", "for(const label of network.labels){")
prefix=prefix.replace("text.textContent=label.jp;}","text.textContent=label.jp;if(label.extra){text.dataset.extra='true';text.dataset.name=label.name;}}")
start=old.index(' // Export the complete map')
end=old.index(' const closeDocks=')
exports=old[start:end].replace('fill:#07543c','fill:#111')
exports=exports.replace("button.textContent='作成中…';", "button.setAttribute('aria-busy','true');")
exports=exports.replace("button.textContent='PNG 保存';", "button.removeAttribute('aria-busy');")
exports=exports.replace("ridden=new Set(data.segments);boarded=new Set(data.stations||[]);changed();", "commit(()=>{ridden=new Set(data.segments);boarded=new Set(data.stations||[]);});")
rest=Path('metro-web/.work/app-rest.js').read_text(encoding='utf-8-sig')
rest=rest.replace('let signPinned=false,hoverStation=null,signTimer;', 'let signPinned=false,hoverStation=null,signTimer,signLine=null;')
rest=rest.replace("if(!st||!line){signPinned=false;hideSign();return;}const zone", "if(!st||!line){signPinned=false;hideSign();return;}signLine=line;const zone")
rest=rest.replace("if(!selected&&hoverStation){const l=lines.find(l=>l.stations.includes(hoverStation)),st=hoverStation;selectLine(l);focusStation(st);}","if(signLine&&signLine!==selected){const l=signLine,st=hoverStation||focusedStation;selectLine(l);focusStation(st);}")
# Avoid rebuilding the station row between clicks of a double-click.
rest=rest.replace("node.onclick=()=>focusStation(st,{center:true});node.ondblclick=()=>markStation(st);", "node.onclick=()=>{const now=performance.now(),key=selected.id+':'+st.id;if(overviewClick?.key===key&&now-overviewClick.time<420){markStation(st);overviewClick=null;}else{overviewClick={key,time:now};focusStation(st,{center:true});}};")
rest=rest.replace(' const history=[],redoHistory=[];', ' let overviewClick=null;\n const history=[],redoHistory=[];')
layout=r'''
 // Only auxiliary labels move; all Shanghai station and river geometry is retained.
 function layoutAuxiliaryLabels(){const all=[...labelLayer.querySelectorAll('text')],extras=all.filter(t=>t.dataset.extra),fixed=all.filter(t=>!t.dataset.extra),occupied=fixed.map(t=>t.getBBox());const leaders=make('g',{'aria-hidden':'true',id:'label-leaders','pointer-events':'none'},svg);svg.insertBefore(leaders,labelLayer);
  const intersects=(a,b,p=3)=>a.x<b.x+b.width+p&&a.x+a.width+p>b.x&&a.y<b.y+b.height+p&&a.y+a.height+p>b.y;
  const bound=network.viewBox;
  for(const [i,t]of extras.entries()){const st=stationEntries.find(s=>s.name===t.dataset.name);if(!st)continue;t.removeAttribute('transform');t.setAttribute('text-anchor','middle');t.setAttribute('x',st.x);let result=null;
   for(let tier=0;tier<22&&!result;tier++)for(const direction of i%2? [1,-1]:[-1,1]){const y=st.y+direction*(15+tier*15),b={x:st.x-t.getBBox().width/2,y:y-9,width:t.getBBox().width,height:10};if(b.x<bound[0]+5||b.x+b.width>bound[0]+bound[2]-5||b.y<5)continue;if(occupied.some(o=>intersects(b,o)))continue;if(stationEntries.some(s=>intersects(b,{x:s.x-5,y:s.y-5,width:10,height:10},1)))continue;result={y,b};break;}
   if(result){t.setAttribute('y',result.y);occupied.push(result.b);if(Math.abs(result.y-st.y)>26)make('path',{d:`M${st.x},${st.y} L${st.x},${result.y+(result.y<st.y?3:-12)}`,fill:'none',stroke:'#a8afb9','stroke-width':.6},leaders);}
  }
 }
 renderMap();selectLine(null);applyView();layoutAuxiliaryLabels();$('map-loading').remove();if(!storageAvailable)$('save-status').textContent='画像保存必要';
})();
'''
p.write_text(prefix+rest+'\n'+exports+layout,encoding='utf8')

