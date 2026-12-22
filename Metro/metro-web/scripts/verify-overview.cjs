const fs=require('fs'),assert=require('node:assert/strict');
const {chromium}=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
(async()=>{
 const net=JSON.parse(fs.readFileSync('dist/network.json','utf8'));
 const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'});
 const page=await browser.newPage({viewport:{width:1536,height:1000}}),errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto('file:///'+process.cwd().replace(/\\/g,'/')+'/dist/index.html');await page.waitForFunction(()=>!document.getElementById('map-loading'));
 const select=async id=>{await page.mouse.move(2,300);await page.locator(`button[data-line="${id}"]`).click();};
 const right=async()=>{await page.mouse.move(1534,300);await page.waitForTimeout(180);};
 assert.equal(await page.locator('#station-sign-zone').isVisible(),false);
 const coverage=[];
 for(const l of net.lines){
  await select(l.id);await right();
  const ids=await page.locator('[data-overview-edge]').evaluateAll(es=>es.map(e=>e.dataset.overviewEdge));assert.deepEqual(ids.sort(),l.edges.map(e=>e.id).sort());
  const stations=await page.locator('[data-overview-station]').evaluateAll(es=>[...new Set(es.map(e=>e.dataset.overviewStation))]);assert.deepEqual(stations.sort(),l.stations.map(s=>s.id).sort());
  assert(l.stations.every(s=>s.romaji&&!/[\u3040-\u30ff\u3400-\u9fff]/.test(s.romaji)));
  const candidate=l.stations.find(s=>l.edges.filter(e=>e.a===s.id||e.b===s.id).length===3)||l.stations[0];
  await page.locator(`[data-overview-station="${candidate.id}"] .strip-station`).first().click();
  assert.equal(await page.locator('#sign-kanji').textContent(),candidate.jp);assert.equal(await page.locator('#sign-romaji').textContent(),candidate.romaji);
  const adjacent=l.edges.filter(e=>e.a===candidate.id||e.b===candidate.id).map(e=>l.stations.find(s=>s.id===(e.a===candidate.id?e.b:e.a)).romaji).sort();
  assert.deepEqual((await page.locator('.sign-neighbors small').allTextContents()).sort(),adjacent);
  coverage.push({line:l.id,edges:ids.length,neighbors:adjacent.length});
 }
 await select('9');await right();const line=net.lines.find(l=>l.id==='9'),edge=line.edges[5];
 await page.locator(`[data-overview-edge="${edge.id}"]`).click();assert.equal(await page.locator(`[data-overview-edge="${edge.id}"]`).getAttribute('aria-pressed'),'true');
 assert((await page.evaluate(()=>JSON.parse(localStorage.getItem('shanghai-rail-journal:v1')))).segments.includes(edge.id));
 await page.locator(`[data-overview-edge="${edge.id}"]`).click();assert.equal(await page.locator(`[data-overview-edge="${edge.id}"]`).getAttribute('aria-pressed'),'false');
 // A station hit on the actual map selects the sign and previews its route;
 // viewing the station must not invent a ride or boarding record.
 const mapStation=line.stations[12],recordBeforeMap=await page.evaluate(()=>localStorage.getItem('shanghai-rail-journal:v1'));
 await page.evaluate(st=>document.querySelector('#map-artwork svg').setAttribute('viewBox',`${st.x-400} ${st.y-260} 800 520`),mapStation);
 await page.mouse.move(700,800);await page.locator(`[data-station-id="${mapStation.id}"]`).click();await page.waitForTimeout(180);assert.equal(await page.locator('#sign-kanji').textContent(),mapStation.jp);assert(await page.locator('#station-sign').isVisible());assert(await page.locator('.record-panel').isVisible());assert.equal(await page.evaluate(()=>localStorage.getItem('shanghai-rail-journal:v1')),recordBeforeMap);
 await page.evaluate(bounds=>document.querySelector('#map-artwork svg').setAttribute('viewBox',bounds.join(' ')),net.viewBox);
 const payload={version:1,segments:line.edges.slice(5,22).map(e=>e.id),stations:['徐家汇','松江大学城','肇嘉浜路']};
 await page.locator('#import-file').setInputFiles({name:'sample.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify(payload))});
 const xujia=line.stations.find(s=>s.name==='徐家汇');await page.locator(`[data-overview-station="${xujia.id}"] .strip-station`).click();
 assert.equal(await page.locator('#sign-status').textContent(),'乗降済');
 await page.locator('.record-panel').evaluate(e=>e.scrollTop=0);await page.mouse.move(800,800);await page.waitForTimeout(180);
 await page.screenshot({path:'.work/jr-overview-desktop.png'});
 await page.waitForTimeout(4900);assert.equal(await page.locator('#station-sign').isVisible(),false);assert.equal(await page.locator('.record-panel').isVisible(),false);
 await page.locator('#station-sign-tab').hover();await page.waitForTimeout(160);assert(await page.locator('#station-sign').isVisible());
 const before=await page.evaluate(()=>localStorage.getItem('shanghai-rail-journal:v1'));await page.locator('#sign-next button').first().click();assert.notEqual(await page.locator('#sign-kanji').textContent(),xujia.jp);assert.equal(await page.evaluate(()=>localStorage.getItem('shanghai-rail-journal:v1')),before);
 await select('20');await right();const long=net.lines.find(l=>l.id==='20').stations.find(s=>s.jp.includes('航站楼'));await page.locator(`[data-overview-station="${long.id}"] .strip-station`).click();
 await page.setViewportSize({width:390,height:844});await page.mouse.move(180,820);await page.waitForTimeout(650);await page.screenshot({path:'.work/jr-sign-mobile.png'});
 const bounds=await page.locator('#station-sign').boundingBox();assert(bounds.x>=0&&bounds.x+bounds.width<=390);assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth),390);
 const text=await page.locator('body').innerText();const kana=text.match(/[\u3041-\u3096\u30a1-\u30fa]/g)||[];assert.deepEqual(kana,[]);
 await page.setViewportSize({width:1536,height:1000});await page.mouse.move(2,300);await page.locator('#select-none').click();await right();await page.locator('.record-panel [data-mode="station"]').click();await page.locator('#station-search').fill('盛荘');await page.locator('#boarding-list input[data-place="盛庄"]').check();assert.equal(await page.locator('#sign-kanji').textContent(),'盛荘');assert.equal(await page.locator('#selected-title').textContent(),'蘇州11号線');
 assert.deepEqual(errors,[]);fs.writeFileSync('.work/overview-audit.json',JSON.stringify(coverage,null,2));console.log('Overview: 25 route graphs / 599 edges; branch and ring adjacency; on-readings; record sync; auto-hide; mobile sign PASS');await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
