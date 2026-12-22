const fs=require('fs'),assert=require('node:assert/strict');
const {chromium}=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
(async()=>{
const net=JSON.parse(fs.readFileSync('dist/network.json','utf8'));
const counts=[27,30,28,26,18,27,32,29,34,36,39,31,30,29,29,12,13,30,5,6,27,23,30,7,1];
assert.equal(net.lines.length,25);
for(const [i,line]of net.lines.entries()){
 assert.equal(line.edges.length,counts[i]);const degree=new Map(line.stations.map(s=>[s.id,0]));
 for(const edge of line.edges){assert(degree.has(edge.a)&&degree.has(edge.b));degree.set(edge.a,degree.get(edge.a)+1);degree.set(edge.b,degree.get(edge.b)+1);assert(edge.points.every(p=>p.every(Number.isFinite)));}
 const seen=new Set([line.stations[0].id]);while(true){let added=0;for(const edge of line.edges)if(seen.has(edge.a)!==seen.has(edge.b)){seen.add(edge.a);seen.add(edge.b);added++;}if(!added)break;}assert.equal(seen.size,line.stations.length);
 if(line.id==='4')assert([...degree.values()].every(d=>d===2));else if(['5','10','11'].includes(line.id))assert.equal([...degree.values()].filter(d=>d===3).length,1);else assert.equal([...degree.values()].filter(d=>d===1).length,2);
}
assert.equal(net.lines.find(l=>l.id==='SZ11').stations.find(s=>s.name==='花桥').id,'s66');
assert(net.lines.find(l=>l.id==='SZ11').stations.some(s=>s.jp==='繍衣'));
const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'}),page=await browser.newPage({viewport:{width:1536,height:1000}}),errors=[];
page.on('pageerror',e=>errors.push(e.message));await page.goto('file:///'+process.cwd().replace(/\\/g,'/')+'/dist/index.html');await page.waitForFunction(()=>!document.getElementById('map-loading'));
const openLeft=async()=>{await page.mouse.move(2,300);await page.waitForTimeout(180);};const openRight=async()=>{await page.mouse.move(1534,300);await page.waitForTimeout(180);};const select=async id=>{await openLeft();await page.locator(`button[data-line="${id}"]`).click();};
const importRecord=async payload=>{await page.locator('#import-file').setInputFiles({name:'test.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify(payload))});await page.waitForTimeout(60);};
const current=()=>page.evaluate(()=>JSON.parse(localStorage.getItem('shanghai-rail-journal:v1')));
assert((await page.locator('#total-edges').textContent()).includes('0 / 599'));
assert.equal(await page.locator('#selected-title').textContent(),'路線未選択');assert.equal(await page.locator('#ride-details').isVisible(),false);
assert.equal(await page.locator('[data-selection-line]').evaluateAll(es=>es.filter(e=>getComputedStyle(e).display!=='none').length),0);
assert((await page.locator('#japanese-map-legends').textContent()).includes('崑山市'));
await select('9');assert.equal(await page.locator('[data-selection-line="9"]').evaluate(e=>getComputedStyle(e).display),'inline');assert.equal(await page.locator('#selected-station-hints circle').count(),35);
await openLeft();await page.locator('#select-none').click();assert.equal(await page.locator('#selected-station-hints circle').count(),0);
// Selecting a line directly on the map must not create ride records.
await page.evaluate(()=>document.querySelector('#map-artwork svg').setAttribute('viewBox','-200 160 1050 680'));
const sz=net.lines.find(l=>l.id==='SZ11'),pick=sz.edges[5].points[Math.floor(sz.edges[5].points.length/2)];
async function clickPoint(x,y){const p=await page.evaluate(([x,y])=>{const s=document.querySelector('#map-artwork svg'),p=new DOMPoint(x,y).matrixTransform(s.getScreenCTM());return{x:p.x,y:p.y};},[x,y]);await page.mouse.click(p.x,p.y);}
await page.mouse.move(700,500);await clickPoint(...pick);assert.equal(await page.locator('#selected-title').textContent(),'蘇州11号線');assert((await page.locator('#total-edges').textContent()).startsWith('0'));
// A boarding station is an independent boolean; clicks toggle without counts.
await openRight();await page.locator('.record-panel [data-mode="station"]').click();await page.locator('#station-search').fill('盛荘');const check=page.locator('#boarding-list input');assert.equal(await check.count(),1);await check.check();
assert.deepEqual((await current()).segments,[]);assert.deepEqual((await current()).stations,['盛庄']);assert((await page.locator('#total-stations').textContent()).startsWith('1'));
assert.equal(await page.locator('[data-boarded-place="盛庄"]').count(),1);
await page.mouse.move(700,500);const sheng=sz.stations.find(s=>s.name==='盛庄');await clickPoint(sheng.x,sheng.y);assert.deepEqual((await current()).stations,[]);await clickPoint(sheng.x,sheng.y);assert.deepEqual((await current()).stations,['盛庄']);assert(!JSON.stringify(await current()).includes('count'));
await page.reload();await page.waitForFunction(()=>!document.getElementById('map-loading'));assert.equal(await page.locator('[data-boarded-place="盛庄"]').count(),1);assert.equal(await page.locator('#selected-title').textContent(),'路線未選択');
// Existing v1 segment records still load; boarding metadata round-trips in SVG.
const legacy=net.lines[8].edges.slice(0,2).map(e=>e.id);await importRecord({version:1,segments:legacy});assert.deepEqual((await current()).segments,legacy);assert.deepEqual((await current()).stations,[]);
await importRecord({version:1,segments:legacy,stations:['花桥','新桥','盛庄']});assert.equal((await current()).stations.length,3);
await select('SZ11');await openRight();await page.locator('#mark-line').click();assert((await page.locator('#line-percent').textContent()).startsWith('100'));
assert.equal(await page.locator('[data-terminal-line="SZ11"] rect[fill="#f1c6a6"]').count(),2);
await page.mouse.move(750,2);const wait=page.waitForEvent('download');await page.locator('#export-svg').click();const download=await wait;await download.saveAs('.work/extension-record.svg');const xml=fs.readFileSync('.work/extension-record.svg','utf8');assert(xml.includes('boarding-stations'));assert(!xml.includes('data-selection-line'));assert(!xml.includes('data-export-omit'));assert(xml.includes('&quot;')||xml.includes('"stations":["花桥","新桥","盛庄"]'));
await importRecord({version:1,segments:[]});await page.locator('#import-file').setInputFiles('.work/extension-record.svg');await page.waitForTimeout(80);assert.equal((await current()).stations.length,3);assert.equal((await current()).segments.length,29);
// Full live-map rasterization catches shared tram tracks hiding underneath a
// later gray base layer, which isolated renderer checks alone cannot detect.
const live=[];
for(const line of net.lines.slice(20)){
 await importRecord({version:1,segments:line.edges.map(e=>e.id),stations:[]});
 const failures=await page.evaluate(async id=>{
  const svg=document.querySelector('#map-artwork svg'),line=window.RAIL_NETWORK.lines.find(l=>l.id===id),bounds=window.RAIL_NETWORK.viewBox,W=Math.ceil(bounds[2]),H=Math.ceil(bounds[3]),copy=svg.cloneNode(true);copy.querySelectorAll('[data-export-omit]').forEach(e=>e.remove());copy.setAttribute('xmlns',svg.namespaceURI);copy.setAttribute('width',W);copy.setAttribute('height',H);copy.setAttribute('viewBox',bounds.join(' '));const url=URL.createObjectURL(new Blob([new XMLSerializer().serializeToString(copy)],{type:'image/svg+xml'})),image=new Image();image.src=url;await image.decode();const c=document.createElement('canvas');c.width=W;c.height=H;const ctx=c.getContext('2d',{willReadFrequently:true});ctx.drawImage(image,0,0);URL.revokeObjectURL(url);const data=ctx.getImageData(0,0,W,H).data,rgb=line.color.slice(1).match(/../g).map(x=>parseInt(x,16));
  return line.edges.filter(edge=>!edge.points.slice(1,-1).concat([[(edge.points[0][0]+edge.points.at(-1)[0])/2,(edge.points[0][1]+edge.points.at(-1)[1])/2]]).some(([px,py])=>{const x=Math.round((px-bounds[0])*W/bounds[2]),y=Math.round((py-bounds[1])*H/bounds[3]);for(let dx=-4;dx<=4;dx++)for(let dy=-4;dy<=4;dy++){const i=((y+dy)*W+x+dx)*4;if(data[i+3]>180&&rgb.every((v,j)=>Math.abs(v-data[i+j])<7))return true;}return false;})).map(e=>e.id);
 },line.id);live.push({line:line.id,failures});assert.equal(failures.length,0,line.id+' live map coverage');
 await select(line.id);await openRight();assert((await page.locator('#line-percent').textContent()).startsWith('100'));assert.equal(await page.locator(`[data-terminal-line="${line.id}"] rect`).evaluateAll(es=>es.filter(e=>e.getAttribute('fill')!=='#bfc6c3').length),2);
}
console.log('Live auxiliary colors',JSON.stringify(live));
// Map station clicks select the start and end without marking a ride.
await importRecord({version:1,segments:[],stations:[]});await select('T1');await page.evaluate(()=>document.querySelector('#map-artwork svg').setAttribute('viewBox','1030 1910 790 420'));const t1=net.lines.find(l=>l.id==='T1');await page.mouse.move(700,500);await clickPoint(t1.stations[3].x,t1.stations[3].y);await clickPoint(t1.stations[6].x,t1.stations[6].y);assert.equal(await page.locator('#start-station').inputValue(),t1.stations[3].id);assert.equal(await page.locator('#end-station').inputValue(),t1.stations[6].id);assert.deepEqual((await current()).segments,[]);
await openRight();await page.locator('#add-ride').click();assert.equal((await current()).segments.length,3);
await openLeft();await page.locator('#select-none').click();await openRight();await page.locator('.record-panel [data-mode="station"]').click();await page.locator('#station-search').fill('新橋');assert.equal(await page.locator('#boarding-list input[data-place="新桥"]').count(),1);
await page.locator('#boarding-list input[data-place="新桥"]').check();assert.deepEqual((await current()).stations,['新桥']);assert.equal((await current()).segments.length,3);
await page.setViewportSize({width:390,height:844});assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth),390);assert.equal(errors.length,0,JSON.stringify(errors));
console.log('Passed: 25 connected routes, 599 edges, supplied station labels, no-selection, line tint, station clicks, boolean boarding, shared-station deduplication, old-record compatibility, SVG round-trip, live auxiliary colors, terminal badges, mobile layout.');await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
