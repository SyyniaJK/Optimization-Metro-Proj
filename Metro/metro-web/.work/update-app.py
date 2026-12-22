from pathlib import Path
p=Path('dist/app.js');s=p.read_text(encoding='utf8')
replacements={
'上海轨道交通乘坐记录地图':'上海の乗車記録地図','本机自动保存':'自動保存','请导出记录以保存':'画像を保存してください','浏览器暂时无法保存，请使用「导出记录」。':'自動保存できません。SVG またはデータを保存してください。',
'还没有乘坐记录。选择线路和起终点，开始记录。':'乗車記録はまだありません。路線と出発駅・到着駅を選んでください。','空港アクセス / 机场联络线':'空港アクセス','l.name':'l.displayName','selected.name':'selected.displayName',
'，已乘坐 ${st.done} 个区段，覆盖率':'、乗車済み ${st.done} 区間、達成率','区段':'区間',' 至 ':' — ','已乘坐，点击取消':'乗車済み・クリックで解除','未乘坐，点击标记':'未乗車・クリックで記録',
'经 ${station(selected,next).jp}':'${station(selected,next).jp} 経由','${path.length} 个区間 · ${newCount} 个尚未记录':'${path.length} 区間・未記録 ${newCount} 区間','请选择不同的起点和终点。':'異なる出発駅と到着駅を選んでください。',
'已记录这个站间区間':'この区間を記録しました','已取消这个区間的记录':'この区間の記録を解除しました','已记录 ${path.length} 个站间区間':'${path.length} 区間を記録しました','已取消所选区间的乘坐记录':'選択区間の記録を解除しました','已全部记录':'の全区間を記録しました','这条线路还没有记录':'この路線には記録がありません','将清除${selected.displayName}的 ${stats(selected).done} 个已乘坐区間。':'${selected.displayName} の乗車済み ${stats(selected).done} 区間を解除します。','已清除此线的记录':'この路線の記録を解除しました',
"{'aria-hidden':'true'},svg), hitLayer=make('g',{'aria-hidden':'true'},svg)":"{'aria-hidden':'true','data-export-omit':''},svg), hitLayer=make('g',{'aria-hidden':'true','data-export-omit':''},svg)",
"let view=[1450,650,2100,1400]":"let view=[...originalView]"
}
for a,b in replacements.items():s=s.replace(a,b)
start=s.index(" $('export').onclick=")
end=s.index(' renderMap();selectLine(selected);applyView();',start)
s=s[:start]+''' // Export the complete map, independent of the current pan and zoom.
 const record=()=>({version:1,network:network.version,segments:[...ridden],updatedAt:new Date().toISOString()});
 function mapDocument(){
  const copy=svg.cloneNode(true);copy.setAttribute('xmlns',ns);copy.setAttribute('width','4601');copy.setAttribute('height','2844');copy.setAttribute('viewBox',originalView.join(' '));
  copy.querySelectorAll('[data-export-omit]').forEach(e=>e.remove());
  const style=make('style',{},copy.querySelector('defs'));style.textContent='.jp-station,.jp-legend{font-family:"Yu Gothic","Yu Gothic UI","MS Gothic",sans-serif;fill:#26342c;stroke:#fff;stroke-width:2;paint-order:stroke;stroke-linejoin:round;font-weight:500}';
  const metadata=make('metadata',{id:'rail-record'},copy);metadata.textContent=JSON.stringify(record());
  return new XMLSerializer().serializeToString(copy);
 }
 function download(blob,extension){const url=URL.createObjectURL(blob),a=document.createElement('a');a.href=url;a.download=`上海乗車地図-${new Date().toISOString().slice(0,10)}.${extension}`;a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);}
 $('export-svg').onclick=()=>{download(new Blob([mapDocument()],{type:'image/svg+xml;charset=utf-8'}),'svg');toast('染色済みの地図を SVG で保存しました');};
 $('export-png').onclick=async()=>{
  const button=$('export-png');button.disabled=true;button.textContent='作成中…';let url;
  try{await document.fonts.ready;url=URL.createObjectURL(new Blob([mapDocument()],{type:'image/svg+xml;charset=utf-8'}));const image=new Image();image.src=url;await image.decode();const canvas=document.createElement('canvas');canvas.width=4601;canvas.height=2844;const context=canvas.getContext('2d');context.fillStyle='white';context.fillRect(0,0,canvas.width,canvas.height);context.drawImage(image,0,0,canvas.width,canvas.height);const blob=await new Promise(resolve=>canvas.toBlob(resolve,'image/png'));if(!blob)throw Error('PNG encoding failed');download(blob,'png');toast('染色済みの地図を PNG で保存しました');}catch{toast('PNG を作成できませんでした。SVG 保存をお試しください。');}finally{if(url)URL.revokeObjectURL(url);button.disabled=false;button.textContent='PNG 保存';}
 };
 $('backup-data').onclick=()=>{download(new Blob([JSON.stringify(record(),null,2)],{type:'application/json'}),'json');toast('乗車データを保存しました');};
 $('import').onclick=()=>$('import-file').click();$('import-file').onchange=async event=>{const file=event.target.files[0];if(!file)return;try{const content=await file.text();const data=content.trimStart().startsWith('<')?JSON.parse(new DOMParser().parseFromString(content,'image/svg+xml').getElementById('rail-record')?.textContent||'null'):JSON.parse(content);if(data?.version!==1||!Array.isArray(data.segments)||!data.segments.every(id=>typeof id==='string'&&validIds.has(id)))throw Error();ridden=new Set(data.segments);changed();toast(`${ridden.size} 区間を読み込みました`);}catch{toast('読込できません。この地図で保存した SVG または JSON を選んでください。');}finally{event.target.value='';}};
 const closeDocks=()=>document.querySelectorAll('.dock-zone.open').forEach(zone=>{zone.classList.remove('open');zone.querySelector('[data-toggle-dock]').setAttribute('aria-expanded','false');});
 document.querySelectorAll('[data-toggle-dock]').forEach(button=>button.onclick=()=>{const zone=button.closest('.dock-zone'),open=zone.classList.contains('open');closeDocks();if(!open){zone.classList.add('open');button.setAttribute('aria-expanded','true');}});
 document.addEventListener('keydown',event=>{if(event.key==='Tab')document.body.classList.add('keyboard-mode');if(event.key==='Escape'){closeDocks();document.activeElement?.blur();}});
 document.addEventListener('pointerdown',()=>document.body.classList.remove('keyboard-mode'));
 viewport.addEventListener('pointerdown',closeDocks);
 document.querySelectorAll('.dock-zone').forEach(zone=>zone.addEventListener('pointerleave',event=>{if(event.pointerType==='mouse'){zone.classList.remove('open');zone.querySelector('[data-toggle-dock]').setAttribute('aria-expanded','false');}}));
''' +s[end:]
p.write_text(s,encoding='utf8')
p=Path('scripts/build.py');s=p.read_text(encoding='utf8').replace("'皋':'皐'","'皋':'皐','粵':'粤'")
s=s.replace("for line in network['lines']:","for line in network['lines']:\n line['displayName']='空港連絡線' if line['id']=='20' else '浦江線' if line['id']=='19' else line['id']+'号線'")
p.write_text(s,encoding='utf8')
