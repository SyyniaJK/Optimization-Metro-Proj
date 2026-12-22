const fs=require('fs'),assert=require('node:assert/strict');
const {chromium}=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const sharp=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/sharp');
(async()=>{
 const net=JSON.parse(fs.readFileSync('dist/network.json','utf8'));
 const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'});
 const page=await browser.newPage({viewport:{width:1536,height:1000}}),errors=[],requests=[];
 page.on('pageerror',e=>errors.push(e.message));page.on('request',r=>requests.push(r.url()));
 await page.goto('file:///'+process.cwd().replace(/\\/g,'/')+'/dist/index.html');await page.waitForFunction(()=>!document.getElementById('map-loading'));
 const visible=()=>page.locator('.dock').evaluateAll(es=>es.map(e=>getComputedStyle(e).visibility));
 assert((await visible()).every(v=>v==='hidden'));
 await page.mouse.move(2,300);await page.waitForTimeout(180);assert.equal(await page.locator('.line-panel').evaluate(e=>getComputedStyle(e).visibility),'visible');
 await page.locator('[data-line="9"]').click();await page.mouse.move(1500,300);await page.waitForTimeout(180);assert.equal(await page.locator('.line-panel').evaluate(e=>getComputedStyle(e).visibility),'hidden');
 await page.mouse.move(1534,300);await page.locator('#mark-line').click();await page.mouse.move(700,500);await page.waitForTimeout(200);assert((await visible()).every(v=>v==='hidden'));
 assert.equal(await page.locator('[data-color-line]').count(),25);assert.equal(await page.locator('[data-selection-line]').count(),25);assert.equal(await page.locator('#japanese-station-names text').count(),493);
 await page.screenshot({path:'.work/full-map.png'});
 // Chromium rasterization of the exact live SVG paths and masks. Sample several
 // interior positions per edge; this detects the former complex clipPath bug.
 const results=await page.evaluate(async()=>{
  const svg=document.querySelector('#map-artwork svg'),net=window.RAIL_NETWORK,bounds=net.viewBox,W=Math.ceil(bounds[2]),H=Math.ceil(bounds[3]);
  function positions(points){const lens=points.slice(1).map((p,i)=>Math.hypot(p[0]-points[i][0],p[1]-points[i][1])),total=lens.reduce((a,b)=>a+b,0);return [.15,.3,.5,.7,.85].map(f=>{let d=f*total;for(let i=0;i<lens.length;i++){if(d<=lens[i]){const t=d/lens[i];return [points[i][0]+(points[i+1][0]-points[i][0])*t,points[i][1]+(points[i+1][1]-points[i][1])*t];}d-=lens[i];}return points.at(-1);});}
  const results=[];
  for(const line of net.lines){
   const group=svg.querySelector(`[data-color-line="${line.id}"]`).cloneNode(true),mask=svg.getElementById('visited-'+line.id).cloneNode(true);mask.replaceChildren();
   for(const edge of line.edges){const poly=document.createElementNS(svg.namespaceURI,'polygon');poly.setAttribute('points',edge.mask);poly.setAttribute('fill','white');mask.append(poly);}
   const art=`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="${bounds.join(' ')}"><defs>${mask.outerHTML}</defs>${group.outerHTML}</svg>`;
   const url=URL.createObjectURL(new Blob([art],{type:'image/svg+xml'})),im=new Image();im.src=url;await im.decode();const canvas=document.createElement('canvas');canvas.width=W;canvas.height=H;const c=canvas.getContext('2d',{willReadFrequently:true});c.drawImage(im,0,0);URL.revokeObjectURL(url);const data=c.getImageData(0,0,W,H).data;
   const rgb=line.color.slice(1).match(/../g).map(x=>parseInt(x,16));
   const failures=line.edges.filter(e=>!positions(e.points).some(([px,py])=>{const x=Math.round((px-bounds[0])*W/bounds[2]),y=Math.round((py-bounds[1])*H/bounds[3]);for(let dy=-5;dy<=5;dy++)for(let dx=-5;dx<=5;dx++){const i=((y+dy)*W+x+dx)*4;if(data[i+3]>180&&rgb.every((v,j)=>Math.abs(v-data[i+j])<6))return true;}return false;})).map(e=>e.id);
   results.push({line:line.id,checked:line.edges.length,failures});
  }return results;
 });console.log('Pixel audit',JSON.stringify(results));fs.writeFileSync('.work/color-audit.json',JSON.stringify(results,null,2));assert(results.every(r=>r.failures.length===0),'every edge has actual colored pixels');
 // Export through the user controls, then import the exported SVG.
 await page.mouse.move(750,2);const svgWait=page.waitForEvent('download');await page.locator('#export-svg').click();const svgDownload=await svgWait;await svgDownload.saveAs('.work/export-test.svg');
 const exported=fs.readFileSync('.work/export-test.svg','utf8');assert(exported.includes('viewBox="-220 0 4820.74 3220"'));assert(!exported.includes('data-export-omit'));assert(!exported.includes('edge-preview'));assert(exported.includes('Yu Gothic'));
 const pngWait=page.waitForEvent('download');await page.locator('#export-png').click();const pngDownload=await pngWait;await pngDownload.saveAs('.work/export-test.png');const meta=await sharp('.work/export-test.png').metadata();assert.equal(meta.width,4821);assert.equal(meta.height,3220);
 await page.locator('#import-file').setInputFiles({name:'empty.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify({version:1,segments:[]}))});await page.waitForFunction(()=>document.querySelector('#total-edges').textContent.startsWith('0'));
 await page.locator('#import-file').setInputFiles('.work/export-test.svg');await page.waitForFunction(()=>document.querySelector('#total-edges').textContent.startsWith('34'));
 await page.reload();await page.waitForFunction(()=>!document.getElementById('map-loading'));assert((await page.locator('#total-edges').textContent()).startsWith('34'));
 await page.mouse.move(2,300);await page.locator('[data-line="4"]').click();await page.mouse.move(1534,300);await page.locator('#end-station').selectOption({index:8});assert.equal(await page.locator('#path-choice option').count(),2);
 await page.mouse.move(2,300);await page.locator('[data-line="10"]').click();await page.mouse.move(1534,300);await page.locator('#start-station').selectOption({label:'航中路'});await page.locator('#end-station').selectOption({label:'虹橋駅'});assert.equal(await page.locator('#path-choice option').count(),1);
 await page.mouse.move(2,300);await page.locator('[data-line="20"]').click();await page.mouse.move(1534,300);await page.locator('#mark-line').click();assert((await page.locator('#line-percent').textContent()).startsWith('100'));assert.equal(await page.locator('.line-terminal rect[fill="#777777"]').count(),2);
 await page.locator('#clear-line').click();await page.locator('#confirm-dialog [value="clear"]').click();assert.equal(await page.locator('.line-terminal rect[fill="#bfc6c3"]').count(),2);
 const river=await page.locator('[id="_图层_13"] path').first().evaluate(e=>getComputedStyle(e).fill);assert.equal(river,'rgb(211, 229, 237)');
 await page.setViewportSize({width:390,height:844});await page.mouse.move(200,400);assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth),390);
 const mobile=await browser.newPage({viewport:{width:390,height:844},isMobile:true,hasTouch:true});await mobile.goto('file:///'+process.cwd().replace(/\\/g,'/')+'/dist/index.html');await mobile.waitForFunction(()=>!document.getElementById('map-loading'));await mobile.locator('[data-toggle-dock="right"]').tap();await mobile.waitForTimeout(180);assert.equal(await mobile.locator('.record-panel').evaluate(e=>getComputedStyle(e).visibility),'visible');await mobile.locator('#map-viewport').tap({position:{x:40,y:100}});await mobile.waitForTimeout(180);assert.equal(await mobile.locator('.record-panel').evaluate(e=>getComputedStyle(e).visibility),'hidden');
 fs.writeFileSync('.work/display-text.txt',await page.evaluate(()=>document.body.textContent.replace(document.querySelector('script').textContent,'').replace(document.querySelector('#map-artwork svg defs').textContent,'')));
 assert.equal(errors.length,0,JSON.stringify(errors));assert(requests.every(u=>u.startsWith('file:')||u.startsWith('blob:')),JSON.stringify(requests));console.log('Passed: full map, auto-hide, hover, all 599 edge pixels, PNG/SVG export, SVG import, persistence, ring/branch routing, airport badges, river color, mobile/touch, offline.');await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
